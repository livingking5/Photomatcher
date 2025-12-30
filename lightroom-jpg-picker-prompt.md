# Lightroom Classic 插件开发任务：JPG 选片回填工具

## 项目概述

开发一个 Lightroom Classic 插件（Lua），功能是：**导入客户选好的 JPG 文件 → 在当前 Catalog 中匹配对应的 RAW 文件 → 批量应用星级/颜色标签**。

---

## 技术栈

- **语言**：Lua（Lightroom SDK）
- **平台**：macOS
- **目标 LrC 版本**：最新版 Lightroom Classic
- **UI 语言**：简体中文（固定）

---

## 插件目录结构

```
JPGPickerPlugin.lrplugin/
├── Info.lua                 # 插件元信息（必须）
├── PickerDialog.lua         # 主对话框 UI 和流程控制
├── Matcher.lua              # JPG 解析 + RAW 索引构建 + 匹配逻辑
├── Applier.lua              # 应用星级/颜色标签
├── Reporter.lua             # CSV 报告导出
└── Utils.lua                # 工具函数（文件名解析、日志等）
```

---

## 功能模块详细规格

### 模块 1：Info.lua（插件元信息）

```lua
return {
    LrSdkVersion = 10.0,
    LrSdkMinimumVersion = 6.0,
    LrToolkitIdentifier = "com.photographer.jpgpicker",
    LrPluginName = "JPG 选片回填",
    LrPluginInfoUrl = "",
    
    LrLibraryMenuItems = {
        {
            title = "JPG 选片回填（精简）…",
            file = "PickerDialog.lua",
        },
    },
    
    VERSION = { major=0, minor=1, revision=0 },
}
```

---

### 模块 2：Matcher.lua（核心匹配逻辑）

#### 2.1 JPG 文件解析

对每个输入的 JPG 文件，提取两个匹配键：

```lua
-- 输入：/path/to/DSC_01234.jpg
-- 输出：
{
    filePath = "/path/to/DSC_01234.jpg",
    fileName = "DSC_01234.jpg",
    primaryKey = "DSC_01234",        -- 去扩展名，转大写
    secondaryKey = "01234",          -- 末尾连续数字（用户可配置位数范围）
}
```

**末尾数字提取规则**：
- 用户可选择数字位数范围：最小位数（默认 3）、最大位数（默认 8）
- 从 baseName 末尾提取连续数字
- 若提取的数字不在指定范围内，secondaryKey 设为 nil
- 示例：`ACME_20251212_000123` → `000123`（6位，在3-8范围内有效）

#### 2.2 RAW 扩展名白名单

```lua
local RAW_EXTENSIONS = {
    "CR2", "CR3",      -- Canon
    "NEF",             -- Nikon
    "ARW",             -- Sony
    "DNG",             -- Adobe / 通用
    "RAF",             -- Fujifilm
    "ORF",             -- Olympus
    "RW2",             -- Panasonic
}
```

#### 2.3 Catalog 索引构建

一次性遍历全 Catalog，构建两个哈希索引：

```lua
function buildRawIndex(catalog)
    local baseNameIndex = {}   -- { ["DSC_01234"] = {photo1, photo2, ...} }
    local tokenIndex = {}      -- { ["01234"] = {photo1, photo2, ...} }
    
    local allPhotos = catalog:getAllPhotos()
    
    for _, photo in ipairs(allPhotos) do
        local fileName = photo:getFormattedMetadata("fileName")
        local ext = string.upper(LrPathUtils.extension(fileName))
        
        if isRawExtension(ext) then
            local baseName = string.upper(LrPathUtils.removeExtension(fileName))
            local token = extractTrailingNumber(baseName, minDigits, maxDigits)
            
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
    
    return baseNameIndex, tokenIndex
end
```

#### 2.4 匹配策略（两级，顺序固定）

```lua
function matchSingleJpg(jpg, baseNameIndex, tokenIndex)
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
```

#### 2.5 匹配结果数据结构

