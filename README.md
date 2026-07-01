# Codex Usage Bar

[English](README_EN.md) | 简体中文

一个轻量的 Windows Codex 用量悬浮窗，可实时展示 5 小时和 7 天窗口的剩余用量。

## 功能

- 展示 5 小时与 7 天窗口的剩余百分比
- 展示用量快照更新时间和各窗口重置时间
- Codex 启动时自动显示，退出后自动关闭
- 手动关闭后，本次 Codex 会话内不再自动弹出
- 支持深色与白色主题
- 支持置顶、拖动和缩放
- 每 30 秒刷新用量，监听器每 2 秒检查一次 Codex 状态
- 无需安装第三方依赖

## 系统要求

- Windows 10 或 Windows 11
- Codex Windows 桌面应用
- Windows PowerShell 5.1 或更高版本

## 快速开始

下载或克隆仓库后，双击：

```text
StartCodexUsageBar.cmd
```

该入口会在后台静默启动悬浮窗，不会显示终端窗口。

## 设置自动监听

自动监听器会在 Codex 打开时启动悬浮窗，并在 Codex 完全退出后关闭悬浮窗。

1. 按 `Win + R`。
2. 输入 `shell:startup` 并回车。
3. 为仓库中的 `CodexUsageWatcher.vbs` 创建快捷方式。
4. 将快捷方式放入打开的“启动”文件夹。
5. 双击一次 `CodexUsageWatcher.vbs`，立即启动监听器；或者注销并重新登录 Windows。

请不要在设置快捷方式后移动项目目录，否则快捷方式会失效。

## 操作

- 拖动窗口空白区域：移动悬浮窗
- 拖动右下角：调整窗口大小
- 点击右上角刷新按钮或双击窗口：立即刷新用量
- 点击右上角主题按钮：切换深色/白色主题
- 点击 `×`：手动关闭，本次 Codex 会话内不再自动显示
- 右键窗口：立即刷新或退出

## 数据来源与隐私

程序只读取 `%USERPROFILE%\.codex` 中 Codex 保存的本地会话记录，从最新的 `rate_limits` 快照计算剩余用量。

- 不需要 OpenAI API Key
- 不会上传任何数据
- 不会修改 Codex 会话文件
- 不会自动下单、购买额度或更改账户配置

显示的是最近一次本地快照，而非独立调用服务器接口所得的实时账单数据。

## 项目结构

```text
CodexUsageBar.ps1       悬浮窗主程序
CodexUsageBar.vbs       静默启动器
CodexUsageWatcher.ps1   Codex 生命周期监听器
CodexUsageWatcher.vbs   监听器静默启动器
StartCodexUsageBar.cmd   手动启动入口
README.md               中文说明
README_EN.md            English documentation
```

## 常见问题

### 双击后没有显示

确认 Codex 桌面应用正在运行。如果此前手动关闭过悬浮窗，重新双击 `StartCodexUsageBar.cmd` 会强制显示。

### 没有用量数据

先在 Codex 中完成一次对话，使本地会话记录产生最新的用量快照。

### 修改代码后界面没有更新

关闭悬浮窗，再双击 `StartCodexUsageBar.cmd`。

### 如何停止自动监听

删除 Windows“启动”文件夹中的 `CodexUsageWatcher.vbs` 快捷方式，然后注销或重启 Windows。

## 贡献

欢迎提交 Issue 和 Pull Request。提交修改前，请在 Windows PowerShell 5.1 环境中验证启动、主题切换、缩放和自动监听功能。
