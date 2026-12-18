@echo off
REM Start local preview server (no Python / Node needed)
REM Usage: 1-serve.cmd       or   1-serve.cmd -Port 9000
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0serve.ps1" %*
pause