<#
  Do mau chu dao cua tung asset (tu thumbnail) va ghi vao truong "colors" trong file .json cua asset.
  Chay lai duoc: chi xu ly asset chua co "colors". Thuat toan GIONG HET ham colorsOf() trong app/index.html.
    .\tag-colors.ps1                      # thu vien mac dinh ..\library
    .\tag-colors.ps1 -Library D:\lib -Force   # do lai toan bo
#>
param([string]$Library = '', [switch]$Force)
$ErrorActionPreference = 'Stop'
if (-not $Library) { $Library = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) '..\library' }
$Library = (Resolve-Path -LiteralPath $Library).Path
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
public static class ColorTagger {
  static readonly string[] Names = {"red","orange","yellow","green","cyan","blue","purple","pink","brown","black","white","gray"};
  static int Bucket(double r, double g, double b) {
    double mx = Math.Max(r, Math.Max(g, b)), mn = Math.Min(r, Math.Min(g, b)), d = mx - mn, v = mx, s = mx == 0 ? 0 : d / mx;
    if (v < 0.16) return 9;
    if (s < 0.14) return v > 0.86 ? 10 : 11;
    double h;
    if (d == 0) h = 0;
    else if (mx == r) h = 60 * (((g - b) / d) % 6);
    else if (mx == g) h = 60 * ((b - r) / d + 2);
    else h = 60 * ((r - g) / d + 4);
    if (h < 0) h += 360;
    if (h >= 15 && h < 50 && v < 0.6 && s >= 0.25) return 8;
    if (h < 15 || h >= 345) return 0;
    if (h < 42) return 1;
    if (h < 68) return 2;
    if (h < 165) return 3;
    if (h < 200) return 4;
    if (h < 255) return 5;
    if (h < 300) return 6;
    return 7;
  }
  public static string[] Tags(string path) {
    int[] cnt = new int[12]; int total = 0;
    using (Bitmap src = new Bitmap(path)) {
      int w = src.Width, h = src.Height;
      using (Bitmap bmp = src.Clone(new Rectangle(0, 0, w, h), PixelFormat.Format32bppArgb)) {
        BitmapData data = bmp.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
        int stride = data.Stride; byte[] buf = new byte[stride * h];
        System.Runtime.InteropServices.Marshal.Copy(data.Scan0, buf, 0, buf.Length); bmp.UnlockBits(data);
        int sx = Math.Max(1, w / 64), sy = Math.Max(1, h / 64);
        for (int y = 0; y < h; y += sy) for (int x = 0; x < w; x += sx) {
          int i = y * stride + x * 4; if (buf[i + 3] < 128) continue;
          cnt[Bucket(buf[i + 2] / 255.0, buf[i + 1] / 255.0, buf[i] / 255.0)]++; total++;
        }
      }
    }
    if (total == 0) return new string[0];
    List<int> picked = new List<int>();
    for (int k = 0; k < 12; k++) if ((double)cnt[k] / total >= (k >= 9 ? 0.45 : 0.12)) picked.Add(k);
    picked.Sort((a, b) => cnt[b].CompareTo(cnt[a]));
    if (picked.Count == 0) { int top = 0; for (int k = 1; k < 12; k++) if (cnt[k] > cnt[top]) top = k; picked.Add(top); }
    if (picked.Count > 3) picked = picked.GetRange(0, 3);
    string[] res = new string[picked.Count]; for (int i = 0; i < res.Length; i++) res[i] = Names[picked[i]];
    return res;
  }
}
'@
$assets = Join-Path $Library 'assets'; $thumbs = Join-Path $Library '_thumbs'
$done = 0; $skipped = 0; $noThumb = 0; $stat = @{}
Write-Host "Do mau cho thu vien: $Library"
foreach ($j in (Get-ChildItem -LiteralPath $assets -Recurse -Filter *.json)) {
  $txt = [IO.File]::ReadAllText($j.FullName)
  if (-not $Force -and $txt.Contains('"colors"')) { $skipped++; continue }
  $id = [regex]::Match($txt, '"id"\s*:\s*"([0-9a-f]+)"').Groups[1].Value
  $tp = Join-Path $thumbs "$id.png"
  if (-not $id -or -not (Test-Path -LiteralPath $tp)) { $noThumb++; continue }
  try { $cols = [ColorTagger]::Tags($tp) } catch { $noThumb++; continue }
  $arr = '[' + (($cols | ForEach-Object { '"' + $_ + '"' }) -join ',') + ']'
  $txt = [regex]::Replace($txt, ',\s*"colors"\s*:\s*\[[^\]]*\]', '')   # -Force: bo gia tri cu
  $t = $txt.TrimEnd()
  if (-not $t.EndsWith('}')) { continue }
  $t = $t.Substring(0, $t.Length - 1).TrimEnd() + ',"colors":' + $arr + '}'
  [IO.File]::WriteAllText($j.FullName, $t, (New-Object Text.UTF8Encoding $false))
  $done++; foreach ($c in $cols) { $stat[$c] = 1 + [int]$stat[$c] }
  if ($done % 1000 -eq 0) { Write-Host "  ... $done" }
}
Write-Host "Xong: do $done asset | bo qua (da co mau) $skipped | thieu thumbnail/loi $noThumb"
$stat.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { Write-Host ("  {0,-8} {1}" -f $_.Key, $_.Value) }
