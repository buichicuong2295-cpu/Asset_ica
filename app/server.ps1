param([int]$Port = 8765)
# Server tinh nho chay tren may ban (chi localhost) de mo Asset Library trong Edge/Chrome.
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$l = New-Object System.Net.HttpListener
$l.Prefixes.Add("http://localhost:$Port/")
try { $l.Start() } catch { exit 1 }
while ($l.IsListening) {
  $c = $null
  try {
    $c = $l.GetContext()
    $p = $c.Request.Url.LocalPath.TrimStart('/'); if ($p -eq '') { $p = 'index.html' }
    $f = Join-Path $root $p
    if ($p -eq 'index.html' -and (Test-Path -LiteralPath $f -PathType Leaf)) {
      $b = [IO.File]::ReadAllBytes($f)
      $c.Response.ContentType = 'text/html; charset=utf-8'
      $c.Response.Headers.Add('Cache-Control', 'no-cache')
      $c.Response.OutputStream.Write($b, 0, $b.Length)
    } else { $c.Response.StatusCode = 404 }
  } catch { }
  finally { if ($c) { try { $c.Response.Close() } catch { } } }
}
