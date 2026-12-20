#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

APP_NAME="ContextParade"
BUNDLE_ID="com.contextparade.app"
MIN_MACOS="13.0"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
SDK_PATH="$(xcrun --show-sdk-path)"

BUILD_DIR="build"
DIST_DIR="dist"
APP_BUNDLE="${DIST_DIR}/${APP_NAME}.app"
CONTENTS_DIR="${APP_BUNDLE}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"

if [[ ! -f "resources/Info.plist" ]]; then
  echo "Error: resources/Info.plist not found." >&2
  exit 1
fi

if [[ ! -f "resources/AppIcon.icns" ]]; then
  echo "AppIcon.icns not found, generating via scripts/make_icon.py..."
  python3 scripts/make_icon.py
fi

mkdir -p "${BUILD_DIR}" "${DIST_DIR}"

COMMON_FLAGS=(
  -O
  -parse-as-library
  -sdk "${SDK_PATH}"
  -lsqlite3
  -framework AppKit
  -framework Carbon
  -framework QuartzCore
  -framework CoreGraphics
  -framework ImageIO
)

echo "Compiling arm64..."
swiftc "${COMMON_FLAGS[@]}" \
  -target "arm64-apple-macosx${MIN_MACOS}" \
  src/*.swift \
  -o "${BUILD_DIR}/${APP_NAME}-arm64"

echo "Compiling x86_64..."
swiftc "${COMMON_FLAGS[@]}" \
  -target "x86_64-apple-macosx${MIN_MACOS}" \
  src/*.swift \
  -o "${BUILD_DIR}/${APP_NAME}-x86_64"

echo "Assembling ${APP_BUNDLE}..."
rm -rf "${APP_BUNDLE}"
mkdir -p "${MACOS_DIR}" "${RESOURCES_DIR}/skins"

lipo -create \
  "${BUILD_DIR}/${APP_NAME}-arm64" \
  "${BUILD_DIR}/${APP_NAME}-x86_64" \
  -output "${MACOS_DIR}/${APP_NAME}"
chmod +x "${MACOS_DIR}/${APP_NAME}"

cp "resources/Info.plist" "${CONTENTS_DIR}/Info.plist"
cp "resources/AppIcon.icns" "${RESOURCES_DIR}/AppIcon.icns"

# Copy bundled skins cleanly without macOS metadata or temp files
rsync -a \
  --exclude '.DS_Store' \
  --exclude '._*' \
  --exclude '*.tmp' \
  --exclude 'preview_*.png' \
  skins/ "${RESOURCES_DIR}/skins/"

echo "Signing (${SIGN_IDENTITY})..."
codesign --force --deep --sign "${SIGN_IDENTITY}" --identifier "${BUNDLE_ID}" "${APP_BUNDLE}"

echo "Verifying..."
lipo -info "${MACOS_DIR}/${APP_NAME}"
codesign --verify --deep --strict --verbose=2 "${APP_BUNDLE}"
echo "Built: $(pwd)/${APP_BUNDLE} ($(du -sh "${APP_BUNDLE}" | awk '{print $1}'))"
