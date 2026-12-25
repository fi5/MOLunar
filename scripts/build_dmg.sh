#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="MOLunar"
APP_VERSION="${APP_VERSION:-1.0.2}"
BUILD_DIR="$ROOT_DIR/build"
DMG_SUFFIX=""
if [[ "${OFFLINE_BUILD:-0}" == "1" ]]; then
  BUILD_DIR="$ROOT_DIR/build/offline"
  DMG_SUFFIX="-offline"
fi
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
DMG_STAGING="$BUILD_DIR/dmg-staging"
DMG_PATH="$BUILD_DIR/${APP_NAME}-v${APP_VERSION}${DMG_SUFFIX}.dmg"

if [[ ! -d "$APP_BUNDLE" ]]; then
  echo "App bundle not found, running build_app.sh first..."
  APP_VERSION="$APP_VERSION" "$ROOT_DIR/scripts/build_app.sh"
fi

echo "==> Creating DMG at $DMG_PATH ..."
rm -rf "$DMG_STAGING" "$DMG_PATH"
mkdir -p "$DMG_STAGING"
cp -R "$APP_BUNDLE" "$DMG_STAGING/$APP_NAME.app"
ln -s /Applications "$DMG_STAGING/Applications"

hdiutil create \
  -volname "$APP_NAME" \
  -srcfolder "$DMG_STAGING" \
  -ov \
  -format UDZO \
  "$DMG_PATH"

rm -rf "$DMG_STAGING"
echo "==> Done! DMG created at: $DMG_PATH"
ls -lh "$DMG_PATH"
