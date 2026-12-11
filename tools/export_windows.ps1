param([Parameter(Mandatory=$true)][string]$GodotPath, [string]$FileName = 'Wayfarer-Chapter1-Repair.exe')
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$version = (& $GodotPath --headless --version | Out-String).Trim()
if ($version -notmatch '^(\d+\.\d+\.\d+)\.stable') { throw "Unsupported version identifier: $version" }
$templateRoot = Join-Path $env:APPDATA "Godot\export_templates\$($Matches[1]).stable"
foreach ($templateName in @('windows_debug_x86_64.exe','windows_release_x86_64.exe')) {
    if (-not (Test-Path -LiteralPath (Join-Path $templateRoot $templateName))) {
        Write-Warning "Matching Windows export templates missing: $templateRoot. Install them through Godot > Editor > Manage Export Templates. No executable produced."
        exit 2
    }
}
if ([System.IO.Path]::GetFileName($FileName) -ne $FileName -or $FileName -notmatch '\.exe$') { throw 'FileName must be an executable filename, without directory components.' }
$exportDirectory = Join-Path $projectRoot 'builds'
New-Item -ItemType Directory -Force -Path $exportDirectory | Out-Null
$exportLogDirectory = Join-Path $projectRoot 'test-artifacts'
New-Item -ItemType Directory -Force -Path $exportLogDirectory | Out-Null
$exportLog = Join-Path $exportLogDirectory 'export-windows.log'
$exportExe = Join-Path $exportDirectory $FileName
& $GodotPath --headless --path $projectRoot --log-file $exportLog --export-release 'Windows Desktop' $exportExe
$exportResult = $LASTEXITCODE
$exportOutput = Get-Content -LiteralPath $exportLog -Raw
if ($exportResult -ne 0 -or $exportOutput -match '(?m)^(SCRIPT ERROR:|ERROR:)') { throw "Windows export failed. See $exportLog" }
if (-not (Test-Path -LiteralPath $exportExe)) { throw 'Export did not produce an executable.' }
Write-Host 'Export created. Run the executable and playtest before marking release validation complete.'
