#!/usr/bin/env bash
# Netlify (or any CI) production build for Flutter web at site root (/).
# Local equivalent:
#   flutter build web --release
#   # or: flutter build web --release --base-href /
# Optional non-root preview (nests under the path prefix):
#   BASE_HREF=/some-path/ ./scripts/netlify-build.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

FLUTTER_VERSION="${FLUTTER_VERSION:-stable}"
BASE_HREF="${BASE_HREF:-/}"
FLUTTER_ROOT="${FLUTTER_ROOT:-$HOME/flutter}"

if ! command -v flutter >/dev/null 2>&1; then
  echo "→ Flutter not on PATH; cloning ${FLUTTER_VERSION} into ${FLUTTER_ROOT}"
  if [[ ! -x "${FLUTTER_ROOT}/bin/flutter" ]]; then
    rm -rf "${FLUTTER_ROOT}"
    git clone https://github.com/flutter/flutter.git \
      --branch "${FLUTTER_VERSION}" \
      --depth 1 \
      "${FLUTTER_ROOT}"
  fi
  export PATH="${FLUTTER_ROOT}/bin:${PATH}"
fi

echo "→ flutter --version"
flutter --version

echo "→ flutter config --enable-web"
flutter config --enable-web --no-analytics >/dev/null

echo "→ flutter pub get"
flutter pub get

# Compile-time defines (Flutter reads these via String.fromEnvironment).
# Set secrets in Netlify → Site settings → Environment variables (never commit).
# When YOUTUBE_API_KEY is present, pass:
#   --dart-define=YOUTUBE_API_KEY=$YOUTUBE_API_KEY
DEFINE_ARGS=()
if [[ -n "${YOUTUBE_API_KEY:-}" ]]; then
  echo "→ including YOUTUBE_API_KEY from environment via --dart-define (value not printed)"
  DEFINE_ARGS+=(--dart-define="YOUTUBE_API_KEY=${YOUTUBE_API_KEY}")
else
  echo "→ YOUTUBE_API_KEY unset — @handle resolve / live search will use mock/limited data"
  echo "  Set it in Netlify Site settings → Environment variables, then redeploy."
fi
if [[ -n "${ADMIN_PASSWORD:-}" ]]; then
  echo "→ including ADMIN_PASSWORD override from environment (value not printed)"
  DEFINE_ARGS+=(--dart-define="ADMIN_PASSWORD=${ADMIN_PASSWORD}")
fi

echo "→ flutter build web --release --base-href ${BASE_HREF}"
# Expand DEFINE_ARGS only when non-empty so older bash + set -u stays safe.
if ((${#DEFINE_ARGS[@]})); then
  flutter build web --release --base-href "${BASE_HREF}" "${DEFINE_ARGS[@]}"
else
  flutter build web --release --base-href "${BASE_HREF}"
fi

# Optional: nest under a non-root path when BASE_HREF is like /path/.
# Production uses BASE_HREF=/ so publish=build/web is the app root (no nesting).
case "${BASE_HREF}" in
  /) ;;
  /*/)
    REL="${BASE_HREF#/}"
    REL="${REL%/}"
    if [[ -n "${REL}" && ! -d "build/web/${REL}" ]]; then
      echo "→ nesting build/web → build/web/${REL}/ (matches BASE_HREF)"
      STAGE="$(mktemp -d)"
      # Move everything in build/web (including dotfiles like .last_build_id)
      # into the path prefix folder. Keep dotglob for both moves; rm -rf the
      # stage so a leftover hidden file cannot fail the build via rmdir.
      shopt -s dotglob nullglob
      mv build/web/* "${STAGE}/"
      mkdir -p "build/web/${REL}"
      mv "${STAGE}"/* "build/web/${REL}/"
      shopt -u dotglob nullglob
      rm -rf "${STAGE}"
    fi
    ;;
  *)
    echo "BASE_HREF must look like / or /path/ (got: ${BASE_HREF})" >&2
    exit 1
    ;;
esac

echo "→ done. Publish directory: build/web (app at ${BASE_HREF})"
