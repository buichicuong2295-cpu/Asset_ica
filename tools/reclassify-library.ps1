# Quet lai toan bo thu vien va xep lai nhom theo quy tac phan loai MOI NHAT trong extract-godot-assets.ps1.
# - Mac dinh chi CHAY THU (khong di chuyen gi). Them -Apply de di chuyen that.
# - Khong dong vao asset ma nguoi dung da sua tay (file .json duoc ghi sau dot trich xuat) va khong dong vao nhom tu tao.
# - Moi lan -Apply ghi log _reclass_<gio>.csv trong thu vien; dung -Undo <file log> de hoan tac.
param(
  [string]$Library = (Join-Path (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)) 'library'),
  [switch]$Apply,
  [string]$Undo,
  [string]$Report
)
$ErrorActionPreference = 'Stop'
$root = Join-Path $Library 'assets'
$utf8 = New-Object Text.UTF8Encoding $false

function Move-Asset($fromCat, $toCat, $base, $jsonText) {
  $s = Join-Path $root $fromCat; $d = Join-Path $root $toCat
  if (-not (Test-Path $d)) { New-Item -ItemType Directory $d | Out-Null }
  $dst = $base; $k = 2
  while (Test-Path (Join-Path $d $dst)) { $dst = [IO.Path]::GetFileNameWithoutExtension($base) + "_$k" + [IO.Path]::GetExtension($base); $k++ }
  Move-Item (Join-Path $s $base) (Join-Path $d $dst)
  [IO.File]::WriteAllText((Join-Path $d ($dst + '.json')), ($jsonText -replace '"category":\s*"[^"]*"', ('"category": "' + $toCat + '"')), $utf8)
  Remove-Item (Join-Path $s ($base + '.json'))
  return $dst
}

if ($Undo) {
  $rows = Import-Csv $Undo -Encoding UTF8; $n = 0
  foreach ($r in $rows) {
    $jp = Join-Path (Join-Path $root $r.to) ($r.newfile + '.json'); if (-not (Test-Path $jp)) { continue }
    [void](Move-Asset $r.to $r.from $r.newfile (Get-Content $jp -Raw -Encoding UTF8)); $n++
  }
  "Da hoan tac $n asset tu $Undo"; return
}

# nap ham phan loai tu script trich xuat de luon dong bo
$src = Get-Content (Join-Path $PSScriptRoot 'extract-godot-assets.ps1') -Raw -Encoding UTF8
$a = $src.IndexOf('# ---------- phan loai'); $b = $src.IndexOf('function Get-AutoTags')
Invoke-Expression $src.Substring($a, $b - $a)

# Luat bo sung theo hinh dang/kich thuoc (ap dung SAU khi phan loai theo ten):
function Refine([string]$cat, [int]$w, [int]$h) {
  $mx = [math]::Max($w, $h); $mn = [math]::Max(1, [math]::Min($w, $h))
  if ($cat -in 'character', 'icon', 'item', 'other' -and ($mx / $mn) -ge 8) { return 'ui' }                 # thanh mong / day / vach ngan (hp, divider, chain...) la UI
  # (button lon van la button: nut cua hang 2000px khong phai banner)                                           # "button" kho 2000px la banner cua hang
  if ($cat -in 'character', 'icon', 'item' -and $mx -ge 900 -and ($mx / $mn) -lt 3 -and $script:curName -notmatch '_\d{3,5}$') { return 'illustration' }   # anh >=900px la tranh minh hoa/skin (tru khung hinh animation, nen "other" de nguoi dung duyet)
  return $cat
}
$BUILTIN ='ui', 'background', 'icon', 'item', 'button', 'banner', 'character', 'title_text', 'text', 'number', 'vfx', 'other'
$files = Get-ChildItem $root -Recurse -Filter *.json -File
$times = $files | ForEach-Object { $_.LastWriteTime } | Sort-Object
$protect = $times[[int]($times.Count * 0.95)].AddMinutes(2)   # sau moc nay = nguoi dung/cong cu da sua tay -> khong dong vao
"Thu vien: $($files.Count) asset. Bao ve cac asset sua sau $protect"

