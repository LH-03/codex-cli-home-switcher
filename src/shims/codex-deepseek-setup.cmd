@echo off
setlocal
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Initialize-DeepSeekKey.ps1" %*
exit /b %ERRORLEVEL%
