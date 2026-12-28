# Altium Designer 常用文件扩展名汇总

Altium Designer（AD）的文件扩展名算上早期 Protel 遗留格式、FPGA 设计、仿真及各类制造输出文件，总数超过 **50 种**；在日常 PCB 硬件开发中，核心且常用的大约有 **20 余种**。

## 1. 工程与工作区文件
用于管理整个项目的文件结构、编译规则和关联关系。

| 扩展名 | 代表含义 | 具体作用 |
| :--- | :--- | :--- |
| `.PrjPcb` | PCB Project（PCB 工程文件） | **最核心的工程文件**。记录该项目包含哪些原理图、PCB、库文件以及电气检查（ERC）和同步设置。它本身只是一个索引文本，不包含具体图纸内容。 |
| `.DsnWrk` | Design Workspace（设计工作区） | 用于将多个相关的 `.PrjPcb` 工程组合在一起（例如主板+子板项目），方便同时打开和切换。 |
| `.PrjMbd` | Multi-board Project（多板工程） | 用于管理多块 PCB 之间的电气连接和 3D 机械装配关系。 |
| `.LibPkg` | Library Package（集成库工程） | 用于将原理图库（`.SchLib`）和封装库（`.PcbLib`）打包编译成集成库（`.IntLib`）的工程文件。 |
| `.PrjScr` | Script Project（脚本工程） | 用于存放和管理自动化脚本（如 DelphiScript、VBScript、JavaScript）。 |

## 2. 核心设计图纸文件
实际绘制电路和进行物理布局布线的文件。

| 扩展名 | 代表含义 | 具体作用 |
| :--- | :--- | :--- |
| `.SchDoc` | Schematic Document（原理图文件） | 绘制电路逻辑连接、元器件符号和网络标号。一个工程可以包含多张 `.SchDoc`（多页/层次化原理图）。 |
| `.PcbDoc` | PCB Document（PCB 版图文件） | 进行元器件物理布局、走线、铺铜、规则检查（DRC）以及 3D 预览的核心文件。 |
| `.MbsDoc` | Multi-board Schematic（多板原理图） | 在多板设计中，定义不同 PCB 板卡之间通过连接器或线束互联的逻辑关系。 |
| `.MbaDoc` | Multi-board Assembly（多板装配图） | 在 3D 环境中对多块 PCB 进行空间定位、装配和干涉检查。 |
| `.BomDoc` | ActiveBOM Document（智能物料清单） | 实时管理元器件采购信息、供应商报价、库存状态及替代料方案的动态 BOM 文件。 |
| `.PCBDwf` | Draftsman Document（工程制图文件） | 专门用于生成专业 PCB 加工图纸、装配图、钻孔表和层叠结构说明文档。 |

## 3. 元器件库文件
用于存放元器件的符号、封装、3D 模型及仿真模型。

| 扩展名 | 代表含义 | 具体作用 |
| :--- | :--- | :--- |
| `.SchLib` | Schematic Library（原理图库） | 存放元器件的电气符号（Symbol）和引脚定义。 |
| `.PcbLib` | PCB Library（PCB 封装库） | 存放元器件的物理焊盘尺寸（Footprint）和 3D 外壳模型。 |
| `.IntLib` | Integrated Library（集成库） | 将原理图库、封装库、仿真模型编译打包后的**只读单一文件**。方便分发和防误改，不能直接编辑（需先反编译回 `.LibPkg`）。 |
| `.DbLib` | Database Library（数据库库） | 将 AD 与外部数据库（如 Excel、Access、SQL）关联，通过数据库统一管理公司物料编码、规格和库文件映射。 |
| `.SVNDbLib` | SVN Database Library | 结合了 SVN 版本控制的数据库库，适合中大型硬件团队协作。 |

## 4. 输出配置与生产制造文件
用于将设计转化为板厂和贴片厂可读的加工文件。

| 扩展名 | 代表含义 | 具体作用 |
| :--- | :--- | :--- |
| `.OutJob` | Output Job File（输出任务配置文件） | **强烈推荐使用**。用于保存一整套导出配置（如 Gerber、钻孔、BOM、坐标文件、PDF 原理图等），配置一次即可一键批量输出，避免每次手动设置出错。 |
| `.Cam` | CAMtastic Document（CAM 文件） | AD 内置的 CAM 编辑器文件，用于在发给板厂前检查导入的 Gerber 和钻孔文件是否正确。 |
| `.GTL` / `.GBL` 等 | Gerber 光绘文件 | 交付给 PCB 板厂的制造文件。常见包括顶/底层走线（`.GTL`/`.GBL`）、阻焊层（`.GTS`/`.GBS`）、丝印层（`.GTO`/`.GBO`）、边框层（`.GKO`）。 |
| `.TXT` / `.DRL` | NC Drill（数控钻孔文件） | 记录 PCB 上所有通孔、盲埋孔的精确坐标和孔径大小。 |

## 5. 模板、规则与中间辅助文件
用于规范团队设计标准或记录设计过程中的临时数据。

| 扩展名 | 代表含义 | 具体作用 |
| :--- | :--- | :--- |
| `.SchDot` | Schematic Template（原理图模板） | 定义统一的图纸边框、公司 Logo、标题栏和字体规范。 |
| `.DwfDot` | Draftsman Template（工程图模板） | 定义 Draftsman 制图的标准图框和表格样式。 |
| `.RUL` | Design Rules（设计规则文件） | 导出/导入 PCB 的线宽、间距、过孔等布线规则，方便在不同项目间复用。 |
| `.PrjPcbStructure` | Project Structure | 记录工程的层次结构关系（通常由软件自动生成）。 |
| `.Net` | Netlist（网表文件） | 描述元器件引脚之间电气连接关系的纯文本文件，常用于不同 EDA 软件间导网表。 |
| `.DRC` / `.ERC` | Rule Check Report（规则检查报告） | 运行设计规则检查或电气规则检查后生成的报错日志。 |
| `.History`（文件夹） | 历史备份目录 | AD 自动生成的本地版本备份，存放带时间戳的历史图纸快照（使用 Git/SVN 管理时通常需忽略）。 |