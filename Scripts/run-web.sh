#!/usr/bin/env bash
# Builds Habit for the browser into dist/Habit/ and serves it on http://localhost:<port>/.
# Usage: Scripts/run-web.sh [release|debug] [port]
#   BUILD_ONLY=1 Scripts/run-web.sh   builds without serving.
# Uses the web scripts in ../Jynx (override with JYNX_DIR).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
JYNX_DIR="$(cd "${JYNX_DIR:-$ROOT/../Jynx}" && pwd)"
export JYNX_PACKAGE_DIR="$ROOT"
if [[ -n "${BUILD_ONLY:-}" ]]; then
  exec "$JYNX_DIR/Scripts/build-web.sh" Habit "${1:-release}"
fi
exec "$JYNX_DIR/Scripts/run-web.sh" Habit "${1:-release}" "${2:-8080}"
