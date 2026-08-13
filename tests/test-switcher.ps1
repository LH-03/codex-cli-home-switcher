[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) {
        throw "Assertion failed: $Message"
    }
}

function Invoke-TestProcess {
    param([string[]]$Arguments)
    $previousPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        $output = & $script:PowerShellExe -NoLogo -NoProfile -ExecutionPolicy Bypass @Arguments 2>&1
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previousPreference
    }
    return [PSCustomObject]@{ Output = ($output -join "`n"); ExitCode = $exitCode }
}

$script:PowerShellExe = (Get-Command powershell.exe -ErrorAction Stop).Source
$repoRoot = Split-Path -Parent $PSScriptRoot
$switcher = Join-Path $repoRoot "src\codex-home.ps1"
$installer = Join-Path $repoRoot "scripts\install.ps1"
$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("codex-home-test-" + [Guid]::NewGuid().ToString("N"))

try {
    New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null
    $openAIHome = Join-Path $tempRoot "openai-home"
    $deepSeekHome = Join-Path $tempRoot "deepseek-home"
    New-Item -ItemType Directory -Path $openAIHome, $deepSeekHome -Force | Out-Null

    $configPath = Join-Path $tempRoot "profiles.json"
    [ordered]@{
        profiles = [ordered]@{
            openai = [ordered]@{ home = $openAIHome }
            deepseek = [ordered]@{ home = $deepSeekHome }
        }
    } | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $configPath -Encoding UTF8

    $fakeCli = Join-Path $tempRoot "fake-codex.cmd"
    @(
        "@echo off",
        "echo FAKE_HOME=%CODEX_HOME%",
        "echo FAKE_ARGS=%*",
        "exit /b 0"
    ) | Set-Content -LiteralPath $fakeCli -Encoding ASCII

    $oldConfig = $env:CODEX_HOME_SWITCHER_CONFIG
    $env:CODEX_HOME_SWITCHER_CONFIG = $configPath
    try {
        $version = Invoke-TestProcess -Arguments @("-File", $switcher, "--version")
        Assert-True ($version.ExitCode -eq 0) "version command exits zero"
        Assert-True ($version.Output -match "codex-home 1\.1\.0") "version is reported"

        $list = Invoke-TestProcess -Arguments @("-File", $switcher, "list")
        Assert-True ($list.ExitCode -eq 0) "list exits zero"
        Assert-True ($list.Output -match "openai") "list includes openai"
        Assert-True ($list.Output -match "deepseek") "list includes deepseek"

        $run = Invoke-TestProcess -Arguments @("-File", $switcher, "run", "deepseek", "--cli", $fakeCli, "--", "resume", "--last")
        Assert-True ($run.ExitCode -eq 0) "run forwards a zero exit code"
        Assert-True ($run.Output -match [Regex]::Escape("Profile: deepseek")) "run prints the selected profile"
        Assert-True ($run.Output -match [Regex]::Escape("CODEX_HOME: $deepSeekHome")) "run selects the expected home"
        Assert-True ($run.Output -match "FAKE_ARGS=.*resume.*--last") "run forwards Codex arguments"

        $missing = Invoke-TestProcess -Arguments @("-File", $switcher, "show", "missing")
        Assert-True ($missing.ExitCode -ne 0) "unknown profile fails"

        $fakeLocalizedDirectory = Join-Path $tempRoot "fake-codex-zh"
        New-Item -ItemType Directory -Path $fakeLocalizedDirectory -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $fakeLocalizedDirectory "codex-zh.cmd") -Value "@echo off`r`nexit /b 0" -Encoding ASCII
        $oldPath = $env:Path
        try {
            $env:Path = "$fakeLocalizedDirectory;$oldPath"
            $incompleteDoctor = Invoke-TestProcess -Arguments @("-File", $switcher, "doctor")
            Assert-True ($incompleteDoctor.ExitCode -ne 0) "doctor rejects an incomplete Chinese Codex command"
            Assert-True ($incompleteDoctor.Output -match "codex-zh support files") "doctor reports missing Chinese support files"

            New-Item -ItemType Directory -Path (Join-Path $fakeLocalizedDirectory "codex-resources"), (Join-Path $fakeLocalizedDirectory "codex-path") -Force | Out-Null
            foreach ($relativePath in @(
                "codex-resources\codex-command-runner.exe",
                "codex-resources\codex-windows-sandbox-setup.exe",
                "codex-code-mode-host.exe",
                "codex-path\rg.exe"
            )) {
                Set-Content -LiteralPath (Join-Path $fakeLocalizedDirectory $relativePath) -Value "fixture" -Encoding ASCII
            }
            $completeDoctor = Invoke-TestProcess -Arguments @("-File", $switcher, "doctor")
            Assert-True ($completeDoctor.ExitCode -eq 0) "doctor accepts a complete Chinese support layout"
            Assert-True ($completeDoctor.Output -match "codex-zh support files: complete") "doctor reports complete Chinese support files"
        }
        finally {
            $env:Path = $oldPath
        }
    }
    finally {
        $env:CODEX_HOME_SWITCHER_CONFIG = $oldConfig
    }

    $installDir = Join-Path $tempRoot "installed\bin"
    $installedConfig = Join-Path $tempRoot "installed-config\profiles.json"
    $install = Invoke-TestProcess -Arguments @("-File", $installer, "-InstallDir", $installDir, "-ConfigPath", $installedConfig, "-IncludeDeepSeek")
    Assert-True ($install.ExitCode -eq 0) "installer exits zero"
    Assert-True (Test-Path -LiteralPath (Join-Path $installDir "codex-home.cmd")) "installer copies the main command"
    Assert-True (Test-Path -LiteralPath (Join-Path $installDir "codex-deepseek.cmd")) "installer copies requested DeepSeek shim"
    Assert-True (Test-Path -LiteralPath (Join-Path $installDir "codex-deepseek-setup.cmd")) "installer copies the DeepSeek key setup command"
    Assert-True (Test-Path -LiteralPath (Join-Path $installDir "Initialize-DeepSeekKey.ps1")) "installer copies the DeepSeek key setup script"
    Assert-True (Test-Path -LiteralPath $installedConfig) "installer creates path-only configuration"
    $installed = Get-Content -LiteralPath $installedConfig -Raw -Encoding UTF8 | ConvertFrom-Json
    Assert-True ($null -ne $installed.profiles.openai) "installed config includes openai"
    Assert-True ($null -ne $installed.profiles.deepseek) "installed config includes requested deepseek"
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $installDir "auth.json"))) "installer never copies authentication"

    $setupFixture = Join-Path $tempRoot "deepseek-key-setup"
    $setupDeepSeekHome = Join-Path $setupFixture "home"
    New-Item -ItemType Directory -Path $setupDeepSeekHome -Force | Out-Null
    $setupProfile = Join-Path $setupFixture "profiles.json"
    [ordered]@{
        profiles = [ordered]@{
            deepseek = [ordered]@{ home = $setupDeepSeekHome }
        }
    } | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $setupProfile -Encoding UTF8
    @(
        'model = "deepseek-v4-flash"',
        'model_provider = "deepseek"',
        '',
        '[model_providers.deepseek]',
        'name = "deepseek"',
        'base_url = "https://api.deepseek.com/"'
    ) | Set-Content -LiteralPath (Join-Path $setupDeepSeekHome "config.toml") -Encoding UTF8
    [ordered]@{
        models = @(
            @{ slug = "deepseek-v4-flash" },
            @{ slug = "deepseek-v4-pro" }
        )
    } | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $setupDeepSeekHome "models.json") -Encoding UTF8
    $setupScript = Join-Path $repoRoot "src\Initialize-DeepSeekKey.ps1"
    $fixtureKey = "sk-" + "ExampleFixtureOnly123456"
    $setupCommand = "function global:Read-Host { param([string]`$Prompt, [switch]`$AsSecureString) return (ConvertTo-SecureString '$fixtureKey' -AsPlainText -Force) }; & '$setupScript' -ConfigPath '$setupProfile'"
    $setup = Invoke-TestProcess -Arguments @("-Command", $setupCommand)
    Assert-True ($setup.ExitCode -eq 0) "DeepSeek setup accepts a valid fixture key"
    Assert-True ($setup.Output -notmatch "ExampleFixtureOnly") "DeepSeek setup never prints the fixture key"
    $setupConfig = Get-Content -LiteralPath (Join-Path $setupDeepSeekHome "config.toml") -Raw -Encoding UTF8
    $expectedTokenLine = 'experimental_bearer_token = "' + $fixtureKey + '"'
    Assert-True ($setupConfig -match [regex]::Escape($expectedTokenLine)) "DeepSeek setup writes a provider token"
    Assert-True (@($setupConfig -split "experimental_bearer_token").Count -eq 2) "DeepSeek setup writes one provider token"
    $setupAgain = Invoke-TestProcess -Arguments @("-Command", $setupCommand)
    Assert-True ($setupAgain.ExitCode -ne 0) "DeepSeek setup refuses to overwrite a configured key"
    Assert-True ($setupAgain.Output -notmatch "ExampleFixtureOnly") "overwrite refusal never prints the fixture key"

    $sentinel = '{ "preserve": true }'
    Set-Content -LiteralPath $installedConfig -Value $sentinel -Encoding UTF8
    $reinstall = Invoke-TestProcess -Arguments @("-File", $installer, "-InstallDir", $installDir, "-ConfigPath", $installedConfig, "-IncludeDeepSeek")
    Assert-True ($reinstall.ExitCode -eq 0) "reinstall exits zero"
    Assert-True ((Get-Content -LiteralPath $installedConfig -Raw -Encoding UTF8).Trim() -eq $sentinel) "installer preserves existing config"

    Write-Host "All codex-cli-home-switcher tests passed."
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}
