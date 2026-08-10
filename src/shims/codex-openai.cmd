@echo off
setlocal
call "%~dp0codex-home.cmd" run openai -- %*
exit /b %ERRORLEVEL%
