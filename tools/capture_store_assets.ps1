<#
.SYNOPSIS
    Regenerates all store graphics: icons, Play feature graphic and screenshots for both stores.

.DESCRIPTION
    1. tools/export_icons.gd (headless): app icons in assets/icons/ + Play icon.
    2. tools/capture_store_screenshots.gd (opens a game window per size – do not click into it):
         release/android/graphics/feature_graphic_1024x500.png
         release/itch/cover_630x500.png                 itch.io cover image
         release/android/graphics/screenshots/         1920 x 1080  (Google Play phone + tablet)
         release/ios/screenshots/iphone_6.9in/         2868 x 1320  (App Store, iPhone 6.9")
         release/ios/screenshots/ipad_13in/            2752 x 2064  (App Store, iPad 13"; rendered
                                                       at 1376 x 1032 and upscaled 2x, because
                                                       Windows clamps windows to the monitor height)
    Re-run after visual changes to the game.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\capture_store_assets.ps1
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$ProjectRoot = Split-Path -Parent $PSScriptRoot

$godot = [Environment]::GetEnvironmentVariable('GODOT')
if (-not $godot) { $godot = [Environment]::GetEnvironmentVariable('GODOT', 'User') }
if (-not $godot -or -not (Test-Path $godot)) { throw 'GODOT not set. Run tools\setup_windows.ps1 first.' }

function Invoke-Godot([string[]]$GodotArgs, [string]$What) {
    Write-Host "==> $What" -ForegroundColor Cyan
    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try { & $godot @GodotArgs } finally { $ErrorActionPreference = $previous }
    if ($LASTEXITCODE -ne 0) { throw "$What failed with exit code $LASTEXITCODE" }
}

$capture = 'res://tools/capture_store_screenshots.gd'
Invoke-Godot @('--headless', '--path', $ProjectRoot, '-s', 'res://tools/export_icons.gd') 'Icons'
Invoke-Godot @('--headless', '--path', $ProjectRoot, '--import') 'Import new icons'
Invoke-Godot @('--path', $ProjectRoot, '--resolution', '2048x1000', '-s', $capture, '--',
    '--feature-graphic=release/android/graphics/feature_graphic_1024x500.png') 'Play feature graphic'
Invoke-Godot @('--path', $ProjectRoot, '--resolution', '1260x1000', '-s', $capture, '--',
    '--cover=release/itch/cover_630x500.png', '--graphic-size=630x500') 'itch.io cover'
Invoke-Godot @('--path', $ProjectRoot, '--resolution', '1920x1080', '-s', $capture, '--',
    '--out=release/android/graphics/screenshots') 'Google Play screenshots (1920x1080)'
Invoke-Godot @('--path', $ProjectRoot, '--resolution', '2868x1320', '-s', $capture, '--',
    '--out=release/ios/screenshots/iphone_6.9in') 'App Store iPhone 6.9" screenshots (2868x1320)'
Invoke-Godot @('--path', $ProjectRoot, '--resolution', '1376x1032', '-s', $capture, '--',
    '--out=release/ios/screenshots/ipad_13in', '--upscale=2') 'App Store iPad 13" screenshots (2752x2064)'
Write-Host 'Done.' -ForegroundColor Green