```lua
-- 每个 JPG 的匹配结果
{
    jpg = { filePath, fileName, primaryKey, secondaryKey },
    status = "UNIQUE" | "NO_MATCH" | "MULTI" | "SKIPPED" | "RESOLVED",
    strategy = "A" | "B" | nil,
    candidates = { photo1, photo2, ... },  -- LrPhoto 对象
    finalRaw = photo | nil,                -- 最终确定的 RAW（唯一匹配自动填，冲突需用户选）
    applied = false,                       -- 是否已应用标记
    errorMessage = nil,                    -- 错误信息
}
```

---

### 模块 3：Applier.lua（应用标记）

#### 3.1 支持的操作

| 操作 | 可选值 | SDK 方法 |
|------|--------|----------|
| 星级 | nil（不修改）/ 0 / 1 / 2 / 3 / 4 / 5 | `photo:setRawMetadata("rating", value)` |
| 颜色标签 | nil（不修改）/ "" / "red" / "yellow" / "green" / "blue" / "purple" | `photo:setRawMetadata("colorNameForLabel", value)` |

**注意**：颜色标签设为空字符串 `""` 可清除标签。

#### 3.2 应用逻辑

```lua
function applyMarks(catalog, matchResults, targetRating, targetColor, progressScope)
    local toApply = {}
    
    -- 筛选可应用的项（状态为 UNIQUE 或 RESOLVED，且 finalRaw 存在）
    for _, result in ipairs(matchResults) do
        if (result.status == "UNIQUE" or result.status == "RESOLVED") and result.finalRaw then
            table.insert(toApply, result)
        end
    end
    
    if #toApply == 0 then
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
            
            -- 应用星级（幂等：仅当值不同时写入）
            if targetRating ~= nil then
                local currentRating = photo:getRawMetadata("rating") or 0
                if currentRating ~= targetRating then
                    photo:setRawMetadata("rating", targetRating)
                    changed = true
                end
            end
            
            -- 应用颜色标签
            if targetColor ~= nil then
                local currentColor = photo:getRawMetadata("colorNameForLabel") or ""
                if currentColor ~= targetColor then
                    photo:setRawMetadata("colorNameForLabel", targetColor)
                    changed = true
                end
            end
            
            if changed then
                result.applied = true
                applied = applied + 1
            else
                skipped = skipped + 1
            end
            
            -- 更新进度
            if progressScope then
                progressScope:setPortionComplete(i, #toApply)
            end
        end
    end)
    
    return { applied = applied, skipped = skipped }
end
```

---

### 模块 4：PickerDialog.lua（主对话框 UI）

#### 4.1 UI 布局（使用 LrView）

```
┌─────────────────────────────────────────────────────────────┐
│  JPG 选片回填（精简）                                         │
├─────────────────────────────────────────────────────────────┤
│  ═══ 输入设置 ═══                                            │
│                                                             │
│  [选择 JPG 文件...]  [选择 JPG 文件夹...]                     │
│  ☑ 包含子文件夹                                              │
│  已选择：25 个 JPG 文件                                       │
│                                                             │
│  末尾数字位数范围：最小 [3▼]  最大 [8▼]                        │
│                                                             │
├─────────────────────────────────────────────────────────────┤
│  ═══ 匹配 ═══                                                │
│                                                             │
│  [开始匹配]                                                  │
│                                                             │
│  筛选：○ 全部(25)  ○ 未匹配(3)  ○ 多匹配(2)                    │
│  ┌─────────────────────────────────────────────────────┐    │
│  │ JPG 文件名      │ 状态     │ 策略 │ 最终 RAW / 操作  │    │
│  ├─────────────────┼──────────┼──────┼─────────────────┤    │
│  │ DSC_01234.jpg   │ 唯一匹配 │  A   │ DSC_01234.CR3   │    │
│  │ IMG_00567.jpg   │ 未匹配   │  —   │ —               │    │
│  │ ACME_01234.jpg  │ 多匹配   │  B   │ [选择 ▼]        │    │
│  └─────────────────────────────────────────────────────┘    │
│                                                             │
├─────────────────────────────────────────────────────────────┤
│  ═══ 应用标记 ═══                                            │
│                                                             │
│  星级：[不修改 ▼]        颜色标签：[不修改 ▼]                  │
│                                                             │
│  [应用到匹配的 RAW]                                          │
│                                                             │
│  ████████████░░░░░░░░  60%                    [取消]        │
│                                                             │
├─────────────────────────────────────────────────────────────┤
│  ═══ 结果 ═══                                                │
│                                                             │
│  ✓ 成功应用：20    ✗ 未匹配：3    ⚠ 冲突未解决：2              │
│                                                             │
│  [导出 CSV 报告]                                  [关闭]     │
└─────────────────────────────────────────────────────────────┘
```

