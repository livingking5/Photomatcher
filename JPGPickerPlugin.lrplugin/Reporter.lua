local LrPathUtils = import 'LrPathUtils'

local Reporter = {}

-- 导出 CSV 报告
function Reporter.exportReport(matchResults, outputPath)
    local file = io.open(outputPath, "w")
    if not file then
        return false, "无法创建文件"
    end

    -- UTF-8 BOM，确保 Excel 正确识别中文
    file:write('\xEF\xBB\xBF')

    -- 写入表头
    file:write("timestamp,jpgPath,jpgName,primaryKey,secondaryKey,matchStatus,matchStrategy,rawPath,rawName,applied,ratingApplied,colorApplied,errorMessage\n")

    local timestamp = os.date("%Y-%m-%dT%H:%M:%S")

    for _, result in ipairs(matchResults) do
        local rawPath = ""
        local rawName = ""
        if result.finalRaw then
            rawPath = result.finalRaw:getRawMetadata("path") or ""
            rawName = result.finalRaw:getFormattedMetadata("fileName") or ""
        end

        -- 转义 CSV 字段中的双引号
        local function escapeCsvField(str)
            str = str or ""
            str = tostring(str)
            -- 如果包含逗号、双引号或换行，需要用双引号包裹，并转义内部双引号
            if string.find(str, '[",\n\r]') then
                str = string.gsub(str, '"', '""')
                str = '"' .. str .. '"'
            end
            return str
        end

        local line = string.format('%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s\n',
            escapeCsvField(timestamp),
            escapeCsvField(result.jpg.filePath or ""),
            escapeCsvField(result.jpg.fileName or ""),
            escapeCsvField(result.jpg.primaryKey or ""),
            escapeCsvField(result.jpg.secondaryKey or ""),
            escapeCsvField(result.status or ""),
            escapeCsvField(result.strategy or ""),
            escapeCsvField(rawPath),
            escapeCsvField(rawName),
            escapeCsvField(tostring(result.applied or false)),
            escapeCsvField(result.ratingApplied or ""),
            escapeCsvField(result.colorApplied or ""),
            escapeCsvField(result.errorMessage or "")
        )
        file:write(line)
    end

    file:close()
    return true, nil
end

return Reporter
