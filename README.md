# PhotoMatcher - JPG Selection Tool

<div align="center">

**Lightroom Classic Plugin - Smart Matching JPG Selections to RAW Files**

[English](#english) | [中文](#中文)

![Version](https://img.shields.io/badge/version-0.3.11-blue) ![Lightroom Classic](https://img.shields.io/badge/Lightroom%20Classic-10.0+-green) ![License](https://img.shields.io/badge/license-MIT-orange)

</div>

---

<a name="english"></a>
## English

### Introduction

**PhotoMatcher** is a Lightroom Classic plugin designed for wedding/event/commercial photographers. When clients send you their selected JPG files, this plugin automatically finds the corresponding RAW files in your Catalog and batch-applies star ratings or color labels.

### Why Use This Plugin?

- Manual searching and marking hundreds of selections takes hours
- Client JPG filenames may not exactly match your RAW filenames
- You need to quickly and accurately process large batches of selections

This plugin automates the entire workflow - match and mark hundreds of files in minutes!

### Features

#### Smart Matching Algorithm

- **Strategy A: Exact Filename Match**
  ```
  DSC_01234.jpg  →  DSC_01234.CR3 ✓
  IMG_5678.jpg   →  IMG_5678.ARW ✓
  ```

- **Strategy B: Trailing Number Match** (for different filename prefixes)
  ```
  ACME_01234.jpg  →  R5A_01234.NEF ✓
  TEST-00567.jpg  →  XX00567.CR3 ✓
  ```

#### Batch Processing

- Select entire folders or multiple files
- Option to include subfolders
- Smart caching for fast subsequent runs

#### Flexible Marking

- Apply star ratings (0-5 stars)
- Apply color labels (Red/Yellow/Green/Blue/Purple)
- Option to match only without applying marks

#### Detailed Reports

- Export CSV reports with complete matching details
- Clear display of matched/unmatched/multi-matched files
- Quick identification of problem files

### Installation

1. Download the `JPGPickerPlugin.lrplugin` folder
2. Open **Lightroom Classic**
3. Go to **File > Plugin Manager**
4. Click **Add** in the bottom left
5. Select the `JPGPickerPlugin.lrplugin` folder
6. Confirm the plugin shows as "Loaded"
7. Restart Lightroom Classic

### Quick Start (3 Steps)

#### Step 1: Select Marks to Apply (Optional)

- Choose star rating and/or color label
- Keep "No Change" to only match files without applying marks

#### Step 2: Select Files and Process

1. Click **Select JPG Files/Folder...**
2. Choose:
   - **Folder** - Select an entire folder (with optional subfolder inclusion)
   - **Files** - Select multiple JPG files
3. The plugin automatically:
   - Matches JPGs to RAW files
   - Shows processing summary
   - Asks if you want to apply marks
4. Confirm to apply marks

#### Step 3: View Results

Check results in Lightroom's Library module - your matched RAW files now have the selected star ratings/color labels applied.

### Supported RAW Formats

| Camera Brand | File Extensions |
|-------------|-----------------|
| Canon | .CR2, .CR3 |
| Nikon | .NEF |
| Sony | .ARW |
| Fujifilm | .RAF |
| Olympus | .ORF |
| Panasonic | .RW2 |
| Adobe/Generic | .DNG |

### System Requirements

- **Lightroom Classic**: 10.0 or higher
- **Operating System**: macOS 10.14+ / Windows 10+
- **Disk Space**: At least 10 MB free

### FAQ

**Q: Some files didn't match?**

A: Check the following:
- Ensure JPG and RAW filenames have similar patterns
- Export CSV report to see which files didn't match and why
- Verify RAW files are imported into the Catalog
- Confirm RAW files are online (not offline)

**Q: Processing is slow?**

A:
- First run builds the index, which takes longer (this is normal)
- Ensure Catalog is on a fast drive (SSD recommended)
- Subsequent runs reuse the index and are much faster

**Q: How to handle multi-match conflicts?**

A: Current version automatically skips multi-matched items. You can:
1. Check CSV report for conflicting JPG files
2. Manually find the corresponding RAW in Lightroom
3. Manually add marks

---

<a name="中文"></a>
## 中文

### 简介

**PhotoMatcher** 是一款专为婚纱/活动/商业摄影师设计的 Lightroom Classic 插件。当客户向你发送选好的 JPG 文件后，该插件可以自动在 Catalog 中找到对应的 RAW 文件，并批量应用星级或颜色标签。

### 为什么使用这个插件？

- 传统的手动查找和标记数百张选片需要数小时
- 客户的 JPG 文件名可能与你的 RAW 文件名不完全相同
- 需要快速准确地处理大量选片

这个插件让整个流程自动化，几分钟内完成数百张文件的匹配和标记！

### 功能特点

#### 智能匹配算法

- **策略 A：精确文件名匹配**
  ```
  DSC_01234.jpg  →  DSC_01234.CR3 ✓
  IMG_5678.jpg   →  IMG_5678.ARW ✓
  ```

- **策略 B：末尾数字匹配**（适用于文件名前缀不同的场景）
  ```
  ACME_01234.jpg  →  R5A_01234.NEF ✓
  TEST-00567.jpg  →  XX00567.CR3 ✓
  ```

#### 批量处理

- 支持选择整个文件夹或多个文件
- 可选择是否包含子文件夹
- 智能缓存机制，首次构建索引后速度飞快

#### 灵活标记

- 应用星级（0-5 星）
- 应用颜色标签（红/黄/绿/蓝/紫）
- 可选择仅匹配文件不应用标记

#### 详细报告

- 导出 CSV 报告，包含完整的匹配详情
- 清晰显示匹配/未匹配/多匹配的文件
- 快速定位问题文件

### 安装步骤

1. 下载 `JPGPickerPlugin.lrplugin` 文件夹
2. 打开 **Lightroom Classic**
3. 点击菜单：**文件 > 插件管理器**
4. 点击左下角的 **添加** 按钮
5. 选择 `JPGPickerPlugin.lrplugin` 文件夹
6. 确认插件已显示在列表中，状态为"已加载"
7. 重启 Lightroom Classic

### 快速开始（3 个简单步骤）

#### 步骤 1：选择要应用的标记（可选）

- 选择星级和/或颜色标签
- 保持"不修改"仅进行文件匹配，不应用标记

#### 步骤 2：选择文件并处理

1. 点击 **选择 JPG 文件/文件夹...**
2. 选择：
   - **文件夹** - 选择整个文件夹（可选择是否包含子文件夹）
   - **文件** - 选择多个 JPG 文件
3. 插件自动：
   - 匹配 JPG 到 RAW 文件
   - 显示处理结果摘要
   - 如果选择了标记，询问是否应用
4. 确认应用标记

#### 步骤 3：查看结果

在 Lightroom 的图库模块中查看结果 - 你匹配的 RAW 文件已经应用了选择的星级/颜色标签。

### 支持的 RAW 格式

| 相机品牌 | 文件扩展名 |
|---------|-----------|
| Canon | .CR2, .CR3 |
| Nikon | .NEF |
| Sony | .ARW |
| Fujifilm | .RAF |
| Olympus | .ORF |
| Panasonic | .RW2 |
| Adobe/通用 | .DNG |

### 系统要求

- **Lightroom Classic**：10.0 或更高版本
- **操作系统**：macOS 10.14+ / Windows 10+
- **磁盘空间**：至少 10 MB 可用空间

### 常见问题

**Q: 有些文件没有匹配？**

A: 检查以下几点：
- 确认 JPG 和 RAW 文件名有相似的模式
- 导出 CSV 报告查看哪些文件没有匹配以及原因
- 检查 RAW 文件是否已导入到 Catalog 中
- 确认 RAW 文件是否在线（未离线）

**Q: 处理速度慢？**

A:
- 首次运行需要构建索引，会比较慢（正常现象）
- 确保 Catalog 在快速驱动器上（推荐 SSD）
- 后续运行会复用索引，速度会大幅提升

**Q: 多匹配冲突如何处理？**

A: 当前版本会自动跳过多匹配的项。你可以：
1. 查看 CSV 报告，找到冲突的 JPG 文件
2. 在 Lightroom 中手动查找对应的 RAW 文件
3. 手动添加标记

---

## License

This project is licensed under the MIT License.

---

<div align="center">

**Make selection processing more efficient, let you focus on creating**

</div>
