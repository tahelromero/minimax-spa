#!/usr/bin/env bash
# Build a Linux package (deb/rpm) for the MiniMax Code desktop app.
#
# Pipeline: official overseas macOS .dmg -> cross-platform payload ->
#           Linux adaptation + native addon rebuild -> package.
#
# SPDX-License-Identifier: MIT

set -Eeuo pipefail
. "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

UPSTREAM_VERSION="${1:-}"
DMG="${2:-}"

require_cmd curl node npm npx python3 perl tar file nfpm
if ! command -v 7zz >/dev/null 2>&1 && ! command -v 7z >/dev/null 2>&1; then
  die "7-Zip >= 24.01 is required (7zz or 7z); the upstream .dmg is XZ-compressed"
fi

if [ -z "$UPSTREAM_VERSION" ]; then
  log "resolving latest upstream version (overseas edition)"
  UPSTREAM_VERSION="$(latest_upstream_version)"
  [ -n "$UPSTREAM_VERSION" ] || die "could not resolve the upstream version"
fi
log "upstream version: $UPSTREAM_VERSION"

if [ -z "$DMG" ]; then
  DMG_URL="$(MMX_REGION=overseas "$VENDOR/packaging/resolve-version.sh" "$UPSTREAM_VERSION" | tail -1)"
  [ -n "$DMG_URL" ] || die "could not resolve the .dmg URL for $UPSTREAM_VERSION"
  DMG="$CACHE/minimax-code-$UPSTREAM_VERSION.dmg"
  download "$DMG_URL" "$DMG"
fi
[ -f "$DMG" ] || die "DMG not found: $DMG"

mkdir -p "$BUILD" "$DIST"

# MMX_REUSE_PAYLOAD=1 reuses an existing build/payload and only re-renders the
# templates and re-packages. Useful when iterating on packaging metadata.
if [ "${MMX_REUSE_PAYLOAD:-0}" = "1" ] && [ -f "$BUILD/payload/build-info.json" ]; then
  log "reusing the existing payload in $BUILD/payload"
else
  log "building the Linux payload from the official .dmg"
  rm -rf "$BUILD/payload"
  MMX_APP_ID=com.minimax.agent "$VENDOR/install.sh" --dmg "$DMG" --install-dir "$BUILD/payload"

  log "installing and verifying native addons"
  "$ROOT/scripts/native-fix.sh" "$BUILD/payload"
fi

ELECTRON_VERSION="$(python3 -c "
import json,sys;print(json.load(open(sys.argv[1]))['electron_version'])
" "$BUILD/payload/build-info.json")"
PKG_VERSION="$UPSTREAM_VERSION-$PKG_VERSION_SUFFIX"
log "packaging $PKG_NAME $PKG_VERSION (Electron $ELECTRON_VERSION)"

# --- render templates -------------------------------------------------------
mkdir -p "$BUILD/scripts"
render() { perl -pe 's/\$\{(\w+)\}/defined $ENV{$1} ? $ENV{$1} : ""/ge' "$1" > "$2"; }

PKG_NAME="$PKG_NAME" PKG_MAINTAINER="$PKG_MAINTAINER" DISPLAY="MiniMax Code" WMCLASS="minimax-code" \
INSTALL_PREFIX="/opt/$PKG_NAME" VERSION="$UPSTREAM_VERSION" RELEASE="$PKG_VERSION_SUFFIX" \
ELECTRON_VERSION="$ELECTRON_VERSION" NFPM_ARCH="amd64" \
  render "$ROOT/packaging/nfpm.yaml.tmpl" "$BUILD/nfpm.yaml"

PKG_NAME="$PKG_NAME" DISPLAY="MiniMax Code" WMCLASS="minimax-code" INSTALL_PREFIX="/opt/$PKG_NAME" \
  render "$ROOT/packaging/desktop.tmpl" "$BUILD/$PKG_NAME.desktop"

PKG_NAME="$PKG_NAME" INSTALL_PREFIX="/opt/$PKG_NAME" \
  render "$ROOT/packaging/wrapper.tmpl" "$BUILD/wrapper"

PKG_NAME="$PKG_NAME" INSTALL_PREFIX="/opt/$PKG_NAME" \
  render "$ROOT/packaging/postinst.tmpl" "$BUILD/scripts/postinst"
PKG_NAME="$PKG_NAME" INSTALL_PREFIX="/opt/$PKG_NAME" \
  render "$ROOT/packaging/prerm.tmpl" "$BUILD/scripts/prerm"
PKG_NAME="$PKG_NAME" INSTALL_PREFIX="/opt/$PKG_NAME" \
  render "$ROOT/packaging/postrm.tmpl" "$BUILD/scripts/postrm"
chmod +x "$BUILD/wrapper" "$BUILD/scripts/"*

# --- package ----------------------------------------------------------------
DEB_NAME="${PKG_NAME}_${PKG_VERSION}_amd64.deb"
RPM_NAME="${PKG_NAME}-${PKG_VERSION}.x86_64.rpm"

log "building .deb"
( cd "$ROOT" && nfpm package --config build/nfpm.yaml --packager deb --target "dist/$DEB_NAME" )
log "building .rpm"
( cd "$ROOT" && nfpm package --config build/nfpm.yaml --packager rpm --target "dist/$RPM_NAME" )

( cd "$DIST" && sha256sum "$DEB_NAME" "$RPM_NAME" > "checksums_${PKG_NAME}_${PKG_VERSION}_amd64.txt" )

log "artifacts:"
ls -lh "$DIST/$DEB_NAME" "$DIST/$RPM_NAME"
echo "$PKG_VERSION" > "$DIST/VERSION"
