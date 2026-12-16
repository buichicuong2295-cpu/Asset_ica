# Don asset: dua cac "frame animation / manh cat tu Spine" ra khoi thu vien (vao _trash, khoi phuc duoc, tu xoa sau 30 ngay).
# Mac dinh chi XEM TRUOC (dry-run). Them -Apply de thuc hien, -Undo <file csv> de hoan tac.
# Quy tac (chi nhung gi chac chan):
#   1. prophecy_ribbon_*        : cac manh ribbon cua hieu ung (theo yeu cau)
#   2. chuoi frame animation    : ten dang  <ten>_00000, <ten>_00001...  (>=2 so 0 dau) va co tu 3 frame tro len trong cung thu muc nguon
# KHONG dong den: ten co ID so (room_button_skill_10000...), chuoi chi co 1-2 frame, asset co "_1/_2" ban the.
param([string]$Library = 'E:\tool_asset_game\library', [switch]$Apply, [string]$Undo, [string]$Report = $PSScriptRoot)
$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding($false)
$assets = Join-Path $Library 'assets'; $trash = Join-Path $Library '_trash'

if ($Undo) {
  $rows = Import-Csv $Undo; $n = 0
  foreach ($r in $rows) {
    $tf = Join-Path $trash $r.trashName; $tj = $tf + '.json'
    if (-not (Test-Path -LiteralPath $tf)) { continue }
    $dir = Join-Path $assets $r.cat; New-Item -ItemType Directory -Force $dir | Out-Null
    $dst = Join-Path $dir $r.file; if (Test-Path -LiteralPath $dst) { continue }
    Move-Item -LiteralPath $tf -Destination $dst
    $j = [IO.File]::ReadAllText($tj, $utf8) -replace '(?m)^\s*"trashedAt":[^\r\n]*\r?\n', '' -replace '(?m)^\s*"trashedBy":[^\r\n]*\r?\n', ''
    [IO.File]::WriteAllText($dst + '.json', $j, $utf8); Remove-Item -LiteralPath $tj -Force; $n++
  }
  "Da khoi phuc $n asset."; return
}

$items = New-Object System.Collections.Generic.List[object]
foreach ($jf in Get-ChildItem $assets -Recurse -Filter *.json -File) {
  try { $j = [IO.File]::ReadAllText($jf.FullName, $utf8) | ConvertFrom-Json } catch { continue }
  $file = $jf.Name.Substring(0, $jf.Name.Length - 5)
  if (-not (Test-Path -LiteralPath (Join-Path $jf.DirectoryName $file))) { continue }
  $items.Add([pscustomobject]@{ cat = $jf.Directory.Name; file = $file; name = [string]$j.name; src = [string]$j.source; dir = $jf.DirectoryName })
}
$hit = @{}
foreach ($it in $items) { if ($it.name -like 'prophecy_ribbon_*') { $hit[$it.cat + '/' + $it.file] = @($it, 'prophecy_ribbon') } }
# >=3 so 0 o dau: _00000, _00013 (khong dinh _006, _001, _10000)
$seq = foreach ($it in $items) { $m = [regex]::Match($it.name, '^(.+?)_0{3,}\d*$'); if ($m.Success) { [pscustomobject]@{ it = $it; prefix = $m.Groups[1].Value; key = (($it.src -replace '/[^/]*$', '') + '|' + $m.Groups[1].Value) } } }
foreach ($g in ($seq | group key)) {
  if ($g.Count -ge 3) { foreach ($s in $g.Group) { $it = $s.it; $k = $it.cat + '/' + $it.file; if (-not $hit.ContainsKey($k)) { $hit[$k] = @($it, ('frames:' + $s.prefix)) } } }
}
$list = $hit.Values | sort { $_[0].cat }, { $_[0].file }
"Tong asset: $($items.Count);  se don: $($list.Count)"
$list | group { $_[1] -replace '^frames:.*', 'frames' } | % { "  {0}: {1}" -f $_.Name, $_.Count }
$list | group { $_[0].cat } | sort Count -desc | % { "  nhom {0}: {1}" -f $_.Name, $_.Count }
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'; $csv = Join-Path $Report "_cleanup_$stamp.csv"
if (-not $Apply) {
  $list | % { [pscustomobject]@{ cat = $_[0].cat; file = $_[0].file; rule = $_[1]; src = $_[0].src } } | Export-Csv (Join-Path $Report "_cleanup_preview.csv") -NoTypeInformation -Encoding UTF8
  "(Xem truoc - chua xoa gi. Danh sach: $(Join-Path $Report '_cleanup_preview.csv'))"; return
}
New-Item -ItemType Directory -Force $trash | Out-Null
$now = [DateTimeOffset]::UtcNow; $ms = $now.ToUnixTimeMilliseconds(); $iso = $now.ToString('o'); $log = New-Object System.Collections.Generic.List[object]; $i = 0
foreach ($e in $list) {
  $it = $e[0]; $src = Join-Path $it.dir $it.file; $tn = "$($ms + $i)_$($it.file)"; $i++
  $js = [IO.File]::ReadAllText($src + '.json', $utf8)
  $js = [regex]::Replace($js, '^\s*\{', "{`n `"trashedAt`": `"$iso`",`n `"trashedBy`": `"cleanup`",", 1)
  [IO.File]::WriteAllText((Join-Path $trash ($tn + '.json')), $js, $utf8)
  Move-Item -LiteralPath $src -Destination (Join-Path $trash $tn); Remove-Item -LiteralPath ($src + '.json') -Force
  $log.Add([pscustomobject]@{ cat = $it.cat; file = $it.file; trashName = $tn; rule = $e[1] })
}
$log | Export-Csv $csv -NoTypeInformation -Encoding UTF8
[IO.File]::WriteAllText((Join-Path $Library '_activity.json'), ('{"t":"' + $iso + '","by":"cleanup","mid":"cleanup","n":0}'), $utf8)
"Da dua $($log.Count) asset vao _trash. Nhat ky hoan tac: $csv"
