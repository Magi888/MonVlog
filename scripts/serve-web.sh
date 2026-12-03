#!/usr/bin/env bash
# Build Flutter web (release) and serve build/web for PC Chrome preview.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PORT="${PORT:-8080}"
HOST="${HOST:-127.0.0.1}"

echo "→ flutter pub get"
flutter pub get

echo "→ flutter build web --release"
flutter build web --release "$@"

echo "→ serving $ROOT/build/web on http://${HOST}:${PORT}"
echo "  Open that URL in desktop Chrome (wide window → Netflix PC shell)."
cd build/web
exec python3 -m http.server "$PORT" --bind "$HOST"
