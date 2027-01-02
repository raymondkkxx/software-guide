# software-guide

个人软件配置、工程设计、系统排障与效率工具图文速查库。

> **仓库概览**（基于 2027-01-02 汇总）：17 个主题目录（另有 `.git-command/.icons/` 图标资源目录） · **15** 份文档/脚本 · **63** 张图片（112.39 MB）
>
> **链接说明**：文件与图片采用 `<./相对路径>` 格式，支持 GitHub、VS Code、Typora 与 Obsidian 直接点击跳转，兼容包含空格或括号的目录/文件名；在当前页按 `Ctrl+F` 可直接搜关键词。

## 目录导航

- [快速检索表](#快速检索表)
- [分类目录索引](#分类目录索引)
  - [一、硬件、机械与工程设计](#一硬件机械与工程设计)
  - [二、虚拟化与 Windows 系统配置](#二虚拟化与-windows-系统配置)
  - [三、开发工具、浏览器与效率软件](#三开发工具浏览器与效率软件)
  - [四、数学学习、信息获取与影音娱乐](#四数学学习信息获取与影音娱乐)
  - [五、仓库辅助资源](#五仓库辅助资源)
- [脚本快速用法](#脚本快速用法)
- [维护与待核对清单](#维护与待核对清单)
- [完整目录树](#完整目录树)

## 快速检索表

| 需求 / 关键词 | 目标资源 | 内容摘要 |
| --- | --- | --- |
| AD 快捷键 / PCB 操作 | [26个字母及其组合在ad中的快捷键功能.md](<./Altium-designer-PCBlayout/26个字母及其组合在ad中的快捷键功能.md>) | 26 字母键及组合键、助记逻辑、连按序列与 43 条常用 AD 快捷键（另附 8 张实操图） |
| AD 文件后缀 / Gerber / BOM | [Altium-designer文件和扩展名分类.md](<./Altium-designer-PCBlayout/Altium-designer文件和扩展名分类.md>) | 工程、图纸、库、输出制造与模板规则 5 类共 20 余种常用扩展名 |
| SolidWorks 安装 / 服务替换 | [install 目录](<./SolidWorks-机械结构/install>) | 4 张按编号排列的安装步骤截图 |
| 奎享雕刻 / 字体 / 稿纸参数 / SVG | [Kuixiangdiaoke-tutorial 目录](<./Kuixiangdiaoke-tutorial>) | A4 边距、稿纸参数、快写与生僻字字体、报错与管理员运行提示截图 |
| VMware 代理 / Clash Party / 防火墙 | [Python-proxy-tun.py](<./VMworkstation-虚拟机使用/Python-proxy-tun.py>) | 宿主机/子机代理一键配置、备份还原与连通性自检工具（纯 Python 标准库） |
| 虚拟机代理原理 / 排障避坑 | [虚拟机代理配置-原理.md](<./VMworkstation-虚拟机使用/Windows虚拟机代理配置/虚拟机代理配置-原理.md>) | VMnet8 NAT 链路、9 个常见坑、4 层验证逻辑与速查表 |
| VMnet8 IP 变化 / Scope 网段调整 | [虚拟机代理配置原理-如果IP地址变了怎么进行调整.md](<./VMworkstation-虚拟机使用/Windows虚拟机代理配置/虚拟机代理配置原理-如果IP地址变了怎么进行调整.md>) | 变更判断表、5 步调整流程与子网/防火墙/环境变量原理解析 |
| 新建 Win 虚拟机 / TPM / 共享文件夹 | [新建Windows虚拟机步骤 目录](<./VMworkstation-虚拟机使用/新建Windows虚拟机步骤>) | 新建流程、TPM 作用、VMware Tools 与共享文件夹 4 张截图 |
| Win11 关闭 / 卸载 Xbox Game Bar | [windows_11_xbox_game_bar.md](<./Windows-configuration/xbox game bar(win+g)/windows_11_xbox_game_bar.md>) | 禁用开关、阻止后台活动与 PowerShell 卸载 3 种方案 |
| Windows 定时任务 / taskschd.msc | [Windows-taskschd.msc-tutorial.png](<./Windows-taskschd.msc-tutorial-定时任务设置/Windows-taskschd.msc-tutorial.png>) | 任务计划程序设置截图 |
| VS Code 批量装插件 / 配置恢复 | [重新下载插件.md](<./vscode-编辑器/重新下载插件.md>) | 12 个扩展清单、版本对比及 PowerShell 批量安装命令 |
| Chrome 导出扩展 / 控制台粘贴 | [快速导出所使用的插件.md](<./Chrome-浏览器使用方法/快速导出所使用的插件.md>) | 控制台 JS 脚本一键导出扩展列表为 Markdown 表格（含粘贴技巧图） |
| draw.io / Mermaid / 数学公式 | [mermaid生成流程图提示词.md](<./draw.io-流程图表制作/mermaid生成流程图提示词.md>) | 生成可导入 draw.io 的 Mermaid 流程图与公式规范提示词（另附 3 图） |
| Markdown 图片自动存 assets | [图片自动落盘到asseset-folder方法.png](<./Markdown-tutorial-md笔记软件使用办法/图片自动落盘到asseset-folder方法.png>) | 笔记软件图片自动落盘设置截图 |
| 双设备剪贴板同步 / SyncClipboard | [SyncClipboard-tutorial.md](<./SyncClipboard-tutorial-双设备同步剪贴板配置/SyncClipboard-tutorial.md>) | 7 张配置截图索引（`photo/001.png`～`007.png`） |
| Wacom 数位板 / Windows Ink / Xournal++ / Snipaste | [Wacom-Tablet-tutorial-数位板配置方法 目录](<./Wacom-Tablet-tutorial-数位板配置方法>) | 数位板 Windows Ink 切换、Xournal++ 背景与设置图、Snipaste 提示 |
| XnView MP 启动标签页太多 | [防止启动时标签页太多.png](<./XnView MP-看图软件/防止启动时标签页太多.png>) | 看图软件启动标签页设置截图 |
| 交互式数学网站 / CalcPlot3D | [Math-数学学习工具/README.md](<./Math-数学学习工具/README.md>) | 9 个免安装交互式数学学习与证明工具（另附 5 张 CalcPlot3D 图） |
| 科技 / 财经 / 热榜信息渠道 | [常见信息获取渠道.md](<./News-quickly obtain information/常见信息获取渠道.md>) | 41 个独立信息平台直达链接（另附看板图与 tophub 翻页提示图） |
| 网易云 ncm 解密 / flac 转 mp3 | [网易云上下载音乐并处理.md](<./Music-音乐相关/网易云上下载音乐并处理.md>) | `ncmdump` 与 `fre:ac v1.1.7` 工具链接 |
| 豆瓣电影海报查看更多 | [查看更多海报.png](<./Photo-摄影构图-用光-色彩等/豆瓣电影海报/查看更多海报.png>) | 查看更多豆瓣电影海报方法截图 |

## 分类目录索引

### 一、硬件、机械与工程设计

#### `Altium-designer-PCBlayout/`（2 份文档 · 8 张图片）
- **文档**
  - [26个字母及其组合在ad中的快捷键功能.md](<./Altium-designer-PCBlayout/26个字母及其组合在ad中的快捷键功能.md>) — PCB 编辑器英文输入法下的字母键、组合键、连按序列及 43 条常用命令
  - [Altium-designer文件和扩展名分类.md](<./Altium-designer-PCBlayout/Altium-designer文件和扩展名分类.md>) — 工程、图纸、库、制造输出及辅助文件后缀分类
- **实操图解**
  - [1. 最常用的快捷键.png](<./Altium-designer-PCBlayout/1. 最常用的快捷键.png>)
  - [2. 阵列粘贴-快速粘贴完全相同的的元器件.png](<./Altium-designer-PCBlayout/2. 阵列粘贴-快速粘贴完全相同的的元器件.png>)
  - [3. 使用tab键暂停放置对元件进行属性修改.png](<./Altium-designer-PCBlayout/3. 使用tab键暂停放置对元件进行属性修改.png>)
  - [4. 引脚暂时悬空闲置-但希望drc检查不报错应该怎么做.png](<./Altium-designer-PCBlayout/4. 引脚暂时悬空闲置-但希望drc检查不报错应该怎么做.png>)
  - [5. 批量自动标注元器件标识符.png](<./Altium-designer-PCBlayout/5. 批量自动标注元器件标识符.png>)
  - [6. 寻找相似对象-批量修改元器件属性.png](<./Altium-designer-PCBlayout/6. 寻找相似对象-批量修改元器件属性.png>)
  - [7. 按ctrl+鼠标拖动元件-元件将会断开.png](<./Altium-designer-PCBlayout/7. 按ctrl+鼠标拖动元件-元件将会断开.png>)
  - [8.按住shift+鼠标拖动-可以实现元件的复制粘贴.png](<./Altium-designer-PCBlayout/8.按住shift+鼠标拖动-可以实现元件的复制粘贴.png>)

#### `SolidWorks-机械结构/`（4 张图片）
- `install/` 安装流程
  - [1. 安装相关服务.png](<./SolidWorks-机械结构/install/1. 安装相关服务.png>)
  - [2. 安装solidworks的启动文件前所需的准备.png](<./SolidWorks-机械结构/install/2. 安装solidworks的启动文件前所需的准备.png>)
  - [3. 进入setup完成安装.png](<./SolidWorks-机械结构/install/3. 进入setup完成安装.png>)
  - [4. 安装完成之后开始替换相关的文件.png](<./SolidWorks-机械结构/install/4. 安装完成之后开始替换相关的文件.png>)

#### `Kuixiangdiaoke-tutorial/`（10 张图片）
- **常规参数与字体**
  - [A4普通边距.png](<./Kuixiangdiaoke-tutorial/A4普通边距.png>)
  - [写字快的字体和比较全全符号.png](<./Kuixiangdiaoke-tutorial/写字快的字体和比较全全符号.png>)
  - [写的比较快的字体.png](<./Kuixiangdiaoke-tutorial/写的比较快的字体.png>)
  - [单线版_东华理工大学稿纸格式参数.png](<./Kuixiangdiaoke-tutorial/单线版_东华理工大学稿纸格式参数.png>)
  - [双线版_东华理工大学稿纸参数.png](<./Kuixiangdiaoke-tutorial/双线版_东华理工大学稿纸参数.png>)
  - [机器设置和软件设置.png](<./Kuixiangdiaoke-tutorial/机器设置和软件设置.png>)
  - [格式设置参数.png](<./Kuixiangdiaoke-tutorial/格式设置参数.png>)
- **专项提示与避坑子目录（`Z-` 前缀）**
  - 丑字体 / 生僻字搭配（齐式狂草）：[Snipaste_2026-06-21_15-12-10.png](<./Kuixiangdiaoke-tutorial/Z-丑的字体选齐式狂草_然后多设置一个含有生僻字的字体_略丑一点_丑的比较自然/Snipaste_2026-06-21_15-12-10.png>)
  - 软件报错时放桌面运行：[格式设置参数.png](<./Kuixiangdiaoke-tutorial/Z-如果报错将软件放在桌面上运行/格式设置参数.png>)
  - 画 SVG 矢量图时用管理员模式打开：[格式设置参数.png](<./Kuixiangdiaoke-tutorial/Z-画svg矢量图时-使用管理员模式打开防止报错/格式设置参数.png>)

---

### 二、虚拟化与 Windows 系统配置

#### `VMworkstation-虚拟机使用/`（1 个脚本 · 2 份文档 · 8 张图片）
- **自动化脚本**
  - [Python-proxy-tun.py](<./VMworkstation-虚拟机使用/Python-proxy-tun.py>) — 仅依赖标准库；配置/还原宿主机与子机的环境变量、Git 代理、Git Bash `~/.bashrc`、防火墙入站规则及子机系统代理，详见下方 [脚本快速用法](#脚本快速用法)
- **`Windows虚拟机代理配置/`**
  - [虚拟机代理配置-原理.md](<./VMworkstation-虚拟机使用/Windows虚拟机代理配置/虚拟机代理配置-原理.md>) — 整体链路、9 个常见坑、分层验证与速查表
  - [虚拟机代理配置原理-如果IP地址变了怎么进行调整.md](<./VMworkstation-虚拟机使用/Windows虚拟机代理配置/虚拟机代理配置原理-如果IP地址变了怎么进行调整.md>) — `VMnet8` 地址变化应对方案与网络原理
  - [1. 机场代理配置-1-主机基础配置.png](<./VMworkstation-虚拟机使用/Windows虚拟机代理配置/1. 机场代理配置-1-主机基础配置.png>)
  - [2. 机场代理配置-主机配置-2-建立新的入站规则.png](<./VMworkstation-虚拟机使用/Windows虚拟机代理配置/2. 机场代理配置-主机配置-2-建立新的入站规则.png>)
  - [3. 机场代理配置-主机配置-3-修改入站规则.png](<./VMworkstation-虚拟机使用/Windows虚拟机代理配置/3. 机场代理配置-主机配置-3-修改入站规则.png>)
  - [4. 机场代理配置-子机配置-代理配置-配置成ipv4地址.png](<./VMworkstation-虚拟机使用/Windows虚拟机代理配置/4. 机场代理配置-子机配置-代理配置-配置成ipv4地址.png>)
- **`新建Windows虚拟机步骤/`**
  - [新建虚拟机1.png](<./VMworkstation-虚拟机使用/新建Windows虚拟机步骤/新建虚拟机1.png>)
  - [新建虚拟机2-配置共享文件夹-方便数据传输.png](<./VMworkstation-虚拟机使用/新建Windows虚拟机步骤/新建虚拟机2-配置共享文件夹-方便数据传输.png>)
  - [tpm的作用.png](<./VMworkstation-虚拟机使用/新建Windows虚拟机步骤/tpm的作用.png>)
  - [安装vmware tools 增强使用体验.png](<./VMworkstation-虚拟机使用/新建Windows虚拟机步骤/安装vmware tools 增强使用体验.png>)

#### `Windows-configuration/`（1 份文档）
- [xbox game bar(win+g)/windows_11_xbox_game_bar.md](<./Windows-configuration/xbox game bar(win+g)/windows_11_xbox_game_bar.md>) — Windows 11 家庭版禁用、禁止后台与卸载 Xbox Game Bar（整理自 Microsoft Learn）

#### `Windows-taskschd.msc-tutorial-定时任务设置/`（1 张图片）
- [Windows-taskschd.msc-tutorial.png](<./Windows-taskschd.msc-tutorial-定时任务设置/Windows-taskschd.msc-tutorial.png>) — 任务计划程序定时任务设置参考图

---

### 三、开发工具、浏览器与效率软件

#### `vscode-编辑器/`（1 份文档）
- [重新下载插件.md](<./vscode-编辑器/重新下载插件.md>) — 12 个常用扩展 ID 与版本对比、PowerShell 批量安装及设置同步恢复步骤

#### `Chrome-浏览器使用方法/`（1 份文档 · 1 张图片）
- [快速导出所使用的插件.md](<./Chrome-浏览器使用方法/快速导出所使用的插件.md>) — 在 `chrome://extensions/` 控制台运行脚本，下载/复制扩展备份 Markdown 表格
- [chrome浏览器控制台终端使用方法-粘贴.png](<./Chrome-浏览器使用方法/chrome浏览器控制台终端使用方法-粘贴.png>)

#### `draw.io-流程图表制作/`（1 份文档 · 3 张图片）
- [mermaid生成流程图提示词.md](<./draw.io-流程图表制作/mermaid生成流程图提示词.md>) — 约束 `\(...\)` 行内公式与 `\n` 换行的 Mermaid 提示词
- [fusion theme下的用mermaid生成流程图或思维导图.png](<./draw.io-流程图表制作/fusion theme下的用mermaid生成流程图或思维导图.png>)
- [常用的快捷键.png](<./draw.io-流程图表制作/常用的快捷键.png>)
- [指出数学公式显示.png](<./draw.io-流程图表制作/指出数学公式显示.png>)

#### `Markdown-tutorial-md笔记软件使用办法/`（1 张图片）
- [图片自动落盘到asseset-folder方法.png](<./Markdown-tutorial-md笔记软件使用办法/图片自动落盘到asseset-folder方法.png>)

#### `SyncClipboard-tutorial-双设备同步剪贴板配置/`（2 份文档 · 7 张图片）
- [README.md](<./SyncClipboard-tutorial-双设备同步剪贴板配置/README.md>) — *当前为空文件（0 B），待补充说明*
- [SyncClipboard-tutorial.md](<./SyncClipboard-tutorial-双设备同步剪贴板配置/SyncClipboard-tutorial.md>) — 7 张步骤截图缩略图索引（含本地 `127.0.0.1:15056` Google Lens 动作链接）
- 截图文件：`photo/` 下的 [001.png](<./SyncClipboard-tutorial-双设备同步剪贴板配置/photo/001.png>)、[002.png](<./SyncClipboard-tutorial-双设备同步剪贴板配置/photo/002.png>)、[003.png](<./SyncClipboard-tutorial-双设备同步剪贴板配置/photo/003.png>)、[004.png](<./SyncClipboard-tutorial-双设备同步剪贴板配置/photo/004.png>)、[005.png](<./SyncClipboard-tutorial-双设备同步剪贴板配置/photo/005.png>)、[006.png](<./SyncClipboard-tutorial-双设备同步剪贴板配置/photo/006.png>)、[007.png](<./SyncClipboard-tutorial-双设备同步剪贴板配置/photo/007.png>)

#### `Wacom-Tablet-tutorial-数位板配置方法/`（1 份文本 · 3 张图片）
- [贴图软件snipaste-关闭Windows-ink进行使用效果好.txt](<./Wacom-Tablet-tutorial-数位板配置方法/贴图软件snipaste-关闭Windows-ink进行使用效果好.txt>) — *空文件（0 B），文件名即为使用结论*
- [xoural++页面背景配置方法.png](<./Wacom-Tablet-tutorial-数位板配置方法/xoural++页面背景配置方法.png>)
- [xoural设置.png](<./Wacom-Tablet-tutorial-数位板配置方法/xoural设置.png>)
- [灵活切换wacom数位板Windows-ink.png](<./Wacom-Tablet-tutorial-数位板配置方法/灵活切换wacom数位板Windows-ink.png>)

#### `XnView MP-看图软件/`（1 张图片）
- [防止启动时标签页太多.png](<./XnView MP-看图软件/防止启动时标签页太多.png>)

---

### 四、数学学习、信息获取与影音娱乐

#### `Math-数学学习工具/`（1 份文档 · 5 张图片）
- [README.md](<./Math-数学学习工具/README.md>) — 精选交互式数学工具合集：Immersive Linear Algebra、Seeing Theory、Explained Visually、Group Explorer、Falstad Math & Physics Applets、Wolfram Demonstrations Project、LibreTexts Mathematics、SageMathCell、Natural Number Game（Lean 4）
- **`calcplot3D/`**
  - [坐标系和图像展示大小调整.png](<./Math-数学学习工具/calcplot3D/坐标系和图像展示大小调整.png>)
  - [如何做多元函数在yz平面的的切曲线.png](<./Math-数学学习工具/calcplot3D/如何做多元函数在yz平面的的切曲线.png>)
  - [如何快速调整3d图形视角.png](<./Math-数学学习工具/calcplot3D/如何快速调整3d图形视角.png>)
  - [让gemini设计calcplot实验增强自己的数学直觉.png](<./Math-数学学习工具/calcplot3D/让gemini设计calcplot实验增强自己的数学直觉.png>)
  - [隐函数图像的展示方法.png](<./Math-数学学习工具/calcplot3D/隐函数图像的展示方法.png>)

#### `News-quickly obtain information/`（1 份文档 · 2 张图片）
- [常见信息获取渠道.md](<./News-quickly obtain information/常见信息获取渠道.md>) — 科技编程数码、综合热榜社交、新闻国际媒体、财经投资快讯、影音娱乐游戏共 41 个独立平台导航（附 `ourongxing/newsnow` 线索）
- [常见信息平台.png](<./News-quickly obtain information/常见信息平台.png>)
- [tophub.today可以通过键盘进行翻页.png](<./News-quickly obtain information/tophub.today可以通过键盘进行翻页.png>)

#### `Music-音乐相关/`（1 份文档 · 1 张图片）
- [网易云上下载音乐并处理.md](<./Music-音乐相关/网易云上下载音乐并处理.md>) — `taurusxin/ncmdump`（ncm 转 mp3/flac）与 `enzo1982/freac v1.1.7`（flac 转 mp3）链接
- [assets/4a09c40c50ffabf3ddd91f2cc996b040b1c8225c.png](<./Music-音乐相关/assets/4a09c40c50ffabf3ddd91f2cc996b040b1c8225c.png>)

#### `Photo-摄影构图-用光-色彩等/`（1 张图片）
- [豆瓣电影海报/查看更多海报.png](<./Photo-摄影构图-用光-色彩等/豆瓣电影海报/查看更多海报.png>)

---

### 五、仓库辅助资源

#### `.git-command/.icons/`（7 个图标资源）
- [github.ico](<./.git-command/.icons/github.ico>)、[github.png](<./.git-command/.icons/github.png>)、[google.png](<./.git-command/.icons/google.png>)、[google_image.png](<./.git-command/.icons/google_image.png>)、[original.png](<./.git-command/.icons/original.png>)、[task-based.png](<./.git-command/.icons/task-based.png>)、[tts.png](<./.git-command/.icons/tts.png>)

## 脚本快速用法

仓库内唯一可执行脚本：[Python-proxy-tun.py](<./VMworkstation-虚拟机使用/Python-proxy-tun.py>)（仅支持 Windows，零第三方依赖，默认端口 `7890`，备份目录 `%USERPROFILE%\.proxy_manager\`）。

```powershell
# 交互式菜单（推荐：自动探测 VMnet8 与网段）
python "VMworkstation-虚拟机使用\Python-proxy-tun.py"

# 查看当前环境变量、系统代理、Git 代理、VMnet8 与防火墙规则状态
python "VMworkstation-虚拟机使用\Python-proxy-tun.py" status

# 宿主机 / 子机命令行启用与还原
python "VMworkstation-虚拟机使用\Python-proxy-tun.py" host apply --ip 192.168.92.1 --subnet 192.168.92.0/24 --port 7890
python "VMworkstation-虚拟机使用\Python-proxy-tun.py" guest apply --ip 192.168.92.1 --subnet 192.168.92.0/24 --port 7890
python "VMworkstation-虚拟机使用\Python-proxy-tun.py" host restore
python "VMworkstation-虚拟机使用\Python-proxy-tun.py" guest restore
```

## 维护与待核对清单

- **空文件待补充**：`SyncClipboard-tutorial-双设备同步剪贴板配置/README.md`（0 B）；`Wacom-Tablet-tutorial-数位板配置方法/贴图软件snipaste-关闭Windows-ink进行使用效果好.txt`（0 B，仅标题保留结论）。
- **复制命令前需注意格式**：
  - `vscode-编辑器/重新下载插件.md`：PowerShell 脚本块中的变量含转义反斜杠 `\$exts`、`\$ext`，直接执行前需去掉 `\`。
  - `VMworkstation-虚拟机使用/Windows虚拟机代理配置/虚拟机代理配置原理-如果IP地址变了怎么进行调整.md`：第 4、5 步部分 PowerShell 代码块混入了 Markdown 链接语法（如 `[http://...](http://...)`），复制执行前需还原为纯 URL。
- **内容重复 / 可整理项**：
  - `Altium-designer-PCBlayout/26个字母及其组合在ad中的快捷键功能.md`：「画板必备的非字母搭配键」小节出现两次。
  - `Math-数学学习工具/README.md`：文件开头列出的 3 个工具与正文第一小节重复。
  - `Kuixiangdiaoke-tutorial/` 及其两个 `Z-` 子目录下的 3 张 `格式设置参数.png` 文件大小完全一致（均为 286.7 KB），可能为重复副本，可按需核对去重。
- **跨设备链接与待核对信息**：
  - `News-quickly obtain information/常见信息获取渠道.md`：文末有 2 个看板卡片待对照原图人工核对，表中另有数项标注`（待核对）`。
  - `SyncClipboard-tutorial-双设备同步剪贴板配置/SyncClipboard-tutorial.md`：操作链接指向本地 `http://127.0.0.1:15056/lens?...` 且硬编码了本机桌面路径，跨设备打开无效；同时文档表格记录的图片体积与当前 `photo/` 中实际文件体积不一致，可按需重新生成。

## 完整目录树

<details>
<summary>点击展开/收起完整文件树</summary>

```text
software-guide/
├── .git-command/
│   └── .icons/
│       ├── github.ico
│       ├── github.png
│       ├── google.png
│       ├── google_image.png
│       ├── original.png
│       ├── task-based.png
│       └── tts.png
├── Altium-designer-PCBlayout/
│   ├── 1. 最常用的快捷键.png
│   ├── 2. 阵列粘贴-快速粘贴完全相同的的元器件.png
│   ├── 26个字母及其组合在ad中的快捷键功能.md
│   ├── 3. 使用tab键暂停放置对元件进行属性修改.png
│   ├── 4. 引脚暂时悬空闲置-但希望drc检查不报错应该怎么做.png
│   ├── 5. 批量自动标注元器件标识符.png
│   ├── 6. 寻找相似对象-批量修改元器件属性.png
│   ├── 7. 按ctrl+鼠标拖动元件-元件将会断开.png
│   ├── 8.按住shift+鼠标拖动-可以实现元件的复制粘贴.png
│   └── Altium-designer文件和扩展名分类.md
├── Chrome-浏览器使用方法/
│   ├── chrome浏览器控制台终端使用方法-粘贴.png
│   └── 快速导出所使用的插件.md
├── draw.io-流程图表制作/
│   ├── fusion theme下的用mermaid生成流程图或思维导图.png
│   ├── mermaid生成流程图提示词.md
│   ├── 常用的快捷键.png
│   └── 指出数学公式显示.png
├── Kuixiangdiaoke-tutorial/
│   ├── Z-丑的字体选齐式狂草_然后多设置一个含有生僻字的字体_略丑一点_丑的比较自然/
│   │   └── Snipaste_2026-06-21_15-12-10.png
│   ├── Z-如果报错将软件放在桌面上运行/
│   │   └── 格式设置参数.png
│   ├── Z-画svg矢量图时-使用管理员模式打开防止报错/
│   │   └── 格式设置参数.png
│   ├── A4普通边距.png
│   ├── 写字快的字体和比较全全符号.png
│   ├── 写的比较快的字体.png
│   ├── 单线版_东华理工大学稿纸格式参数.png
│   ├── 双线版_东华理工大学稿纸参数.png
│   ├── 机器设置和软件设置.png
│   └── 格式设置参数.png
├── Markdown-tutorial-md笔记软件使用办法/
│   └── 图片自动落盘到asseset-folder方法.png
├── Math-数学学习工具/
│   ├── calcplot3D/
│   │   ├── 坐标系和图像展示大小调整.png
│   │   ├── 如何做多元函数在yz平面的的切曲线.png
│   │   ├── 如何快速调整3d图形视角.png
│   │   ├── 让gemini设计calcplot实验增强自己的数学直觉.png
│   │   └── 隐函数图像的展示方法.png
│   └── README.md
├── Music-音乐相关/
│   ├── assets/
│   │   └── 4a09c40c50ffabf3ddd91f2cc996b040b1c8225c.png
│   └── 网易云上下载音乐并处理.md
├── News-quickly obtain information/
│   ├── tophub.today可以通过键盘进行翻页.png
│   ├── 常见信息平台.png
│   └── 常见信息获取渠道.md
├── Photo-摄影构图-用光-色彩等/
│   └── 豆瓣电影海报/
│       └── 查看更多海报.png
├── SolidWorks-机械结构/
│   └── install/
│       ├── 1. 安装相关服务.png
│       ├── 2. 安装solidworks的启动文件前所需的准备.png
│       ├── 3. 进入setup完成安装.png
│       └── 4. 安装完成之后开始替换相关的文件.png
├── SyncClipboard-tutorial-双设备同步剪贴板配置/
│   ├── photo/
│   │   ├── 001.png
│   │   ├── 002.png
│   │   ├── 003.png
│   │   ├── 004.png
│   │   ├── 005.png
│   │   ├── 006.png
│   │   └── 007.png
│   ├── README.md
│   └── SyncClipboard-tutorial.md
├── VMworkstation-虚拟机使用/
│   ├── Windows虚拟机代理配置/
│   │   ├── 1. 机场代理配置-1-主机基础配置.png
│   │   ├── 2. 机场代理配置-主机配置-2-建立新的入站规则.png
│   │   ├── 3. 机场代理配置-主机配置-3-修改入站规则.png
│   │   ├── 4. 机场代理配置-子机配置-代理配置-配置成ipv4地址.png
│   │   ├── 虚拟机代理配置-原理.md
│   │   └── 虚拟机代理配置原理-如果IP地址变了怎么进行调整.md
│   ├── 新建Windows虚拟机步骤/
│   │   ├── tpm的作用.png
│   │   ├── 安装vmware tools 增强使用体验.png
│   │   ├── 新建虚拟机1.png
│   │   └── 新建虚拟机2-配置共享文件夹-方便数据传输.png
│   └── Python-proxy-tun.py
├── vscode-编辑器/
│   └── 重新下载插件.md
├── Wacom-Tablet-tutorial-数位板配置方法/
│   ├── xoural++页面背景配置方法.png
│   ├── xoural设置.png
│   ├── 灵活切换wacom数位板Windows-ink.png
│   └── 贴图软件snipaste-关闭Windows-ink进行使用效果好.txt
├── Windows-configuration/
│   └── xbox game bar(win+g)/
│       └── windows_11_xbox_game_bar.md
├── Windows-taskschd.msc-tutorial-定时任务设置/
│   └── Windows-taskschd.msc-tutorial.png
└── XnView MP-看图软件/
    └── 防止启动时标签页太多.png
```

</details>