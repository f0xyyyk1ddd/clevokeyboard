$script:KeyboardRgbRoot = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$script:KeyboardRgbRuntime = $null
$script:KeyboardRgbLastColor = $null
$script:KeyboardRgbRandom = New-Object System.Random

function Initialize-KeyboardRgb {
    param(
        [string]$PackageName = "CLEVOCO.LedKeyboardSetting"
    )

    if ($script:KeyboardRgbRuntime) {
        return $script:KeyboardRgbRuntime
    }

    $package = Get-AppxPackage $PackageName |
        Sort-Object Version -Descending |
        Select-Object -First 1
    if (-not $package) {
        throw "$PackageName is not installed. Install Keyboard.appxbundle from ControlCenter first."
    }

    $sourceBase = Join-Path $package.InstallLocation "CC"
    $localBase = Join-Path $script:KeyboardRgbRoot "led_app"
    New-Item -ItemType Directory -Force -Path $localBase | Out-Null

    foreach ($name in @(
        "LedKeyboardSetting.exe",
        "LedKeyboardSetting.exe.config",
        "DataAddress.dll",
        "InsydeDCHU.dll",
        "LineLEDAPI.dll",
        "perkey_api.dll",
        "Windowshook.dll"
    )) {
        $source = Join-Path $sourceBase $name
        $destination = Join-Path $localBase $name
        if ((Test-Path -LiteralPath $source) -and -not (Test-Path -LiteralPath $destination)) {
            Copy-Item -LiteralPath $source -Destination $destination -Force
        }
    }

    $resolveBase = $localBase
    [AppDomain]::CurrentDomain.add_AssemblyResolve({
        param($sender, $args)
        $assemblyName = ($args.Name -split ',')[0] + ".dll"
        $assemblyPath = Join-Path $resolveBase $assemblyName
        if (Test-Path -LiteralPath $assemblyPath) {
            return [Reflection.Assembly]::LoadFrom($assemblyPath)
        }
        return $null
    })

    [void][Reflection.Assembly]::LoadWithPartialName("PresentationCore")
    [void][Reflection.Assembly]::LoadWithPartialName("PresentationFramework")
    [void][Reflection.Assembly]::LoadWithPartialName("WindowsBase")

    $assemblyPath = Join-Path $localBase "LedKeyboardSetting.exe"
    $assembly = [Reflection.Assembly]::LoadFrom($assemblyPath)
    $rgbType = $assembly.GetType("CC.RGBKB", $true)
    $flags = [Reflection.BindingFlags]"Public,NonPublic,Instance,Static"
    $ctor = $rgbType.GetConstructors($flags) |
        Sort-Object { $_.GetParameters().Count } |
        Select-Object -First 1

    $ctorArgs = @()
    foreach ($parameter in $ctor.GetParameters()) {
        if ($parameter.ParameterType.IsValueType) {
            $ctorArgs += [Activator]::CreateInstance($parameter.ParameterType)
        } else {
            $ctorArgs += $null
        }
    }

    $rgb = $ctor.Invoke($ctorArgs)
    $script:KeyboardRgbRuntime = [pscustomobject]@{
        Assembly = $assembly
        RgbType = $rgbType
        Flags = $flags
        Rgb = $rgb
        LocalBase = $localBase
    }

    Invoke-KeyboardRgbMethod -Name "Init" | Out-Null
    return $script:KeyboardRgbRuntime
}

function Invoke-KeyboardRgbMethod {
    param(
        [Parameter(Mandatory)]
        [string]$Name,
        [object[]]$Arguments = @()
    )

    $runtime = Initialize-KeyboardRgb
    $method = $runtime.RgbType.GetMethods($runtime.Flags) |
        Where-Object { $_.Name -eq $Name -and $_.GetParameters().Count -eq $Arguments.Count } |
        Select-Object -First 1
    if (-not $method) {
        throw "Keyboard RGB method not found: $Name/$($Arguments.Count)"
    }
    return $method.Invoke($runtime.Rgb, $Arguments)
}

