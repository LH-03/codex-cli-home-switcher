Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$script:SwitcherVersion = "1.1.0"
$script:InvocationExitCode = 0

function Show-Usage {
    @"
codex-home $script:SwitcherVersion

Usage:
  codex-home list
  codex-home show <profile>
  codex-home run <profile> [--cli <command-or-path>] [--] [codex arguments...]
  codex-home doctor
  codex-home config-path
  codex-home --version

Examples:
  codex-home run openai
  codex-home run deepseek -- resume --last
  codex-home run deepseek --cli codex-zh -- resume --last

This tool selects a complete CODEX_HOME for one child process. It never reads,
copies, merges, or migrates authentication files.
"@
}

function Get-SwitcherConfigPath {
    if (-not [string]::IsNullOrWhiteSpace($env:CODEX_HOME_SWITCHER_CONFIG)) {
        return [Environment]::ExpandEnvironmentVariables($env:CODEX_HOME_SWITCHER_CONFIG)
    }

    if ([string]::IsNullOrWhiteSpace($env:LOCALAPPDATA)) {
        throw "LOCALAPPDATA is unavailable. Set CODEX_HOME_SWITCHER_CONFIG to an explicit profiles.json path."
    }

    return Join-Path $env:LOCALAPPDATA "codex-cli-home-switcher\profiles.json"
}

function Read-SwitcherConfig {
    $configPath = Get-SwitcherConfigPath
    if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
        throw "Profile configuration was not found: $configPath`nRun the installer or follow MANUAL_SETUP.md."
    }

    try {
        $config = Get-Content -LiteralPath $configPath -Raw -Encoding UTF8 | ConvertFrom-Json
    }
    catch {
        throw "Profile configuration is not valid JSON: $configPath`n$($_.Exception.Message)"
    }

    if ($null -eq $config.profiles) {
        throw "Profile configuration must contain a top-level 'profiles' object: $configPath"
    }

    return $config
}

function Resolve-HomeProfile {
    param(
        [Parameter(Mandatory = $true)]
        [object]$Config,

        [Parameter(Mandatory = $true)]
        [string]$Name
    )

    $profileProperty = $Config.profiles.PSObject.Properties[$Name]
    if ($null -eq $profileProperty) {
        $known = @($Config.profiles.PSObject.Properties.Name) -join ", "
        throw "Unknown profile '$Name'. Available profiles: $known"
    }

    $rawHome = [string]$profileProperty.Value.home
    if ([string]::IsNullOrWhiteSpace($rawHome)) {
        throw "Profile '$Name' has no home path."
    }

    $expandedHome = [Environment]::ExpandEnvironmentVariables($rawHome)
    if (-not [System.IO.Path]::IsPathRooted($expandedHome)) {
        throw "Profile '$Name' must use an absolute home path after environment expansion: $rawHome"
    }

    return [PSCustomObject]@{
        Name = $Name
        Home = [System.IO.Path]::GetFullPath($expandedHome)
    }
}

function Get-AllHomeProfiles {
    param(
        [Parameter(Mandatory = $true)]
        [object]$Config
    )

    foreach ($property in $Config.profiles.PSObject.Properties) {
        Resolve-HomeProfile -Config $Config -Name $property.Name
    }
}

function Resolve-CliCommand {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Cli
    )

    $expanded = [Environment]::ExpandEnvironmentVariables($Cli)
    if ([System.IO.Path]::IsPathRooted($expanded)) {
        if (-not (Test-Path -LiteralPath $expanded -PathType Leaf)) {
            throw "CLI executable was not found: $expanded"
        }
        return [System.IO.Path]::GetFullPath($expanded)
    }

    $command = Get-Command $expanded -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($null -eq $command) {
        throw "CLI command '$expanded' was not found on PATH. Install it first or pass --cli with an explicit path."
    }

    return $expanded
}

function Invoke-SelectedHome {
    param(
        [Parameter(Mandatory = $true)]
        [object]$Profile,

        [Parameter(Mandatory = $true)]
        [string]$Cli,

        [string[]]$ForwardArguments = @()
    )

    if (-not (Test-Path -LiteralPath $Profile.Home -PathType Container)) {
        throw "CODEX_HOME does not exist for profile '$($Profile.Name)': $($Profile.Home)`nCreate it only after confirming that this is the intended isolated home."
    }

    $resolvedCli = Resolve-CliCommand -Cli $Cli
    $hadOriginalHome = Test-Path Env:CODEX_HOME
    $originalHome = $env:CODEX_HOME

    try {
        $env:CODEX_HOME = $Profile.Home
        Write-Host "Profile: $($Profile.Name)"
        Write-Host "CLI: $resolvedCli"
        Write-Host "CODEX_HOME: $env:CODEX_HOME"
        Write-Host "Working directory: $((Get-Location).Path)"
        Write-Host ""

        & $resolvedCli @ForwardArguments
        if ($null -eq $LASTEXITCODE) {
            $script:InvocationExitCode = 0
        }
        else {
            $script:InvocationExitCode = [int]$LASTEXITCODE
        }
    }
    finally {
        if ($hadOriginalHome) {
            $env:CODEX_HOME = $originalHome
        }
        else {
            Remove-Item Env:CODEX_HOME -ErrorAction SilentlyContinue
        }
    }
}

