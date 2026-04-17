#!/bin/bash
set -euo pipefail

# ─── Config ───────────────────────────────────────────────────────────────────
APP_NAME="DevCleanup"
BUNDLE_ID="com.inolan.dev-cleanup"
VERSION="1.0.0"
MIN_MACOS="13.0"
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/.build/release"
DIST_DIR="$ROOT_DIR/dist"
BUNDLE="$DIST_DIR/$APP_NAME.app"
SIGN_IDENTITY="${SIGN_IDENTITY:-}"   # export SIGN_IDENTITY="Developer ID..." for real signing

# ─── Colors ───────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
info()    { echo -e "${BLUE}▶${NC} $*"; }
success() { echo -e "${GREEN}✓${NC} $*"; }
warn()    { echo -e "${YELLOW}⚠${NC} $*"; }
error()   { echo -e "${RED}✗${NC} $*"; exit 1; }

# ─── Parse args ───────────────────────────────────────────────────────────────
NOTARIZE=false
while [[ $# -gt 0 ]]; do
  case $1 in
    --notarize) NOTARIZE=true ;;
    --version)  VERSION="$2"; shift ;;
    --sign)     SIGN_IDENTITY="$2"; shift ;;
    --help)
      echo "Usage: $0 [--version x.y.z] [--sign 'Developer ID...' [--notarize]] [--help]"
      echo ""
      echo "  --version   Set app version (default: $VERSION)"
      echo "  --sign      Apple Developer ID cert name for real signing"
      echo "  --notarize  Submit to Apple notarization (requires --sign, APPLE_ID, TEAM_ID, APP_PASSWORD env vars)"
      exit 0 ;;
    *) error "Unknown option: $1" ;;
  esac
  shift
done

echo ""
echo "  $APP_NAME — build script"
echo "  version $VERSION | macOS $MIN_MACOS+"
echo ""

# ─── Step 1: Build ────────────────────────────────────────────────────────────
info "Building release binary..."
cd "$ROOT_DIR"
swift build -c release 2>&1 | grep -E "error:|warning:|Build complete" || true

BINARY="$BUILD_DIR/$APP_NAME"
[[ -f "$BINARY" ]] || error "Build failed — binary not found at $BUILD_DIR"
success "Build complete → $(du -sh "$BINARY" | cut -f1)"

# ─── Step 2: Bundle ───────────────────────────────────────────────────────────
info "Creating .app bundle..."
rm -rf "$DIST_DIR"
mkdir -p "$BUNDLE/Contents/MacOS" "$BUNDLE/Contents/Resources"

cp "$BINARY" "$BUNDLE/Contents/MacOS/$APP_NAME"

cat > "$BUNDLE/Contents/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>      <string>$APP_NAME</string>
    <key>CFBundleIdentifier</key>      <string>$BUNDLE_ID</string>
    <key>CFBundleName</key>            <string>$APP_NAME</string>
    <key>CFBundleDisplayName</key>     <string>Dev Cleanup</string>
    <key>CFBundleVersion</key>         <string>$VERSION</string>
    <key>CFBundleShortVersionString</key> <string>$VERSION</string>
    <key>CFBundlePackageType</key>     <string>APPL</string>
    <key>LSMinimumSystemVersion</key>  <string>$MIN_MACOS</string>
    <key>NSHighResolutionCapable</key> <true/>
    <key>LSApplicationCategoryType</key> <string>public.app-category.utilities</string>
</dict>
</plist>
EOF
success "Bundle created → $BUNDLE"

# ─── Step 3: Sign ─────────────────────────────────────────────────────────────
if [[ -n "$SIGN_IDENTITY" ]]; then
  info "Signing with: $SIGN_IDENTITY"
  codesign --force --deep --options runtime \
    --sign "$SIGN_IDENTITY" \
    --identifier "$BUNDLE_ID" \
    "$BUNDLE"
  codesign --verify --deep --strict "$BUNDLE" && success "Signature verified"
else
  warn "No SIGN_IDENTITY — using ad-hoc signature (right-click → Open required on first launch)"
  codesign --force --deep --sign - "$BUNDLE"
fi

# ─── Step 4: Notarize (optional) ──────────────────────────────────────────────
if [[ "$NOTARIZE" == true ]]; then
  [[ -z "$SIGN_IDENTITY" ]] && error "--notarize requires --sign"
  [[ -z "${APPLE_ID:-}" ]]  && error "APPLE_ID env var required for notarization"
  [[ -z "${TEAM_ID:-}" ]]   && error "TEAM_ID env var required for notarization"
  [[ -z "${APP_PASSWORD:-}" ]] && error "APP_PASSWORD env var required for notarization"

  info "Zipping for notarization..."
  ZIP_NOTARIZE="$DIST_DIR/${APP_NAME}-notarize.zip"
  ditto -c -k --keepParent "$BUNDLE" "$ZIP_NOTARIZE"

  info "Submitting to Apple notarization (this may take a few minutes)..."
  xcrun notarytool submit "$ZIP_NOTARIZE" \
    --apple-id "$APPLE_ID" \
    --team-id "$TEAM_ID" \
    --password "$APP_PASSWORD" \
    --wait

  info "Stapling notarization ticket..."
  xcrun stapler staple "$BUNDLE"
  rm -f "$ZIP_NOTARIZE"
  success "Notarized and stapled"
fi

# ─── Step 5: Package ──────────────────────────────────────────────────────────
info "Creating distributable zip..."
ZIP="$DIST_DIR/${APP_NAME}-v${VERSION}.zip"
ditto -c -k --keepParent "$BUNDLE" "$ZIP"
success "Ready → $ZIP ($(du -sh "$ZIP" | cut -f1))"

echo ""
echo "  Distribution"
echo "  ┌─ Ad-hoc (current): right-click → Open on first launch"
[[ -n "$SIGN_IDENTITY" ]] && \
echo "  ├─ Signed: double-click works on any Mac"
[[ "$NOTARIZE" == true ]] && \
echo "  └─ Notarized: no Gatekeeper warning"
echo ""
