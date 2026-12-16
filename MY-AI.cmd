@echo off
setlocal
title My AI - ICY
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\My-AI.ps1"
if errorlevel 1 pause
