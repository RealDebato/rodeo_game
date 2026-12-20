#!/usr/bin/env bash
# Builds, signs and uploads the iOS app to App Store Connect (TestFlight). Run ON A MAC.
#
# Input: the Xcode project exported by Godot (tools/export_ios_project.ps1 on Windows, or
# Godot on the Mac: Project > Export > iOS). Run this script inside that folder (the one that
# contains LaserDeTumbling.xcodeproj), or pass the folder as first argument:
#
#   bash build_on_mac.sh                 # archive + upload to App Store Connect
#   bash build_on_mac.sh --ipa-only      # archive + write the .ipa only (upload with Transporter)
#   bash build_on_mac.sh path/to/folder --ipa-only
#
# Requirements: Xcode (current version from the Mac App Store), signed in under
# Xcode > Settings > Accounts with the Apple ID of the developer team, and the app record
# created in App Store Connect with bundle ID com.rodeogames.laserdetumbling.
# Signing is automatic: Xcode creates the distribution certificate and profile when needed.
set -euo pipefail

PROJECT_DIR="."
DESTINATION="upload"
for arg in "$@"; do
	case "$arg" in
		--ipa-only) DESTINATION="export" ;;
		*) PROJECT_DIR="$arg" ;;
	esac
done
cd "$PROJECT_DIR"

PROJECT="LaserDeTumbling.xcodeproj"
SCHEME="LaserDeTumbling"
BUILD_DIR="build"
ARCHIVE="$BUILD_DIR/LaserDeTumbling.xcarchive"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

[[ -d "$PROJECT" ]] || { echo "No $PROJECT in $(pwd) – run this in the exported Xcode project folder." >&2; exit 1; }
command -v xcodebuild >/dev/null || { echo "xcodebuild not found – install Xcode and run: sudo xcode-select -s /Applications/Xcode.app" >&2; exit 1; }

TEAM_ID="$(grep -m1 -oE 'DEVELOPMENT_TEAM = [A-Z0-9]{10}' "$PROJECT/project.pbxproj" | awk '{print $3}')"
[[ -n "$TEAM_ID" ]] || { echo "No DEVELOPMENT_TEAM in the project – set the Team ID in Godot's iOS preset and export again." >&2; exit 1; }

OPTIONS_TEMPLATE="ExportOptions.plist"
[[ -f "$OPTIONS_TEMPLATE" ]] || OPTIONS_TEMPLATE="$SCRIPT_DIR/ExportOptions.plist"
mkdir -p "$BUILD_DIR"
OPTIONS="$BUILD_DIR/ExportOptions.plist"
sed -e "s/TEAM_ID_PLACEHOLDER/$TEAM_ID/" \
	-e "s#<string>upload</string>#<string>$DESTINATION</string>#" "$OPTIONS_TEMPLATE" > "$OPTIONS"

echo "==> Archiving (team $TEAM_ID)"
xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
	-destination 'generic/platform=iOS' -archivePath "$ARCHIVE" \
	-allowProvisioningUpdates archive

echo "==> Exporting ($DESTINATION)"
xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportOptionsPlist "$OPTIONS" \
	-exportPath "$BUILD_DIR/export" -allowProvisioningUpdates

if [[ "$DESTINATION" == "upload" ]]; then
	echo "Uploaded. The build appears in App Store Connect > TestFlight after processing (5–30 min)."
else
	echo "IPA written to $BUILD_DIR/export/ – upload it with Apple's Transporter app."
fi