function Set-KeyboardRgbProperty {
    param(
        [Parameter(Mandatory)]
        [string]$Name,
        [Parameter(Mandatory)]
        [object]$Value
    )

    $runtime = Initialize-KeyboardRgb
    $property = $runtime.RgbType.GetProperty($Name, $runtime.Flags)
    if (-not $property) {
        throw "Keyboard RGB property not found: $Name"
    }
    $property.SetValue($runtime.Rgb, $Value, $null)
}

function Set-KeyboardBrightness {
    param([ValidateRange(1, 5)][int]$Level)
    Invoke-KeyboardRgbMethod -Name "SetBrightnessLevel" -Arguments @([int]$Level) | Out-Null
}

function Set-KeyboardColor {
    param(
        [ValidateRange(0, 255)][int]$Red,
        [ValidateRange(0, 255)][int]$Green,
        [ValidateRange(0, 255)][int]$Blue,
        [switch]$Force
    )

    $colorKey = "$Red,$Green,$Blue"
    if (-not $Force -and $script:KeyboardRgbLastColor -eq $colorKey) {
        return
    }

    $color = [Windows.Media.Color]::FromRgb([byte]$Red, [byte]$Green, [byte]$Blue)
    Set-KeyboardRgbProperty -Name "All" -Value $color
    Set-KeyboardRgbProperty -Name "Mode" -Value ([int]8)
    Invoke-KeyboardRgbMethod -Name "SetAllColor" | Out-Null
    $script:KeyboardRgbLastColor = $colorKey
}

function Convert-HsvToRgb {
    param(
        [double]$Hue,
        [double]$Saturation = 1.0,
        [double]$Value = 1.0
    )

    $h = (($Hue % 360) + 360) % 360
    $s = [Math]::Max(0, [Math]::Min(1, $Saturation))
    $v = [Math]::Max(0, [Math]::Min(1, $Value))
    $c = $v * $s
    $x = $c * (1 - [Math]::Abs((($h / 60) % 2) - 1))
    $m = $v - $c

    if ($h -lt 60) {
        $rgb = @($c, $x, 0)
    } elseif ($h -lt 120) {
        $rgb = @($x, $c, 0)
    } elseif ($h -lt 180) {
        $rgb = @(0, $c, $x)
    } elseif ($h -lt 240) {
        $rgb = @(0, $x, $c)
    } elseif ($h -lt 300) {
        $rgb = @($x, 0, $c)
    } else {
        $rgb = @($c, 0, $x)
    }

    return @(
        [int][Math]::Round(($rgb[0] + $m) * 255),
        [int][Math]::Round(($rgb[1] + $m) * 255),
        [int][Math]::Round(($rgb[2] + $m) * 255)
    )
}

function Blend-Color {
    param([int[]]$A, [int[]]$B, [double]$T)

    $tClamped = [Math]::Max(0, [Math]::Min(1, $T))
    $smooth = $tClamped * $tClamped * (3 - (2 * $tClamped))
    return @(
        [int][Math]::Round($A[0] + (($B[0] - $A[0]) * $smooth)),
        [int][Math]::Round($A[1] + (($B[1] - $A[1]) * $smooth)),
        [int][Math]::Round($A[2] + (($B[2] - $A[2]) * $smooth))
    )
}

function Scale-Color {
    param([int[]]$Color, [double]$Factor)

    $f = [Math]::Max(0, [Math]::Min(1, $Factor))
    return @(
        [int][Math]::Round($Color[0] * $f),
        [int][Math]::Round($Color[1] * $f),
        [int][Math]::Round($Color[2] * $f)
    )
}

function Get-PaletteColor {
    param(
        [int[][]]$Palette,
        [double]$Phase
    )

    if ($Palette.Count -eq 1) {
        return $Palette[0]
    }

    $wrapped = (($Phase % 1) + 1) % 1
    $pos = $wrapped * $Palette.Count
    $idx = [Math]::Floor($pos)
    $next = ($idx + 1) % $Palette.Count
    $mix = $pos - $idx
    return Blend-Color -A $Palette[$idx] -B $Palette[$next] -T $mix
}

function New-EffectState {
    return [pscustomobject]@{
        RandomFrom = @(255, 0, 0)
        RandomTo = @(0, 220, 255)
        RandomSegment = -1
        Drift = 0.0
    }
}

