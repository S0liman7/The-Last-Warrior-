$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$projectFolder = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$buildFolder = Join-Path $projectFolder 'builds'
$sourceZip = Join-Path $buildFolder 'TheLastDelivery-Source.zip'
$windowsZip = Join-Path $buildFolder 'TheLastDelivery-Windows-x64.zip'
function Write-DeliveryZip([string]$Path, [string]$Root, [string]$Prefix, [IO.FileInfo[]]$Files) {
    $zipStream = [IO.File]::Open($Path, [IO.FileMode]::Create)
    $archive = [IO.Compression.ZipArchive]::new($zipStream, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($file in $Files) {
            $relativeName = $file.FullName.Substring($Root.Length + 1).Replace('\', '/')
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, ($Prefix + '/' + $relativeName), [IO.Compression.CompressionLevel]::Optimal) | Out-Null
        }
    } finally { $archive.Dispose(); $zipStream.Dispose() }
}
$excludedBuild = $buildFolder + '\'
$excludedCache = (Join-Path $projectFolder '.godot') + '\'
$sourceFiles = @(Get-ChildItem -LiteralPath $projectFolder -Recurse -File -Force | Where-Object { -not $_.FullName.StartsWith($excludedBuild, [StringComparison]::OrdinalIgnoreCase) -and -not $_.FullName.StartsWith($excludedCache, [StringComparison]::OrdinalIgnoreCase) })
Write-DeliveryZip $sourceZip $projectFolder 'TheLastDeliveryAdventure' $sourceFiles
$windowsFolder = Join-Path $buildFolder 'windows'
$windowsFiles = @(Get-ChildItem -LiteralPath $windowsFolder -Recurse -File)
Write-DeliveryZip $windowsZip $windowsFolder 'TheLastDelivery-Windows' $windowsFiles
Get-FileHash -LiteralPath $sourceZip, $windowsZip -Algorithm SHA256 | ForEach-Object { "$($_.Hash)  $([IO.Path]::GetFileName($_.Path))" } | Set-Content -LiteralPath (Join-Path $buildFolder 'SHA256SUMS.txt') -Encoding ascii
Get-Item -LiteralPath $sourceZip, $windowsZip | Select-Object Name, Length
