#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

APP_NAME="ContextParade"
DIST_DIR="dist"
BUILD_DIR="build"
APP_BUNDLE="${DIST_DIR}/${APP_NAME}.app"
STAGING_DIR="${BUILD_DIR}/dmg_staging"

VERSION="${VERSION:-$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' resources/Info.plist 2>/dev/null || echo '1.0.0')}"
DMG_NAME="${APP_NAME}-v${VERSION}-universal.dmg"
DMG_PATH="${DIST_DIR}/${DMG_NAME}"
SHA_PATH="${DMG_PATH}.sha256"

if [[ "${1:-}" == "--rebuild" || ! -d "${APP_BUNDLE}" ]]; then
  echo "Building ${APP_BUNDLE} first..."
  bash build_app.sh
fi

echo "Preparing DMG staging directory..."
rm -rf "${STAGING_DIR}" "${DMG_PATH}" "${SHA_PATH}"
mkdir -p "${STAGING_DIR}"

# Preserve bundle structure, permissions, and signature cleanly
ditto "${APP_BUNDLE}" "${STAGING_DIR}/${APP_NAME}.app"
ln -s /Applications "${STAGING_DIR}/Applications"

echo "Creating ${DMG_PATH}..."
hdiutil create \
  -volname "${APP_NAME}" \
  -srcfolder "${STAGING_DIR}" \
  -ov \
  -format UDZO \
  -imagekey zlib-level=9 \
  "${DMG_PATH}"

rm -rf "${STAGING_DIR}"

echo "Verifying DMG integrity..."
hdiutil verify "${DMG_PATH}"

(
  cd "${DIST_DIR}"
  shasum -a 256 "${DMG_NAME}" > "${DMG_NAME}.sha256"
)

echo "Built: $(pwd)/${DMG_PATH} ($(du -sh "${DMG_PATH}" | awk '{print $1}'))"
echo "SHA256: $(cat "${SHA_PATH}")"
