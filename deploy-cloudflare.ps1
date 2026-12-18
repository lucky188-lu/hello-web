<#
.SYNOPSIS
  把 hello-web 部署到 Cloudflare Pages（免费，自带 HTTPS 和全球 CDN）。

.DESCRIPTION
  首次运行会引导你登录 Cloudflare（浏览器弹出授权页），之后会生成一个
  形如 https://<project>.pages.dev 的公开地址，搜索引擎可直接抓取。

.EXAMPLE
  .\deploy-cloudflare.ps1 -SiteUrl "https://hello-web.pages.dev"

.EXAMPLE
  # 不知道最终域名也行，先部署拿到 pages.dev 地址，再用 -SiteUrl 回填
  .\deploy-cloudflare.ps1
#>
param(
  [string]$SiteUrl = "",
  [string]$ProjectName = "hello-web"
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot

Write-Host "== 1/4 检查 Node.js / npx ==" -ForegroundColor Cyan
$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) {
  Write-Host "未检测到 Node.js。请先安装：https://nodejs.org/ （选 LTS 版本）" -ForegroundColor Yellow
  Write-Host "装完后重新运行本脚本。" -ForegroundColor Yellow
  exit 1
}
Write-Host ("node " + (& node -v)) -ForegroundColor Green

Write-Host "`n== 2/4 回填站点域名 ==" -ForegroundColor Cyan
if ($SiteUrl) {
  & (Join-Path $root 'set-domain.ps1') -SiteUrl $SiteUrl
  Write-Host "域名已写入页面、robots.txt、sitemap.xml" -ForegroundColor Green
}
else {
  Write-Host "跳过（未提供 -SiteUrl）。部署拿到地址后再运行：" -ForegroundColor Yellow
  Write-Host "  .\set-domain.ps1 -SiteUrl https://$ProjectName.pages.dev" -ForegroundColor Yellow
}

Write-Host "`n== 3/4 部署到 Cloudflare Pages ==" -ForegroundColor Cyan
Write-Host "首次运行会打开浏览器要求登录 Cloudflare 并授权，请按提示操作。" -ForegroundColor Gray

Push-Location $root
try {
  npx --yes wrangler@latest pages deploy . --project-name $ProjectName --commit-dirty=true
  if ($LASTEXITCODE -ne 0) {
    Write-Host "`n部署返回码 $LASTEXITCODE，请查看上方错误信息。" -ForegroundColor Red
    exit $LASTEXITCODE
  }
}
finally {
  Pop-Location
}

Write-Host "`n== 4/4 下一步 ==" -ForegroundColor Cyan
Write-Host "1) 打开 https://$ProjectName.pages.dev 确认页面正常"
Write-Host "2) 若这次没带 -SiteUrl，先执行：.\set-domain.ps1 -SiteUrl https://$ProjectName.pages.dev 然后重新部署一次"
Write-Host "3) 提交收录：按 SEO-CHECKLIST.md 操作，或直接跑 .\submit-indexnow.ps1"