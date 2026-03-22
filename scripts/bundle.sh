#!/bin/bash
# Creates a proper .app bundle from the swift build output.
set -euo pipefail

APP_NAME="Scan my Permissions"
BUILD_DIR=".build"
BUNDLE_DIR="${BUILD_DIR}/${APP_NAME}.app"
EXECUTABLE="Scan my Permissions"

echo "Building…"
swift build 2>&1

echo "Creating app bundle…"
rm -rf "$BUNDLE_DIR"
mkdir -p "${BUNDLE_DIR}/Contents/MacOS"
mkdir -p "${BUNDLE_DIR}/Contents/Resources"

cp "${BUILD_DIR}/debug/${EXECUTABLE}" "${BUNDLE_DIR}/Contents/MacOS/"
cp Resources/Info.plist "${BUNDLE_DIR}/Contents/"

echo "Done: ${BUNDLE_DIR}"
echo "Run: open \"${BUNDLE_DIR}\""
