# May chu GIA LAP (chi de thu tren may dev): cung API voi server\server.js nhung viet bang PowerShell.
param([int]$Port = 8801, [Parameter(Mandatory)][string]$Data, [switch]$ReadOnly, [string]$Page = 'E:\tool_asset_game\app\index.html')
$ErrorActionPreference = 'Continue'
$Data = [IO.Path]::GetFullPath($Data); New-Item -ItemType Directory -Force $Data | Out-Null
$Page = (Resolve-Path $Page).Path
$mime = @{ '.png' = 'image/png'; '.jpg' = 'image/jpeg'; '.json' = 'application/json; charset=utf-8'; '.webp' = 'image/webp' }
$l = New-Object System.Net.HttpListener; $l.Prefixes.Add("http://localhost:$Port/"); $l.Start()
function Resolve-Rel([string]$rel) {
  $rel = [Uri]::UnescapeDataString($rel).Replace('\', '/'); $parts = $rel.Split('/') | Where-Object { $_ }
  if ($parts -contains '..' -or $parts -contains '.') { return $null }
  $full = [IO.Path]::GetFullPath((Join-Path $Data ($parts -join '\')))
  if ($full -ne $Data -and -not $full.StartsWith($Data + '\')) { return $null }
  return [pscustomobject]@{ Full = $full; Rel = ($parts -join '/') }
}
function Send($c, [int]$code, $body, [string]$type = 'text/plain') {
  $c.Response.StatusCode = $code; $c.Response.ContentType = $type; $c.Response.Headers.Add('Cache-Control', 'no-cache')
  if ($null -ne $body) { $b = if ($body -is [byte[]]) { $body } else { [Text.Encoding]::UTF8.GetBytes([string]$body) }; $c.Response.ContentLength64 = $b.Length; $c.Response.OutputStream.Write($b, 0, $b.Length) }
}
function SendJson($c, [int]$code, $obj) { Send $c $code ($obj | ConvertTo-Json -Compress -Depth 8) 'application/json; charset=utf-8' }
while ($l.IsListening) {
  $c = $null
  try {
    $c = $l.GetContext(); $req = $c.Request; $p = $req.Url.AbsolutePath; $m = $req.HttpMethod
    if ($p -eq '/' -or $p -eq '/index.html') { Send $c 200 ([IO.File]::ReadAllBytes($Page)) 'text/html; charset=utf-8' }
    elseif ($p -eq '/api/ping') { SendJson $c 200 @{ storage = $true; name = 'mock' } }
    elseif ($p -eq '/api/index') {
      $out = New-Object System.Collections.Generic.List[string]; $root = Join-Path $Data 'assets'
      if (Test-Path $root) { foreach ($cd in Get-ChildItem $root -Directory) { foreach ($f in Get-ChildItem $cd.FullName -Filter *.json -File) { $out.Add('{"c":"' + $cd.Name + '","f":"' + $f.Name.Substring(0, $f.Name.Length - 5) + '","m":' + [IO.File]::ReadAllText($f.FullName) + '}') } } }
      Send $c 200 ('[' + ($out -join ',') + ']') 'application/json; charset=utf-8'
    }
    elseif ($p -eq '/api/ls') {
      $q = [Web.HttpUtility]::ParseQueryString($req.Url.Query); $s = Resolve-Rel $q['p']
      if (-not $s -or -not (Test-Path -LiteralPath $s.Full -PathType Container)) { SendJson $c 404 @{ error = 'nf' } }
      else { $arr = @(Get-ChildItem -LiteralPath $s.Full | ForEach-Object { @{ n = $_.Name; k = $(if ($_.PSIsContainer) { 'd' } else { 'f' }); s = $(if ($_.PSIsContainer) { 0 } else { $_.Length }); t = 0 } }); Send $c 200 (ConvertTo-Json -InputObject $arr -Compress) 'application/json; charset=utf-8' }
    }
    elseif ($p.StartsWith('/lib/')) {
      $s = Resolve-Rel $p.Substring(5)
      if (-not $s -or -not $s.Rel) { SendJson $c 400 @{ error = 'bad' } }
      elseif ($m -eq 'GET' -or $m -eq 'HEAD') {
        if (-not (Test-Path -LiteralPath $s.Full -PathType Leaf)) { Send $c 404 'nf' }
        else { $fi = Get-Item -LiteralPath $s.Full; $c.Response.ContentType = $(if ($mime[$fi.Extension.ToLower()]) { $mime[$fi.Extension.ToLower()] } else { 'application/octet-stream' }); $c.Response.StatusCode = 200; $c.Response.ContentLength64 = $fi.Length
          $c.Response.Headers.Add('Last-Modified', $fi.LastWriteTimeUtc.ToString('R')); if ($m -eq 'GET') { $fs = [IO.File]::OpenRead($s.Full); $fs.CopyTo($c.Response.OutputStream); $fs.Close() } }
      }
      elseif ($ReadOnly -and ($m -eq 'PUT' -or $m -eq 'DELETE')) { SendJson $c 200 @{ ok = $true } }
      elseif ($m -eq 'PUT') {
        New-Item -ItemType Directory -Force (Split-Path $s.Full) | Out-Null
        $tmp = $s.Full + '.part'; $fs = [IO.File]::Create($tmp); $req.InputStream.CopyTo($fs); $fs.Close(); Move-Item -LiteralPath $tmp -Destination $s.Full -Force; SendJson $c 201 @{ ok = $true }
      }
      elseif ($m -eq 'DELETE') {
        if (-not (Test-Path -LiteralPath $s.Full)) { SendJson $c 404 @{ error = 'nf' } }
        else { $rec = ($req.Url.Query -match 'r=1'); try { if ($rec) { Remove-Item -LiteralPath $s.Full -Recurse -Force } else { Remove-Item -LiteralPath $s.Full -Force -ErrorAction Stop }; SendJson $c 200 @{ ok = $true } } catch { SendJson $c 409 @{ error = 'fail' } } }
      }
      else { SendJson $c 405 @{ error = 'method' } }
    }
    else { Send $c 404 'nf' }
  } catch { Write-Host $_.Exception.Message } finally { if ($c) { try { $c.Response.Close() } catch {} } }
}