#### 4.2 下拉选项定义

**星级下拉**：
```lua
local ratingItems = {
    { title = "不修改", value = nil },
    { title = "0 星", value = 0 },
    { title = "1 星", value = 1 },
    { title = "2 星", value = 2 },
    { title = "3 星", value = 3 },
    { title = "4 星", value = 4 },
    { title = "5 星", value = 5 },
}
```

**颜色下拉**：
```lua
local colorItems = {
    { title = "不修改", value = nil },
    { title = "无（清除）", value = "" },
    { title = "红色", value = "red" },
    { title = "黄色", value = "yellow" },
    { title = "绿色", value = "green" },
    { title = "蓝色", value = "blue" },
    { title = "紫色", value = "purple" },
}
```

**末尾数字位数下拉**：
```lua
local digitOptions = {
    { title = "2", value = 2 },
    { title = "3", value = 3 },
    { title = "4", value = 4 },
    { title = "5", value = 5 },
    { title = "6", value = 6 },
    { title = "7", value = 7 },
    { title = "8", value = 8 },
    { title = "9", value = 9 },
    { title = "10", value = 10 },
}
```

#### 4.3 冲突解决（简单下拉）

对于状态为 MULTI 的项，在"最终 RAW / 操作"列显示一个下拉框：

```lua
-- 动态生成下拉选项
local conflictItems = {
    { title = "— 请选择 —", value = nil },
}
for _, photo in ipairs(result.candidates) do
    local fileName = photo:getFormattedMetadata("fileName")
    table.insert(conflictItems, { title = fileName, value = photo })
end
table.insert(conflictItems, { title = "跳过此项", value = "SKIP" })
```

用户选择后：
- 选择具体 RAW → `result.status = "RESOLVED"`，`result.finalRaw = photo`
- 选择"跳过此项" → `result.status = "SKIPPED"`，`result.finalRaw = nil`

---

### 模块 5：Reporter.lua（CSV 报告）

#### 5.1 CSV 字段

```csv
timestamp,jpgPath,jpgName,primaryKey,secondaryKey,matchStatus,matchStrategy,rawPath,rawName,applied,ratingApplied,colorApplied,errorMessage
2025-01-15T14:30:00,/Users/.../DSC_01234.jpg,DSC_01234.jpg,DSC_01234,01234,UNIQUE,A,/Volumes/.../DSC_01234.CR3,DSC_01234.CR3,true,3,red,
2025-01-15T14:30:00,/Users/.../IMG_00567.jpg,IMG_00567.jpg,IMG_00567,00567,NO_MATCH,,,,,false,,,未找到匹配的 RAW
```

#### 5.2 导出逻辑

```lua
function exportReport(matchResults, outputPath)
    local file = io.open(outputPath, "w")
    file:write('\xEF\xBB\xBF')  -- UTF-8 BOM，确保 Excel 正确识别中文
    file:write("timestamp,jpgPath,jpgName,primaryKey,secondaryKey,matchStatus,matchStrategy,rawPath,rawName,applied,ratingApplied,colorApplied,errorMessage\n")
    
    local timestamp = os.date("%Y-%m-%dT%H:%M:%S")
    
    for _, result in ipairs(matchResults) do
        local rawPath = ""
        local rawName = ""
        if result.finalRaw then
            rawPath = result.finalRaw:getRawMetadata("path") or ""
            rawName = result.finalRaw:getFormattedMetadata("fileName") or ""
        end
        
        local line = string.format('%s,"%s","%s","%s","%s",%s,%s,"%s","%s",%s,%s,%s,"%s"\n',
            timestamp,
            result.jpg.filePath or "",
            result.jpg.fileName or "",
            result.jpg.primaryKey or "",
            result.jpg.secondaryKey or "",
            result.status or "",
            result.strategy or "",
            rawPath,
            rawName,
            tostring(result.applied or false),
            result.ratingApplied or "",
            result.colorApplied or "",
            result.errorMessage or ""
        )
        file:write(line)
    end
    
    file:close()
end
```

