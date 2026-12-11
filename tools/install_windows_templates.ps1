param(
    [Parameter(Mandatory=$true)][string]$GodotPath,
    [Parameter(Mandatory=$true)][string]$ArchivePath
)
$ErrorActionPreference = 'Stop'
# Official godotengine/godot-builds 4.7.2-stable release asset, not a custom engine.
$expectedHash = 'F298490B8D44D934BE425A5A65A51BF15F422428B229A06A6E11D9FFEA248011'
$version = (& $GodotPath --headless --version | Out-String).Trim()
if ($version -notmatch '^4\.7\.2\.stable\.') { throw "This archive installer expects Godot 4.7.2 stable: $version" }
$archiveFile = (Resolve-Path -LiteralPath $ArchivePath).Path
if ((Get-FileHash -LiteralPath $archiveFile -Algorithm SHA256).Hash -ne $expectedHash) { throw 'Official archive checksum mismatch.' }
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [System.IO.Compression.ZipFile]::OpenRead($archiveFile)
try {
    $names = @('version.txt','windows_debug_x86_64.exe','windows_release_x86_64.exe','windows_debug_x86_64_console.exe','windows_release_x86_64_console.exe')
    foreach ($name in $names) {
        if (-not $archive.GetEntry("templates/$name")) { throw "Archive entry missing: $name" }
    }
    $reader = [System.IO.StreamReader]::new($archive.GetEntry('templates/version.txt').Open())
    try { $archiveVersion = $reader.ReadToEnd().Trim() } finally { $reader.Dispose() }
    if ($archiveVersion -ne '4.7.2.stable') { throw "Archive version mismatch: $archiveVersion" }
    $target = Join-Path $env:APPDATA 'Godot\export_templates\4.7.2.stable'
    New-Item -ItemType Directory -Force -Path $target | Out-Null
    foreach ($name in $names) {
        [System.IO.Compression.ZipFileExtensions]::ExtractToFile($archive.GetEntry("templates/$name"),(Join-Path $target $name),$true)
    }
    Write-Host "Verified matching Windows x86_64 templates installed in $target"
} finally { $archive.Dispose() }
