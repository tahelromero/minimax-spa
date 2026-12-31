#!/usr/bin/env bash
# Install and VERIFY the native addons the desktop app needs on Linux.
#
# The upstream community pipeline installs better-sqlite3 with
# "npm_config_runtime=electron npm_config_target=<ver>", which relies on
# prebuild-install resolving an Electron prebuild. When that lookup fails the
# npm install still exits 0 and the module ships WITHOUT any compiled binding,
# so the app starts and then dies with:
#   "Could not locate the bindings file. Tried: .../build/Release/better_sqlite3.node"
#
# This script resolves the correct ABI from the official Electron release
# metadata, downloads the matching upstream prebuild, and then FAILS THE BUILD
# if any critical native addon is still missing.
#
# SPDX-License-Identifier: MIT

set -Eeuo pipefail
. "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

PAYLOAD="$1"
APP="$PAYLOAD/resources/app"
NM="$APP/node_modules"

# --- better-sqlite3 ---------------------------------------------------------
install_better_sqlite3() {
  local electron_ver="$1" bs_ver abi url tmp
  bs_ver="$(python3 -c "
import json,sys
print(json.load(open(sys.argv[1]))['version'])
" "$NM/better-sqlite3/package.json")"
  abi="$(electron_abi "$electron_ver")"
  log "better-sqlite3@$bs_ver for Electron $electron_ver (ABI $abi)"

  url="https://github.com/WiseLibs/better-sqlite3/releases/download/v$bs_ver/better-sqlite3-v$bs_ver-electron-v$abi-linux-x64.tar.gz"
  tmp="$CACHE/better-sqlite3-v$bs_ver-electron-v$abi-linux-x64.tar.gz"
  download "$url" "$tmp"

  local extract="$CACHE/bs3x"
  rm -rf "$extract"; mkdir -p "$extract"
  tar -xzf "$tmp" -C "$extract"
  local node_file="$extract/build/Release/better_sqlite3.node"
  [ -f "$node_file" ] || die "prebuild does not contain build/Release/better_sqlite3.node"
  file "$node_file" | grep -q "ELF 64-bit.*x86-64" \
    || die "prebuild is not a linux-x86-64 ELF object"

  mkdir -p "$NM/better-sqlite3/build/Release"
  cp -f "$node_file" "$NM/better-sqlite3/build/Release/better_sqlite3.node"
  log "better-sqlite3 binding installed"
}

# --- critical native addons -------------------------------------------------
# Each entry: "<module dir>:<file that must exist>"
critical_natives=(
  "better-sqlite3:build/Release/better_sqlite3.node"
  "node-pty:prebuilds/linux-x64/pty.node"
  "@napi-rs/keyring-linux-x64-gnu:keyring.linux-x64-gnu.node"
  "@mariozechner/clipboard-linux-x64-gnu:clipboard.linux-x64-gnu.node"
  "@ubjs/node-linux-x64-gnu:uniffi-runtime-napi.linux-x64-gnu.node"
  "@esbuild/linux-x64:bin/esbuild"
  "@vscode/ripgrep-linux-x64:bin/rg"
)

verify_natives() {
  local missing=() entry dir file
  for entry in "${critical_natives[@]}"; do
    dir="${entry%%:*}"; file="${entry##*:}"
    if [ ! -e "$NM/$dir/$file" ]; then
      missing+=("$dir/$file")
    fi
  done
  if [ ${#missing[@]} -gt 0 ]; then
    die "critical native addons missing after build:
  ${missing[*]}
The packaged app would start and then fail at runtime. Refusing to publish."
  fi
  log "all ${#critical_natives[@]} critical native addons present"
}

main() {
  local payload="$1"
  [ -d "$payload" ] || die "payload not found: $payload"
  local electron_ver
  electron_ver="$(python3 -c "
import json,sys
print(json.load(open(sys.argv[1]))['electron_version'])
" "$payload/build-info.json")"

  install_better_sqlite3 "$electron_ver"
  verify_natives
}

main "$@"