---

### 模块 6：Utils.lua（工具函数）

```lua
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
        for folder in LrFileUtils.directoryEntries(folderPath) do
            if LrFileUtils.exists(folder) == "directory" then
                local subFiles = Utils.getJpgFilesFromFolder(folder, true)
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
```

---

## 异常处理

### 需要处理的异常

| 异常场景 | 检测方式 | 处理方式 |
|----------|----------|----------|
| macOS 权限不足 | 文件读取失败 | 弹窗提示：「请在 系统设置 > 隐私与安全性 > 文件与文件夹 中允许 Lightroom Classic 访问」 |
| Catalog 写锁冲突 | `withWriteAccessDo` 失败 | 弹窗提示：「Catalog 正在被其他操作占用，请稍后重试」 |
| RAW 文件离线 | `photo:getRawMetadata("isOffline") == true` | 跳过并记录到报告 |
| JPG 文件名无法解析 | baseName 为空 | 标记为解析失败，不参与匹配 |

---

## 性能目标

| 场景 | 目标耗时 |
|------|----------|
| Catalog 3000 张 RAW，索引构建 | < 10 秒 |
| 500 张 JPG 匹配 | < 5 秒 |
| 500 张 RAW 应用标记 | < 30 秒 |
| 总计（不含人工处理冲突） | < 45 秒 |

---

## 验收测试用例

请确保以下场景通过：

1. **唯一匹配（同名）**：`DSC_01234.jpg` 匹配到 `DSC_01234.CR3`，状态=UNIQUE，策略=A
2. **唯一匹配（编号）**：无同名 RAW，但 `ACME_01234.jpg` 通过末尾数字匹配到 `R5A_01234.NEF`
3. **未匹配**：JPG 的 primaryKey 和 secondaryKey 在 Catalog 中都不存在
4. **多匹配冲突**：`01234` 命中 3 个 RAW，状态=MULTI，必须人工选择
5. **冲突解决**：用户从下拉选择一个 RAW，状态变为 RESOLVED
6. **跳过冲突**：用户选择"跳过此项"，状态=SKIPPED，不应用标记
7. **应用星级**：唯一匹配的 RAW 被设置为 3 星
8. **应用颜色**：唯一匹配的 RAW 被设置为红色
9. **清除颜色**：选择"无（清除）"后，RAW 的颜色标签被清除
10. **幂等重跑**：重复运行同一批 JPG + 相同设置，不产生重复写入
11. **取消操作**：应用过程中点击取消，后续 RAW 不再被修改
12. **导出报告**：CSV 包含所有 JPG 的匹配状态和应用结果

---

## 开发步骤建议

1. **第一步**：创建 `Info.lua`，确保插件能在 LrC 中加载
2. **第二步**：实现 `Utils.lua` 的工具函数
3. **第三步**：实现 `Matcher.lua` 的索引构建和匹配逻辑
4. **第四步**：实现 `PickerDialog.lua` 的基础 UI（输入 + 匹配结果表）
5. **第五步**：实现 `Applier.lua` 的标记应用
6. **第六步**：实现冲突解决下拉和进度条
7. **第七步**：实现 `Reporter.lua` 的 CSV 导出
8. **第八步**：完善错误处理和日志

---

## 参考文档

- [Lightroom Classic SDK 官方文档](https://developer.adobe.com/lightroom-classic/)
- [LrDialogs API](https://developer.adobe.com/lightroom-classic/reference/namespaces/LrDialogs/)
- [LrView API](https://developer.adobe.com/lightroom-classic/reference/namespaces/LrView/)
- [LrTasks API](https://developer.adobe.com/lightroom-classic/reference/namespaces/LrTasks/)
- [LrProgressScope API](https://developer.adobe.com/lightroom-classic/reference/namespaces/LrProgressScope/)

---

请按照以上规格实现这个 Lightroom Classic 插件。如有任何技术问题或需要澄清的地方，请提出。
