@echo off
title Build megiphone-backup.exe
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0build-exe.ps1"
echo.
pause
