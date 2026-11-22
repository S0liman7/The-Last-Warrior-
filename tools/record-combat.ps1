param([string]$Godot = 'godot', [ValidateSet('postal')][string]$Showcase = 'postal')
$ErrorActionPreference = 'Stop'
$projectFolder = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$captureFolder = Join-Path $projectFolder 'builds\captures'
New-Item -ItemType Directory -Force -Path $captureFolder | Out-Null
$log = Join-Path $captureFolder ($Showcase + '-recording.log')
$err = Join-Path $captureFolder ($Showcase + '-recording.err')
$movie = 'builds/captures/' + $Showcase + '-update.ogv'
$script = 'res://tests/' + $Showcase + '_showcase.gd'
$arguments = @('--path', '.', '--audio-driver', 'Dummy', '--write-movie', $movie, '--fixed-fps', '60', '--script', $script)
$process = Start-Process -FilePath $Godot -ArgumentList $arguments -WorkingDirectory $projectFolder -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError $err -PassThru -Wait
Get-Content -LiteralPath $log
Get-Content -LiteralPath $err
if ($process.ExitCode -ne 0 -or (Select-String -LiteralPath $log,$err -Pattern 'SCRIPT ERROR:|^ERROR:' -Quiet)) { throw 'Combat recording failed; see builds/captures/recording logs.' }
Write-Output ('Recording saved: ' + (Join-Path $projectFolder $movie))
