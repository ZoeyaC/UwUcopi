#!/bin/bash
set -euo pipefail

CONFIG="${1:-release}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BIN="$PROJECT_DIR/.build/$CONFIG/UwUcopi"
APP="$PROJECT_DIR/.build/UwUcopi.app"
CONTENTS="$APP/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RESOURCES_DIR="$CONTENTS/Resources"

echo "🔨 Building UwUcopi.app bundle..."

# Clean previous
rm -rf "$APP"

# Create bundle structure
mkdir -p "$MACOS_DIR"
mkdir -p "$RESOURCES_DIR"

# Copy binary
cp "$BIN" "$MACOS_DIR/UwUcopi"
chmod +x "$MACOS_DIR/UwUcopi"

# Copy Info.plist
cp "$PROJECT_DIR/Resources/Info.plist" "$CONTENTS/Info.plist"

# Copy entitlements (for reference)
cp "$PROJECT_DIR/Resources/UwUcopi.entitlements" "$RESOURCES_DIR/UwUcopi.entitlements"

# Ad-hoc codesign (allows the app to run locally)
echo "🔏 Ad-hoc signing..."
codesign --force --deep --sign - "$APP" 2>/dev/null || echo "⚠️  codesign not available (non-critical for dev)"

echo "✅ Built: $APP"
