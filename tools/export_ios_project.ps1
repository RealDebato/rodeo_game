<#
.SYNOPSIS
    Exports the iOS Xcode project on Windows and zips it for building on a Mac.

.DESCRIPTION
    Apple only lets a Mac build and sign an iOS app. Godot on Windows can still export the complete
    Xcode project (preset "iOS" in export_presets.cfg); this script does that and packs it into
    build\ios\LaserDeTumbling-xcode.zip. Copy the zip to the Mac and run
    release/ios/build_on_mac.sh there (see release/ios/README.md).

    Needs the Apple Developer Team ID in the "iOS" preset (application/app_store_team_id). It is
    not a secret (it is part of every signed app), so it may be committed. Pass -TeamId once to
    write it into export_presets.cfg.

.PARAMETER TeamId
    10-character Apple Developer Team ID (developer.apple.com -> Account -> Membership details).

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\export_ios_project.ps1 -TeamId ABCDE12345
#>
[CmdletBinding()]
param([string]$TeamId)

$ErrorActionPreference = 'Stop'
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$Presets = Join-Path $ProjectRoot 'export_presets.cfg'
$OutDir = Join-Path $ProjectRoot 'build\ios\xcode'
$Zip = Join-Path $ProjectRoot 'build\ios\LaserDeTumbling-xcode.zip'

$godot = [Environment]::GetEnvironmentVariable('GODOT')
if (-not $godot) { $godot = [Environment]::GetEnvironmentVariable('GODOT', 'User') }
if (-not $godot -or -not (Test-Path $godot)) { throw 'GODOT not set. Run tools\setup_windows.ps1 first.' }

$text = [IO.File]::ReadAllText($Presets)
if ($TeamId) {
    if ($TeamId -notmatch '^[A-Z0-9]{10}$') { throw "Team ID must be 10 characters A-Z/0-9, got '$TeamId'." }
    $text = $text -replace 'application/app_store_team_id="[^"]*"', "application/app_store_team_id=`"$TeamId`""
    [IO.File]::WriteAllText($Presets, $text)   # keeps LF line endings
    Write-Host "Team ID $TeamId written to export_presets.cfg" -ForegroundColor Cyan
}
if ($text -match 'application/app_store_team_id=""') {
    throw 'No Apple Team ID in the iOS preset. Run again with -TeamId <your 10-character Team ID>.'
}

if (Test-Path $OutDir) { Remove-Item $OutDir -Recurse -Force }
New-Item -ItemType Directory -Force $OutDir | Out-Null
$gdignore = Join-Path $ProjectRoot 'build\.gdignore'
if (-not (Test-Path $gdignore)) { New-Item -ItemType File $gdignore | Out-Null }

Write-Host '==> Exporting Xcode project (preset "iOS")' -ForegroundColor Cyan
$previous = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
try {
    & $godot --headless --path $ProjectRoot --import | Out-Null
    # The ".ipa can only be built on macOS" warning is expected here.
    & $godot --headless --path $ProjectRoot --export-release 'iOS' (Join-Path $OutDir 'LaserDeTumbling.ipa') |
        Select-String -Pattern 'ERROR|WARNING' | ForEach-Object { Write-Host "    $_" }
} finally { $ErrorActionPreference = $previous }
if (-not (Test-Path (Join-Path $OutDir 'LaserDeTumbling.xcodeproj'))) { throw 'Export failed: no Xcode project was created.' }

Write-Host '==> Zipping' -ForegroundColor Cyan
if (Test-Path $Zip) { Remove-Item $Zip -Force }
Copy-Item (Join-Path $ProjectRoot 'release\ios\build_on_mac.sh') $OutDir
Copy-Item (Join-Path $ProjectRoot 'release\ios\ExportOptions.plist') $OutDir
# Windows' built-in tar.exe (bsdtar) writes zips much faster than Compress-Archive on these large files.
Push-Location $OutDir
try { & tar.exe -a -c -f $Zip * ; if ($LASTEXITCODE -ne 0) { throw "tar failed ($LASTEXITCODE)" } } finally { Pop-Location }
Write-Host ("    {0} ({1:N0} MB) -> copy to the Mac, unzip, run: bash build_on_mac.sh" -f $Zip, ((Get-Item $Zip).Length / 1MB)) -ForegroundColor Green
