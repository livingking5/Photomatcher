local LrFileUtils = import 'LrFileUtils'

local Applier = {}

-- 日志函数
local function log(message)
    local LrPathUtils = import 'LrPathUtils'
    local logPath = LrPathUtils.child(_PLUGIN.path, "picker.log")
    local file = io.open(logPath, "a")
    if file then
        file:write(os.date("%Y-%m-%d %H:%M:%S") .. " " .. tostring(message) .. "\n")
        file:flush()
        file:close()
    end
end

-- 应用星级和颜色标签
function Applier.applyMarks(catalog, matchResults, targetRating, targetColor, progressScope)
    log("开始应用标记: 目标星级=" .. tostring(targetRating) .. ", 目标颜色=" .. tostring(targetColor))

    local toApply = {}

    -- 筛选可应用的项（状态为 UNIQUE 或 RESOLVED，且 finalRaw 存在）
    for _, result in ipairs(matchResults) do
        if (result.status == "UNIQUE" or result.status == "RESOLVED") and result.finalRaw then
            -- 检查文件是否存在（避免使用未支持的 metadata key）
            local photoPath = result.finalRaw:getRawMetadata("path")
            local exists = photoPath and (LrFileUtils.exists(photoPath) == "file")
            if not exists then
                result.errorMessage = "RAW 文件缺失或离线"
            else
                table.insert(toApply, result)
            end
        end
    end

    log("待应用标记的文件数: " .. #toApply)

    if #toApply == 0 then
        log("没有可应用标记的文件")
        return { applied = 0, skipped = 0 }
    end

    local applied = 0
    local skipped = 0

    catalog:withWriteAccessDo("JPG Picker: Apply Marks", function(context)
        for i, result in ipairs(toApply) do
            -- 检查取消
            if progressScope and progressScope:isCanceled() then
                break
            end

            local photo = result.finalRaw
            local changed = false
            local photoPath = photo:getRawMetadata("path")
            local photoName = photo:getFormattedMetadata("fileName")

            -- 应用星级（幂等：仅当值不同时写入）
            if targetRating ~= nil then
                local currentRating = photo:getRawMetadata("rating") or 0
                if currentRating ~= targetRating then
                    photo:setRawMetadata("rating", targetRating)
                    result.ratingApplied = targetRating
                    changed = true
                    log("应用星级: " .. photoName .. " (" .. currentRating .. " -> " .. targetRating .. ")")
                end
            end

            -- 应用颜色标签
            if targetColor ~= nil then
                local currentColor = photo:getRawMetadata("colorNameForLabel") or ""
                if currentColor ~= targetColor then
                    photo:setRawMetadata("colorNameForLabel", targetColor)
                    result.colorApplied = targetColor
                    changed = true
                    log("应用颜色: " .. photoName .. " (" .. currentColor .. " -> " .. targetColor .. ")")
                end
            end

            if changed then
                result.applied = true
                applied = applied + 1
            else
                skipped = skipped + 1
                log("跳过: " .. photoName .. " (值已相同或无修改)")
            end

            -- 更新进度
            if progressScope then
                progressScope:setPortionComplete(i, #toApply)
            end
        end
    end)

    log("标记应用完成: 成功=" .. applied .. ", 跳过=" .. skipped)
    return { applied = applied, skipped = skipped }
end

return Applier
