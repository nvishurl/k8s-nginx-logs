# Saves a PNG: this console window, or a web page if -Url is given
param([Parameter(Mandatory=$true)][string]$Out, [string]$Url)
$ErrorActionPreference = 'Stop'
$Out = Join-Path $PSScriptRoot $Out
New-Item -ItemType Directory -Force -Path (Split-Path $Out) | Out-Null
if (Test-Path $Out) { Remove-Item $Out }

if ($Url) {
    $edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
              "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
              "$env:ProgramFiles\Google\Chrome\Application\chrome.exe") |
            Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $edge) { Write-Host 'Edge or Chrome not found'; exit 1 }
    Start-Process $edge -ArgumentList @('--headless', '--disable-gpu', '--no-first-run',
        "--user-data-dir=`"$env:TEMP\k8s-nginx-logs-browser`"", '--window-size=900,500',
        "--screenshot=`"$Out`"", $Url)
    for ($i = 0; $i -lt 30 -and -not (Test-Path $Out); $i++) { Start-Sleep 1 }
    Start-Sleep 1
    if (Test-Path $Out) { exit 0 } else { Write-Host 'Page screenshot failed'; exit 1 }
}

Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public struct RECT { public int L, T, R, B; }
public static class Win {
    [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
    [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr h, int attr, out RECT r, int size);
}
'@
[void][Win]::SetProcessDPIAware()
$Host.UI.RawUI.WindowTitle = 'k8s-nginx-logs'
$h = [Win]::GetConsoleWindow()
[void][Win]::SetWindowPos($h, [IntPtr](-1), 20, 20, 0, 0, 0x41)
Start-Sleep -Milliseconds 700
$r = New-Object RECT
[void][Win]::DwmGetWindowAttribute($h, 9, [ref]$r, 16)
$w = $r.R - $r.L; $ht = $r.B - $r.T
if ($w -lt 100 -or $ht -lt 100) { Write-Host 'Console window not found'; exit 1 }
$bmp = New-Object System.Drawing.Bitmap $w, $ht
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($r.L, $r.T, 0, 0, $bmp.Size)
$bmp.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
[void][Win]::SetWindowPos($h, [IntPtr](-2), 0, 0, 0, 0, 0x43)
exit 0
