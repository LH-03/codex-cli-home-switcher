@echo off
setlocal
call "%~dp0codex-home.cmd" run openai --cli codex-zh -- %*
exit /b %ERRORLEVEL%
