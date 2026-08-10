# Manual setup (Windows PowerShell)

Use this route when you want to see and control every change.

## One terminal, one profile

This changes only the current PowerShell process and programs started from it:

```powershell
$env:CODEX_HOME = "$HOME\.codex"
Set-Location "C:\path\to\your\project"
codex resume --last
```

For a separate, already-configured third-party home:

```powershell
$env:CODEX_HOME = "$HOME\.codex-deepseek"
Set-Location "C:\path\to\your\project"
codex resume --last
```

Do not paste a generic provider configuration over a working `config.toml`. Provider endpoints, model names, and authentication requirements can change.

## Safe PowerShell functions

Add functions like these to your PowerShell profile only after reviewing them:

```powershell
function Start-CodexOpenAI {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$CodexArgs)
    $previous = $env:CODEX_HOME
    try {
        $env:CODEX_HOME = Join-Path $HOME ".codex"
        Write-Host "Profile: openai"
        Write-Host "CODEX_HOME: $env:CODEX_HOME"
        Write-Host "Working directory: $((Get-Location).Path)"
        & codex @CodexArgs
    }
    finally {
        $env:CODEX_HOME = $previous
    }
}

function Start-CodexDeepSeek {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$CodexArgs)
    $previous = $env:CODEX_HOME
    try {
        $env:CODEX_HOME = Join-Path $HOME ".codex-deepseek"
        Write-Host "Profile: deepseek"
        Write-Host "CODEX_HOME: $env:CODEX_HOME"
        Write-Host "Working directory: $((Get-Location).Path)"
        & codex @CodexArgs
    }
    finally {
        $env:CODEX_HOME = $previous
    }
}
```

Examples:

```powershell
Start-CodexOpenAI
Start-CodexDeepSeek resume --last
```

Replace `codex` with `codex-zh` inside either function only if the separate Chinese UI is installed.

## `CODEX_HOME` versus `--profile`

They solve different problems:

- `codex --profile NAME` selects a named configuration profile from the current Codex home.
- `CODEX_HOME` selects the entire state directory, including configuration, authentication, sessions, logs, and skills.

Use separate homes when those state pools must remain isolated. A named `--profile` is useful for configuration variants that are intentionally inside the same home.
