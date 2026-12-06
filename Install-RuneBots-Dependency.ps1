param([string]$Archive)

$ErrorActionPreference = 'Stop'
$system = Join-Path $PSScriptRoot 'System'
if (-not (Test-Path -LiteralPath (Join-Path $system 'Rune.exe') -PathType Leaf)) {
    throw 'Extract PaydorBots into your Rune Gold directory before running this script.'
}
$files = @('RuneBots.u', 'RuneBots.int', 'HOVBots.u', 'HOVBots.int')
$knownPackages = @{
    'RuneBots.u' = '3501077192cad78b92a6d3b42ceacb88e9ab14db34035629a4172ee75aeb63ab'
    'HOVBots.u' = '5ce47b6c92cb5c6a760921a385ca7cd395c08926b8d735c8b080993cbd173901'
}
$missing = @($files | Where-Object { -not (Test-Path -LiteralPath (Join-Path $system $_) -PathType Leaf) })
if ($missing.Count -eq 0 -and
    (Get-FileHash -LiteralPath (Join-Path $system 'RuneBots.u')).Hash -ieq $knownPackages['RuneBots.u'] -and
    (Get-FileHash -LiteralPath (Join-Path $system 'HOVBots.u')).Hash -ieq $knownPackages['HOVBots.u']) {
    Write-Output 'RuneBots v2b is ready. Select a PaydorBots mode in Rune Gold.'
    return
}

$downloadFolder = Join-Path $env:USERPROFILE 'Downloads'
function Find-RuneBotsArchive {
    @($PSScriptRoot, $downloadFolder) |
        ForEach-Object { Join-Path $_ 'rb_v2bfull.zip' } |
        Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } |
        Select-Object -First 1
}
if (-not $Archive) {
    $Archive = Find-RuneBotsArchive
}
if (-not $Archive) {
    Start-Process 'https://www.moddb.com/mods/rune-bots/downloads/rune-bots-version-20'
    Write-Output 'Download rb_v2bfull.zip. Save it in Downloads or your Rune directory.'
    [void](Read-Host 'Press Enter after the download finishes')
    $Archive = Find-RuneBotsArchive
}
if (-not $Archive) {
    $Archive = (Read-Host 'Enter the full path to rb_v2bfull.zip').Trim().Trim('"')
}

$hash = 'b2739682462f6ba43eb7c11f7fb9d51540c85bf0cc260f529c2f5d90db1928d5'
if ((Get-FileHash -LiteralPath $Archive -Algorithm SHA256).Hash -ine $hash) {
    throw 'This archive does not match the RuneBots v2b download linked in the README.'
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$package = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $Archive).Path)
$stage = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString())
[void](New-Item -ItemType Directory -Path $stage)
try {
    foreach ($file in $files) {
        $entry = $package.GetEntry("System/$file")
        [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, (Join-Path $stage $file))
        $installed = Join-Path $system $file
        if ((Test-Path -LiteralPath $installed) -and
            (Get-FileHash -LiteralPath $installed).Hash -ne (Get-FileHash -LiteralPath (Join-Path $stage $file)).Hash) {
            throw "$file already exists with different contents. Back it up outside System and run this script again."
        }
    }
    foreach ($file in $files) {
        $target = Join-Path $system $file
        if (-not (Test-Path -LiteralPath $target)) {
            [IO.File]::Copy((Join-Path $stage $file), $target)
        }
    }
    Write-Output 'RuneBots v2b packages are ready. Select a PaydorBots mode in Rune Gold.'
}
finally {
    $package.Dispose()
    Remove-Item -LiteralPath $stage -Recurse -Force
}
