# Bien dich AssetLibrary.exe (1 file, nhung san app\index.html) bang csc.exe co san cua Windows.
# Sua app\index.html xong thi chay lai script nay de co exe moi.   Ket qua: dist\AssetLibrary.exe
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$csc = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path $csc)) { $csc = 'C:\Windows\Microsoft.NET\Framework\v4.0.30319\csc.exe' }
if (-not (Test-Path $csc)) { throw 'Khong tim thay csc.exe (.NET Framework 4)' }
$out = Join-Path $root 'dist'; New-Item -ItemType Directory -Force $out | Out-Null
$ico = Join-Path $out 'AssetLibrary.ico'
Add-Type -AssemblyName System.Drawing
$b = New-Object System.Drawing.Bitmap 64, 64; $g = [System.Drawing.Graphics]::FromImage($b); $g.SmoothingMode = 'AntiAlias'
$g.FillEllipse((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(18, 56, 74))), 2, 2, 60, 60)
$g.DrawEllipse((New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(95, 208, 255)), 4), 4, 4, 56, 56)
$pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(143, 230, 255)), 5; $pen.StartCap = 'Round'; $pen.EndCap = 'Round'
$g.DrawCurve($pen, [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF 12, 36), (New-Object System.Drawing.PointF 22, 28), (New-Object System.Drawing.PointF 32, 36), (New-Object System.Drawing.PointF 42, 28), (New-Object System.Drawing.PointF 52, 36)))
$g.FillEllipse((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(143, 230, 255))), 38, 13, 8, 8)
$fs = [IO.File]::Create($ico); $icon = [System.Drawing.Icon]::FromHandle($b.GetHicon()); $icon.Save($fs); $fs.Close(); $g.Dispose(); $b.Dispose()
$exe = Join-Path $out 'AssetLibrary.exe'
& $csc /nologo /target:winexe "/out:$exe" "/win32icon:$ico" "/resource:$(Join-Path $root 'app\index.html'),index.html" /reference:System.Windows.Forms.dll /reference:System.Drawing.dll (Join-Path $PSScriptRoot 'launcher\Program.cs')
if ($LASTEXITCODE -ne 0) { throw 'Bien dich loi' }
Remove-Item $ico -ErrorAction SilentlyContinue
"{0}  {1:N0} KB" -f $exe, ((Get-Item $exe).Length / 1KB)
