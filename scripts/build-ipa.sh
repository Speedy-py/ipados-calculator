#!/bin/bash
# Builds an unsigned, arm64-only IPA for physical iOS/iPadOS 17+ devices (ready for KSign).
#
# Usage:
#   ./scripts/build-ipa.sh                # build unsigned IPA
#   BUNDLE_ID=com.myname.calc ./scripts/build-ipa.sh   # custom bundle identifier
#   ./scripts/build-ipa.sh test           # run XCTest suite on the iOS Simulator
#
# Requires macOS with Xcode 15+ and command line tools:
#   xcode-select --install

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_DIR"

PROJECT="CalculatorApp.xcodeproj"
SCHEME="CalculatorApp"
BUNDLE_ID="${BUNDLE_ID:-com.ipadoscalculator.app}"
BUILD_DIR="$PROJECT_DIR/build"
SYMROOT="$BUILD_DIR/Build"
OBJROOT="$BUILD_DIR/Obj"
IPA="$BUILD_DIR/CalculatorApp-unsigned.ipa"

COMMON_SETTINGS=(
  "PRODUCT_BUNDLE_IDENTIFIER=$BUNDLE_ID"
  "IPHONEOS_DEPLOYMENT_TARGET=17.0"
  "ARCHS=arm64"
  "ONLY_ACTIVE_ARCH=NO"
  "TARGETED_DEVICE_FAMILY=1,2"
  "CODE_SIGNING_ALLOWED=NO"
  "CODE_SIGNING_REQUIRED=NO"
  "CODE_SIGN_IDENTITY="
  "CODE_SIGN_STYLE=Manual"
  "ENTITLEMENTS_REQUIRED=NO"
  "SUPPORTS_MACCATALYST=NO"
  "SYMROOT=$SYMROOT"
  "OBJROOT=$OBJROOT"
)

if [ "${1:-}" = "test" ]; then
  echo "==> Running unit tests"
  xcodebuild test \
    -project "$PROJECT" \
    -scheme "$SCHEME" \
    -configuration Debug \
    -destination 'platform=iOS Simulator,name=iPhone 15' \
    "${COMMON_SETTINGS[@]}"
  exit 0
fi

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "ERROR: xcodebuild not found. Run this script on macOS with Xcode 15+." >&2
  exit 1
fi

echo "==> Cleaning"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

echo "==> Building unsigned arm64 app (bundle id: $BUNDLE_ID)"
xcodebuild build \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -sdk iphoneos \
  "${COMMON_SETTINGS[@]}"

APP="$SYMROOT/Release-iphoneos/CalculatorApp.app"
if [ ! -d "$APP" ]; then
  echo "ERROR: Expected app bundle not found at $APP" >&2
  exit 1
fi

echo "==> Packaging unsigned IPA"
mkdir -p "$BUILD_DIR/Payload"
cp -R "$APP" "$BUILD_DIR/Payload/"
rm -rf "$BUILD_DIR/Payload/CalculatorApp.app/_CodeSignature"
rm -f "$BUILD_DIR/Payload/CalculatorApp.app/embedded.mobileprovision"
find "$BUILD_DIR/Payload" -name '._*' -delete
(cd "$BUILD_DIR" && ditto -c -k --sequesterRsrc --keepParent Payload "$IPA")

echo
echo "==> Verification"
if [ ! -s "$IPA" ]; then
  echo "ERROR: IPA was not created or is empty: $IPA" >&2
  exit 1
fi
unzip -tq "$IPA" >/dev/null
BINARY="$BUILD_DIR/Payload/CalculatorApp.app/CalculatorApp"
INFO="$BUILD_DIR/Payload/CalculatorApp.app/Info.plist"
lipo -info "$BINARY"
ARCHS="$(lipo -archs "$BINARY")"
if [ "$ARCHS" != "arm64" ]; then
  echo "ERROR: Expected arm64-only binary, got: $ARCHS" >&2
  exit 1
fi
MIN_OS="$(plutil -extract MinimumOSVersion raw "$INFO")"
BUNDLE="$(plutil -extract CFBundleIdentifier raw "$INFO")"
echo "MinimumOSVersion: $MIN_OS"
echo "CFBundleIdentifier: $BUNDLE"
if [ "$MIN_OS" != "17.0" ]; then
  echo "ERROR: Expected MinimumOSVersion 17.0, got: $MIN_OS" >&2
  exit 1
fi
echo
echo "SUCCESS: $IPA"
echo "Sign this IPA with KSign and install on iPadOS 17+ (arm64)."
