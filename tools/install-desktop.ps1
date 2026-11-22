param([Parameter(Mandatory=$true)][string]$Godot)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$projectRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$sourceZip = Join-Path $projectRoot 'builds\TheLastDelivery-Source.zip'
$gameZip = Join-Path $projectRoot 'builds\TheLastDelivery-Windows-x64.zip'
foreach ($required in @($Godot,$sourceZip,$gameZip)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Missing file: $required" }
}
$desktop = [Environment]::GetFolderPath('Desktop')
$deliveryRoot = Join-Path $desktop 'The Last Delivery'
if (Test-Path -LiteralPath $deliveryRoot) {
    # Preserve any existing working copy; never replace the user's later edits.
    $deliveryRoot = Join-Path $desktop ('The Last Delivery - ' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
}
function Expand-DeliveryPackage([string]$ArchivePath,[string]$Destination) {
    $destinationFull = [IO.Path]::GetFullPath($Destination)
    [IO.Directory]::CreateDirectory($destinationFull) | Out-Null
    $archive = [IO.Compression.ZipFile]::OpenRead($ArchivePath)
    try {
        foreach ($entry in $archive.Entries) {
            $separator = $entry.FullName.IndexOf('/')
            if ($separator -lt 0) { throw 'Expected a single package root folder.' }
            $relative = $entry.FullName.Substring($separator+1).Replace('/','\')
            if ([string]::IsNullOrWhiteSpace($relative)) { continue }
            $target = [IO.Path]::GetFullPath((Join-Path $destinationFull $relative))
            if (-not $target.StartsWith(($destinationFull+'\'),[StringComparison]::OrdinalIgnoreCase)) { throw 'Package path is outside the installation folder.' }
            if ([string]::IsNullOrEmpty($entry.Name)) {
                [IO.Directory]::CreateDirectory($target) | Out-Null
            } else {
                [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target)) | Out-Null
                [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$target,$false)
            }
        }
    } finally { $archive.Dispose() }
}
Expand-DeliveryPackage $sourceZip (Join-Path $deliveryRoot 'Project')
Expand-DeliveryPackage $gameZip (Join-Path $deliveryRoot 'Game')
$backupFolder = Join-Path $deliveryRoot 'Backups'
[IO.Directory]::CreateDirectory($backupFolder) | Out-Null
Copy-Item -LiteralPath $sourceZip -Destination (Join-Path $backupFolder 'TheLastDelivery-Source.zip')
foreach ($preview in @(@('docs\postal-city\02-lantern-tether.png','Preview.png'),@('builds\captures\postal-update.ogv','Postal City Preview.ogv'))) {
    $file = Join-Path $projectRoot $preview[0]
    if (Test-Path -LiteralPath $file) { Copy-Item -LiteralPath $file -Destination (Join-Path $deliveryRoot $preview[1]) }
}
# IShellLinkW keeps Arabic/Unicode desktop paths intact.
Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;
[ComImport, Guid("00021401-0000-0000-C000-000000000046")] internal class DeliveryLinkObject { }
[ComImport, Guid("000214F9-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
internal interface IDeliveryLinkW {
 void GetPath([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder path, int max, IntPtr data, uint flags);
 void GetIDList(out IntPtr list);
 void SetIDList(IntPtr list);
 void GetDescription([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder text, int max);
 void SetDescription([MarshalAs(UnmanagedType.LPWStr)] string text);
 void GetWorkingDirectory([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder text, int max);
 void SetWorkingDirectory([MarshalAs(UnmanagedType.LPWStr)] string text);
 void GetArguments([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder text, int max);
 void SetArguments([MarshalAs(UnmanagedType.LPWStr)] string text);
 void GetHotkey(out short key);
 void SetHotkey(short key);
 void GetShowCmd(out int cmd);
 void SetShowCmd(int cmd);
 void GetIconLocation([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder text, int max, out int index);
 void SetIconLocation([MarshalAs(UnmanagedType.LPWStr)] string text, int index);
 void SetRelativePath([MarshalAs(UnmanagedType.LPWStr)] string text, uint reserved);
 void Resolve(IntPtr window, uint flags);
 void SetPath([MarshalAs(UnmanagedType.LPWStr)] string text);
}
public static class DeliveryDesktopLink {
 public static void Create(string linkPath, string target, string arguments, string workingDirectory) {
  object shell = new DeliveryLinkObject();
  try {
   IDeliveryLinkW link = (IDeliveryLinkW)shell;
   link.SetPath(target);
   link.SetArguments(arguments);
   link.SetWorkingDirectory(workingDirectory);
   link.SetDescription("The Last Delivery - Postal City");
   ((IPersistFile)shell).Save(linkPath, true);
  } finally { Marshal.FinalReleaseComObject(shell); }
 }
 public static string Inspect(string linkPath) {
  object shell = new DeliveryLinkObject();
  try {
   ((IPersistFile)shell).Load(linkPath, 0);
   StringBuilder path = new StringBuilder(2048), arguments = new StringBuilder(2048);
   IDeliveryLinkW link = (IDeliveryLinkW)shell;
   link.GetPath(path,path.Capacity,IntPtr.Zero,0);
   link.GetArguments(arguments,arguments.Capacity);
   return path.ToString()+" "+arguments.ToString();
  } finally { Marshal.FinalReleaseComObject(shell); }
 }
}
'@
$editable = Join-Path $deliveryRoot 'Project'
$gameExe = Join-Path $deliveryRoot 'Game\The Last Delivery.exe'
$editorArguments = '--editor --path "' + $editable + '"'
[DeliveryDesktopLink]::Create((Join-Path $deliveryRoot 'Play Game.lnk'),$gameExe,'',(Join-Path $deliveryRoot 'Game'))
[DeliveryDesktopLink]::Create((Join-Path $deliveryRoot 'Edit Game.lnk'),$Godot,$editorArguments,$editable)
[DeliveryDesktopLink]::Create((Join-Path $desktop 'Play The Last Delivery.lnk'),$gameExe,'',(Join-Path $deliveryRoot 'Game'))
[DeliveryDesktopLink]::Create((Join-Path $desktop 'The Last Delivery - Edit in Godot.lnk'),$Godot,$editorArguments,$editable)
[DeliveryDesktopLink]::Create((Join-Path $desktop 'The Last Delivery - Project Files.lnk'),$editable,'',$editable)
$readme = @'
THE LAST DELIVERY - POSTAL CITY

Play Game: open the standalone Windows game.
Edit Game: open the editable Project folder in Godot. Press F5 to run your edits.

Project contains all source scripts, scenes, artwork, audio and documentation.
Use this Desktop Project folder as your working copy for future editing.
Game contains the exported Windows release. Export again after changing source
when you want a new standalone executable.
Backups contains a complete source ZIP from this installation.
Preview.png and Postal City Preview.ogv show the city, tether and new encounters.

Controls: A/D or arrows to move; Space to jump; left/right-click or J/X attack;
Shift/K to dash; hold Q to tether (after collecting the permits);
W/S or up/down to aim between anchors; E to interact; Tab map; Escape pause.

Your progress/settings remain in %APPDATA%\The Last Delivery Adventure.
The original Documents project was retained as an additional copy.
'@
[IO.File]::WriteAllText((Join-Path $deliveryRoot 'READ ME.txt'),$readme,[Text.UTF8Encoding]::new($false))
[IO.File]::WriteAllText((Join-Path $env:TEMP 'delivery-desktop-install-path.txt'),$deliveryRoot,[Text.UTF8Encoding]::new($false))
Write-Output ('Desktop folder: ' + $deliveryRoot)
Write-Output ([DeliveryDesktopLink]::Inspect((Join-Path $deliveryRoot 'Play Game.lnk')))
Write-Output ([DeliveryDesktopLink]::Inspect((Join-Path $deliveryRoot 'Edit Game.lnk')))