function Get-KeyboardEffectColor {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][int]$Frame,
        [Parameter(Mandatory)][int]$Steps,
        [Parameter(Mandatory)][int[]]$BaseColor,
        [Parameter(Mandatory)]$State
    )

    $safeSteps = [Math]::Max(1, $Steps)
    $phase = ($Frame % $safeSteps) / [double]$safeSteps

    switch ($Name) {
        "Rainbow" {
            return Convert-HsvToRgb -Hue (360.0 * $Frame / $safeSteps) -Saturation 0.95 -Value 1.0
        }
        "Silk Rainbow" {
            return Convert-HsvToRgb -Hue (360.0 * $Frame / $safeSteps) -Saturation 0.82 -Value 0.9
        }
        "Pulse Rainbow" {
            $base = Convert-HsvToRgb -Hue (360.0 * $Frame / $safeSteps) -Saturation 0.95 -Value 1.0
            $pulse = 0.28 + (0.72 * ([Math]::Pow(([Math]::Sin(2 * [Math]::PI * $phase) + 1) / 2, 1.7)))
            return Scale-Color -Color $base -Factor $pulse
        }
        "Breathing" {
            $pulse = 0.14 + (0.86 * ([Math]::Pow(([Math]::Sin(2 * [Math]::PI * $phase) + 1) / 2, 1.9)))
            return Scale-Color -Color $BaseColor -Factor $pulse
        }
        "Fire" {
            $palette = @(
                @(255, 12, 0),
                @(255, 54, 0),
                @(255, 130, 0),
                @(255, 220, 28),
                @(255, 82, 0)
            )
            $flicker = 0.86 + ($script:KeyboardRgbRandom.NextDouble() * 0.14)
            return Scale-Color -Color (Get-PaletteColor -Palette $palette -Phase $phase) -Factor $flicker
        }
        "Ocean" {
            $palette = @(
                @(0, 30, 180),
                @(0, 120, 255),
                @(0, 235, 220),
                @(0, 80, 220)
            )
            return Get-PaletteColor -Palette $palette -Phase $phase
        }
        "Aurora" {
            $palette = @(
                @(28, 255, 120),
                @(0, 210, 255),
                @(122, 70, 255),
                @(255, 60, 190),
                @(28, 255, 120)
            )
            return Get-PaletteColor -Palette $palette -Phase $phase
        }
        "Cyberpunk" {
            $palette = @(
                @(255, 0, 170),
                @(125, 0, 255),
                @(0, 220, 255),
                @(255, 0, 170)
            )
            return Get-PaletteColor -Palette $palette -Phase $phase
        }
        "Police" {
            $beat = $Frame % 12
            if ($beat -lt 2) { return @(255, 0, 0) }
            if ($beat -lt 4) { return @(20, 0, 0) }
            if ($beat -lt 6) { return @(255, 0, 0) }
            if ($beat -lt 8) { return @(0, 0, 35) }
            if ($beat -lt 10) { return @(0, 55, 255) }
            return @(0, 0, 35)
        }
        "Random Smooth" {
            $segment = [Math]::Max(16, [Math]::Floor($safeSteps / 2))
            $currentSegment = [Math]::Floor($Frame / $segment)
            if ($State.RandomSegment -ne $currentSegment) {
                $State.RandomSegment = $currentSegment
                $State.RandomFrom = $State.RandomTo
                $State.RandomTo = @(
                    $script:KeyboardRgbRandom.Next(20, 256),
                    $script:KeyboardRgbRandom.Next(20, 256),
                    $script:KeyboardRgbRandom.Next(20, 256)
                )
            }
            return Blend-Color -A $State.RandomFrom -B $State.RandomTo -T (($Frame % $segment) / [double]$segment)
        }
        "Fake Beat" {
            $base = Convert-HsvToRgb -Hue (360.0 * [Math]::Floor($Frame / 14) / 18) -Saturation 0.9 -Value 1.0
            $beat = $Frame % 14
            $power = if ($beat -eq 0) { 1.0 } elseif ($beat -eq 1) { 0.72 } elseif ($beat -lt 5) { 0.32 } else { 0.11 }
            return Scale-Color -Color $base -Factor $power
        }
        default {
            return Convert-HsvToRgb -Hue (360.0 * $Frame / $safeSteps)
        }
    }
}

function Get-KeyboardRgbEffects {
    return @(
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
    )
}
