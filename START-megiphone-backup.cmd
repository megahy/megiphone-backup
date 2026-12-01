@echo off
title megiphone-backup
powershell -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%~dp0megiphone-backup.ps1"
