@echo off
powershell -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0keyboard_rainbow_gui.ps1"
if errorlevel 1 pause