$plan = @(); $protected = 0; $custom = 0; $susp = @()
foreach ($f in $files) {
  $cat = $f.Directory.Name
  if ($cat -notin $BUILTIN) { $custom++; continue }
  if ($f.LastWriteTime -gt $protect) { $protected++; continue }
  $j = Get-Content $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
  if (-not $j.source) { continue }
  $logical = $j.source -replace '\.tres$', ''
  $script:curName = $j.name
  $new = Refine (Get-Category $logical ([int]$j.w) ([int]$j.h)) ([int]$j.w) ([int]$j.h)
  $base = $f.Name.Substring(0, $f.Name.Length - 5)
  if ($new -ne $cat) { $plan += [pscustomobject]@{ file = $base; from = $cat; to = $new; w = $j.w; h = $j.h; source = $j.source; newfile = '' } }
  # nghi ngo (chi bao cao, khong tu chuyen)
  $m = [math]::Max([int]$j.w, [int]$j.h); $flag = $null
  if ($new -eq 'character' -and $m -ge 1000) { $flag = 'character qua lon (tranh minh hoa?)' }
  elseif ($new -eq 'icon' -and $m -gt 256) { $flag = 'icon qua lon' }
  elseif ($new -eq 'background' -and $m -lt 300) { $flag = 'background qua nho' }
  elseif ($new -eq 'button' -and $m -gt 700) { $flag = 'button qua lon' }
  if ($flag) { $susp += [pscustomobject]@{ file = $base; group = $new; w = $j.w; h = $j.h; why = $flag; source = $j.source } }
}
"Khong dong vao: $protected asset da sua tay, $custom asset trong nhom tu tao."
"De xuat chuyen: $($plan.Count) asset"
$plan | Group-Object { "$($_.from) -> $($_.to)" } | Sort-Object Count -Descending | ForEach-Object { "  {0,-28} {1}" -f $_.Name, $_.Count }
if ($Report) { $plan | Export-Csv (Join-Path $Report 'reclass_plan.csv') -NoTypeInformation -Encoding UTF8; $susp | Export-Csv (Join-Path $Report 'suspicious.csv') -NoTypeInformation -Encoding UTF8; "Da ghi bao cao vao $Report" }
"Nghi ngo can duyet tay: $($susp.Count)"

if ($Apply -and $plan.Count) {
  $log = Join-Path $Library ("_reclass_" + (Get-Date -Format 'yyyyMMdd_HHmmss') + '.csv'); $n = 0
  foreach ($p in $plan) {
    $jp = Join-Path (Join-Path $root $p.from) ($p.file + '.json'); if (-not (Test-Path $jp)) { continue }
    $p.newfile = Move-Asset $p.from $p.to $p.file (Get-Content $jp -Raw -Encoding UTF8); $n++
  }
  $plan | Where-Object { $_.newfile } | Export-Csv $log -NoTypeInformation -Encoding UTF8
  if ($plan | Where-Object { $_.to -eq 'illustration' }) {   # dat ten hien thi VI/EN cho nhom moi (luu chung trong groups.json)
    $gp = Join-Path $Library 'groups.json'; $g = if (Test-Path $gp) { Get-Content $gp -Raw -Encoding UTF8 | ConvertFrom-Json } else { [pscustomobject]@{ labels = [pscustomobject]@{}; hidden = @() } }
    if (-not $g.labels.PSObject.Properties['illustration']) { $g.labels | Add-Member -NotePropertyName illustration -NotePropertyValue ([pscustomobject]@{ vi = ('Tranh minh h' + [char]0x1ECD + 'a'); en = 'Illustrations' }) }
    [IO.File]::WriteAllText($gp, ($g | ConvertTo-Json -Depth 6), $utf8)
  }
  "Da chuyen $n asset. Log hoan tac: $log  (chay: .\reclassify-library.ps1 -Undo `"$log`")"
  # cache trinh duyet cua moi nguoi se tu cap nhat o lan Lam moi tiep theo; bao cho cac may khac
  [IO.File]::WriteAllText((Join-Path $Library '_activity.json'), ('{"t":"' + (Get-Date).ToUniversalTime().ToString('o') + '","by":"script","mid":"script","n":0}'), $utf8)
}
