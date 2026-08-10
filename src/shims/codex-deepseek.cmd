@echo off
setlocal
call "%~dp0codex-home.cmd" run deepseek -- %*
exit /b %ERRORLEVEL%
