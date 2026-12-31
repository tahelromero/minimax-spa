#!/usr/bin/env bash
# Publish the generated APT repository to a remote host over SSH/rsync.
#
#   ./scripts/publish.sh --repo apt-repo --host user@host --path /srv/apt
#
# SPDX-License-Identifier: MIT

set -Eeuo pipefail
. "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

REPO=""; HOST=""; REMOTE_PATH=""
while [ $# -gt 0 ]; do
  case "$1" in
    --repo)  REPO="$2"; shift 2 ;;
    --host)  HOST="$2"; shift 2 ;;
    --path)  REMOTE_PATH="$2"; shift 2 ;;
    *) die "unknown argument: $1" ;;
  esac
done

[ -n "$REPO" ] && [ -n "$HOST" ] && [ -n "$REMOTE_PATH" ] \
  || die "usage: publish.sh --repo DIR --host user@host --path /srv/apt"
[ -d "$REPO" ] || die "repository not found: $REPO"
command -v rsync >/dev/null 2>&1 || die "rsync is required"

log "rsyncing $REPO -> $HOST:$REMOTE_PATH"
rsync -az --delete \
  --exclude '.gnupg' --exclude '*.part' \
  "$REPO"/ "$HOST:$REMOTE_PATH"/

log "done. Add this to the client:"
echo "  curl -fsSL https://<host>/keys/minimax-code-archive-keyring.asc | sudo tee /etc/apt/keyrings/minimax-code-archive-keyring.asc >/dev/null"
echo "  echo 'deb [signed-by=/etc/apt/keyrings/minimax-code-archive-keyring.asc] https://<host> stable main' | sudo tee /etc/apt/sources.list.d/minimax-code.list"
