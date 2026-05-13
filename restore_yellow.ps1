$ErrorActionPreference = "Stop"

. "$PSScriptRoot\KeyboardRgb.Core.ps1"

Initialize-KeyboardRgb | Out-Null
Set-KeyboardBrightness -Level 5
Set-KeyboardColor -Red 255 -Green 234 -Blue 0 -Force
Write-Host "Yellow restored."
