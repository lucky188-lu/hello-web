<#
.SYNOPSIS
  把页面、robots.txt、sitemap.xml 里的 https://__DOMAIN__ 占位符替换成你的真实域名。

.EXAMPLE
  .\set-domain.ps1 -SiteUrl "https://hello-web.pages.dev"

.EXAMPLE
  .\set-domain.ps1 -SiteUrl "hello.example.com"

.EXAMPLE
  .\set-domain.ps1 -SiteUrl "https://hello.example.com" -DryRun
#>
param(
  [Parameter(Mandatory = $true)]
  [string]$SiteUrl,

  [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

# 允许传 "https://x.com"、"x.com"、"https://x.com/"
$SiteUrl = $SiteUrl.Trim()
if ($SiteUrl -notmatch '^https?://') { $SiteUrl = "https://$SiteUrl" }
if ($SiteUrl -notmatch '^https?://[^/]+') { throw "无法解析域名：$SiteUrl" }
$SiteUrl = $SiteUrl.TrimEnd('/')

$uri = [uri]$SiteUrl
$domain = $uri.Host

if ($domain -match '^(localhost|127\.0\.0\.1|\[::1\])$') {
  Write-Warning "你填的是本地地址，搜索引擎抓不到。正式提交收录前请换成公开域名。"
}

Write-Host "站点地址：$SiteUrl"
Write-Host "替换域名：$domain"

$targets = Get-ChildItem -Path $PSScriptRoot -Recurse -File |
  Where-Object {
    $_.Extension -in '.html', '.txt', '.xml', '.json', '.webmanifest' -and
    $_.FullName -notmatch '\\node_modules\\' -and
    $_.Name -ne 'og-source.html'
  }

$totalFiles = 0
$totalHits = 0

foreach ($file in $targets) {
  $content = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
  if ([string]::IsNullOrEmpty($content)) { continue }

  $hits = ([regex]::Matches($content, '__DOMAIN__')).Count
  # 兼容早期版本的 __SITE_URL__ 占位符
  $legacy = ([regex]::Matches($content, 'https://__SITE_URL__')).Count
  if ($hits -eq 0 -and $legacy -eq 0) { continue }

  if ($DryRun) {
    Write-Output "  [dry-run] $($file.Name): $($hits + $legacy) 处 → $domain"
  }
  else {
    $new = $content -replace 'https://__SITE_URL__', $SiteUrl
    # 整段 https://__DOMAIN__ 用完整地址（含子路径，如 /hello-web）替换
    $new = $new -replace 'https://__DOMAIN__', $SiteUrl
    # 兜底：替换任何剩余的裸占位符
    $new = $new -replace '__DOMAIN__', $domain
    [System.IO.File]::WriteAllText($file.FullName, $new, (New-Object System.Text.UTF8Encoding($false)))
    Write-Output "  [done] $($file.Name): 替换 $($hits + $legacy) 处"
    $totalFiles++
    $totalHits += $hits + $legacy
  }
}

if (-not $DryRun) {
  Write-Host ""
  if ($totalFiles -eq 0) {
    Write-Host "没有发现占位符（可能已经替换过）。如需换域名，请先手动改回 https://__DOMAIN__。" -ForegroundColor Yellow
  }
  else {
    Write-Host "完成：$totalFiles 个文件，共 $totalHits 处。" -ForegroundColor Green
    Write-Host "自检清单：" -ForegroundColor Cyan
    Write-Host "  index.html   canonical / og:url / og:image / JSON-LD url 应为 $SiteUrl/"
    Write-Host "  robots.txt   Sitemap 行应为 $SiteUrl/sitemap.xml"
    Write-Host "  sitemap.xml  <loc> 应为 $SiteUrl/"
  }
}