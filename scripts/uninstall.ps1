[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = "High")]
param(
    [string]$InstallDir,
    [string]$ConfigPath,
    [switch]$RemoveConfig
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
$root = [System.IO.Path]::GetPathRoot($InstallDir)
if ([string]::Equals($InstallDir.TrimEnd('\'), $root.TrimEnd('\'), [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Refusing to remove a drive root."
}

if (Test-Path -LiteralPath $InstallDir -PathType Container) {
    if ($PSCmdlet.ShouldProcess($InstallDir, "Remove only the switcher command directory")) {
        Remove-Item -LiteralPath $InstallDir -Recurse -Force
    }
}
else {
    Write-Host "Install directory is already absent: $InstallDir"
}

if ($RemoveConfig) {
    if (Test-Path -LiteralPath $ConfigPath -PathType Leaf) {
        if ($PSCmdlet.ShouldProcess($ConfigPath, "Remove the path-only switcher configuration")) {
            Remove-Item -LiteralPath $ConfigPath -Force
        }
    }
}
else {
    Write-Host "Profile map preserved: $ConfigPath"
}

Write-Host "Codex homes, authentication, provider configuration, sessions, logs, and the official Codex CLI were not removed."
