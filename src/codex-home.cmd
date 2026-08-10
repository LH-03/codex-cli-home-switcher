@echo off
setlocal
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0codex-home.ps1" %*
exit /b %ERRORLEVEL%
