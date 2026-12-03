#!/usr/bin/env bash
# Build Flutter web (release) and serve build/web for PC Chrome preview.
# Default base href is "/" for local root serving.
# Production Netlify path: BASE_HREF=/monvlog/ ./scripts/netlify-build.sh
#   (or: flutter build web --release --base-href /monvlog/)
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

# Match Netlify layout when previewing the production path locally.
if [[ "${BASE_HREF}" == "/monvlog/" && ! -d build/web/monvlog ]]; then
  echo "→ nesting build/web → build/web/monvlog/ (matches production BASE_HREF)"
  STAGE="$(mktemp -d)"
  # Keep dotglob for both moves (Flutter writes .last_build_id); rm -rf stage.
  shopt -s dotglob nullglob
  mv build/web/* "${STAGE}/"
  mkdir -p build/web/monvlog
  mv "${STAGE}"/* build/web/monvlog/
  shopt -u dotglob nullglob
  rm -rf "${STAGE}"
fi

echo "→ serving $ROOT/build/web on http://${HOST}:${PORT}"
if [[ "${BASE_HREF}" == "/monvlog/" ]]; then
  echo "  Open http://${HOST}:${PORT}/monvlog/ (production-like path)."
else
  echo "  Open http://${HOST}:${PORT}/ in desktop Chrome (wide window → Netflix PC shell)."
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
            # Prefer nested /monvlog/index.html when that deploy layout is present.
            mon = os.path.join(root, "monvlog", "index.html")
            if raw.startswith("/monvlog") and os.path.isfile(mon):
                self.path = "/monvlog/index.html"
            else:
                self.path = "/index.html"
        return SimpleHTTPRequestHandler.do_GET(self)

print(f"Serving {root} at http://{host}:{port}/", flush=True)
ThreadingHTTPServer((host, port), SpaHandler).serve_forever()
PY
