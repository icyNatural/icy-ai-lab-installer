@echo off
setlocal
title ICY AI Lab
where node.exe >nul 2>&1 || set "PATH=%ProgramFiles%\nodejs;%PATH%"
node.exe "%~dp0agent.mjs"
if errorlevel 1 (
 echo Check that Node.js 22 or newer is installed.
 pause
)
