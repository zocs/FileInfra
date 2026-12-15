#!/bin/bash
# Build the static core and Flutter app with matching device/simulator slices.
# Usage: bash scripts/build_ios.sh [device|simulator]
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$(dirname "$SCRIPT_DIR")"
case "${1:-device}" in
  device)
    bash "$SCRIPT_DIR/build_dufs.sh" ios-arm64
    flutter build ios --release --no-codesign ;;
  simulator)
    case "$(uname -m)" in
      arm64) target=ios-simulator-arm64 ;;
      x86_64) target=ios-simulator-x86_64 ;;
      *) echo "Unsupported simulator host architecture" >&2; exit 1 ;;
    esac
    bash "$SCRIPT_DIR/build_dufs.sh" "$target"
    flutter build ios --simulator --debug ;;
  *) echo "Expected device or simulator" >&2; exit 1 ;;
esac
