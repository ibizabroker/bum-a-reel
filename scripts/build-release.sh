#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="Bum a Reel"
VOLUME_NAME="Bum a Reel"
BUILD_DIR="build"
DERIVED="$BUILD_DIR/DerivedData"
APP="$DERIVED/Build/Products/Release/$APP_NAME.app"

xcodegen generate

VERSION="$(xcodebuild -project BumAReel.xcodeproj -scheme BumAReel -configuration Release -showBuildSettings 2>/dev/null \
  | awk '$1 == "MARKETING_VERSION" { print $3; exit }')"
[ -n "$VERSION" ] || { echo "could not read MARKETING_VERSION" >&2; exit 1; }
DMG="$BUILD_DIR/BumAReel-$VERSION.dmg"

rm -rf "$APP"
xcodebuild -project BumAReel.xcodeproj -scheme BumAReel -configuration Release \
  -derivedDataPath "$DERIVED" build

codesign --verify --deep --strict "$APP"
SIGNATURE="$(codesign -dv "$APP" 2>&1)"
echo "$SIGNATURE"
grep -q "Signature=adhoc" <<<"$SIGNATURE" || { echo "app is not ad-hoc signed" >&2; exit 1; }

STAGE="$BUILD_DIR/dmg-stage"
rm -rf "$STAGE" "$DMG"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/$APP_NAME.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "$VOLUME_NAME" -srcfolder "$STAGE" -ov -format UDZO "$DMG"
rm -rf "$STAGE"

echo "built $DMG"
