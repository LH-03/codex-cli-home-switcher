[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$ConfigPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-SwitcherConfigPath {
    if ($ConfigPath) {
        return [System.IO.Path]::GetFullPath([Environment]::ExpandEnvironmentVariables($ConfigPath))
    }

    if ($env:CODEX_HOME_SWITCHER_CONFIG) {
        return [System.IO.Path]::GetFullPath([Environment]::ExpandEnvironmentVariables($env:CODEX_HOME_SWITCHER_CONFIG))
    }

    return Join-Path $env:LOCALAPPDATA "codex-cli-home-switcher\profiles.json"
}

function Get-DeepSeekHome {
    param([string]$ProfilePath)

    if (-not (Test-Path -LiteralPath $ProfilePath -PathType Leaf)) {
        throw "Profile map was not found: $ProfilePath. Run scripts\\install.ps1 -IncludeDeepSeek first."
    }

    $profiles = Get-Content -LiteralPath $ProfilePath -Raw -Encoding UTF8 | ConvertFrom-Json
    $deepSeekProfileHome = [string]$profiles.profiles.deepseek.home
    if ([string]::IsNullOrWhiteSpace($deepSeekProfileHome)) {
        throw "The profile map has no 'deepseek' home: $ProfilePath"
    }

    return [System.IO.Path]::GetFullPath([Environment]::ExpandEnvironmentVariables($deepSeekProfileHome))
}

function Read-ApiKey {
    $secureKey = Read-Host -Prompt "Paste your DeepSeek API key (it will not be displayed)" -AsSecureString
    $credential = New-Object System.Management.Automation.PSCredential "DeepSeek", $secureKey
    try {
        return $credential.GetNetworkCredential().Password.Trim()
    }
    finally {
        $credential = $null
    }
}

$profilePath = Get-SwitcherConfigPath
$deepSeekHome = Get-DeepSeekHome -ProfilePath $profilePath
$configFile = Join-Path $deepSeekHome "config.toml"
$catalogFile = Join-Path $deepSeekHome "models.json"

if (-not (Test-Path -LiteralPath $configFile -PathType Leaf)) {
    throw "DeepSeek config was not found: $configFile. Provision the isolated DeepSeek home before adding a key."
}
if (-not (Test-Path -LiteralPath $catalogFile -PathType Leaf)) {
    throw "DeepSeek model catalog was not found: $catalogFile. Provision the isolated DeepSeek home before adding a key."
}

$catalog = Get-Content -LiteralPath $catalogFile -Raw -Encoding UTF8
foreach ($model in @("deepseek-v4-flash", "deepseek-v4-pro")) {
    if ($catalog -notmatch ('"slug"\s*:\s*"' + [regex]::Escape($model) + '"')) {
        throw "The model catalog does not expose ${model}: $catalogFile"
    }
}

$rawConfig = Get-Content -LiteralPath $configFile -Raw -Encoding UTF8
if ($rawConfig -notmatch '(?m)^model_provider\s*=\s*"deepseek"\s*$') {
    throw "The config is not an isolated DeepSeek provider config: $configFile"
}
if ($rawConfig -match '(?m)^experimental_bearer_token\s*=') {
    throw "A DeepSeek API key is already configured in $configFile. Refusing to overwrite it."
}

$providerMatch = [regex]::Match($rawConfig, '(?m)^\[model_providers\.deepseek\]\s*$')
if (-not $providerMatch.Success) {
    throw "The DeepSeek provider section is missing from $configFile."
}

$apiKey = Read-ApiKey
if ([string]::IsNullOrWhiteSpace($apiKey) -or $apiKey -notmatch '^sk-[A-Za-z0-9_-]{8,}$') {
    throw "The supplied value does not look like a DeepSeek API key. Nothing was written."
}

$tomlKey = $apiKey.Replace('\', '\\').Replace('"', '\"')
$tokenLine = 'experimental_bearer_token = "' + $tomlKey + '"'
$insertAt = $providerMatch.Index + $providerMatch.Length
$updatedConfig = $rawConfig.Substring(0, $insertAt) + "`n" + $tokenLine + $rawConfig.Substring($insertAt)

if ($PSCmdlet.ShouldProcess($configFile, "Store the supplied DeepSeek API key in the isolated DeepSeek profile")) {
    $temporaryFile = "$configFile.$([Guid]::NewGuid().ToString('N')).tmp"
    try {
        [System.IO.File]::WriteAllText($temporaryFile, $updatedConfig, [System.Text.UTF8Encoding]::new($false))
        Move-Item -LiteralPath $temporaryFile -Destination $configFile -Force
    }
    finally {
        if (Test-Path -LiteralPath $temporaryFile) {
            Remove-Item -LiteralPath $temporaryFile -Force
        }
    }
}

Write-Host "DeepSeek key saved only in: $configFile"
Write-Host "Start Chinese DeepSeek Codex with: codex-zh-deepseek"
Write-Host "Inside Codex, use /model to choose DeepSeek V4 Flash or Pro; both are in this isolated profile."
