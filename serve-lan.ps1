<#
.SYNOPSIS
  局域网静态服务器：让同一 WiFi 下的手机直接访问本页面。
  用 TcpListener 实现，不需要管理员权限，不需要 Python / Node。

.EXAMPLE
  .\serve-lan.ps1 -Port 8099
  手机浏览器打开 http://<本机内网IP>:8099/
#>
param(
  [int]$Port = 8099,
  [string]$Root = $PSScriptRoot,
  [string]$Bind = '0.0.0.0'
)

$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path $Root).Path

$mime = @{
  '.html'        = 'text/html; charset=utf-8'
  '.htm'         = 'text/html; charset=utf-8'
  '.css'         = 'text/css; charset=utf-8'
  '.js'          = 'application/javascript; charset=utf-8'
  '.json'        = 'application/json; charset=utf-8'
  '.webmanifest' = 'application/manifest+json; charset=utf-8'
  '.txt'         = 'text/plain; charset=utf-8'
  '.xml'         = 'application/xml; charset=utf-8'
  '.png'         = 'image/png'
  '.jpg'         = 'image/jpeg'
  '.svg'         = 'image/svg+xml'
  '.ico'         = 'image/x-icon'
}

function Send-Bytes {
  param($Stream, [int]$Status, [string]$Reason, [string]$ContentType, [byte[]]$Body)
  $head = "HTTP/1.1 $Status $Reason`r`n" +
          "Content-Type: $ContentType`r`n" +
          "Content-Length: $($Body.Length)`r`n" +
          "Cache-Control: no-store`r`n" +
          "X-Content-Type-Options: nosniff`r`n" +
          "Connection: close`r`n`r`n"
  $headBytes = [System.Text.Encoding]::ASCII.GetBytes($head)
  $Stream.Write($headBytes, 0, $headBytes.Length)
  if ($Body.Length -gt 0) { $Stream.Write($Body, 0, $Body.Length) }
  $Stream.Flush()
}

$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Parse($Bind), $Port)
$listener.Start()

Write-Host ""
Write-Host "局域网服务器已启动" -ForegroundColor Green
Write-Host "  目录: $Root"
Write-Host "  监听: $Bind`:$Port"
Write-Host ""
Write-Host "  手机访问地址（需同一 WiFi）：" -ForegroundColor Cyan
$ips = Get-NetIPAddress -AddressFamily IPv4 |
  Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } |
  Select-Object -ExpandProperty IPAddress
foreach ($ip in $ips) {
  Write-Host ("    http://{0}:{1}/" -f $ip, $Port) -ForegroundColor Yellow
}
Write-Host ""
Write-Host "  Ctrl+C 停止" -ForegroundColor DarkGray
Write-Host ""

try {
  while ($true) {
    $client = $listener.AcceptTcpClient()
    try {
      $client.ReceiveTimeout = 5000
      $stream = $client.GetStream()
      $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::ASCII, $false, 4096, $true)

      $requestLine = $reader.ReadLine()
      if ([string]::IsNullOrWhiteSpace($requestLine)) { $client.Close(); continue }

      # 吃掉请求头直到空行
      $guard = 0
      while ($guard -lt 100) {
        $line = $reader.ReadLine()
        if ($null -eq $line -or $line -eq '') { break }
        $guard++
      }

      $parts = $requestLine -split ' '
      $method = $parts[0]
      $rawPath = if ($parts.Count -ge 2) { $parts[1] } else { '/' }

      $path = $rawPath.Split('?')[0]
      $path = [System.Uri]::UnescapeDataString($path).TrimStart('/')
      if ([string]::IsNullOrWhiteSpace($path)) { $path = 'index.html' }

      $full = Join-Path $Root $path
      $status = 200
      $reason = 'OK'

      if (Test-Path -LiteralPath $full -PathType Container) {
        $full = Join-Path $full 'index.html'
      }

      if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
        $status = 404
        $reason = 'Not Found'
        $notFound = Join-Path $Root '404.html'
        if (Test-Path -LiteralPath $notFound) {
          $body = [System.IO.File]::ReadAllBytes($notFound)
          Send-Bytes -Stream $stream -Status 404 -Reason 'Not Found' -ContentType 'text/html; charset=utf-8' -Body $body
        }
        else {
          Send-Bytes -Stream $stream -Status 404 -Reason 'Not Found' -ContentType 'text/plain; charset=utf-8' -Body ([System.Text.Encoding]::UTF8.GetBytes('404 Not Found'))
        }
        Write-Host ("{0} {1} -> 404" -f $method, $rawPath) -ForegroundColor Yellow
        continue
      }

      $ext = [System.IO.Path]::GetExtension($full).ToLowerInvariant()
      $ct = if ($mime.ContainsKey($ext)) { $mime[$ext] } else { 'application/octet-stream' }
      $bytes = [System.IO.File]::ReadAllBytes($full)
      Send-Bytes -Stream $stream -Status $status -Reason $reason -ContentType $ct -Body $bytes

      Write-Host ("{0} {1} -> 200 ({2} bytes)" -f $method, $rawPath, $bytes.Length) -ForegroundColor DarkGray
    }
    catch {
      Write-Host ("请求处理失败: " + $_.Exception.Message) -ForegroundColor DarkYellow
    }
    finally {
      try { $client.Close() } catch { }
    }
  }
}
finally {
  $listener.Stop()
}