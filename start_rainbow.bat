@echo off
powershell -ExecutionPolicy Bypass -File "%~dp0software_rainbow_wmi.ps1" -DelayMs 80 -Steps 180
if errorlevel 1 pause
