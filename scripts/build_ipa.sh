#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

DERIVED_DATA="${DERIVED_DATA:-/tmp/UnboundDD}"
MODULE_CACHE="${MODULE_CACHE:-/tmp/UnboundMC}"
DIST_DIR="$ROOT_DIR/dist"
IPA_NAME="${IPA_NAME:-Postep.ipa}"
IPA_PATH="$DIST_DIR/$IPA_NAME"
STAGING_DIR="/tmp/UnboundIPAStaging"

mkdir -p "$DERIVED_DATA" "$MODULE_CACHE" "$DIST_DIR"
rm -rf "$STAGING_DIR"
mkdir -p "$STAGING_DIR/Payload"

echo "[1/5] Generowanie projektu Xcode..."
python3 scripts/generate_xcodeproj.py

echo "[2/5] Budowanie Release dla iphoneos..."
TMPDIR=/tmp xcodebuild build \
  -project Unbound.xcodeproj \
  -scheme Unbound \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  MODULE_CACHE_DIR="$MODULE_CACHE" \
  CLANG_MODULE_CACHE_PATH="$MODULE_CACHE" \
  SWIFT_MODULE_CACHE_PATH="$MODULE_CACHE" \
  OTHER_SWIFT_FLAGS='$(inherited) -disable-sandbox -module-cache-path /tmp/UnboundMC'

APP_PATH="$DERIVED_DATA/Build/Products/Release-iphoneos/Unbound.app"
if [[ ! -d "$APP_PATH" ]]; then
  echo "BŁĄD: Nie znaleziono zbudowanej aplikacji pod $APP_PATH" >&2
  exit 1
fi

echo "[3/5] Podpisywanie ad-hoc z osadzeniem entitlements App Group (pod SideStore)..."
STAGED_APP="$STAGING_DIR/Payload/Unbound.app"
cp -R "$APP_PATH" "$STAGED_APP"

codesign --force --sign - "$STAGED_APP/Frameworks/UnboundCore.framework"
codesign --force --sign - --entitlements "$ROOT_DIR/UnboundWidget/UnboundWidget.entitlements" "$STAGED_APP/PlugIns/UnboundWidget.appex"
codesign --force --sign - --entitlements "$ROOT_DIR/UnboundContentBlocker/UnboundContentBlocker.entitlements" "$STAGED_APP/PlugIns/UnboundContentBlocker.appex"
codesign --force --sign - --entitlements "$ROOT_DIR/Unbound/Unbound.entitlements" "$STAGED_APP"

echo "[4/5] Pakowanie Payload/Unbound.app -> dist/$IPA_NAME..."
rm -f "$DIST_DIR/Unbound.ipa" "$IPA_PATH"
(cd "$STAGING_DIR" && zip -qry "$IPA_PATH" Payload)

echo "[5/5] Weryfikacja .ipa, podpisu ad-hoc i entitlements..."
codesign -d --entitlements :- "$STAGED_APP"
codesign -d --entitlements :- "$STAGED_APP/PlugIns/UnboundWidget.appex"
codesign -d --entitlements :- "$STAGED_APP/PlugIns/UnboundContentBlocker.appex"
unzip -l "$IPA_PATH" | grep -E "Unbound\.app/(Info\.plist|Unbound|PlugIns/|Frameworks/|_CodeSignature/)"
ls -lh "$IPA_PATH"
