param(
    [ValidateRange(20, 5000)]
    [int]$DelayMs = 80,

    [ValidateRange(24, 720)]
    [int]$Steps = 180,

    [ValidateSet(
        "Rainbow",
        "Silk Rainbow",
        "Pulse Rainbow",
        "Breathing",
        "Fire",
        "Ocean",
        "Aurora",
        "Police",
        "Cyberpunk",
        "Random Smooth",
        "Fake Beat"
    )]
    [string]$Effect = "Rainbow",

    [ValidateRange(1, 5)]
    [int]$Brightness = 5,

    [ValidateRange(0, 255)]
    [int]$BaseRed = 0,

    [ValidateRange(0, 255)]
    [int]$BaseGreen = 220,

    [ValidateRange(0, 255)]
    [int]$BaseBlue = 255
)

$ErrorActionPreference = "Stop"

. "$PSScriptRoot\KeyboardRgb.Core.ps1"

Initialize-KeyboardRgb | Out-Null
Set-KeyboardBrightness -Level $Brightness

$state = New-EffectState
$frame = 0
$baseColor = @($BaseRed, $BaseGreen, $BaseBlue)

Write-Host "$Effect started. Close this window to stop."
while ($true) {
    $color = Get-KeyboardEffectColor -Name $Effect -Frame $frame -Steps $Steps -BaseColor $baseColor -State $state
    Set-KeyboardColor -Red $color[0] -Green $color[1] -Blue $color[2]
    $frame++
    Start-Sleep -Milliseconds $DelayMs
}
