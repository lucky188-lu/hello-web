@echo off
REM Fill in your real domain into index.html / robots.txt / sitemap.xml
REM Usage: 2-set-domain.cmd https://your-domain.com
if "%~1"=="" (
  echo Usage: 2-set-domain.cmd https://your-domain.com
  echo       2-set-domain.cmd https://your-domain.com -DryRun
  pause
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0set-domain.ps1" -SiteUrl "%~1" %2 %3
pause