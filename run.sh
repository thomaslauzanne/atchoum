#!/bin/zsh
# Build Atchoum and launch it on the booted simulator.
set -euo pipefail
cd "$(dirname "$0")"

xcodegen generate --quiet
xcodebuild -project Atchoum.xcodeproj -scheme Atchoum \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath build build \
  | grep -E "error:|BUILD (SUCCEEDED|FAILED)" || true

APP=build/Build/Products/Debug-iphonesimulator/Atchoum.app
[[ -d $APP ]] || exit 1
xcrun simctl install booted "$APP"
xcrun simctl launch --terminate-running-process booted com.thomas.atchoum
