# 手工配置（Windows PowerShell）

适合希望看清每一步、逐行复制的人。

## 一个终端选择一套目录

下面的环境变量只影响当前 PowerShell 以及从它启动的程序：

```powershell
$env:CODEX_HOME = "$HOME\.codex"
Set-Location "C:\你的项目目录"
codex resume --last
```

切换到已经配置完成的第三方 Provider 目录：

```powershell
$env:CODEX_HOME = "$HOME\.codex-deepseek"
Set-Location "C:\你的项目目录"
codex resume --last
```

不要拿网上的通用模板覆盖已跑通的 `config.toml`。Provider 地址、模型名和认证要求都可能变化。

## 固定成 PowerShell 函数

可以把 [MANUAL_SETUP.md](MANUAL_SETUP.md) 中的 `Start-CodexOpenAI` 与 `Start-CodexDeepSeek` 函数审阅后放进自己的 PowerShell Profile。函数使用 `try/finally`，在 Codex 退出后恢复原来的环境变量，并在启动前显示当前身份和目录。

中文界面是独立选项：安装 `codex-zh` 后，只需把函数内部的 `codex` 换成 `codex-zh`；两套 `CODEX_HOME` 不需要合并。

## `CODEX_HOME` 和 `--profile` 不是一回事

- `codex --profile 名称`：从当前 Codex home 的配置文件里选择一个命名配置。
- `CODEX_HOME`：选择整套状态目录，包括配置、认证、会话、日志和技能。

需要彻底隔离这些状态时使用不同 `CODEX_HOME`；只想在同一套状态里切换配置参数时才用官方 `--profile`。
