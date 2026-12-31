#!/usr/bin/env bash
# Shared helpers for the MiniMax Code Linux packaging pipeline.
# SPDX-License-Identifier: MIT

set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
VENDOR="$ROOT/vendor"
BUILD="$ROOT/build"
DIST="$ROOT/dist"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/minimax-code-linux"

# The upstream install.sh extracts the .dmg with mktemp -d, which lands in /tmp.
# On many systems /tmp is a small tmpfs, and the DMG (~900 MB) plus the staged
# payload (>1 GB) do not fit -> 7zz fails with errno=122 (disk quota exceeded)
# and the Electron version can no longer be detected from the app bundle.
# Keep all temporary work on the real filesystem instead.
export TMPDIR="$BUILD/tmp"
mkdir -p "$TMPDIR"

# Upstream endpoints (overseas / global edition).
UPSTREAM_MANIFEST_BASE="${MMX_MANIFEST_BASE:-https://file.cdn.minimax.io/public/minimax-agent-prod/release}"
UPSTREAM_LATEST_YML="$UPSTREAM_MANIFEST_BASE/latest-mac.yml"
ELECTRON_RELEASES_JSON="${ELECTRON_RELEASES_JSON:-https://releases.electronjs.org/releases.json}"

# Package identity. The revision suffix sorts after the community package
# (3.1.31-1) so "apt install minimax-code" upgrades it in place.
PKG_NAME="${PKG_NAME:-minimax-code}"
PKG_MAINTAINER="${PKG_MAINTAINER:-Tahel Romero Casanova <tahel.romero@gmail.com>}"
PKG_VERSION_SUFFIX="${PKG_VERSION_SUFFIX:-1+local1}"

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[fail]\033[0m %s\n' "$*" >&2; exit 1; }

require_cmd() {
  local missing=()
  for c in "$@"; do command -v "$c" >/dev/null 2>&1 || missing+=("$c"); done
  [ ${#missing[@]} -eq 0 ] || die "missing required tools: ${missing[*]}"
}

# download <url> <dest> -- streams to a temp file and renames on success.
download() {
  local url="$1" dest="$2"
  mkdir -p "$(dirname "$dest")"
  if [ -f "$dest" ]; then
    log "cached: $(basename "$dest")"
    return 0
  fi
  log "downloading $(basename "$dest")"
  local tmp="$dest.part"
  curl -fsSL --retry 3 --retry-delay 2 -A "minimax-code-linux/1.0" -o "$tmp" "$url" \
    || die "download failed: $url"
  mv -f "$tmp" "$dest"
}

sha256_of() { sha256sum "$1" | awk '{print $1}'; }

# electron_abi <electron-version> -> prints the NODE_MODULE_VERSION (ABI)
# that native addons must be compiled against.
electron_abi() {
  local ver="$1"
  curl -fsSL --retry 3 "$ELECTRON_RELEASES_JSON" | python3 -c "
import json,sys
ver=sys.argv[1]
for r in json.load(sys.stdin):
    if r['version']==ver:
        print(r['modules']); break
else:
    sys.exit('unknown electron version: '+ver)
" "$ver"
}

# latest_upstream_version -> prints the newest published macOS version.
latest_upstream_version() {
  MMX_REGION=overseas "$VENDOR/packaging/resolve-version.sh" 2>/dev/null | head -1
}

# latest_upstream_dmg_url -> prints the fetchable overseas .dmg URL.
latest_upstream_dmg_url() {
  MMX_REGION=overseas "$VENDOR/packaging/resolve-version.sh" 2>/dev/null | tail -1
}
