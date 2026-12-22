#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: DEV TEST
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail

# Builds and launches an isolated dev app for end-to-end testing.
#
# - Separate bundle ID (com.skilled.transcriber.dev*), so dev builds never interfere with the production app
# - Separate data directory (~/Library/Application Support/TranscriberDev*/)
# - Preserves existing dev config and database by default
# - Dev builds use local-only entitlements to preserve existing TCC
#   permissions and avoid requiring Apple Developer profiles
# - External contributors can set TRANSCRIBER_SKIP_SIGN=1 to build without the
#   maintainer signing certificate
# - Uses a shared, worktree-isolated SwiftPM scratch path by default; set
#   TRANSCRIBER_DISABLE_SWIFTPM_SCRATCH_PATH=1 to use package-local .build instead
# - Installs to /Applications/TranscriberDev*.app
#
# Usage:
#   ./scripts/dev-test.sh                         # Build and launch TranscriberDev
#   ./scripts/dev-test.sh --lane A                # Build and launch TranscriberDevA
#   ./scripts/dev-test.sh --reset                 # Reset onboarding only (keeps data)

# 1. SETUP
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# 2. USAGE
usage() {
  cat <<'EOF'
Build and launch a local Transcriber dev app.

Options:
  --lane A|B|C            Build a fixed reusable dev lane: TranscriberDevA/B/C.
  --reset                 Reset onboarding only for the selected lane.
  --release               Build optimized (Release) instead of Debug, e.g. to judge
                          on-device model latency. Uses its own build cache.
  --help                  Show this help text.

Default behavior without --lane is unchanged for the app identity: TranscriberDev,
com.skilled.transcriber.dev, ~/Library/Application Support/TranscriberDev, and
/Applications/TranscriberDev.app. Dev builds always use local-only entitlements.
EOF
}

# 3. ARGUMENTS
# Parse args
RESET=0
BUILD_CONFIG="debug"
LANE=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --clean)
      echo "Error: --clean has been removed because it deletes TranscriberDev data." >&2
      echo "To test a fresh profile, create a named backup first and use a separate support directory." >&2
      exit 2
      ;;
    --reset)
      RESET=1
      shift
      ;;
    --release)
      BUILD_CONFIG="release"
      shift
      ;;
    --lane)
      [[ $# -ge 2 ]] || { echo "Error: --lane requires A, B, or C." >&2; exit 2; }
      LANE="$2"
      shift 2
      ;;
    --lane=*)
      LANE="${1#--lane=}"
      shift
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

# 4. LANE
case "$LANE" in
  "")
    DEV_APP_NAME="TranscriberDev"
    DEV_BUNDLE_ID="com.skilled.transcriber.dev"
    ;;
  A|a|B|b|C|c)
    LANE_UPPER="$(printf '%s' "$LANE" | tr '[:lower:]' '[:upper:]')"
    LANE_LOWER="$(printf '%s' "$LANE" | tr '[:upper:]' '[:lower:]')"
    DEV_APP_NAME="TranscriberDev${LANE_UPPER}"
    DEV_BUNDLE_ID="com.skilled.transcriber.dev.${LANE_LOWER}"
    ;;
  *)
    echo "Error: unsupported lane '$LANE'. Allowed lanes: A, B, C." >&2
    exit 2
    ;;
esac

# 5. IDENTITY
DEV_SUPPORT_DIR="$HOME/Library/Application Support/$DEV_APP_NAME"
DEV_APP="/Applications/$DEV_APP_NAME.app"
ONBOARDING_PROGRESS_FILE="$DEV_SUPPORT_DIR/onboarding-progress.json"
# Build the app via xcodebuild (xcode) by default so App Intents
# metadata is generated and Shortcuts/Siri actions are actually discoverable
# in dev builds. Requires xcodegen (brew install xcodegen). Set
# TRANSCRIBER_USE_XCODE_BUILD=0 to fall back to the plain `swift build` path if
# xcodegen/xcodebuild aren't available or something regresses.
RESOLVED_USE_XCODE_BUILD="${TRANSCRIBER_USE_XCODE_BUILD:-1}"

# 6. BUILD ENVIRONMENT
BUILD_ENV=(
  TRANSCRIBER_APP_NAME="$DEV_APP_NAME"
  TRANSCRIBER_BUNDLE_ID="$DEV_BUNDLE_ID"
  TRANSCRIBER_SUPPORT_DIR_NAME="$DEV_APP_NAME"
  TRANSCRIBER_DISPLAY_NAME="${DEV_APP_NAME/#Transcriber/transcriber}"
  TRANSCRIBER_SPARKLE_FEED_URL=""
  TRANSCRIBER_USE_XCODE_BUILD="$RESOLVED_USE_XCODE_BUILD"
)
if [[ -n "$LANE" ]]; then
  BUILD_ENV+=(TRANSCRIBER_EXECUTABLE_NAME="$DEV_APP_NAME")
fi

# 7. ENTITLEMENTS
BUILD_ENV+=(
  TRANSCRIBER_ENTITLEMENTS="$ROOT/scripts/LocalOnly.entitlements"
  TRANSCRIBER_PROVISIONING_PROFILE=""
  TRANSCRIBER_APS_ENVIRONMENT=""
)

# 8. BUILD AND LAUNCH
# Kill any running dev instance
pkill -f "$DEV_APP" 2>/dev/null || true
sleep 0.5

# Reset onboarding only if requested
if [[ "$RESET" -eq 1 ]] && [[ -f "$DEV_SUPPORT_DIR/config.json" ]]; then
  echo "Resetting onboarding flag for $DEV_APP_NAME..."
  python3 -c "
import json, os, pathlib
p = pathlib.Path('$DEV_SUPPORT_DIR/config.json')
c = json.loads(p.read_text())
c['has_completed_onboarding'] = False
mode = p.stat().st_mode & 0o777
p.write_text(json.dumps(c, indent=2) + '\n')
os.chmod(p, mode)
progress = pathlib.Path('$ONBOARDING_PROGRESS_FILE')
if progress.exists():
    progress.unlink()
    print('  Cleared transient onboarding progress')
print('  Onboarding reset (data preserved)')
"
fi

# Build with isolated identity
echo "Building $DEV_APP_NAME ($BUILD_CONFIG, signed)..."
echo "  Bundle ID:    $DEV_BUNDLE_ID"
echo "  Data:         $DEV_SUPPORT_DIR"
echo "  Entitlements: local-only"
env "${BUILD_ENV[@]}" "$ROOT/scripts/build_native_app.sh" "$BUILD_CONFIG"

echo ""
echo "Launching $DEV_APP_NAME..."
open "$DEV_APP"

echo ""
echo "=== Dev Test Ready ==="
echo "  App: $DEV_APP"
echo "  Data: $DEV_SUPPORT_DIR"
echo "  DB: $DEV_SUPPORT_DIR/transcriber.db"
echo ""
echo "Tips:"
if [[ -n "$LANE" ]]; then
  echo "  ./scripts/dev-test.sh --lane $LANE --reset    # Re-run onboarding for this lane (keep data)"
else
  echo "  ./scripts/dev-test.sh --reset                 # Re-run onboarding (keep data)"
fi
echo "  pkill -f \"$DEV_APP\"                         # Kill this dev app"
