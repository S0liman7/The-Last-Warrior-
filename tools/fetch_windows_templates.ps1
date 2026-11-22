# Fetch only the two Windows x64 entries from the official ZIP using HTTP ranges.
# Avoids downloading the 1.2 GB archive for unrelated target platforms.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Net.Http
Add-Type -AssemblyName System.IO.Compression
$templateUri = 'https://godot-releases.nbg1.your-objectstorage.com/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz'
$templateClient = [Net.Http.HttpClient]::new()
$templateClient.Timeout = [TimeSpan]::FromMinutes(3)
function Read-TemplateRange([long]$Start, [long]$End) {
    $request = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Get, $templateUri)
    $request.Headers.Range = [Net.Http.Headers.RangeHeaderValue]::new($Start, $End)
    $response = $templateClient.SendAsync($request).GetAwaiter().GetResult()
    if ([int]$response.StatusCode -ne 206) { throw "Server did not honor byte range: $($response.StatusCode)" }
    $result = $response.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult()
    $response.Dispose()
    $request.Dispose()
    return ,$result
}
$head = $templateClient.SendAsync([Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Head, $templateUri)).GetAwaiter().GetResult()
$archiveLength = $head.Content.Headers.ContentLength
$head.Dispose()
$tailStart = $archiveLength - 65557
$tail = Read-TemplateRange $tailStart ($archiveLength - 1)
$endOffset = -1
for ($index = $tail.Length - 22; $index -ge 0; $index--) {
    if ([BitConverter]::ToUInt32($tail, $index) -eq 0x06054b50) { $endOffset = $index; break }
}
if ($endOffset -lt 0) { throw 'ZIP directory not found' }
$directorySize = [BitConverter]::ToUInt32($tail, $endOffset + 12)
$directoryOffset = [BitConverter]::ToUInt32($tail, $endOffset + 16)
$directory = Read-TemplateRange $directoryOffset ($directoryOffset + $directorySize - 1)
$templateFolder = Join-Path $env:APPDATA 'Godot\export_templates\4.7.2.stable'
New-Item -ItemType Directory -Path $templateFolder -Force | Out-Null
$cursor = 0
$extracted = 0
while ($cursor -lt $directory.Length - 46) {
    if ([BitConverter]::ToUInt32($directory, $cursor) -ne 0x02014b50) { throw 'Invalid ZIP directory entry' }
    $nameLength = [BitConverter]::ToUInt16($directory, $cursor + 28)
    $extraLength = [BitConverter]::ToUInt16($directory, $cursor + 30)
    $commentLength = [BitConverter]::ToUInt16($directory, $cursor + 32)
    $entryName = [Text.Encoding]::UTF8.GetString($directory, $cursor + 46, $nameLength)
    if ($entryName -match '^templates/windows_(release|debug)_x86_64\.exe$') {
        $compressedSize = [BitConverter]::ToUInt32($directory, $cursor + 20)
        $uncompressedSize = [BitConverter]::ToUInt32($directory, $cursor + 24)
        $localOffset = [BitConverter]::ToUInt32($directory, $cursor + 42)
        $method = [BitConverter]::ToUInt16($directory, $cursor + 10)
        $header = Read-TemplateRange $localOffset ($localOffset + 29)
        $dataOffset = $localOffset + 30 + [BitConverter]::ToUInt16($header, 26) + [BitConverter]::ToUInt16($header, 28)
        $compressed = Read-TemplateRange $dataOffset ($dataOffset + $compressedSize - 1)
        $outputPath = Join-Path $templateFolder ([IO.Path]::GetFileName($entryName))
        $output = [IO.File]::Create($outputPath)
        if ($method -eq 8) {
            $templateStream = [IO.MemoryStream]::new($compressed, $false)
            $inflater = [IO.Compression.DeflateStream]::new($templateStream, [IO.Compression.CompressionMode]::Decompress)
            $inflater.CopyTo($output)
            $inflater.Dispose()
            $templateStream.Dispose()
        } elseif ($method -eq 0) { $output.Write($compressed, 0, $compressed.Length) }
        else { $output.Dispose(); throw "Unsupported ZIP compression method $method" }
        $output.Dispose()
        if ((Get-Item -LiteralPath $outputPath).Length -ne $uncompressedSize) { throw 'Template size mismatch' }
        Write-Output "Installed $outputPath ($uncompressedSize bytes)"
        $extracted++
    }
    $cursor += 46 + $nameLength + $extraLength + $commentLength
}
$templateClient.Dispose()
if ($extracted -ne 2) { throw "Expected 2 Windows templates, got $extracted" }
