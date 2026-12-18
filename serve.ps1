<#
.SYNOPSIS
  零依赖本地静态服务器，用于验证页面、robots.txt、sitemap.xml 是否可正常访问。
  只用 .NET HttpListener，不需要 Python / Node。

.EXAMPLE
  .\serve.ps1 -Port 8099
  然后浏览器打开 http://127.0.0.1:8099/
#>
param(
  [int]$Port = 8099,
  [string]$Root = $PSScriptRoot
)

$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path $Root).Path

$mime = @{
  '.html'      = 'text/html; charset=utf-8'
  '.htm'       = 'text/html; charset=utf-8'
  '.css'       = 'text/css; charset=utf-8'
  '.js'        = 'application/javascript; charset=utf-8'
  '.json'      = 'application/json; charset=utf-8'
  '.webmanifest' = 'application/manifest+json; charset=utf-8'
  '.txt'       = 'text/plain; charset=utf-8'
  '.xml'       = 'application/xml; charset=utf-8'
  '.png'       = 'image/png'
  '.jpg'       = 'image/jpeg'
  '.svg'       = 'image/svg+xml'
  '.ico'       = 'image/x-icon'
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://127.0.0.1:$Port/")
$listener.Start()
Write-Host "serving $Root on http://127.0.0.1:$Port/  (Ctrl+C 停止)" -ForegroundColor Green

try {
  while ($listener.IsListening) {
    $ctx = $listener.GetContext()
    $req = $ctx.Request
    $res = $ctx.Response

    $rel = [System.Uri]::UnescapeDataString($req.Url.AbsolutePath).TrimStart('/')
    if ([string]::IsNullOrWhiteSpace($rel)) { $rel = 'index.html' }

    $full = Join-Path $Root $rel
    $status = 200

    if (Test-Path -LiteralPath $full -PathType Container) {
      $full = Join-Path $full 'index.html'
    }

    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
      $status = 404
      $full = Join-Path $Root '404.html'
      if (-not (Test-Path -LiteralPath $full)) {
        $res.StatusCode = 404
        $bytes = [System.Text.Encoding]::UTF8.GetBytes('404 Not Found')
        $res.ContentType = 'text/plain; charset=utf-8'
        $res.ContentLength64 = $bytes.Length
        $res.OutputStream.Write($bytes, 0, $bytes.Length)
        $res.Close()
        Write-Host ("{0} {1} -> 404" -f $req.HttpMethod, $req.Url.AbsolutePath) -ForegroundColor Yellow
        continue
      }
    }

    $ext = [System.IO.Path]::GetExtension($full).ToLowerInvariant()
    $ct = if ($mime.ContainsKey($ext)) { $mime[$ext] } else { 'application/octet-stream' }
    $bytes = [System.IO.File]::ReadAllBytes($full)

    $res.StatusCode = $status
    $res.ContentType = $ct
    $res.ContentLength64 = $bytes.Length
    $res.Headers['X-Content-Type-Options'] = 'nosniff'
    $res.OutputStream.Write($bytes, 0, $bytes.Length)
    $res.Close()

    $color = if ($status -eq 200) { 'DarkGray' } else { 'Yellow' }
    Write-Host ("{0} {1} -> {2} {3}" -f $req.HttpMethod, $req.Url.AbsolutePath, $status, $ct) -ForegroundColor $color
  }
}
finally {
  $listener.Stop()
  $listener.Close()
}