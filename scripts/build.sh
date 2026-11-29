#!/usr/bin/env bash
# Build Reevu and run it.
#
#   ./scripts/build.sh          Mac: build, install to /Applications, launch
#   ./scripts/build.sh ios      iPhone Simulator: build, install, launch
#   ./scripts/build.sh ipad     iPad Simulator: build, install, launch
#
# Set SIM="iPhone Air" to pick a different simulator.
# Set NO_ICLOUD=1 to build without iCloud sync. Use it until you have signed in
# to Xcode (Settings > Accounts): iCloud needs a profile that Xcode downloads.
set -euo pipefail
cd "$(dirname "$0")/.."

TARGET="${1:-mac}"
CONFIG="${CONFIG:-Debug}"
APP_NAME="Reevu"
BUNDLE_ID="com.barrynapier.reevu"
DERIVED="build/DerivedData"
LOCAL_XCCONFIG="Config/Local.xcconfig"

# 1. Team ID for signing, taken from your Apple Development certificate.
if [[ ! -f "$LOCAL_XCCONFIG" ]]; then
  team=$(security find-certificate -c "Apple Development" -p 2>/dev/null \
    | openssl x509 -noout -subject 2>/dev/null \
    | sed -n 's/.*OU *= *\([A-Z0-9]\{10\}\).*/\1/p' | head -1)
  if [[ -z "${team:-}" ]]; then
    echo "error: no Apple Development certificate found in your keychain." >&2
    echo "       Copy Config/Local.xcconfig.example to $LOCAL_XCCONFIG and set your Team ID." >&2
    exit 1
  fi
  printf '// Local signing settings. Not committed.\nDEVELOPMENT_TEAM = %s\n' "$team" > "$LOCAL_XCCONFIG"
  echo "Created $LOCAL_XCCONFIG"
fi

# 2. Regenerate the Xcode project if XcodeGen is installed.
if command -v xcodegen >/dev/null 2>&1; then
  xcodegen generate --quiet
fi

EXTRA=()
if [[ -n "${NO_ICLOUD:-}" ]]; then
  echo "Building without iCloud: the journal is saved on this device only."
  EXTRA=(CODE_SIGN_ENTITLEMENTS= CODE_SIGN_STYLE=Manual "CODE_SIGN_IDENTITY=Apple Development")
fi

build() {
  xcodebuild -project Reevu.xcodeproj -scheme Reevu -configuration "$CONFIG" \
    -derivedDataPath "$DERIVED" -allowProvisioningUpdates -quiet "$@" ${EXTRA[@]+"${EXTRA[@]}"} build
}

case "$TARGET" in
  mac)
    echo "Building $APP_NAME for Mac ($CONFIG)..."
    build -destination "platform=macOS,arch=arm64"
    BUILT="$DERIVED/Build/Products/$CONFIG/$APP_NAME.app"
    INSTALL_PATH="/Applications/$APP_NAME.app"
    pkill -f "$INSTALL_PATH/Contents/MacOS/$APP_NAME" 2>/dev/null || true
    for _ in $(seq 1 50); do
      pgrep -f "$INSTALL_PATH/Contents/MacOS/$APP_NAME" >/dev/null || break
      sleep 0.1
    done
    rm -rf "$INSTALL_PATH"
    ditto "$BUILT" "$INSTALL_PATH"
    open "$INSTALL_PATH"
    echo "Installed and launched $INSTALL_PATH"
    ;;
  ios|ipad)
    if [[ "$TARGET" == "ipad" ]]; then SIM="${SIM:-iPad Pro 13-inch (M5)}"; else SIM="${SIM:-iPhone 18 Pro}"; fi
    # The newest simulator with that name (the list is oldest system first).
    UDID=$(xcrun simctl list devices available | grep -F "    $SIM (" | tail -1 | grep -oE '[0-9A-F-]{36}' || true)
    [[ -n "$UDID" ]] || { echo "error: no simulator named '$SIM'. See: xcrun simctl list devices available" >&2; exit 1; }
    echo "Building $APP_NAME for $SIM ($CONFIG)..."
    build -destination "platform=iOS Simulator,id=$UDID"
    BUILT="$DERIVED/Build/Products/$CONFIG-iphonesimulator/$APP_NAME.app"
    xcrun simctl bootstatus "$UDID" -b >/dev/null
    open "$(xcode-select -p)/Applications/Simulator.app" 2>/dev/null || true
    xcrun simctl install "$UDID" "$BUILT"
    xcrun simctl launch "$UDID" "$BUNDLE_ID"
    echo "Launched on $SIM"
    ;;
  *)
    echo "usage: build.sh [mac|ios|ipad]" >&2
    exit 1
    ;;
esac
