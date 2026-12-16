<#
  Cat asset tu project Godot vao thu vien Asset Library (khong can mo game).
  - Doc cac file .tres kieu AtlasTexture: lay ten sprite + vung cat (region) tu chinh project.
  - Anh le (khong nam trong sheet nao) duoc copy nguyen ban.
  - Phan loai tu dong, bo qua anh trung noi dung, co the chay lai (chi them cai moi).

  Vi du:
    .\extract-godot-assets.ps1 -Project E:\Prototye_ICA\ica_client_gd -DryRun     # chi dem, khong ghi
    .\extract-godot-assets.ps1 -Project E:\Prototye_ICA\ica_client_gd -Author vantt
#>
param(
  [Parameter(Mandatory)][string]$Project,
  [string]$Library = '',
  [string]$Author = 'extract-tool',
  [switch]$DryRun,
  [switch]$NoThumbs
)
$ErrorActionPreference = 'Stop'
if (-not $Library) { $Library = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) '..\library' }
Add-Type -AssemblyName System.Drawing
$Project = (Resolve-Path -LiteralPath $Project).Path.TrimEnd('\')
if (-not (Test-Path -LiteralPath $Library)) { New-Item -ItemType Directory -Path $Library | Out-Null }
$Library = (Resolve-Path -LiteralPath $Library).Path
$AssetsDir = Join-Path $Library 'assets'

# ---------- phan loai (giong het quy tac trong app/index.html) ----------
$RULES = [ordered]@{
  number     = 'num number digit digits score'
  title_text = 'title heading headline tieude'
  text       = 'font text txt label letter chu'
  button     = 'btn button nut'
  banner     = 'banner ribbon header poster'
  background = 'bg background backdrop wallpaper scene nen sky'
  icon       = 'icon icons ico ic emoticon emo sticker avatar ava logo'
  vfx        = 'vfx fx effect particle glow spark flare smoke explosion trail electric aura light shine firework fireworks'
  ui         = 'ui panel popup dialog window hud slot bar frame border menu tab toggle slider checkbox gui container board bubble box arrow line milestone tut tooltip editbox progress progressbar shadow checked highlight'
  item       = 'item xu gem coin potion weapon gun bullet skin equip chest relic loot crystal key card gold diamond token ticket wings wing'
  character  = 'char character hero monster enemy npc boss player unit mob fish shark toad'
}
$RULEWORDS = @{}; foreach ($k in $RULES.Keys) { $RULEWORDS[$k] = $RULES[$k].Split(' ') }
$NOISE = New-Object 'System.Collections.Generic.HashSet[string]'
'assets texture textures sheet sheets frames common markets images image res scenes'.Split(' ') | ForEach-Object { [void]$NOISE.Add($_) }

function Get-Tokens([string]$s) {
  $t = ([regex]::Replace($s, '([a-z])([A-Z])', '$1 $2')).ToLower() -split '[^a-z0-9]+'
  return @($t | Where-Object { $_ })
}
function Test-Hit($toks, $words) {
  foreach ($t in $toks) { foreach ($w in $words) {
    if ($t -ceq $w) { return $true }
    if ($t.StartsWith($w, [StringComparison]::Ordinal)) {
      if (($t.Substring($w.Length) -match '^\d+$') -or $w.Length -ge 4) { return $true }
    }
  } }
  return $false
}
function Get-Category([string]$logical, [int]$w, [int]$h) {
  $i = $logical.LastIndexOf('/')
  $file = Get-Tokens (($logical.Substring($i + 1)) -replace '\.[^.]+$', '')
  $dirs = @(Get-Tokens $logical.Substring(0, $i + 1) | Where-Object { -not $NOISE.Contains($_) })
  $smallBg = $false
  foreach ($pass in 0, 1) { $set = if ($pass -eq 0) { $file } else { $dirs }; foreach ($c in $RULES.Keys) {
    if (-not (Test-Hit $set $RULEWORDS[$c])) { continue }
    # "bg" nho (thanh/khung) khong phai background that -> bo qua, xet rule sau
    if ($c -eq 'background' -and ($w * $h) -lt 120000 -and ($w -lt 300 -or $h -lt 300)) { $smallBg = $true; continue }
    # "avatar/ava" chi la tu yeu: neu ten file con co tu UI (frame, popup, board, bar...) va khong co tu icon that thi la UI
    if ($c -eq 'icon' -and $pass -eq 0 -and -not (Test-Hit $file @('icon', 'icons', 'ico', 'ic', 'emoticon', 'emo', 'sticker', 'logo')) -and (Test-Hit $file $RULEWORDS['ui'])) { return 'ui' }
    # nhan vat that khong the nho <=64px (sao, orb, hat...) ; "boss" nam trong thu muc hieu ung -> vfx
    if ($c -eq 'character' -and $w -le 64 -and $h -le 64) { if (Test-Hit $dirs $RULEWORDS['vfx']) { return 'vfx' } else { return 'icon' } }
    if ($c -eq 'character' -and $pass -eq 0 -and (Test-Hit $dirs @('particle', 'particles', 'effect', 'fx', 'vfx'))) { return 'vfx' }
    # "number" kem box/frame/icon/btn... la UI chu khong phai chu so
    if ($c -eq 'number' -and $pass -eq 0) { foreach ($c2 in 'button', 'icon', 'ui', 'vfx') { if (Test-Hit $file $RULEWORDS[$c2]) { return $c2 } } }
    return $c
  } }
  if ($smallBg) { return 'ui' }
  if ($logical -match '_\d{3,5}\.[^./]+$|_\d{3,5}$') { return 'character' }   # chuoi frame animation
  if ($w -ge 900 -and $h -ge 500 -and (([math]::Abs($w - $h) / [math]::Max($w, $h)) -gt 0.25)) { return 'background' }   # anh vuong lon thuong la sprite, khong phai nen
  if ($h -gt 0 -and ($w / $h) -ge 4 -and $w -ge 200) { return 'banner' }
  if ($w -le 128 -and $h -le 128) { return 'icon' }
  return 'other'
}
function Get-AutoTags([string]$logical) {
  $i = $logical.LastIndexOf('/')
  $t = @(Get-Tokens $logical.Substring(0, $i + 1) | Where-Object { $_.Length -gt 1 -and $_ -notmatch '^\d+$' -and -not $NOISE.Contains($_) } | Select-Object -Unique)
  if ($t.Count -gt 3) { $t = $t[($t.Count - 3)..($t.Count - 1)] }
  return $t
}
function Get-SafeName([string]$s) {
  $n = $s.Normalize([Text.NormalizationForm]::FormD)
  $sb = New-Object Text.StringBuilder
  foreach ($c in $n.ToCharArray()) { if ([Globalization.CharUnicodeInfo]::GetUnicodeCategory($c) -ne [Globalization.UnicodeCategory]::NonSpacingMark) { [void]$sb.Append($c) } }
  $n = $sb.ToString().Replace([string][char]0x111, 'd').Replace([string][char]0x110, 'D')
  $n = [regex]::Replace($n, '[^A-Za-z0-9_\-.]+', '_').Trim('_', '.').ToLower()
  if ($n) { return $n } else { return 'asset' }
}
function Get-Sha([byte[]]$b) {
  $sha = [Security.Cryptography.SHA1]::Create()
  return (($sha.ComputeHash($b) | ForEach-Object { $_.ToString('x2') }) -join '').Substring(0, 20)
}

# ---------- trang thai thu vien (cho phep chay lai) ----------
$seen = New-Object 'System.Collections.Generic.HashSet[string]'
$names = New-Object 'System.Collections.Generic.HashSet[string]'
$counts = @{}; $dups = 0; $added = 0; $badRegion = 0; $missingAtlas = 0; $skippedType = 0
$madeDirs = @{}
$utf8 = New-Object Text.UTF8Encoding $false
if (Test-Path -LiteralPath $AssetsDir) {
  Get-ChildItem -LiteralPath $AssetsDir -Directory | ForEach-Object {
    $cat = $_.Name
    Get-ChildItem -LiteralPath $_.FullName -File | ForEach-Object {
      if ($_.Name.EndsWith('.json')) {
        $m = [regex]::Match([IO.File]::ReadAllText($_.FullName), '"id"\s*:\s*"([0-9a-f]+)"'); if ($m.Success) { [void]$seen.Add($m.Groups[1].Value) }
      } else { [void]$names.Add("$cat/$($_.Name)") }
    }
  }
}

function Add-Asset([byte[]]$bytes, [string]$name, [string]$ext, [string]$cat, $tags, [int]$w, [int]$h, [string]$source) {
  $script:counts[$cat] = 1 + [int]$script:counts[$cat]
  if ($DryRun) { $script:added++; return }
  $id = Get-Sha $bytes
  if ($script:seen.Contains($id)) { $script:dups++; $script:counts[$cat]--; return }
  [void]$script:seen.Add($id)
  $fname = "$name.$ext"; $n = 2
  while ($script:names.Contains("$cat/$fname")) { $fname = "${name}_$n.$ext"; $n++ }
  [void]$script:names.Add("$cat/$fname")
  $dir = Join-Path $AssetsDir $cat
  if (-not $script:madeDirs.ContainsKey($cat)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null; $script:madeDirs[$cat] = 1 }
  [IO.File]::WriteAllBytes((Join-Path $dir $fname), $bytes)
  $meta = [ordered]@{ id = $id; name = [IO.Path]::GetFileNameWithoutExtension($fname); ext = $ext; category = $cat; tags = [string[]]@($tags); w = $w; h = $h; bytes = $bytes.Length; source = $source; by = $Author; added = (Get-Date).ToUniversalTime().ToString('o') }
  [IO.File]::WriteAllText((Join-Path $dir "$fname.json"), ($meta | ConvertTo-Json -Compress -Depth 4), $utf8)
  $script:added++
}

# ---------- 1. gom file ----------
Write-Host "Quet project: $Project"
$skipRe = '(^|/)(\.godot|\.git|\.build|\.import|\.claude|bug|tests|docs|ios|node_modules|spine)(/|$)'
$all = Get-ChildItem -LiteralPath $Project -Recurse -File | Where-Object { $_.Extension -in '.tres', '.png', '.jpg', '.jpeg' }
$files = foreach ($f in $all) { $rel = $f.FullName.Substring($Project.Length + 1).Replace('\', '/'); if ($rel -notmatch $skipRe) { [pscustomobject]@{ Full = $f.FullName; Rel = $rel; Ext = $f.Extension.ToLower() } } }
Write-Host ("Tim thay {0} file (tres + anh)" -f @($files).Count)

# ---------- 2. doc .tres AtlasTexture ----------
$regions = New-Object 'System.Collections.Generic.List[object]'
$sheetSet = New-Object 'System.Collections.Generic.HashSet[string]'
$reRes = [regex]'\[ext_resource[^\]]*?path="res://([^"]+)"'
$reReg = [regex]'region\s*=\s*Rect2\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\)'
foreach ($f in ($files | Where-Object { $_.Ext -eq '.tres' })) {
  $txt = [IO.File]::ReadAllText($f.Full)
  if ($txt -notmatch 'type="AtlasTexture"') { $skippedType++; continue }
  $a = $reRes.Match($txt); $r = $reReg.Match($txt)
  if (-not $a.Success -or -not $r.Success) { $badRegion++; continue }
  $inv = [Globalization.CultureInfo]::InvariantCulture
  $regions.Add([pscustomobject]@{ Atlas = $a.Groups[1].Value; Tres = $f.Rel
    X = [int][math]::Round([double]::Parse($r.Groups[1].Value, $inv)); Y = [int][math]::Round([double]::Parse($r.Groups[2].Value, $inv))
    W = [int][math]::Round([double]::Parse($r.Groups[3].Value, $inv)); H = [int][math]::Round([double]::Parse($r.Groups[4].Value, $inv)) })
  [void]$sheetSet.Add($a.Groups[1].Value.ToLower())
}
Write-Host ("AtlasTexture: {0} vung cat, {1} sheet" -f $regions.Count, $sheetSet.Count)

# ---------- 3. cat tung vung ----------
$done = 0
foreach ($g in ($regions | Group-Object Atlas)) {
  $ap = Join-Path $Project $g.Name.Replace('/', '\')
  if (-not (Test-Path -LiteralPath $ap)) { $missingAtlas += $g.Count; continue }
  $img = $null; $ms = $null
  if (-not $DryRun) { $ms = New-Object IO.MemoryStream(, [IO.File]::ReadAllBytes($ap)); $img = New-Object System.Drawing.Bitmap($ms) }
  $sheetTag = Get-SafeName ([IO.Path]::GetFileNameWithoutExtension($g.Name))
  foreach ($r in $g.Group) {
    $done++; if ($done % 500 -eq 0) { Write-Host "  ... $done/$($regions.Count)" }
    $x0 = [math]::Max(0, $r.X); $y0 = [math]::Max(0, $r.Y)
    $x1 = $r.X + $r.W; $y1 = $r.Y + $r.H
    if ($img) { $x1 = [math]::Min($img.Width, $x1); $y1 = [math]::Min($img.Height, $y1) }
    $cw = $x1 - $x0; $ch = $y1 - $y0
    if ($cw -le 0 -or $ch -le 0) { $badRegion++; continue }
    $base = ($r.Tres.Substring($r.Tres.LastIndexOf('/') + 1)) -replace '\.tres$', '' -replace '\.png$', ''
    $logical = ($r.Tres -replace '\.tres$', '')
    $cat = Get-Category $logical $cw $ch
    $tags = @(Get-AutoTags $logical) + $sheetTag
    if ($base -match '_\d{3,5}$') { $tags += 'anim' }
    $bytes = $null
    if ($img) {
      $crop = $img.Clone((New-Object System.Drawing.Rectangle($x0, $y0, $cw, $ch)), [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
      $o = New-Object IO.MemoryStream; $crop.Save($o, [System.Drawing.Imaging.ImageFormat]::Png); $bytes = $o.ToArray(); $o.Dispose(); $crop.Dispose()
    }
    Add-Asset $bytes (Get-SafeName $base) 'png' $cat ($tags | Select-Object -Unique) $cw $ch $r.Tres
  }
  if ($img) { $img.Dispose(); $ms.Dispose() }
}

# ---------- 4. anh le (khong thuoc sheet) ----------
$loose = 0
foreach ($f in ($files | Where-Object { $_.Ext -ne '.tres' -and -not $sheetSet.Contains($_.Rel.ToLower()) })) {
  $loose++
  $bytes = if ($DryRun) { $null } else { [IO.File]::ReadAllBytes($f.Full) }
  $w = 0; $h = 0
  if ($f.Ext -eq '.png') {
    $fs = [IO.File]::OpenRead($f.Full); try { $hd = New-Object byte[] 24; [void]$fs.Read($hd, 0, 24); $w = ($hd[16] * 16777216) + ($hd[17] * 65536) + ($hd[18] * 256) + $hd[19]; $h = ($hd[20] * 16777216) + ($hd[21] * 65536) + ($hd[22] * 256) + $hd[23] } finally { $fs.Dispose() }
  } else { try { $im = [System.Drawing.Image]::FromFile($f.Full); $w = $im.Width; $h = $im.Height; $im.Dispose() } catch { $skippedType++; continue } }
  $logical = $f.Rel
  $cat = Get-Category $logical $w $h
  $base = [IO.Path]::GetFileNameWithoutExtension($f.Rel)
  $ext = $f.Ext.TrimStart('.').Replace('jpeg', 'jpg')
  Add-Asset $bytes (Get-SafeName $base) $ext $cat @(Get-AutoTags $logical) $w $h $f.Rel
}

# ---------- 5. tao thumbnail (de tool chi DOC tu thu vien dung chung, khong ghi len Drive) ----------
$thumbMade = 0
if (-not $DryRun -and -not $NoThumbs) {
  $td = Join-Path $Library '_thumbs'; New-Item -ItemType Directory -Force -Path $td | Out-Null
  Write-Host 'Tao thumbnail con thieu...'
  foreach ($j in (Get-ChildItem -LiteralPath $AssetsDir -Recurse -Filter *.json)) {
    $id = [regex]::Match([IO.File]::ReadAllText($j.FullName), '"id"\s*:\s*"([0-9a-f]+)"').Groups[1].Value
    $tp = Join-Path $td "$id.png"
    if (-not $id -or (Test-Path -LiteralPath $tp)) { continue }
    try {
      $src = New-Object System.Drawing.Bitmap($j.FullName.Substring(0, $j.FullName.Length - 5))
      $s = [math]::Min(1.0, 256.0 / [math]::Max($src.Width, $src.Height))
      $tw = [math]::Max(1, [int][math]::Round($src.Width * $s)); $th = [math]::Max(1, [int][math]::Round($src.Height * $s))
      $dst = New-Object System.Drawing.Bitmap($tw, $th, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
      $gr = [System.Drawing.Graphics]::FromImage($dst); $gr.InterpolationMode = 'HighQualityBicubic'; $gr.DrawImage($src, 0, 0, $tw, $th); $gr.Dispose()
      $dst.Save($tp, [System.Drawing.Imaging.ImageFormat]::Png); $dst.Dispose(); $src.Dispose(); $thumbMade++
    } catch { }
  }
  Write-Host "Thumbnail moi: $thumbMade"
}

if (-not $DryRun -and -not $NoThumbs) {   # 6. do mau chu dao (de tim theo mau)
  & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'tag-colors.ps1') -Library $Library
}

Write-Host ''
Write-Host ('=== {0} ===' -f $(if ($DryRun) { 'DRY RUN (khong ghi file)' } else { 'XONG' }))
Write-Host ("Them moi: {0} | trung bo qua: {1} | anh le: {2} | vung loi: {3} | sheet thieu: {4} | bo qua kieu khac: {5}" -f $added, $dups, $loose, $badRegion, $missingAtlas, $skippedType)
$counts.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { Write-Host ("  {0,-12} {1}" -f $_.Key, $_.Value) }
Write-Host "Thu vien: $Library"
