# GIGABYTE G5 Keyboard RGB

Single-zone RGB controller for GIGABYTE G5 MF / CLEVO `RGB15Color` keyboards.

## Launch

- `open_rainbow_gui.bat` opens the GUI.
- `start_rainbow.bat` starts the console rainbow loop.
- `restore_yellow.bat` restores the original yellow color.

## Effects

The GUI includes:

- Rainbow
- Silk Rainbow
- Pulse Rainbow
- Breathing
- Fire
- Ocean
- Aurora
- Police
- Cyberpunk
- Random Smooth
- Fake Beat

## Hardware Limit

This model reports keyboard type `RGB15Color`, not `Perkey`. Per-key WASD control was tested through CLEVO's own `PerkeyKB` API and the hardware ignored it, so this project intentionally focuses on polished single-zone effects.

## Compatibility

Confirmed working:

- GIGABYTE G5 MF

Expected to work if Windows detects the keyboard through CLEVO Control Center / `CLEVOCO.LedKeyboardSetting` as `RGB15Color`:

- GIGABYTE G5 MF5
- GIGABYTE G5 KF
- GIGABYTE G5 KF5
- GIGABYTE G5 MF5 2024
- GIGABYTE G5 KF5 2024
- ARDOR GAMING NEO G15 series with RGB keyboard and CLEVO Control Center / LED Keyboard Setting
- ARDOR GAMING NEO G17 series with RGB keyboard and CLEVO Control Center / LED Keyboard Setting

ARDOR GAMING models that are likely compatible, but should still be checked with `Get-AppxPackage CLEVOCO.LedKeyboardSetting`:

- ARDOR GAMING NEO G15-I5ND204
- ARDOR GAMING NEO G15-I5ND300
- ARDOR GAMING NEO G15-I5ND302
- ARDOR GAMING NEO G15-I5ND314
- ARDOR GAMING NEO G15-I7ND206
- ARDOR GAMING NEO G15-I7ND208
- ARDOR GAMING NEO G15-I7ND306
- ARDOR GAMING NEO G15-I7ND308
- ARDOR GAMING NEO G15-I7ND316
- ARDOR GAMING NEO G17-I5ND203
- ARDOR GAMING NEO G17-I7ND207

Likely compatible, but not tested here:

- Other GIGABYTE G5 models based on CLEVO firmware with a 1-zone / 15-color RGB keyboard.
- Other CLEVO rebrands that use `CLEVOCO.LedKeyboardSetting` and report keyboard type `RGB15Color`.
- Other ARDOR GAMING laptops that use CLEVO Control Center / `CLEVOCO.LedKeyboardSetting` and expose a single-zone or 15-color RGB keyboard.

Not supported by this project:

- Per-key RGB keyboards. They use a different control path.
- White-only keyboards.
- Keyboards controlled only by vendor-specific software that does not install `CLEVOCO.LedKeyboardSetting`.
- External USB RGB keyboards.

Quick compatibility check:

```powershell
Get-AppxPackage CLEVOCO.LedKeyboardSetting
```

If the package exists and the keyboard is visible in LED Keyboard Setting as a 15-color / single-zone RGB keyboard, this project should be able to control it.

## Files

- `KeyboardRgb.Core.ps1` contains the keyboard bridge and effect engine.
- `keyboard_rainbow_gui.ps1` contains the WinForms GUI.
- `software_rainbow_wmi.ps1` contains the console loop.
- `keyboard_rgb.settings.json` is created automatically when the GUI closes.
