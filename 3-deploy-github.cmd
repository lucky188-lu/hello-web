@echo off
REM Deploy to GitHub Pages via git (no Node.js needed)
REM Usage: 3-deploy-github.cmd
REM       3-deploy-github.cmd https://<user>.github.io/<repo> https://github.com/<user>/<repo>.git
if "%~1"=="" (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0deploy-github-pages.ps1"
) else if "%~2"=="" (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0deploy-github-pages.ps1" -SiteUrl "%~1"
) else (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0deploy-github-pages.ps1" -SiteUrl "%~1" -RepoUrl "%~2"
)
pause