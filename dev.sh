#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=Scripts/build-env.sh
source "$ROOT/Scripts/build-env.sh"

echo "→ Stopping running CopyDeck instances…"
copydeck_quit_all

echo "→ Building CopyDeck (Debug)…"
copydeck_xcodebuild Debug

BUILT_APP="$(copydeck_app_path Debug)"
if [[ ! -d "$BUILT_APP" ]]; then
  echo "error: build output not found at $BUILT_APP" >&2
  exit 1
fi

echo "→ Launching CopyDeck Debug…"
open "$BUILT_APP"

echo "Done. Running: $BUILT_APP"
