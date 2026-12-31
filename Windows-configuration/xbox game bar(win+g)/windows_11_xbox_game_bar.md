# 我的电脑是笔记本电脑,系统是家庭版的win11,如何关闭xbox game bar啊

- **来源**：[Microsoft Learn](https://learn.microsoft.com/zh-cn/answers/questions/5957435/win11-xbox-game-bar)
- **Documentation index**：https://learn.microsoft.com/llms.txt
- **发布时间**：2026年7月26日 16:52
- **标签**：`Windows 家庭版` | `Windows 11` | `设置`
- **注释**：0 个注释（无注释）

---

## 问题描述

我的电脑是笔记本电脑,系统是家庭版的win11,如何关闭xbox game bar啊

---

## 1 个答案（排序依据：非常有帮助）

**匿名** · *2026年7月27日 01:38*

> **免责声明**：请注意，所提供的信息是使用自动翻译工具翻译的。尽管我们力求准确，但翻译内容可能无法完全反映原始内容的含义、上下文或意图。

嗨英杰马，

在 Windows 11 家庭版中，根据您的需求，可以通过多种方式关闭 Xbox Game Bar，包括禁用快捷方式、阻止其在后台运行，或将其完全卸载。

### 方案 1：禁用 Xbox Game Bar
1. 打开 **设置**（按 `Win + I`）。
2. 进入 **游戏** > **Xbox Game Bar**。
3. 关闭与启动 Xbox Game Bar 相关的选项。

### 方案 2：阻止后台活动
1. 打开 **设置** > **应用** > **已安装的应用**。
2. 找到 **Xbox Game Bar**。
3. 点击 **…**（更多选项）> **高级选项**。
4. 在 **后台应用权限** 下，将权限设置为 **从不**。
5. 您还可以点击 **终止**，以停止当前正在运行的 Xbox Game Bar 进程。

### 方案 3：卸载 Xbox Game Bar
如果您不使用任何 Xbox 功能，并希望将 Xbox Game Bar 完全删除，可以以管理员身份运行 **PowerShell**，然后执行以下命令：

```powershell
Get-AppxPackage Microsoft.XboxGamingOverlay | Remove-AppxPackage
```

如果您有更多相关信息，请随时告诉我。