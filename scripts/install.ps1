[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string]$InstallDir,
    [string]$ConfigPath,
    [switch]$IncludeDeepSeek,
    [switch]$AddToPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($env:LOCALAPPDATA)) {
    throw "LOCALAPPDATA is unavailable. Pass explicit -InstallDir and -ConfigPath values."
}

if ([string]::IsNullOrWhiteSpace($InstallDir)) {
    $InstallDir = Join-Path $env:LOCALAPPDATA "Programs\codex-cli-home-switcher\bin"
}
if ([string]::IsNullOrWhiteSpace($ConfigPath)) {
    $ConfigPath = Join-Path $env:LOCALAPPDATA "codex-cli-home-switcher\profiles.json"
}

$InstallDir = [System.IO.Path]::GetFullPath([Environment]::ExpandEnvironmentVariables($InstallDir))
$ConfigPath = [System.IO.Path]::GetFullPath([Environment]::ExpandEnvironmentVariables($ConfigPath))
$repoRoot = Split-Path -Parent $PSScriptRoot
$sourceDir = Join-Path $repoRoot "src"

$required = @(
    "codex-home.ps1",
    "codex-home.cmd",
    "Initialize-DeepSeekKey.ps1",
    "shims\codex-openai.cmd",
    "shims\codex-deepseek.cmd",
    "shims\codex-deepseek-setup.cmd",
    "shims\codex-zh-openai.cmd",
    "shims\codex-zh-deepseek.cmd"
)
foreach ($relativePath in $required) {
    $sourcePath = Join-Path $sourceDir $relativePath
    if (-not (Test-Path -LiteralPath $sourcePath -PathType Leaf)) {
        throw "Installer source is incomplete: $sourcePath"
    }
}

if ($PSCmdlet.ShouldProcess($InstallDir, "Install Codex CLI Home Switcher command files")) {
    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $sourceDir "codex-home.ps1") -Destination $InstallDir -Force
    Copy-Item -LiteralPath (Join-Path $sourceDir "codex-home.cmd") -Destination $InstallDir -Force
    Copy-Item -LiteralPath (Join-Path $sourceDir "shims\codex-openai.cmd") -Destination $InstallDir -Force
    Copy-Item -LiteralPath (Join-Path $sourceDir "shims\codex-zh-openai.cmd") -Destination $InstallDir -Force
    if ($IncludeDeepSeek) {
        Copy-Item -LiteralPath (Join-Path $sourceDir "Initialize-DeepSeekKey.ps1") -Destination $InstallDir -Force
        Copy-Item -LiteralPath (Join-Path $sourceDir "shims\codex-deepseek.cmd") -Destination $InstallDir -Force
        Copy-Item -LiteralPath (Join-Path $sourceDir "shims\codex-deepseek-setup.cmd") -Destination $InstallDir -Force
        Copy-Item -LiteralPath (Join-Path $sourceDir "shims\codex-zh-deepseek.cmd") -Destination $InstallDir -Force
    }
}

if (Test-Path -LiteralPath $ConfigPath) {
    Write-Host "Existing profile configuration preserved: $ConfigPath"
}
elseif ($PSCmdlet.ShouldProcess($ConfigPath, "Create profile path map (no credentials)")) {
    $profiles = [ordered]@{
        openai = [ordered]@{ home = '%USERPROFILE%\.codex' }
    }
    if ($IncludeDeepSeek) {
        $profiles.deepseek = [ordered]@{ home = '%USERPROFILE%\.codex-deepseek' }
    }
    $config = [ordered]@{ profiles = $profiles }
    $configDirectory = Split-Path -Parent $ConfigPath
    New-Item -ItemType Directory -Path $configDirectory -Force | Out-Null
    $config | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $ConfigPath -Encoding UTF8
    Write-Host "Created path-only profile configuration: $ConfigPath"
}

if ($AddToPath) {
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    $entries = @($userPath -split ";" | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    $alreadyPresent = $false
    foreach ($entry in $entries) {
        if ([string]::Equals($entry.TrimEnd('\'), $InstallDir.TrimEnd('\'), [System.StringComparison]::OrdinalIgnoreCase)) {
            $alreadyPresent = $true
            break
        }
    }
    if ($alreadyPresent) {
        Write-Host "User PATH already contains: $InstallDir"
    }
    elseif ($PSCmdlet.ShouldProcess("User PATH", "Append $InstallDir")) {
        $newPath = if ([string]::IsNullOrWhiteSpace($userPath)) { $InstallDir } else { "$userPath;$InstallDir" }
        [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
        Write-Host "Added to user PATH. Open a new terminal before using the commands."
    }
}

Write-Host ""
Write-Host "Installed command files: $InstallDir"
Write-Host "Profile map: $ConfigPath"
Write-Host "Existing Codex homes were not created, read, or modified."
Write-Host "Next: open a new terminal and run 'codex-home doctor'."
