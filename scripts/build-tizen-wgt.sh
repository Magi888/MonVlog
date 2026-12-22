#!/usr/bin/env bash
# Build the MonVlog Samsung Tizen TV .wgt wrapper.
#
# Usage (from repo root):
#   ./scripts/build-tizen-wgt.sh
#   TIZEN_SECURITY_PROFILE=MySamsungTvProfile ./scripts/build-tizen-wgt.sh
#
# A Samsung TV (and Seller Office) only accepts a .wgt signed with a Samsung
# author + distributor certificate whose distributor profile lists the TV DUID.
# The public Tizen default certificate can produce a .wgt, but that package is
# emulator-only and will not install on a retail QLED.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/tizen"
OUT_DIR="$ROOT/build/tizen"
STAGE="$OUT_DIR/stage"
UNSIGNED="$OUT_DIR/MonVlog-unsigned.wgt"
EMULATOR_WGT="$OUT_DIR/MonVlog-emulator-signed.wgt"
SIGNED_WGT="$OUT_DIR/MonVlog.wgt"

find_tizen() {
  if command -v tizen >/dev/null 2>&1; then
    command -v tizen
    return
  fi
  local candidates=(
    "${TIZEN_STUDIO:-}/tools/ide/bin/tizen"
    "$HOME/tizen-studio/tools/ide/bin/tizen"
    "/home/developer/tizen-studio/tools/ide/bin/tizen"
    "/opt/tizen-studio/tools/ide/bin/tizen"
  )
  local c
  for c in "${candidates[@]}"; do
    if [[ -n "$c" && -x "$c" ]]; then
      echo "$c"
      return
    fi
  done
  return 1
}

need_file() {
  if [[ ! -f "$1" ]]; then
    echo "error: missing $1" >&2
    exit 1
  fi
}

need_file "$SRC/config.xml"
need_file "$SRC/index.html"
need_file "$SRC/icon.png"
need_file "$SRC/logo.png"
need_file "$SRC/js/main.js"
need_file "$SRC/css/style.css"

rm -rf "$STAGE"
mkdir -p "$STAGE/css" "$STAGE/js" "$OUT_DIR"

# Widget payload only — store listing art stays out of the .wgt.
cp "$SRC/config.xml" "$SRC/index.html" "$SRC/icon.png" "$SRC/logo.png" "$STAGE/"
cp "$SRC/css/style.css" "$STAGE/css/"
cp "$SRC/js/main.js" "$STAGE/js/"
if [[ -f "$SRC/.project" ]]; then cp "$SRC/.project" "$STAGE/"; fi
if [[ -f "$SRC/.tproject" ]]; then cp "$SRC/.tproject" "$STAGE/"; fi

zip_unsigned() {
  rm -f "$UNSIGNED"
  (
    cd "$STAGE"
    zip -qr "$UNSIGNED" config.xml index.html icon.png logo.png css js
  )
  echo "Unsigned widget zip: $UNSIGNED"
}

find_wgt_in() {
  local dir="$1"
  local found=""
  local f
  shopt -s nullglob
  for f in "$dir"/*.wgt; do
    found="$f"
  done
  shopt -u nullglob
  echo "$found"
}

TIZEN_BIN=""
if TIZEN_BIN="$(find_tizen)"; then
  echo "==> Tizen CLI: $TIZEN_BIN"
  "$TIZEN_BIN" version || true
else
  echo "warning: Tizen Studio CLI (tizen) not found." >&2
  echo "Install Tizen Studio 6.x + Samsung TV Extensions, then re-run." >&2
  echo "Guide: docs/samsung-tizen-store.md" >&2
  zip_unsigned
  echo "A TV cannot install an unsigned package."
  exit 2
fi

echo "==> tizen build-web (optional; CLI may fail on newer JDKs)"
set +e
"$TIZEN_BIN" build-web -- "$STAGE"
BUILD_RC=$?
set -e
if [[ "$BUILD_RC" -ne 0 ]]; then
  echo "warning: tizen build-web exited $BUILD_RC; packaging staged files." >&2
fi

PACKAGE_SRC="$STAGE"
if [[ -d "$STAGE/.buildResult" ]]; then
  PACKAGE_SRC="$STAGE/.buildResult"
fi

PROFILE="${TIZEN_SECURITY_PROFILE:-}"
if [[ -n "$PROFILE" ]]; then
  echo "==> tizen package -t wgt -s $PROFILE"
  "$TIZEN_BIN" package -t wgt -s "$PROFILE" -- "$PACKAGE_SRC"
  FOUND="$(find_wgt_in "$PACKAGE_SRC")"
  if [[ -z "$FOUND" ]]; then
    echo "error: signed .wgt not found after tizen package." >&2
    exit 1
  fi
  cp "$FOUND" "$SIGNED_WGT"
  echo "Samsung-profile package: $SIGNED_WGT"
  echo "Sideload: tizen install -n MonVlog.wgt -t <device-name>"
  echo "Guide: docs/samsung-tizen-store.md"
  exit 0
fi

echo "warning: TIZEN_SECURITY_PROFILE is not set." >&2
echo "==> tizen package -t wgt   # default Tizen cert = emulator only"
set +e
"$TIZEN_BIN" package -t wgt -- "$PACKAGE_SRC"
PKG_RC=$?
set -e
FOUND="$(find_wgt_in "$PACKAGE_SRC")"
if [[ "$PKG_RC" -eq 0 && -n "$FOUND" ]]; then
  cp "$FOUND" "$EMULATOR_WGT"
  echo "Emulator-signed package: $EMULATOR_WGT"
else
  echo "warning: tizen package failed (exit $PKG_RC); writing unsigned zip." >&2
  zip_unsigned
fi

cat <<EOF

This .wgt is NOT installable on a retail Samsung TV and must not be uploaded
to Seller Office. Missing pieces:
  1. Samsung TV Extensions for Tizen Studio (Certificate Manager)
  2. Samsung Developer account (create this yourself — agents must not)
  3. Author + distributor certificate that includes the TV DUID
  4. TIZEN_SECURITY_PROFILE=<that profile name>

Then re-run:
  TIZEN_SECURITY_PROFILE=MySamsungTvProfile ./scripts/build-tizen-wgt.sh

Guide: docs/samsung-tizen-store.md
EOF
exit 3
