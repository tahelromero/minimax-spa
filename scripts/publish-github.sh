#!/usr/bin/env bash
# Publish this project to GitHub:
#   1. create the repository (public by default)
#   2. resolve the documentation placeholders with the real account name
#   3. push the source
#   4. publish the packages as a per-version release
#   5. publish the APT repository as a rolling release that works as a FLAT
#      repository (index and .deb side by side under the same URL prefix)
#
# The flat layout is what makes a GitHub-hosted APT repository possible: a
# git branch cannot hold the .deb (GitHub blocks files over 100 MB), but a
# release asset can be 2 GB, and the download directory of a release is a
# stable URL prefix.
#
#   GITHUB_TOKEN=ghp_xxx ./scripts/publish-github.sh --repo minimax-spa
#
# SPDX-License-Identifier: MIT

set -Eeuo pipefail
. "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

REPO_NAME="minimax-spa"
PRIVATE="false"
DESCRIPTION="Port no oficial de MiniMax Code a Linux (interfaz en espanol) con repositorio APT firmado"
APT_TAG="apt"

while [ $# -gt 0 ]; do
  case "$1" in
    --repo)        REPO_NAME="$2"; shift 2 ;;
    --private)     PRIVATE="true"; shift ;;
    --public)      PRIVATE="false"; shift ;;
    --description) DESCRIPTION="$2"; shift 2 ;;
    --apt-tag)     APT_TAG="$2"; shift 2 ;;
    *) die "unknown argument: $1" ;;
  esac
done

TOKEN="${GITHUB_TOKEN:-${GH_TOKEN:-}}"
if [ -z "$TOKEN" ] && command -v gh >/dev/null 2>&1; then
  TOKEN="$(gh auth token 2>/dev/null || true)"
fi
[ -n "$TOKEN" ] || die "no token: set GITHUB_TOKEN, or authenticate with 'gh auth login'"

