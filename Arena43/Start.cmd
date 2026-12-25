@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0Arena43.ps1"
if errorlevel 1 pause
