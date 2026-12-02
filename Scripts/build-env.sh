# Shared paths and helpers for CopyDeck shell builds (source from release.sh / dev.sh).
set -euo pipefail

COPYDECK_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
COPYDECK_PROJECT="$COPYDECK_ROOT/CopyDeck.xcodeproj"
COPYDECK_SCHEME="CopyDeck"
COPYDECK_DERIVED_DATA="$COPYDECK_ROOT/build/DerivedData"

copydeck_xcodebuild() {
  local config="$1"
  xcodebuild \
    -project "$COPYDECK_PROJECT" \
    -scheme "$COPYDECK_SCHEME" \
    -configuration "$config" \
    -derivedDataPath "$COPYDECK_DERIVED_DATA" \
    build
}

copydeck_app_path() {
  local config="$1"
  echo "$COPYDECK_DERIVED_DATA/Build/Products/$config/CopyDeck.app"
}

# Quit release and debug instances (menu bar app may need killall fallback).
copydeck_quit_all() {
  osascript -e 'tell application "CopyDeck Debug" to quit' 2>/dev/null || true
  osascript -e 'tell application "CopyDeck" to quit' 2>/dev/null || true

  local waited=0
  while pgrep -xq CopyDeck && [[ "$waited" -lt 40 ]]; do
    sleep 0.25
    waited=$((waited + 1))
  done

  if pgrep -xq CopyDeck; then
    killall CopyDeck 2>/dev/null || true
    sleep 0.5
  fi
}
