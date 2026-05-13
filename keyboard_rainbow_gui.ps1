$ErrorActionPreference = "Stop"

. "$PSScriptRoot\KeyboardRgb.Core.ps1"

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$configPath = Join-Path $PSScriptRoot "keyboard_rgb.settings.json"
$defaults = [pscustomobject]@{
    Effect = "Rainbow"
    Speed = 80
    Steps = 180
    Brightness = 5
    BaseColor = @(0, 220, 255)
}

function Read-AppSettings {
    if (-not (Test-Path -LiteralPath $configPath)) {
        return $defaults
    }

    try {
        $loaded = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
        return [pscustomobject]@{
            Effect = if ($loaded.Effect) { [string]$loaded.Effect } else { $defaults.Effect }
            Speed = [Math]::Max(20, [Math]::Min(500, [int]$loaded.Speed))
            Steps = [Math]::Max(24, [Math]::Min(360, [int]$loaded.Steps))
            Brightness = [Math]::Max(1, [Math]::Min(5, [int]$loaded.Brightness))
            BaseColor = if ($loaded.BaseColor.Count -eq 3) { @([int]$loaded.BaseColor[0], [int]$loaded.BaseColor[1], [int]$loaded.BaseColor[2]) } else { $defaults.BaseColor }
        }
    } catch {
        return $defaults
    }
}

function Write-AppSettings {
    $settings = [pscustomobject]@{
        Effect = [string]$effect.SelectedItem
        Speed = [int]$speed.Value
        Steps = [int]$steps.Value
        Brightness = [int]$brightness.Value
        BaseColor = @($script:baseColor.R, $script:baseColor.G, $script:baseColor.B)
    }
    $settings | ConvertTo-Json | Set-Content -LiteralPath $configPath -Encoding UTF8
}

function New-Label {
    param([string]$Text, [int]$X, [int]$Y, [int]$Width = 118)
    $label = New-Object System.Windows.Forms.Label
    $label.Text = $Text
    $label.Location = New-Object System.Drawing.Point($X, $Y)
    $label.Size = New-Object System.Drawing.Size($Width, 22)
    $form.Controls.Add($label)
    return $label
}

function Set-PreviewColor {
    param([int[]]$Color)
    $preview.BackColor = [System.Drawing.Color]::FromArgb($Color[0], $Color[1], $Color[2])
}

function Apply-StaticColor {
    param([int[]]$Color, [string]$Message)
    $timer.Stop()
    $startButton.Enabled = $true
    $stopButton.Enabled = $false
    Set-KeyboardColor -Red $Color[0] -Green $Color[1] -Blue $Color[2] -Force
    Set-PreviewColor -Color $Color
    $status.Text = $Message
}

function Reset-RunState {
    $script:frameIndex = 0
    $script:effectState = New-EffectState
}

$settings = Read-AppSettings
$effects = Get-KeyboardRgbEffects
if ($effects -notcontains $settings.Effect) {
    $settings.Effect = "Rainbow"
}

Initialize-KeyboardRgb | Out-Null
Set-KeyboardBrightness -Level $settings.Brightness

[System.Windows.Forms.Application]::EnableVisualStyles()
[System.Windows.Forms.Application]::SetCompatibleTextRenderingDefault($false)

$form = New-Object System.Windows.Forms.Form
$form.Text = "GIGABYTE G5 Keyboard RGB"
$form.StartPosition = "CenterScreen"
$form.ClientSize = New-Object System.Drawing.Size(500, 420)
$form.FormBorderStyle = "FixedSingle"
$form.MaximizeBox = $false

$title = New-Object System.Windows.Forms.Label
$title.Text = "Keyboard RGB Studio"
$title.Font = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold)
$title.Location = New-Object System.Drawing.Point(18, 16)
$title.Size = New-Object System.Drawing.Size(300, 28)
$form.Controls.Add($title)

