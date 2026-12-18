@echo off
REM ============================================================
REM  一键启动公网访问（手机用流量、任何地方都能打开）
REM  原理：本地 8099 静态服务 + Cloudflare 临时隧道
REM  注意：此窗口不能关，关掉公网地址立即失效
REM ============================================================
setlocal
cd /d "%~dp0"

if not exist "%~dp0tools\cloudflared.exe" (
  echo [ERROR] tools\cloudflared.exe not found.
  pause
  exit /b 1
)

echo [1/2] Starting local static server on port 8099...
start "hello-site-server" powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0serve-lan.ps1" -Port 8099
timeout /t 3 /nobreak >nul

echo [2/2] Starting Cloudflare tunnel...
echo.
echo ============================================================
echo  Wait for the https://xxxx.trycloudflare.com address below.
echo  Open it on your phone (mobile data works, any network).
echo  Keep this window open. Closing it kills the public URL.
echo ============================================================
echo.

"%~dp0tools\cloudflared.exe" tunnel --url http://localhost:8099 --no-autoupdate --protocol http2

endlocal