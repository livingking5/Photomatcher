local LrFileUtils = import 'LrFileUtils'
local LrPathUtils = import 'LrPathUtils'

local Utils = {}

-- 提取末尾连续数字
function Utils.extractTrailingNumber(str, minDigits, maxDigits)
    minDigits = minDigits or 3
    maxDigits = maxDigits or 8

    local pattern = "(%d+)$"
    local match = string.match(str, pattern)

    if match then
        local len = #match
        if len >= minDigits and len <= maxDigits then
            return match
        end
    end
    return nil
end

-- 检查是否为 RAW 扩展名
function Utils.isRawExtension(ext)
    local rawExts = {
        CR2 = true, CR3 = true,
        NEF = true,
        ARW = true,
        DNG = true,
        RAF = true,
        ORF = true,
        RW2 = true,
    }
    return rawExts[string.upper(ext)] == true
end

-- 检查是否为 JPG 扩展名
function Utils.isJpgExtension(ext)
    local e = string.upper(ext)
    return e == "JPG" or e == "JPEG"
end

-- 递归获取文件夹中的所有 JPG 文件
function Utils.getJpgFilesFromFolder(folderPath, recursive)
    local files = {}

    for file in LrFileUtils.files(folderPath) do
        local ext = LrPathUtils.extension(file)
        if Utils.isJpgExtension(ext) then
            table.insert(files, file)
        end
    end

    if recursive then
        for entryPath in LrFileUtils.directoryEntries(folderPath) do
            if LrFileUtils.exists(entryPath) == "directory" then
                local subFiles = Utils.getJpgFilesFromFolder(entryPath, true)
                for _, f in ipairs(subFiles) do
                    table.insert(files, f)
                end
            end
        end
    end

    return files
end

-- 日志（写入插件目录）
function Utils.log(level, message)
    local logPath = LrPathUtils.child(_PLUGIN.path, "picker.log")
    local file = io.open(logPath, "a")
    if file then
        local timestamp = os.date("%Y-%m-%d %H:%M:%S")
        file:write(string.format("[%s] [%s] %s\n", timestamp, level, message))
        file:close()
    end
end

return Utils