$subtitle = New-Object System.Windows.Forms.Label
$subtitle.Text = "Single-zone effects for GIGABYTE G5 / CLEVO RGB15Color"
$subtitle.ForeColor = [System.Drawing.Color]::DimGray
$subtitle.Location = New-Object System.Drawing.Point(20, 44)
$subtitle.Size = New-Object System.Drawing.Size(450, 22)
$form.Controls.Add($subtitle)

New-Label "Effect" 22 82 | Out-Null
$effect = New-Object System.Windows.Forms.ComboBox
$effect.DropDownStyle = "DropDownList"
[void]$effect.Items.AddRange($effects)
$effect.SelectedItem = $settings.Effect
$effect.Location = New-Object System.Drawing.Point(138, 78)
$effect.Size = New-Object System.Drawing.Size(320, 24)
$form.Controls.Add($effect)

New-Label "Speed" 22 126 | Out-Null
$speed = New-Object System.Windows.Forms.TrackBar
$speed.Minimum = 20
$speed.Maximum = 500
$speed.Value = $settings.Speed
$speed.TickFrequency = 60
$speed.Location = New-Object System.Drawing.Point(138, 118)
$speed.Size = New-Object System.Drawing.Size(230, 44)
$form.Controls.Add($speed)

$speedValue = New-Object System.Windows.Forms.Label
$speedValue.Text = "$($speed.Value) ms"
$speedValue.Location = New-Object System.Drawing.Point(380, 126)
$speedValue.Size = New-Object System.Drawing.Size(78, 22)
$form.Controls.Add($speedValue)

New-Label "Smoothness" 22 176 | Out-Null
$steps = New-Object System.Windows.Forms.TrackBar
$steps.Minimum = 24
$steps.Maximum = 360
$steps.Value = $settings.Steps
$steps.TickFrequency = 48
$steps.Location = New-Object System.Drawing.Point(138, 168)
$steps.Size = New-Object System.Drawing.Size(230, 44)
$form.Controls.Add($steps)

$stepsValue = New-Object System.Windows.Forms.Label
$stepsValue.Text = [string]$steps.Value
$stepsValue.Location = New-Object System.Drawing.Point(380, 176)
$stepsValue.Size = New-Object System.Drawing.Size(78, 22)
$form.Controls.Add($stepsValue)

New-Label "Brightness" 22 226 | Out-Null
$brightness = New-Object System.Windows.Forms.TrackBar
$brightness.Minimum = 1
$brightness.Maximum = 5
$brightness.Value = $settings.Brightness
$brightness.TickFrequency = 1
$brightness.Location = New-Object System.Drawing.Point(138, 218)
$brightness.Size = New-Object System.Drawing.Size(230, 44)
$form.Controls.Add($brightness)

$brightnessValue = New-Object System.Windows.Forms.Label
$brightnessValue.Text = [string]$brightness.Value
$brightnessValue.Location = New-Object System.Drawing.Point(380, 226)
$brightnessValue.Size = New-Object System.Drawing.Size(78, 22)
$form.Controls.Add($brightnessValue)

$startButton = New-Object System.Windows.Forms.Button
$startButton.Text = "Start"
$startButton.Location = New-Object System.Drawing.Point(22, 284)
$startButton.Size = New-Object System.Drawing.Size(86, 34)
$form.Controls.Add($startButton)

$stopButton = New-Object System.Windows.Forms.Button
$stopButton.Text = "Stop"
$stopButton.Location = New-Object System.Drawing.Point(118, 284)
$stopButton.Size = New-Object System.Drawing.Size(86, 34)
$stopButton.Enabled = $false
$form.Controls.Add($stopButton)

$pickButton = New-Object System.Windows.Forms.Button
$pickButton.Text = "Base color"
$pickButton.Location = New-Object System.Drawing.Point(214, 284)
$pickButton.Size = New-Object System.Drawing.Size(104, 34)
$form.Controls.Add($pickButton)

$yellowButton = New-Object System.Windows.Forms.Button
$yellowButton.Text = "Yellow"
$yellowButton.Location = New-Object System.Drawing.Point(328, 284)
$yellowButton.Size = New-Object System.Drawing.Size(86, 34)
$form.Controls.Add($yellowButton)

