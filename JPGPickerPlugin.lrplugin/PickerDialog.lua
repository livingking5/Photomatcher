-- JPG Picker Plugin - 简体中文版 v0.3.11 - 移除不支持的列表视图组件

local LrDialogs = import 'LrDialogs'
local LrView = import 'LrView'
local LrColor = import 'LrColor'
local LrPathUtils = import 'LrPathUtils'
local LrTasks = import 'LrTasks'
local LrFunctionContext = import 'LrFunctionContext'
local LrBinding = import 'LrBinding'
local LrProgressScope = import 'LrProgressScope'
local LrApplication = import 'LrApplication'

local Utils = require 'Utils'
local Matcher = require 'Matcher'
local Applier = require 'Applier'
local Reporter = require 'Reporter'

-- 日志
local function log(message)
    local logPath = LrPathUtils.child(_PLUGIN.path, "picker.log")
    local file = io.open(logPath, "a")
    if file then
        file:write(os.date("%Y-%m-%d %H:%M:%S") .. " " .. tostring(message) .. "\n")
        file:flush()
        file:close()
    end
end

-- 选项
local ratingOptions = {
    { title = "不修改星级", value = nil },
    { title = "★ 1 星", value = 1 },
    { title = "★★ 2 星", value = 2 },
    { title = "★★★ 3 星", value = 3 },
    { title = "★★★★ 4 星", value = 4 },
    { title = "★★★★★ 5 星", value = 5 },
}

local colorOptions = {
    { title = "不修改颜色", value = nil },
    { title = "🔴 红色", value = "red" },
    { title = "🟡 黄色", value = "yellow" },
    { title = "🟢 绿色", value = "green" },
    { title = "🔵 蓝色", value = "blue" },
    { title = "🟣 紫色", value = "purple" },
}

-- 全局状态
local gCatalog = nil
local gMatchResults = {}
local gBaseNameIndex = {}
local gTokenIndex = {}
local gIndexed = false

-- 构建结果摘要
local function buildSummary()
    if #gMatchResults == 0 then
        return "暂无结果。请先选择 JPG 文件开始处理。"
    end

    local total = #gMatchResults
    local unique = 0
    local noMatch = 0
    local multiple = 0

    for _, r in ipairs(gMatchResults) do
        if r.status == "UNIQUE" then unique = unique + 1
        elseif r.status == "NO_MATCH" then noMatch = noMatch + 1
        elseif r.status == "MULTI" then multiple = multiple + 1
        end
    end

    return string.format("总计：%d  |  ✓ 唯一匹配：%d  |  ✗ 未匹配：%d  |  ⚠ 多匹配：%d",
        total, unique, noMatch, multiple)
end

log("启动 JPG Picker v0.3.11")

