# Nhap mot thu muc event (Art/*.png + File_fake/*.jpg + PSD) vao thu vien.
#  - PNG/JPG trong Art -> asset, tu phan loai (giong tool), gan tag event
#  - Anh trong File_fake (man hinh game de dev gan) -> nhom "mockup" (Man hinh mau)
#  - PSD/AI... -> copy vao library/sources va ghep vao asset co ten giong
# Chay thu (khong ghi):  .\import-event.ps1 -Source E:\ICA_GAME\TUONG_THAN -DryRun
param(
  [Parameter(Mandatory)][string]$Source,
  [string]$Event = '',
  [string]$Library = '',
  [string]$Author = 'import-event',
  [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $Library) { $Library = Join-Path $here '..\library' }
Add-Type -AssemblyName System.Drawing
$Source = (Resolve-Path -LiteralPath $Source).Path.TrimEnd('\')
$Library = (Resolve-Path -LiteralPath $Library).Path
$AssetsDir = Join-Path $Library 'assets'
$utf8 = New-Object Text.UTF8Encoding $false
$src = Get-Content (Join-Path $here 'extract-godot-assets.ps1') -Raw -Encoding UTF8
$a = $src.IndexOf('# ---------- phan loai'); $b = $src.IndexOf('# ---------- trang thai thu vien')
Invoke-Expression $src.Substring($a, $b - $a)   # Get-Category, Get-AutoTags, Get-SafeName, Get-Sha, $RULES...

$evName = if ($Event) { $Event } else { Get-SafeName (Split-Path $Source -Leaf) }
$noise = 'ui psd bk all fake file final new copy old bak backup'.Split(' ')
function Get-SrcToks([string]$s) {
  $s = [regex]::Replace($s, '([a-z])([A-Z])', '$1 $2').Normalize([Text.NormalizationForm]::FormD)
  $s = [regex]::Replace($s, '\p{Mn}', '').Replace([string][char]0x111, 'd').ToLower()
  return @($s -split '[^a-z0-9]+' | Where-Object { $_ -and $noise -notcontains $_ -and $_ -notmatch '^v?\d+$' } | Select-Object -Unique)
}

# ---- trang thai hien co ----
$seen = New-Object 'System.Collections.Generic.HashSet[string]'; $names = New-Object 'System.Collections.Generic.HashSet[string]'
Get-ChildItem -LiteralPath $AssetsDir -Directory | ForEach-Object { $cat = $_.Name; Get-ChildItem -LiteralPath $_.FullName -File | ForEach-Object {
  if ($_.Name.EndsWith('.json')) { $m = [regex]::Match([IO.File]::ReadAllText($_.FullName), '"id"\s*:\s*"([0-9a-f]+)"'); if ($m.Success) { [void]$seen.Add($m.Groups[1].Value) } } else { [void]$names.Add("$cat/$($_.Name)") } } }

# ---- 1. anh ----
$imgs = Get-ChildItem -LiteralPath $Source -Recurse -File | Where-Object { $_.Extension -in '.png', '.jpg', '.jpeg' }
$new = @(); $dups = 0; $counts = @{}
foreach ($f in $imgs) {
  $rel = $f.FullName.Substring($Source.Length + 1).Replace('\', '/')
  $bytes = [IO.File]::ReadAllBytes($f.FullName); $id = Get-Sha $bytes
  if ($seen.Contains($id)) { $dups++; continue }; [void]$seen.Add($id)
  try { $im = [System.Drawing.Image]::FromStream((New-Object IO.MemoryStream(, $bytes))); $w = $im.Width; $h = $im.Height; $im.Dispose() } catch { continue }
  $base = Get-SafeName ([IO.Path]::GetFileNameWithoutExtension($f.Name)); $ext = $f.Extension.TrimStart('.').ToLower().Replace('jpeg', 'jpg')
  $isFake = ($rel -match '(^|/)file_fake/' -or $rel -match '(^|/)[^/]*fake[^/]*\.[a-z]+$')
  $logical = "$($Source | Split-Path -Leaf)/$rel"
  $cat = if ($isFake) { 'mockup' } elseif ($base -match '^tuong_') { 'character' } else { Get-Category $logical $w $h }
  $tags = @($evName) + @(if ($isFake) { 'mockup', 'fake' }) + @(Get-AutoTags $logical | Where-Object { $_ -ne 'art' -and $_ -ne $evName })
  $new += [pscustomobject]@{ f = $f; bytes = $bytes; id = $id; base = $base; ext = $ext; cat = $cat; tags = @($tags | Select-Object -Unique); w = $w; h = $h; src = $logical }
  $counts[$cat] = 1 + [int]$counts[$cat]
}
"Anh moi: $($new.Count) | trung bo qua: $dups"; $counts.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { "  {0,-12} {1}" -f $_.Key, $_.Value }

# ---- 2. file goc ----
$psd = @(Get-ChildItem -LiteralPath $Source -Recurse -File | Where-Object { $_.Extension -match '^\.(psd|psb|ai|eps|xcf|kra|clip|sketch|fig|afdesign|afphoto|aseprite|ase|blend|pdn)$' })
"File goc: $($psd.Count) ($([math]::Round(($psd | Measure-Object Length -Sum).Sum / 1MB)) MB)"
$plan = foreach ($p in $psd) {
  $st = Get-SrcToks ([IO.Path]::GetFileNameWithoutExtension($p.Name)); $need = [math]::Min(2, $st.Count)
  $hit = @(); if ($st.Count) { foreach ($n in $new) { $at = Get-SrcToks $n.base; $c = @($st | Where-Object { $at -contains $_ }).Count; if ($c -ge $need -and ($c / $st.Count) -ge 0.6) { $hit += $n } } }
  [pscustomobject]@{ file = $p; hits = $hit }
}
foreach ($x in $plan) { "  {0,-34} -> {1} asset: {2}" -f $x.file.Name, $x.hits.Count, (($x.hits | Select-Object -First 4 | ForEach-Object { $_.base }) -join ', ') }
if ($DryRun) { 'DRY RUN - khong ghi gi.'; return }

# ---- ghi ----
$now = (Get-Date).ToUniversalTime().ToString('o'); $srcRefs = @{}
foreach ($x in $plan) {
  if (-not $x.hits.Count) { continue }
  $dn = (Get-SafeName ([IO.Path]::GetFileNameWithoutExtension($x.file.Name))) + '_' + $x.file.Length.ToString('x')
  $d = Join-Path $Library "sources\$dn"; New-Item -ItemType Directory -Force -Path $d | Out-Null
  $dst = Join-Path $d $x.file.Name; if (-not (Test-Path -LiteralPath $dst) -or (Get-Item -LiteralPath $dst).Length -ne $x.file.Length) { Copy-Item -LiteralPath $x.file.FullName -Destination $dst -Force }
  $ref = [ordered]@{ name = $x.file.Name; path = "sources/$dn/$($x.file.Name)"; size = $x.file.Length }
  foreach ($n in $x.hits) { if (-not $srcRefs.ContainsKey($n.id)) { $srcRefs[$n.id] = @() }; $srcRefs[$n.id] += , $ref }
}
$td = Join-Path $Library '_thumbs'; New-Item -ItemType Directory -Force -Path $td | Out-Null; $added = 0
foreach ($n in $new) {
  $dir = Join-Path $AssetsDir $n.cat; New-Item -ItemType Directory -Force -Path $dir | Out-Null
  $fname = "$($n.base).$($n.ext)"; $k = 2; while ($names.Contains("$($n.cat)/$fname")) { $fname = "$($n.base)_$k.$($n.ext)"; $k++ }; [void]$names.Add("$($n.cat)/$fname")
  [IO.File]::WriteAllBytes((Join-Path $dir $fname), $n.bytes)
  $meta = [ordered]@{ id = $n.id; name = [IO.Path]::GetFileNameWithoutExtension($fname); ext = $n.ext; category = $n.cat; tags = [string[]]$n.tags; w = $n.w; h = $n.h; bytes = $n.bytes.Length; source = $n.src; by = $Author; added = $now }
  if ($srcRefs.ContainsKey($n.id)) { $meta['sources'] = @($srcRefs[$n.id]) }
  [IO.File]::WriteAllText((Join-Path $dir "$fname.json"), ($meta | ConvertTo-Json -Compress -Depth 5), $utf8)
  try { $im = New-Object System.Drawing.Bitmap((Join-Path $dir $fname)); $s = [math]::Min(1.0, 256.0 / [math]::Max($im.Width, $im.Height)); $tw = [math]::Max(1, [int][math]::Round($im.Width * $s)); $th = [math]::Max(1, [int][math]::Round($im.Height * $s))
    $bm = New-Object System.Drawing.Bitmap($tw, $th, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb); $g = [System.Drawing.Graphics]::FromImage($bm); $g.InterpolationMode = 'HighQualityBicubic'; $g.DrawImage($im, 0, 0, $tw, $th); $g.Dispose()
    $bm.Save((Join-Path $td "$($n.id).png"), [System.Drawing.Imaging.ImageFormat]::Png); $bm.Dispose(); $im.Dispose() } catch {}
  $added++
}
if ($new | Where-Object { $_.cat -eq 'mockup' }) {
  $gp = Join-Path $Library 'groups.json'; $gj = if (Test-Path $gp) { [IO.File]::ReadAllText($gp, $utf8) | ConvertFrom-Json } else { [pscustomobject]@{ labels = [pscustomobject]@{}; hidden = @() } }
  if (-not $gj.labels.PSObject.Properties['mockup']) { $gj.labels | Add-Member -NotePropertyName mockup -NotePropertyValue ([pscustomobject]@{ vi = ('M' + [char]0xE0 + 'n h' + [char]0xEC + 'nh m' + [char]0x1EAB + 'u (fake)'); en = 'Screen mockups' }) }
  [IO.File]::WriteAllText($gp, ($gj | ConvertTo-Json -Depth 6), $utf8)
}
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here 'tag-colors.ps1') -Library $Library | Out-Null
[IO.File]::WriteAllText((Join-Path $Library '_activity.json'), ('{"t":"' + $now + '","by":"' + $Author + '","mid":"script","n":' + $added + '}'), $utf8)
"XONG: them $added asset, ghep file goc cho $($srcRefs.Count) asset."