API="https://api.github.com"
auth=(-H "Authorization: Bearer $TOKEN" -H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28")

log "resolving the authenticated user"
OWNER="$(curl -fsS "${auth[@]}" "$API/user" | python3 -c 'import json,sys;print(json.load(sys.stdin)["login"])')"
log "owner: $OWNER"

# --- documentation placeholders ------------------------------------------
log "resolving the documentation placeholders for $OWNER"
PLACEHOLDER_FILES="$(grep -rl -e '<TU-USUARIO>' -e 'OWNER/' README.md docs Casks 2>/dev/null || true)"
if [ -n "$PLACEHOLDER_FILES" ]; then
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    sed -i -e "s|<TU-USUARIO>|$OWNER|g" \
           -e "s@github.com/OWNER/@github.com/$OWNER/@g" \
           -e "s@OWNER/@$OWNER/@g" "$f"
    log "  updated $f"
  done <<< "$PLACEHOLDER_FILES"
  git add -A
  git -c commit.gpgsign=false commit -q -m "docs: URLs del repositorio para $OWNER" || true
fi

# --- repository -----------------------------------------------------------
log "ensuring the repository $OWNER/$REPO_NAME exists"
status="$(curl -sS -o /tmp/mcl-repo.json -w '%{http_code}' "${auth[@]}" "$API/repos/$OWNER/$REPO_NAME")"
if [ "$status" = "404" ]; then
  curl -fsS "${auth[@]}" -X POST "$API/user/repos" \
    -d "$(python3 -c "
import json,sys
print(json.dumps({
  'name': sys.argv[1],
  'private': sys.argv[2] == 'true',
  'description': sys.argv[3],
  'has_issues': True,
  'has_wiki': False,
  'auto_init': False,
  'topics': ['linux', 'minimax-code', 'electron', 'apt', 'packaging'],
}))
" "$REPO_NAME" "$PRIVATE" "$DESCRIPTION")" >/dev/null
  log "repository created"
else
  log "repository already exists (HTTP $status)"
fi

# --- push the source ------------------------------------------------------
ASKPASS="$(mktemp)"
chmod 700 "$ASKPASS"
printf '#!/bin/sh\ncase "$1" in *Username*) echo x-access-token ;; *) printf "%s\\n" "$GITHUB_TOKEN" ;; esac\n' > "$ASKPASS"
export GIT_ASKPASS="$ASKPASS" GITHUB_TOKEN="$TOKEN" GIT_TERMINAL_PROMPT=0

log "pushing the source to main"
git push -u "https://github.com/$OWNER/$REPO_NAME.git" "HEAD:refs/heads/main"

# --- releases --------------------------------------------------------------
VERSION="$(cat "$DIST/VERSION")"
VERSION_TAG="minimax-code-v$VERSION"

if gh release view "$VERSION_TAG" --repo "$OWNER/$REPO_NAME" >/dev/null 2>&1; then
  log "updating the release $VERSION_TAG"
  gh release upload "$VERSION_TAG" --repo "$OWNER/$REPO_NAME" --clobber \
    "$DIST"/*.deb "$DIST"/*.rpm "$DIST"/checksums_*.txt
else
  log "creating the release $VERSION_TAG"
  gh release create "$VERSION_TAG" --repo "$OWNER/$REPO_NAME" \
    --title "MiniMax Code $VERSION (Linux, unofficial)" \
    --notes "Paquetes Linux no oficiales generados desde el build oficial de MiniMax.\n\n- .deb: Debian, Ubuntu y derivadas\n- .rpm: Fedora, RHEL, openSUSE\n- checksums: SHA-256" \
    "$DIST"/*.deb "$DIST"/*.rpm "$DIST"/checksums_*.txt
fi

# --- the APT repository as a rolling flat release --------------------------
if [ ! -d "$ROOT/build/flat-repo" ]; then
  log "building the flat APT repository"
  export GNUPGHOME="${GNUPGHOME:-$ROOT/.gnupg}"
  FPR="$(gpg --list-secret-keys --with-colons | awk -F: '/^fpr/{print $10; exit}')"
  "$ROOT/scripts/apt-repo.sh" --out "$ROOT/apt-repo" --flat "$ROOT/build/flat-repo" --sign-key "$FPR"
fi

if gh release view "$APT_TAG" --repo "$OWNER/$REPO_NAME" >/dev/null 2>&1; then
  log "updating the APT release $APT_TAG"
  gh release upload "$APT_TAG" --repo "$OWNER/$REPO_NAME" --clobber "$ROOT/build/flat-repo"/*
else
  log "creating the APT release $APT_TAG"
  gh release create "$APT_TAG" --repo "$OWNER/$REPO_NAME" \
    --title "Repositorio APT (flat) - MiniMax Code para Linux" \
    --notes "Repositorio APT plano: el indice (Packages, Release, InRelease) y el pool estan en el mismo directorio, asi que sirve directamente como repositorio apt:\n\n\`\`\`bash\necho 'deb [signed-by=/etc/apt/keyrings/minimax-code-archive-keyring.asc] https://github.com/$OWNER/$REPO_NAME/releases/download/$APT_TAG/ ./' | sudo tee /etc/apt/sources.list.d/minimax-code.list\nsudo apt update && sudo apt install minimax-code\n\`\`\`" \
    "$ROOT/build/flat-repo"/*
fi

rm -f "$ASKPASS"

log "published"
cat <<EOF

Repositorio: https://github.com/$OWNER/$REPO_NAME
APT repo:   https://github.com/$OWNER/$REPO_NAME/releases/download/$APT_TAG/
Release:    https://github.com/$OWNER/$REPO_NAME/releases/tag/$VERSION_TAG

En el cliente:
  curl -fsSL https://github.com/$OWNER/$REPO_NAME/releases/download/$APT_TAG/minimax-code-archive-keyring.asc \
    | sudo tee /etc/apt/keyrings/minimax-code-archive-keyring.asc >/dev/null
  echo 'deb [signed-by=/etc/apt/keyrings/minimax-code-archive-keyring.asc] https://github.com/$OWNER/$REPO_NAME/releases/download/$APT_TAG/ ./' \
    | sudo tee /etc/apt/sources.list.d/minimax-code.list
  sudo apt update && sudo apt install minimax-code
EOF