$preview = New-Object System.Windows.Forms.Panel
$preview.Location = New-Object System.Drawing.Point(22, 338)
$preview.Size = New-Object System.Drawing.Size(436, 28)
$preview.BorderStyle = "FixedSingle"
$form.Controls.Add($preview)

$status = New-Object System.Windows.Forms.Label
$status.Text = "Ready"
$status.Location = New-Object System.Drawing.Point(20, 382)
$status.Size = New-Object System.Drawing.Size(455, 22)
$form.Controls.Add($status)

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = $speed.Value
$script:frameIndex = 0
$script:effectState = New-EffectState
$script:baseColor = [System.Drawing.Color]::FromArgb($settings.BaseColor[0], $settings.BaseColor[1], $settings.BaseColor[2])
Set-PreviewColor -Color @($script:baseColor.R, $script:baseColor.G, $script:baseColor.B)

$timer.Add_Tick({
    try {
        $timer.Interval = [Math]::Max(20, $speed.Value)
        $color = Get-KeyboardEffectColor `
            -Name ([string]$effect.SelectedItem) `
            -Frame $script:frameIndex `
            -Steps $steps.Value `
            -BaseColor @($script:baseColor.R, $script:baseColor.G, $script:baseColor.B) `
            -State $script:effectState

        Set-KeyboardColor -Red $color[0] -Green $color[1] -Blue $color[2]
        Set-PreviewColor -Color $color
        $script:frameIndex++
    } catch {
        $timer.Stop()
        $startButton.Enabled = $true
        $stopButton.Enabled = $false
        $status.Text = "Error: " + $_.Exception.Message
    }
})

$effect.Add_SelectedIndexChanged({
    Reset-RunState
    $status.Text = "Effect: $($effect.SelectedItem)"
})

$speed.Add_ValueChanged({
    $speedValue.Text = "$($speed.Value) ms"
    $timer.Interval = [Math]::Max(20, $speed.Value)
})

$steps.Add_ValueChanged({
    $stepsValue.Text = [string]$steps.Value
    Reset-RunState
})

$brightness.Add_ValueChanged({
    $brightnessValue.Text = [string]$brightness.Value
    try {
        Set-KeyboardBrightness -Level $brightness.Value
        $status.Text = "Brightness set to $($brightness.Value)"
    } catch {
        $status.Text = "Brightness error: " + $_.Exception.Message
    }
})

$startButton.Add_Click({
    try {
        Set-KeyboardBrightness -Level $brightness.Value
        $timer.Interval = [Math]::Max(20, $speed.Value)
        $timer.Start()
        $startButton.Enabled = $false
        $stopButton.Enabled = $true
        $status.Text = "$($effect.SelectedItem) running"
    } catch {
        $status.Text = "Start error: " + $_.Exception.Message
    }
})

$stopButton.Add_Click({
    $timer.Stop()
    $startButton.Enabled = $true
    $stopButton.Enabled = $false
    $status.Text = "Stopped"
})

$pickButton.Add_Click({
    $dialog = New-Object System.Windows.Forms.ColorDialog
    $dialog.FullOpen = $true
    $dialog.Color = $script:baseColor
    if ($dialog.ShowDialog($form) -eq [System.Windows.Forms.DialogResult]::OK) {
        $script:baseColor = $dialog.Color
        Reset-RunState
        Apply-StaticColor -Color @($script:baseColor.R, $script:baseColor.G, $script:baseColor.B) -Message "Base/static color applied"
    }
})

$yellowButton.Add_Click({
    $script:baseColor = [System.Drawing.Color]::FromArgb(255, 234, 0)
    Reset-RunState
    Apply-StaticColor -Color @(255, 234, 0) -Message "Yellow restored"
})

$form.Add_FormClosing({
    $timer.Stop()
    Write-AppSettings
})

[void][System.Windows.Forms.Application]::Run($form)
