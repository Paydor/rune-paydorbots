param([string]$Archive)

$ErrorActionPreference = 'Stop'
if (-not $Archive) {
    $Archive = Read-Host 'Enter the path to the original rb_v2bfull.zip archive'
}
$system = Join-Path $PSScriptRoot 'System'
if (-not (Test-Path -LiteralPath (Join-Path $system 'Rune.exe') -PathType Leaf)) {
    throw 'Extract PaydorBots into your Rune Gold directory before running this script.'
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
    $files = @('RuneBots.u', 'RuneBots.int', 'HOVBots.u', 'HOVBots.int')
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
