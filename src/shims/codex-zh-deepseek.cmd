@echo off
setlocal
call "%~dp0codex-home.cmd" run deepseek --cli codex-zh -- %*
exit /b %ERRORLEVEL%