function Invoke-Doctor {
    $configPath = Get-SwitcherConfigPath
    Write-Host "Config: $configPath"

    $config = Read-SwitcherConfig
    $hasFailure = $false
    foreach ($profile in Get-AllHomeProfiles -Config $config) {
        $exists = Test-Path -LiteralPath $profile.Home -PathType Container
        $mark = if ($exists) { "OK" } else { "MISSING" }
        if (-not $exists) {
            $hasFailure = $true
        }
        Write-Host "[$mark] $($profile.Name): $($profile.Home)"
    }

    $codexCommand = Get-Command codex -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($null -eq $codexCommand) {
        Write-Host "[MISSING] codex command"
        $hasFailure = $true
    }
    else {
        Write-Host "[OK] codex: $($codexCommand.Source)"
    }

    $localizedCommand = Get-Command codex-zh -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($null -eq $localizedCommand) {
        Write-Host "[OPTIONAL] codex-zh is not installed"
    }
    else {
        Write-Host "[OK] codex-zh: $($localizedCommand.Source)"
        $localizedPath = [string]$localizedCommand.Source
        $localizedDirectory = if ([System.IO.Path]::IsPathRooted($localizedPath)) {
            Split-Path -Parent $localizedPath
        }
        else {
            $null
        }
        if ([string]::IsNullOrWhiteSpace($localizedDirectory)) {
            Write-Host "[MISSING] codex-zh support files: command location cannot be resolved"
            $hasFailure = $true
        }
        else {
            $requiredLocalizedSupportFiles = @(
                "codex-resources\codex-command-runner.exe",
                "codex-resources\codex-windows-sandbox-setup.exe",
                "codex-code-mode-host.exe",
                "codex-path\rg.exe"
            )
            $missingLocalizedSupportFiles = @(
                $requiredLocalizedSupportFiles | Where-Object {
                    -not (Test-Path -LiteralPath (Join-Path $localizedDirectory $_) -PathType Leaf)
                }
            )
            if ($missingLocalizedSupportFiles.Count -gt 0) {
                Write-Host "[MISSING] codex-zh support files: $($missingLocalizedSupportFiles -join ', ')"
                $hasFailure = $true
            }
            else {
                Write-Host "[OK] codex-zh support files: complete"
            }
        }
    }

    if ($hasFailure) {
        return 1
    }
    return 0
}

$rawArguments = @($args)
if ($rawArguments.Count -eq 0) {
    Show-Usage
    exit 0
}

$commandName = $rawArguments[0].ToLowerInvariant()
switch ($commandName) {
    { $_ -in @("help", "-h", "--help") } {
        Show-Usage
        exit 0
    }
    { $_ -in @("version", "-v", "--version") } {
        Write-Output "codex-home $script:SwitcherVersion"
        exit 0
    }
    "config-path" {
        Write-Output (Get-SwitcherConfigPath)
        exit 0
    }
    "list" {
        $config = Read-SwitcherConfig
        Get-AllHomeProfiles -Config $config |
            Select-Object Name, Home, @{Name = "Exists"; Expression = { Test-Path -LiteralPath $_.Home -PathType Container }} |
            Format-Table -AutoSize
        exit 0
    }
    "show" {
        if ($rawArguments.Count -lt 2) {
            throw "Usage: codex-home show <profile>"
        }
        $config = Read-SwitcherConfig
        $profile = Resolve-HomeProfile -Config $config -Name $rawArguments[1]
        $profile | Select-Object Name, Home, @{Name = "Exists"; Expression = { Test-Path -LiteralPath $_.Home -PathType Container }} | Format-List
        exit 0
    }
    "doctor" {
        exit (Invoke-Doctor)
    }
    "run" {
        if ($rawArguments.Count -lt 2) {
            throw "Usage: codex-home run <profile> [--cli <command-or-path>] [--] [codex arguments...]"
        }

        $profileName = $rawArguments[1]
        $cli = "codex"
        $position = 2
        while ($position -lt $rawArguments.Count) {
            if ($rawArguments[$position] -eq "--cli") {
                if ($position + 1 -ge $rawArguments.Count) {
                    throw "--cli requires a command name or path."
                }
                $cli = $rawArguments[$position + 1]
                $position += 2
                continue
            }
            if ($rawArguments[$position] -eq "--") {
                $position++
            }
            break
        }

        $forwardArguments = if ($position -lt $rawArguments.Count) {
            @($rawArguments[$position..($rawArguments.Count - 1)])
        }
        else {
            @()
        }

        $config = Read-SwitcherConfig
        $profile = Resolve-HomeProfile -Config $config -Name $profileName
        Invoke-SelectedHome -Profile $profile -Cli $cli -ForwardArguments $forwardArguments
        exit $script:InvocationExitCode
    }
    default {
        throw "Unknown command '$($rawArguments[0])'. Run 'codex-home help'."
    }
}
