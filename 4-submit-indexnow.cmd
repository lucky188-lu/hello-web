@echo off
REM Submit the site to IndexNow (Bing / Yandex / Seznam) for fast indexing
REM Usage: 4-submit-indexnow.cmd https://your-domain.com
if "%~1"=="" (
  echo Usage: 4-submit-indexnow.cmd https://your-domain.com
  pause
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0submit-indexnow.ps1" -SiteUrl "%~1"
pause