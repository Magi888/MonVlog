#!/usr/bin/env bash
# Build Flutter web (release) and serve build/web for PC Chrome preview.
# Default base href is "/" (matches Netlify production at site root).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PORT="${PORT:-8080}"
HOST="${HOST:-127.0.0.1}"
BASE_HREF="${BASE_HREF:-/}"

echo "→ flutter pub get"
flutter pub get

echo "→ flutter build web --release --base-href ${BASE_HREF}"
flutter build web --release --base-href "${BASE_HREF}" "$@"

# Optional: nest under a non-root path when previewing BASE_HREF=/path/.
case "${BASE_HREF}" in
  /) ;;
  /*/)
    REL="${BASE_HREF#/}"
    REL="${REL%/}"
    if [[ -n "${REL}" && ! -d "build/web/${REL}" ]]; then
      echo "→ nesting build/web → build/web/${REL}/ (matches BASE_HREF)"
      STAGE="$(mktemp -d)"
      shopt -s dotglob nullglob
      mv build/web/* "${STAGE}/"
      mkdir -p "build/web/${REL}"
      mv "${STAGE}"/* "build/web/${REL}/"
      shopt -u dotglob nullglob
      rm -rf "${STAGE}"
    fi
    ;;
esac

echo "→ serving $ROOT/build/web on http://${HOST}:${PORT}"
if [[ "${BASE_HREF}" == "/" ]]; then
  echo "  Open http://${HOST}:${PORT}/ in desktop Chrome (wide window → Netflix PC shell)."
else
  echo "  Open http://${HOST}:${PORT}${BASE_HREF} (custom BASE_HREF)."
fi
echo "  SPA fallback enabled for path URLs (go_router)."

cd build/web
exec python3 - "${HOST}" "${PORT}" <<'PY'
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import os, sys

host, port = sys.argv[1], int(sys.argv[2])
root = os.getcwd()

class SpaHandler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=root, **kwargs)

    def do_GET(self):
        raw = self.path.split("?", 1)[0]
        fs_path = self.translate_path(raw)
        if not os.path.exists(fs_path) or (
            os.path.isdir(fs_path) and not os.path.exists(os.path.join(fs_path, "index.html"))
        ):
            self.path = "/index.html"
        return SimpleHTTPRequestHandler.do_GET(self)

print(f"Serving {root} at http://{host}:{port}/", flush=True)
ThreadingHTTPServer((host, port), SpaHandler).serve_forever()
PY
