# Ban TEST giong het ban deploy: chay dung server\server.js (Node) + dung app\index.html, nhung du lieu la mot thu muc mau rieng (test_data).
# Sua/xoa thoai mai trong ban test, khong anh huong thu vien that va khong anh huong ban tren link.
param([int]$Port = 8810, [string]$Data = (Join-Path (Split-Path $PSScriptRoot -Parent | Split-Path -Parent) 'test_data'), [int]$PerGroup = 25, [switch]$Reset, [switch]$NoOpen)
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$lib = Join-Path $root 'library'
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
if (-not (Get-Command node -ErrorAction SilentlyContinue)) { Write-Host 'Chua cai Node.js (bao ban Claude cai giup, hoac tai ban LTS tai nodejs.org).' -ForegroundColor Red; exit 1 }
if ($Reset -and (Test-Path $Data)) { Remove-Item $Data -Recurse -Force }
if (-not (Test-Path (Join-Path $Data '_ready'))) {
  if (Test-Path $Data) { Remove-Item $Data -Recurse -Force }
  Write-Host "Tao du lieu mau trong $Data (moi nhom $PerGroup asset tu thu vien that, chi DOC thu vien that)..."
  New-Item -ItemType Directory -Force (Join-Path $Data '_thumbs') | Out-Null
  if (Test-Path (Join-Path $lib 'groups.json')) { Copy-Item (Join-Path $lib 'groups.json') $Data }
  foreach ($cd in Get-ChildItem (Join-Path $lib 'assets') -Directory) {
    $o = Join-Path $Data "assets\$($cd.Name)"; New-Item -ItemType Directory -Force $o | Out-Null
    $js = @(Get-ChildItem $cd.FullName -Filter *.json -File); if (-not $js.Count) { continue }
    foreach ($jf in ($js | Get-Random -Count ([Math]::Min($PerGroup, $js.Count)))) {
      $img = $jf.FullName.Substring(0, $jf.FullName.Length - 5); if (-not (Test-Path -LiteralPath $img)) { continue }
      Copy-Item -LiteralPath $img, $jf.FullName -Destination $o
      $id = [regex]::Match([IO.File]::ReadAllText($jf.FullName), '"id"\s*:\s*"([0-9a-f]+)"').Groups[1].Value
      $th = Join-Path $lib "_thumbs\$id.png"; if ($id -and (Test-Path $th)) { Copy-Item $th (Join-Path $Data '_thumbs') }
    }
  }
  Set-Content (Join-Path $Data '_ready') 'ok'
}
$env:PORT = "$Port"; $env:DATA_DIR = $Data
Write-Host "BAN TEST: http://localhost:$Port/   (du lieu: $Data)  -  dong cua so nay de tat." -ForegroundColor Green
if (-not $NoOpen) { Start-Process "http://localhost:$Port/" }
node (Join-Path $root 'server\server.js')
