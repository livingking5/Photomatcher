local LrPathUtils = import 'LrPathUtils'
local LrFileUtils = import 'LrFileUtils'
local Utils = require 'Utils'

local Matcher = {}

-- 解析 JPG 文件，提取匹配键
function Matcher.parseJpgFile(filePath, minDigits, maxDigits)
    -- 从路径中提取文件名
    local fileName = string.match(filePath, "([^/\\]+)$") or filePath
    local baseName = string.upper(LrPathUtils.removeExtension(fileName))
    local token = Utils.extractTrailingNumber(baseName, minDigits, maxDigits)

    return {
        filePath = filePath,
        fileName = fileName,
        primaryKey = baseName,
        secondaryKey = token,
    }
end

-- 批量解析 JPG 文件列表
function Matcher.parseJpgFiles(filePaths, minDigits, maxDigits)
    local results = {}
    for _, filePath in ipairs(filePaths) do
        local parsed = Matcher.parseJpgFile(filePath, minDigits, maxDigits)
        table.insert(results, parsed)
    end
    return results
end

-- 构建 RAW 索引
function Matcher.buildRawIndex(catalog, minDigits, maxDigits)
    local baseNameIndex = {}
    local tokenIndex = {}

    local allPhotos = catalog:getAllPhotos()

    for _, photo in ipairs(allPhotos) do
        local fileName = photo:getFormattedMetadata("fileName")
        if not fileName then
            -- skip this photo
        else
            local ext = string.upper(LrPathUtils.extension(fileName))

            if Utils.isRawExtension(ext) then
                local baseName = string.upper(LrPathUtils.removeExtension(fileName))
                local token = Utils.extractTrailingNumber(baseName, minDigits, maxDigits)

                -- 添加到 baseName 索引
                if not baseNameIndex[baseName] then
                    baseNameIndex[baseName] = {}
                end
                table.insert(baseNameIndex[baseName], photo)

                -- 添加到 token 索引（如果有）
                if token then
                    if not tokenIndex[token] then
                        tokenIndex[token] = {}
                    end
                    table.insert(tokenIndex[token], photo)
                end
            end
        end
    end

    return baseNameIndex, tokenIndex
end

-- 匹配单个 JPG
function Matcher.matchSingleJpg(jpg, baseNameIndex, tokenIndex)
    -- 策略 A：PrimaryKey 精确匹配（优先）
    local candidatesA = baseNameIndex[jpg.primaryKey]
    if candidatesA and #candidatesA > 0 then
        return {
            status = (#candidatesA == 1) and "UNIQUE" or "MULTI",
            strategy = "A",
            candidates = candidatesA,
            finalRaw = (#candidatesA == 1) and candidatesA[1] or nil,
        }
    end

    -- 策略 B：SecondaryKey（末尾数字）匹配（仅当 A 无结果）
    if jpg.secondaryKey then
        local candidatesB = tokenIndex[jpg.secondaryKey]
        if candidatesB and #candidatesB > 0 then
            return {
                status = (#candidatesB == 1) and "UNIQUE" or "MULTI",
                strategy = "B",
                candidates = candidatesB,
                finalRaw = (#candidatesB == 1) and candidatesB[1] or nil,
            }
        end
    end

    -- 未匹配
    return {
        status = "NO_MATCH",
        strategy = nil,
        candidates = {},
        finalRaw = nil,
    }
end

-- 批量匹配 JPG 文件
function Matcher.matchJpgs(jpgList, baseNameIndex, tokenIndex)
    local results = {}

    for _, jpg in ipairs(jpgList) do
        local matchResult = Matcher.matchSingleJpg(jpg, baseNameIndex, tokenIndex)

        table.insert(results, {
            jpg = jpg,
            status = matchResult.status,
            strategy = matchResult.strategy,
            candidates = matchResult.candidates,
            finalRaw = matchResult.finalRaw,
            applied = false,
            errorMessage = nil,
        })
    end

    return results
end

-- 解决冲突
function Matcher.resolveConflict(result, selectedPhoto)
    if selectedPhoto == "SKIP" then
        result.status = "SKIPPED"
        result.finalRaw = nil
    elseif type(selectedPhoto) == "table" then
        result.status = "RESOLVED"
        result.finalRaw = selectedPhoto
    end
end

return Matcher
