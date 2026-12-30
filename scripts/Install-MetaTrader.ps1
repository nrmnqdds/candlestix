[CmdletBinding()]
param(
    [string]$InstallDirectory = (Join-Path $env:RUNNER_TEMP 'MetaTrader5')
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$projectRoot = Split-Path $PSScriptRoot -Parent
$config = Get-Content -Raw -LiteralPath (Join-Path $projectRoot 'ci/toolchain.json') | ConvertFrom-Json
$installRoot = [IO.Path]::GetFullPath($InstallDirectory).TrimEnd('\')
$installer = Join-Path $env:RUNNER_TEMP 'mt5setup.exe'
$metaEditor = Join-Path $installRoot 'metaeditor64.exe'
$terminal = Join-Path $installRoot 'terminal64.exe'
$includeRoot = Join-Path $installRoot 'MQL5'

function Stop-ToolchainProcesses {
    Get-Process terminal64, metaeditor64 -ErrorAction SilentlyContinue | ForEach-Object {
        if ($_.Path -and [IO.Path]::GetFullPath($_.Path).StartsWith(
                $installRoot + '\', [StringComparison]::OrdinalIgnoreCase)) {
            Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
        }
    }
}

Invoke-WebRequest -Uri $config.installerUrl -OutFile $installer -TimeoutSec 120
if ((Get-FileHash -LiteralPath $installer -Algorithm SHA256).Hash -ne $config.installerSha256) {
    throw 'Installer checksum changed. Review the official download before updating ci/toolchain.json.'
}
$signature = Get-AuthenticodeSignature -LiteralPath $installer
if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'MetaQuotes') {
    throw 'The installer does not have a valid MetaQuotes signature.'
}

Write-Host 'Installing the official MetaTrader 5 distribution.'
$installerProcess = Start-Process -FilePath $installer -ArgumentList @(
    '/auto', ('/path:"' + $installRoot + '"')
) -WindowStyle Hidden -PassThru
$deadline = [DateTime]::UtcNow.AddMinutes(6)
do {
    $ready = (Test-Path -LiteralPath $metaEditor) -and (Test-Path -LiteralPath $terminal)
    if ($ready) {
        $ready = (Get-AuthenticodeSignature -LiteralPath $metaEditor).Status -eq 'Valid'
    }
    if ($ready) { break }
    if ([DateTime]::UtcNow -ge $deadline) { throw 'MT5 installation did not finish within six minutes.' }
    Start-Sleep -Seconds 2
} while ($true)

$actualVersion = (Get-Item -LiteralPath $metaEditor).VersionInfo.FileVersion
Write-Host "MetaEditor version: $actualVersion"
if ($actualVersion -ne $config.compilerVersion) {
    throw "Expected MetaEditor $($config.compilerVersion), received $actualVersion. Review the compiler update."
}

# First portable startup extracts the standard MQL5 include files. No account is needed.
Stop-ToolchainProcesses
try {
    $terminalProcess = Start-Process -FilePath $terminal -ArgumentList '/portable' -WindowStyle Hidden -PassThru
    $requiredHeaders = @('Canvas/Canvas.mqh', 'Files/FileBin.mqh', 'Controls/Rect.mqh', 'StdLibErr.mqh')
    $deadline = [DateTime]::UtcNow.AddMinutes(3)
    do {
        $missing = @($requiredHeaders | Where-Object {
            -not (Test-Path -LiteralPath (Join-Path $includeRoot ('Include/' + $_)))
        })
        if ($missing.Count -eq 0) { break }
        if ([DateTime]::UtcNow -ge $deadline) { throw 'MT5 did not extract the standard include files.' }
        Start-Sleep -Seconds 2
    } while ($true)
} finally {
    Stop-ToolchainProcesses
}

if ($env:GITHUB_OUTPUT) {
    "metaeditor=$metaEditor" | Out-File -LiteralPath $env:GITHUB_OUTPUT -Encoding utf8 -Append
    "include_root=$includeRoot" | Out-File -LiteralPath $env:GITHUB_OUTPUT -Encoding utf8 -Append
}
Write-Host "Compiler ready: $metaEditor"
