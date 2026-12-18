<#
.SYNOPSIS
  用 git 部署到 GitHub Pages（不需要 Node.js）。

.DESCRIPTION
  流程：初始化仓库 → 提交 → 推到 GitHub → 在仓库 Settings 里开启 Pages。
  脚本会在推送前提醒你创建远程仓库，并提供 gh CLI 可用时的自动建仓。

.EXAMPLE
  .\deploy-github-pages.ps1 -SiteUrl "https://你的用户名.github.io/hello-web" -RepoUrl "https://github.com/你的用户名/hello-web.git"

.EXAMPLE
  # 只做本地提交，稍后手动推
  .\deploy-github-pages.ps1
#>
param(
  [string]$SiteUrl = "",
  [string]$RepoUrl = "",
  [string]$Branch = "main"
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
Set-Location $root

Write-Host "== 1/5 检查 git ==" -ForegroundColor Cyan
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
  Write-Host "未检测到 git，请先安装：https://git-scm.com/download/win" -ForegroundColor Yellow
  exit 1
}
git --version

Write-Host "`n== 2/5 回填站点域名 ==" -ForegroundColor Cyan
if ($SiteUrl) {
  & (Join-Path $root 'set-domain.ps1') -SiteUrl $SiteUrl
}
else {
  Write-Host "未提供 -SiteUrl。GitHub Pages 的地址格式是：" -ForegroundColor Yellow
  Write-Host "  https://<用户名>.github.io/<仓库名>" -ForegroundColor Yellow
  Write-Host "拿到后运行：.\set-domain.ps1 -SiteUrl `"https://<用户名>.github.io/<仓库名>`"" -ForegroundColor Yellow
}

Write-Host "`n== 3/5 初始化仓库 ==" -ForegroundColor Cyan
if (-not (Test-Path (Join-Path $root '.git'))) {
  git init -b $Branch | Out-Null
  Write-Host "已初始化 git 仓库（分支 $Branch）" -ForegroundColor Green
}
else {
  Write-Host "已存在 git 仓库，跳过初始化" -ForegroundColor Green
}

# 确保部署相关的脚本和本地文件不进入 Pages 发布根
$gitignore = Join-Path $root '.gitignore'
if (-not (Test-Path $gitignore)) {
  @(
    'node_modules/',
    '.DS_Store',
    'Thumbs.db',
    '*.log',
    'preview.png',
    'og-source.html'
  ) | Set-Content -LiteralPath $gitignore -Encoding UTF8
  Write-Host "已生成 .gitignore" -ForegroundColor Green
}

Write-Host "`n== 4/5 提交 ==" -ForegroundColor Cyan
git add -A
$status = git status --porcelain
if ([string]::IsNullOrWhiteSpace($status)) {
  Write-Host "没有需要提交的改动" -ForegroundColor Green
}
else {
  git -c user.name="hello-web" -c user.email="hello-web@local" commit -m "deploy: hello-web SEO site" | Out-Null
  Write-Host "已提交" -ForegroundColor Green
}

Write-Host "`n== 5/5 推送 ==" -ForegroundColor Cyan
$hasRemote = $false
try { git remote get-url origin 2>$null | Out-Null; $hasRemote = $true } catch { $hasRemote = $false }

if ($RepoUrl) {
  if ($hasRemote) { git remote set-url origin $RepoUrl } else { git remote add origin $RepoUrl }
  Write-Host "远程地址：$RepoUrl" -ForegroundColor Green
  git push -u origin $Branch
}
elseif ($hasRemote) {
  git push -u origin $Branch
}
else {
  Write-Host "还没配置远程仓库。两种做法：" -ForegroundColor Yellow
  Write-Host "  A) 先在 GitHub 网页新建一个空仓库 hello-web（不要勾选 README），然后：" -ForegroundColor Yellow
  Write-Host "     .\deploy-github-pages.ps1 -RepoUrl `"https://github.com/<用户名>/hello-web.git`"" -ForegroundColor Yellow
  Write-Host "  B) 如果装了 gh CLI：" -ForegroundColor Yellow
  Write-Host "     gh repo create hello-web --public --source=. --push" -ForegroundColor Yellow
  exit 0
}

Write-Host "`n== 开启 Pages（一次性操作）==" -ForegroundColor Cyan
Write-Host "1) 打开仓库 Settings → Pages"
Write-Host "2) Source 选 'Deploy from a branch'，Branch 选 $Branch，目录选 / (root)"
Write-Host "3) 保存后等 1-2 分钟，访问 https://<用户名>.github.io/<仓库名>"
Write-Host ""
Write-Host "之后每次更新内容，只需重复：" -ForegroundColor Gray
Write-Host "  git add -A; git commit -m 'update'; git push" -ForegroundColor Gray