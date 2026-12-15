#!/usr/bin/env bash
# iPhone / iPad build (.ipa) for the App Store / TestFlight. Runs on a Mac only (Xcode + CocoaPods).
#
#   ./tool/build_ios_ipa.sh                         live server (https://lms.itacademypro.com)
#   API_BASE_URL=https://other.example ./tool/build_ios_ipa.sh
#
# Before the first build (once): open ios/Runner.xcworkspace in Xcode > Runner > Signing & Capabilities:
#   Team = your Apple Developer team, Bundle Identifier = lms.itacademypro.com,
#   + Capability "In-App Purchase".
# Result: build/ios/ipa/*.ipa  → upload with the Transporter app (or Xcode > Organizer).
set -euo pipefail
cd "$(dirname "$0")/.."

API="${API_BASE_URL:-https://lms.itacademypro.com}"
VERSION=$(grep '^version:' pubspec.yaml | sed 's/version: *//; s/+.*//')

flutter pub get
(cd ios && pod install --repo-update)
flutter build ipa --release \
  --dart-define=API_BASE_URL="$API" \
  --obfuscate --split-debug-info="build/symbols/ios-v$VERSION"

echo
echo "IPA: $(ls build/ios/ipa/*.ipa)"
echo "Keep build/symbols/ios-v$VERSION (needed to read crash reports)."
