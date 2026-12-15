#!/usr/bin/env bash
# Mac build as a .dmg (drag the app to Applications). Runs on a Mac only (Xcode + CocoaPods).
# One universal app: Apple silicon (M1…) and Intel Macs, macOS 12 or newer.
#
#   ./tool/build_macos_dmg.sh                       live server (https://lms.itacademypro.com)
#   API_BASE_URL=https://other.example ./tool/build_macos_dmg.sh
#
# Other people's Macs open the app without a warning only when it is signed with a
# "Developer ID Application" certificate and notarized by Apple. Optional:
#   DEVELOPER_ID="Developer ID Application: Your Company (TEAMID)"
#   NOTARY_PROFILE=lms-notary   (made once: xcrun notarytool store-credentials lms-notary --apple-id … --team-id …)
# Without them the DMG works on your own Mac; others must right-click the app > Open the first time.
#
# Payments in the Mac app: the website gateways the admin turned on (opened in the browser).
# Apple In-App Purchase is for the iPhone / iPad app (App Store) only.
#
# Result: dist/LMS-ITACADEMY-PRO-<version>.dmg
set -euo pipefail
cd "$(dirname "$0")/.."

API="${API_BASE_URL:-https://lms.itacademypro.com}"
VERSION=$(grep '^version:' pubspec.yaml | sed 's/version: *//; s/+.*//')
NAME="LMS ITACADEMY PRO"

flutter pub get
(cd macos && pod install --repo-update)
flutter build macos --release \
  --dart-define=API_BASE_URL="$API" \
  --obfuscate --split-debug-info="build/symbols/macos-v$VERSION"

APP=$(ls -d build/macos/Build/Products/Release/*.app | head -1)

if [ -n "${DEVELOPER_ID:-}" ]; then
  codesign --force --deep --options runtime --timestamp \
    --entitlements macos/Runner/Release.entitlements --sign "$DEVELOPER_ID" "$APP"
fi

STAGE=build/dmg
rm -rf "$STAGE" && mkdir -p "$STAGE" dist
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

DMG="dist/LMS-ITACADEMY-PRO-$VERSION.dmg"
rm -f "$DMG"
hdiutil create -volname "$NAME" -srcfolder "$STAGE" -ov -format UDZO "$DMG"

if [ -n "${DEVELOPER_ID:-}" ]; then
  codesign --force --timestamp --sign "$DEVELOPER_ID" "$DMG"
  if [ -n "${NOTARY_PROFILE:-}" ]; then
    xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$DMG"
  fi
fi

echo
echo "DMG: $DMG"
