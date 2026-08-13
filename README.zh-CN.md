# Codex CLI Home Switcher

**Windows PowerShell 版 Codex CLI 多配置隔离切换器：用不同的 `CODEX_HOME` 隔离 OpenAI、DeepSeek 及其他兼容 Provider 的配置、认证、会话、日志与技能。**

[English README](README.md)

> 要把本仓库链接直接发给 AI Agent？请让它先读 **[AGENT_START_HERE.md](AGENT_START_HERE.md)**。Agent 必须先询问你的需求并获得确认，之后才能修改电脑。

## 它解决什么问题

Codex 会把配置、认证、会话、日志与技能放在 `CODEX_HOME` 下。不同 Provider 使用不同目录，便可避免覆盖已经跑通的配置。

它与中文界面是两个互不绑定的维度：

| 选择 | 控制内容 | 示例 |
| --- | --- | --- |
| `CODEX_HOME` | Provider、配置、认证、会话边界 | `openai` / `deepseek` |
| CLI 命令 | 界面实现与语言 | `codex` / `codex-zh` |

所以你可以只装隔离切换器、只装中文界面，也可以两者一起用。中文界面见 [codex-cli-zh-cn](https://github.com/LH-03/codex-cli-zh-cn)。

## 安全边界

- 不读取、不复制、不合并、不迁移 `auth.json`、`config.toml`、会话、日志或技能。
- 只给本次新启动的子进程设置 `CODEX_HOME`。
- 启动前显示配置名、CLI、`CODEX_HOME` 和当前工作目录。
- 配置名未知或目录不存在时拒绝启动。
- 安装器不会覆盖已有的切换器配置。
- 不替换、不卸载官方 `codex`。

## 快速安装

需要 Windows PowerShell 5.1 或 PowerShell 7、已安装的 Codex CLI，以及 Git。

```powershell
git clone https://github.com/LH-03/codex-cli-home-switcher.git
cd codex-cli-home-switcher
Get-Content .\scripts\install.ps1
.\scripts\install.ps1 -IncludeDeepSeek -AddToPath
```

只使用默认 OpenAI 目录时去掉 `-IncludeDeepSeek`。安装器只引用已有的 `CODEX_HOME`，不会创建或修改里面的内容。

重新打开 PowerShell：

```powershell
codex-home doctor
codex-openai
codex-deepseek resume --last
```

如果另外安装了 `codex-zh`：

```powershell
codex-zh-openai
codex-zh-deepseek resume --last
```

隔离的 DeepSeek 配置只需首次运行一次 `codex-deepseek-setup`：它会以不回显的方式保存 API Key。随后启动 `codex-deepseek` 或 `codex-zh-deepseek`，直接在 Codex 内使用原生 `/model` 选择 DeepSeek V4 Flash 或 Pro，不必为了切模型反复运行数字菜单。

`codex-home doctor` 也会检查 `codex-zh` 的 Windows sandbox、code-mode 和 `rg` 支持文件；遇到只有中文 EXE、缺少资源的 ZIP 时会明确报错，不会误报可用。

默认配置在 `%LOCALAPPDATA%\codex-cli-home-switcher\profiles.json`。示例见 [src/profiles.example.json](src/profiles.example.json)。

## 保留手工配置

如果你更愿意逐行看清和手动复制 PowerShell 指令，请读 [MANUAL_SETUP.zh-CN.md](MANUAL_SETUP.zh-CN.md)。其中也解释了官方 `--profile` 与独立 `CODEX_HOME` 的区别。

MIT 许可。本项目是非官方社区项目，与 OpenAI 或 DeepSeek 无隶属或背书关系。
