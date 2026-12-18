<#
.SYNOPSIS
  通过 IndexNow 协议把网址主动推送给搜索引擎，通常几分钟到几天内被抓取。

.DESCRIPTION
  IndexNow 由 Microsoft/Yandex/Seznam 等共享，Bing 收录会明显加快。
  使用前提：站点根目录已放好 <key>.txt（内容就是 key 本身）。

  脚本会自动帮你生成 key 文件（如果不存在），并在推送前自检：
  - https://你的域名/<key>.txt 能否访问且内容与 key 一致

.EXAMPLE
  .\submit-indexnow.ps1 -SiteUrl "https://hello-web.pages.dev"

.EXAMPLE
  .\submit-indexnow.ps1 -SiteUrl "https://hello.example.com" -GenerateKeyOnly
#>
param(
  [Parameter(Mandatory = $true)]
  [string]$SiteUrl,

  [string]$Key = "",
  [switch]$GenerateKeyOnly
)

$ErrorActionPreference = 'Stop'
$SiteUrl = $SiteUrl.TrimEnd('/')

if ($SiteUrl -notmatch '^https://') {
  Write-Warning "IndexNow 要求 https 站点，当前是：$SiteUrl"
}

$host_ = ([uri]$SiteUrl).Host
$keyFile = Join-Path $PSScriptRoot "$Key.txt"

# --- 1. 准备 key ---
if (-not $Key) {
  $existing = Get-ChildItem -Path $PSScriptRoot -Filter '*.txt' -File |
    Where-Object { $_.BaseName -match '^[a-f0-9]{32}$' } | Select-Object -First 1

  if ($existing) {
    $Key = $existing.BaseName
    Write-Host "复用已有 key：$Key" -ForegroundColor Green
  }
  else {
    $Key = (New-Guid).Guid.Replace('-', '')
    $keyFile = Join-Path $PSScriptRoot "$Key.txt"
    [System.IO.File]::WriteAllText($keyFile, $Key, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "已生成新的 key 文件：$Key.txt" -ForegroundColor Green
  }
}

$keyFile = Join-Path $PSScriptRoot "$Key.txt"
if (-not (Test-Path $keyFile)) {
  [System.IO.File]::WriteAllText($keyFile, $Key, (New-Object System.Text.UTF8Encoding($false)))
  Write-Host "已生成 key 文件：$Key.txt" -ForegroundColor Green
}

Write-Host "`n站点：$SiteUrl"
Write-Host "Key ：$Key"
Write-Host "Key 文件需可通过 https://$host_/$Key.txt 访问"

if ($GenerateKeyOnly) {
  Write-Host "`n已按要求只生成 key。把 $Key.txt 部署上去后，再不带 -GenerateKeyOnly 运行本脚本。" -ForegroundColor Cyan
  exit 0
}

# --- 2. 自检 key 文件可访问 ---
Write-Host "`n[自检] 检查 key 文件在线可访问性..." -ForegroundColor Cyan
try {
  $resp = Invoke-WebRequest -Uri "$SiteUrl/$Key.txt" -UseBasicParsing -TimeoutSec 20 -ErrorAction Stop
  $body = ($resp.Content).Trim()
  if ($body -eq $Key) {
    Write-Host "  key 校验通过（HTTP $($resp.StatusCode)）" -ForegroundColor Green
  }
  else {
    Write-Host "  警告：$SiteUrl/$Key.txt 的内容与 key 不一致" -ForegroundColor Yellow
    Write-Host "  期望：$Key" -ForegroundColor Yellow
    Write-Host "  实际：$body" -ForegroundColor Yellow
  }
}
catch {
  Write-Host "  无法访问 $SiteUrl/$Key.txt → 先部署站点并确认文件已上传" -ForegroundColor Red
  Write-Host "  ($($_.Exception.Message))" -ForegroundColor DarkGray
}

# --- 3. 提交 ---
$payload = @{
  host        = $host_
  key         = $Key
  keyLocation = "$SiteUrl/$Key.txt"
  urlList     = @("$SiteUrl/")
} | ConvertTo-Json -Depth 5

Write-Host "`n[提交] 推送到 IndexNow..." -ForegroundColor Cyan
try {
  $r = Invoke-WebRequest -Uri 'https://api.indexnow.org/indexnow' -Method Post `
    -ContentType 'application/json; charset=utf-8' `
    -Body ([System.Text.Encoding]::UTF8.GetBytes($payload)) `
    -UseBasicParsing -TimeoutSec 30 -ErrorAction Stop

  Write-Host "  HTTP $($r.StatusCode) $($r.StatusDescription)" -ForegroundColor Green
  switch ([int]$r.StatusCode) {
    200 { Write-Host "  提交成功，搜索引擎已接收。" -ForegroundColor Green }
    202 { Write-Host "  已接受，key 校验待完成（首次提交常见）。" -ForegroundColor Green }
    400 { Write-Host "  400 请求格式错误。" -ForegroundColor Yellow }
    403 { Write-Host "  403 key 校验失败，检查 key 文件内容与路径。" -ForegroundColor Yellow }
    422 { Write-Host "  422 URL 与 host 不匹配，或站点不属于该 key。" -ForegroundColor Yellow }
    429 { Write-Host "  429 提交过于频繁，等一会儿再来。" -ForegroundColor Yellow }
  }
}
catch {
  $code = $null
  if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode }
  if ($code) {
    Write-Host "  HTTP $code" -ForegroundColor Yellow
    switch ($code) {
      403 { Write-Host "  key 校验失败：确认 https://$host_/$Key.txt 内容与 key 完全一致" -ForegroundColor Yellow }
      422 { Write-Host "  URL/host 不匹配：-SiteUrl 要写站点真实域名" -ForegroundColor Yellow }
      429 { Write-Host "  频率限制，稍后重试" -ForegroundColor Yellow }
      default { Write-Host "  $($_.Exception.Message)" -ForegroundColor Yellow }
    }
  }
  else {
    Write-Host "  请求失败：$($_.Exception.Message)" -ForegroundColor Red
  }
}

Write-Host "`nGoogle 不走 IndexNow，收录请在 Google Search Console 提交 sitemap 或用 URL 检查工具请求编入索引。" -ForegroundColor Gray
Write-Host "详见 SEO-CHECKLIST.md" -ForegroundColor Gray