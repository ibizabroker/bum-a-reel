#!/usr/bin/env bash
set -euo pipefail

# Extra arguments are build settings for xcodebuild, for example MARKETING_VERSION=0.1.1.
# DOWNLOAD_URL_PREFIX and SPARKLE_ED_KEY_FILE override the release URL and the keychain key.

cd "$(dirname "$0")/.."

APP_NAME="Bum a Reel"
VOLUME_NAME="Bum a Reel"
BUILD_DIR="build"
DERIVED="$BUILD_DIR/DerivedData"
APP="$DERIVED/Build/Products/Release/$APP_NAME.app"

xcodegen generate

VERSION="$(xcodebuild -project BumAReel.xcodeproj -scheme BumAReel -configuration Release -showBuildSettings "$@" 2>/dev/null \
  | awk '$1 == "MARKETING_VERSION" { print $3; exit }')"
[ -n "$VERSION" ] || { echo "could not read MARKETING_VERSION" >&2; exit 1; }
DMG="$BUILD_DIR/BumAReel-$VERSION.dmg"
ZIP="$BUILD_DIR/BumAReel-$VERSION.zip"
DOWNLOAD_URL_PREFIX="${DOWNLOAD_URL_PREFIX:-https://github.com/ibizabroker/bum-a-reel/releases/download/v$VERSION/}"

rm -rf "$APP"
# netrc keeps package resolution from asking for the github.com keychain item.
xcodebuild -project BumAReel.xcodeproj -scheme BumAReel -configuration Release \
  -derivedDataPath "$DERIVED" -packageAuthorizationProvider netrc build "$@"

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

FEED="$BUILD_DIR/appcast"
rm -rf "$FEED" "$ZIP" "$BUILD_DIR/appcast.xml"
mkdir -p "$FEED"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"
cp "$ZIP" "$FEED/"
"$DERIVED/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_appcast" \
  ${SPARKLE_ED_KEY_FILE:+--ed-key-file "$SPARKLE_ED_KEY_FILE"} \
  --download-url-prefix "$DOWNLOAD_URL_PREFIX" -o "$BUILD_DIR/appcast.xml" "$FEED"
rm -rf "$FEED"
# generate_appcast only warns when the key does not match SUPublicEDKey, and then leaves the update unsigned.
grep -q 'sparkle:edSignature=' "$BUILD_DIR/appcast.xml" || { echo "appcast.xml is unsigned: the EdDSA key does not match SUPublicEDKey" >&2; exit 1; }

echo "built $DMG, $ZIP and $BUILD_DIR/appcast.xml"
