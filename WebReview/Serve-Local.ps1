param([Parameter(Mandatory=$true)][string]$Address)
$ip = [System.Net.IPAddress]::Parse($Address)
if ($Address -notmatch '^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.)') { throw 'Use your private Wi-Fi IPv4 address only.' }
$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot 'game'))
$listener = [Net.Sockets.TcpListener]::new($ip,8765)
$mime = @{'.html'='text/html; charset=utf-8';'.js'='text/javascript';'.wasm'='application/wasm';'.pck'='application/octet-stream';'.png'='image/png';'.webmanifest'='application/manifest+json'}
$listener.Start()
Write-Host "Local test at http://${Address}:8765/index.html. Stop with Ctrl+C."
try {
 while ($true) {
  $client=$listener.AcceptTcpClient()
  try {
   $client.ReceiveTimeout=5000
   $stream=$client.GetStream()
   $reader=[IO.StreamReader]::new($stream,[Text.Encoding]::ASCII,$false,4096,$true)
   $line=$reader.ReadLine()
   if (!$line) { continue }
   $parts=$line.Split(' ')
   do { $header=$reader.ReadLine() } while ($header)
   $request=($parts[1] -split '\?')[0]
   if ($request -eq '/') { $request='/index.html' }
   $name=[Uri]::UnescapeDataString($request.TrimStart('/'))
   $path=[IO.Path]::GetFullPath((Join-Path $root $name))
   if (($parts[0] -notin @('GET','HEAD')) -or !$path.StartsWith($root+'\',[StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath $path -PathType Leaf)) {
    $bytes=[Text.Encoding]::ASCII.GetBytes("HTTP/1.1 404 Not Found`r`nContent-Length: 0`r`nConnection: close`r`n`r`n")
    $stream.Write($bytes,0,$bytes.Length); continue
   }
   $file=Get-Item -LiteralPath $path
   $type=$mime[$file.Extension]; if (!$type) {$type='application/octet-stream'}
   $bytes=[Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Type: $type`r`nContent-Length: $($file.Length)`r`nConnection: close`r`n`r`n")
   $stream.Write($bytes,0,$bytes.Length)
   if ($parts[0] -eq 'GET') { $input=[IO.File]::OpenRead($path); try {$input.CopyTo($stream)} finally {$input.Dispose()} }
  } catch { Write-Warning $_ } finally { $client.Dispose() }
 }
} finally { $listener.Stop() }
