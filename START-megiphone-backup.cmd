@echo off
title megiphone-backup
start "" /min powershell -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%~dp0megiphone-backup.ps1" -Web