LrTasks.startAsyncTask(function()
    LrFunctionContext.callWithContext('JPGPicker', function(context)
        log("对话框上下文已创建")
        gCatalog = LrApplication.activeCatalog()
        local f = LrView.osFactory()
        local props = LrBinding.makePropertyTable(context)

        -- 默认值
        props.ratingValue = nil
        props.colorValue = nil
        props.summaryText = "准备就绪"
        props.includeSubfolders = true
        props.canApply = false

        LrDialogs.presentModalDialog({
            title = "JPG 选片工具",
            contents = f:column {
                bind_to_object = props,
                spacing = 0, -- 移除默认间距，使用更精细的控制
                margin = 0,  -- 移除默认边距
                width = 600,

                -- 顶部标题栏 (类似 Figma 的标题风格)
                f:view {
                    place_horizontal = true,
                    fill_horizontal = 1,
                    margin_top = 20,
                    margin_bottom = 20,
                    margin_left = 20,
                    margin_right = 20,
                    f:static_text {
                        title = "JPG Matcher",
                        font = "<system/bold>",
                        size = 18,
                    },
                    f:spacer { fill_horizontal = 1 }, -- 弹簧占位符
                    f:static_text {
                        title = "v0.3.11",
                        font = "<system/small>",
                        text_color = LrColor(0.6, 0.6, 0.6),
                    },
                },

                -- 主内容区域
                f:column {
                    spacing = 20,
                    margin_left = 20,
                    margin_right = 20,
                    margin_bottom = 20,

                    -- 1. 卡片：配置与动作
                    f:view {
                        place_horizontal = false,
                        fill_horizontal = 1,
                        background_color = LrColor(0.96, 0.96, 0.96), -- 极浅灰色背景卡片
                        
                        f:column {
                            margin = 15,
                            spacing = 15,

                            -- 标记设置行
                            f:row {
                                spacing = 15,
                                f:column {
                                    spacing = 5,
                                    f:static_text { title = "标记星级", font = "<system/bold>", size = 11, text_color = LrColor(0.4, 0.4, 0.4) },
                                    f:popup_menu {
                                        value = LrView.bind("ratingValue"),
                                        items = ratingOptions,
                                        width = 130,
                                    },
                                },
                                f:column {
                                    spacing = 5,
                                    f:static_text { title = "标记颜色", font = "<system/bold>", size = 11, text_color = LrColor(0.4, 0.4, 0.4) },
                                    f:popup_menu {
                                        value = LrView.bind("colorValue"),
                                        items = colorOptions,
                                        width = 130,
                                    },
                                },
                                f:column {
                                    f:spacer { height = 18 }, -- 对齐
                                    f:checkbox {
                                        title = "包含子文件夹",
                                        value = LrView.bind("includeSubfolders"),
                                    },
                                },
                            },

                            f:separator { fill_horizontal = 1 },

                            -- 动作按钮行
                            f:row {
                                spacing = 10,
                                f:push_button {
                                    title = "选择 JPG 文件夹...",
                                    width = 150,
                                    action = function()
                                        log("按钮：选择文件夹")
                                        local folder = LrDialogs.runOpenPanel({
                                            title = "选择 JPG 文件夹",
                                            canChooseDirectories = true,
                                            canChooseFiles = false,
                                        })

                                        if folder and #folder > 0 then
                                            local recursive = props.includeSubfolders
                                            local files = Utils.getJpgFilesFromFolder(folder[1], recursive)
                                            
                                            if #files > 0 then
                                                LrTasks.startAsyncTask(function()
                                                    local progress = LrProgressScope({
                                                        title = "正在处理 JPG 文件...",
                                                        functionContext = context,
                                                    })
                                                    
                                                    if not gIndexed then
                                                        progress:setCaption("正在构建 RAW 索引...")
                                                        gBaseNameIndex, gTokenIndex = Matcher.buildRawIndex(gCatalog, 3, 8)
                                                        gIndexed = true
                                                    end

                                                    progress:setCaption("正在匹配 JPG 到 RAW...")
                                                    local jpgList = Matcher.parseJpgFiles(files, 3, 8)
                                                    gMatchResults = Matcher.matchJpgs(jpgList, gBaseNameIndex, gTokenIndex)

                                                    progress:done()

                                                    -- 更新 UI 数据
                                                    props.summaryText = buildSummary()

                                                    local unique = 0
                                                    for _, r in ipairs(gMatchResults) do
                                                        if r.status == "UNIQUE" then unique = unique + 1 end
                                                    end
                                                    
                                                    props.canApply = (unique > 0)
                                                end)
                                            else
                                                LrDialogs.message("未找到 JPG 文件", nil, "warning")
                                            end
                                        end
                                    end,
                                },
                                f:push_button {
                                    title = "选择 JPG 文件...",
                                    width = 150,
                                    action = function()
                                        log("按钮：选择文件")
                                        local files = LrDialogs.runOpenPanel({
                                            title = "选择 JPG 文件",
                                            allowsMultipleSelection = true,
                                            fileTypes = { "jpg", "jpeg", "JPG", "JPEG" },
                                        })

                                        if files and #files > 0 then
                                            LrTasks.startAsyncTask(function()
                                                local progress = LrProgressScope({
                                                    title = "正在处理 JPG 文件...",
                                                    functionContext = context,
                                                    })

                                                if not gIndexed then
                                                    progress:setCaption("正在构建 RAW 索引...")
                                                    gBaseNameIndex, gTokenIndex = Matcher.buildRawIndex(gCatalog, 3, 8)
                                                    gIndexed = true
                                                end

                                                progress:setCaption("正在匹配 JPG 到 RAW...")
                                                local jpgList = Matcher.parseJpgFiles(files, 3, 8)
                                                gMatchResults = Matcher.matchJpgs(jpgList, gBaseNameIndex, gTokenIndex)

                                                progress:done()

                                                -- 更新 UI 数据
                                                props.summaryText = buildSummary()

                                                local unique = 0
                                                for _, r in ipairs(gMatchResults) do
                                                    if r.status == "UNIQUE" then unique = unique + 1 end
                                                end
                                                
                                                props.canApply = (unique > 0)
                                            end)
                                        end
                                    end,
                                },
                            },
                        },
                    },

                    -- 2. 结果区域
                    f:view {
                        place_horizontal = false,
                        fill_horizontal = 1,
                        background_color = LrColor(0.98, 0.98, 0.98),
                        f:column {
                            margin = 15,
                            spacing = 10,
                            f:row {
                                f:static_text { title = "匹配结果", font = "<system/bold>", size = 12 },
                                f:spacer { fill_horizontal = 1 },
                                f:static_text {
                                    title = LrView.bind("summaryText"),
                                    font = "<system/small>",
                                    text_color = LrColor(0.4, 0.4, 0.4),
                                },
                            },
                        },
                    },
                },
                
                f:separator { fill_horizontal = 1 },

                -- 底部按钮
                f:separator {},
                f:row {
                    f:push_button {
                        title = "▶ 开始应用标记",
                        enabled = LrView.bind("canApply"),
                        action = function()
                            if not props.ratingValue and not props.colorValue then
                                LrDialogs.message("请先在上方的设置中选择要应用的星级或颜色", nil, "warning")
                                return
                            end

                            local unique = 0
                            for _, r in ipairs(gMatchResults) do
                                if r.status == "UNIQUE" then unique = unique + 1 end
                            end

                            if unique == 0 then
                                LrDialogs.message("没有可应用的匹配项", nil, "warning")
                                return
                            end

                            local apply = LrDialogs.confirm(
                                string.format("准备对 %d 个匹配的文件应用标记？", unique),
                                "请确保 Lightroom 目录中已包含这些 RAW 文件。",
                                "开始应用",
                                "取消"
                            )

                            if apply == "ok" then
                                LrTasks.startAsyncTask(function()
                                    local progress2 = LrProgressScope({
                                        title = "正在应用标记...",
                                        functionContext = context,
                                    })

                                    local result = Applier.applyMarks(
                                        gCatalog,
                                        gMatchResults,
                                        props.ratingValue,
                                        props.colorValue,
                                        progress2
                                    )

                                    progress2:done()

                                    LrDialogs.message(
                                        string.format("✓ 应用成功：%d 个文件\n跳过：%d 个文件",
                                            result.applied, result.skipped)
                                    )
                                end)
                            end
                        end,
                    },
                    f:push_button {
                        title = "📊 导出 CSV 报告",
                        action = function()
                            if #gMatchResults == 0 then
                                LrDialogs.message("没有可导出的结果", "请先处理文件", "warning")
                                return
                            end

                            local savePath = LrDialogs.runSavePanel({
                                title = "导出 CSV 报告",
                                suggestedFilename = "jpg_picker_" .. os.date("%Y%m%d_%H%M%S") .. ".csv",
                            })

                            if savePath then
                                local success, err = Reporter.exportReport(gMatchResults, savePath)
                                if success then
                                    LrDialogs.message("✓ 报告已导出到：\n" .. savePath)
                                else
                                    LrDialogs.message("✗ 导出失败：" .. (err or "未知错误"), "critical")
                                end
                            end
                        end,
                    },
                    f:push_button {
                        title = "关闭",
                        action = function(view)
                            LrDialogs.stopModalWithResult(view, "cancel")
                        end,
                    },
                },
            },
        })

        log("对话框关闭")
    end)
end)
