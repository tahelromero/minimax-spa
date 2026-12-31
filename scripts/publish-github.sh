#!/usr/bin/env bash
# Publish this project to GitHub: create the repository, push the source and
# deploy the generated APT repository to the gh-pages branch.
#
#   GITHUB_TOKEN=ghp_xxx ./scripts/publish-github.sh --repo minimax-spa
#
# The token needs the scopes: repo (public_repo for a public repository) and
# workflow (to push the CI workflow file).
#
# SPDX-License-Identifier: MIT

set -Eeuo pipefail
. "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

REPO_NAME="minimax-spa"
PRIVATE="false"
DESCRIPTION="Paquetes Linux no oficiales de MiniMax Code + repositorio APT firmado"
PAGES="true"

while [ $# -gt 0 ]; do
  case "$1" in
    --repo)        REPO_NAME="$2"; shift 2 ;;
    --private)     PRIVATE="true"; shift ;;
    --public)      PRIVATE="false"; shift ;;
    --description) DESCRIPTION="$2"; shift 2 ;;
    --no-pages)    PAGES="false"; shift ;;
    *) die "unknown argument: $1" ;;
  esac
done

TOKEN="${GITHUB_TOKEN:-${GH_TOKEN:-}}"
if [ -z "$TOKEN" ] && command -v gh >/dev/null 2>&1; then
  # Reuse the token of an already authenticated gh CLI.
  TOKEN="$(gh auth token 2>/dev/null || true)"
fi
if [ -z "$TOKEN" ]; then
  die "no token: set GITHUB_TOKEN, or authenticate with 'gh auth login'"
fi

API="https://api.github.com"
auth=(-H "Authorization: Bearer $TOKEN" -H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28")

log "resolving the authenticated user"
OWNER="$(curl -fsS "${auth[@]}" "$API/user" | python3 -c 'import json,sys;print(json.load(sys.stdin)["login"])')"
log "owner: $OWNER"

# The documentation and the Homebrew cask carry placeholders for the
# account that will host the repository. Resolve them before publishing so the
# pushed README shows the real install commands.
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
}))
" "$REPO_NAME" "$PRIVATE" "$DESCRIPTION")" >/dev/null
  log "repository created"
else
  log "repository already exists (HTTP $status)"
fi

# Push without storing the token in .git/config: an askpass helper supplies it.
ASKPASS="$(mktemp)"
chmod 700 "$ASKPASS"
printf '#!/bin/sh\ncase "$1" in *Username*) echo x-access-token ;; *) printf "%s\\n" "$GITHUB_TOKEN" ;; esac\n' > "$ASKPASS"
export GIT_ASKPASS="$ASKPASS" GITHUB_TOKEN="$TOKEN" GIT_TERMINAL_PROMPT=0

log "pushing the source to main"
git push -u "https://github.com/$OWNER/$REPO_NAME.git" "HEAD:refs/heads/main"

if [ "$PAGES" = "true" ] && [ -d "$ROOT/apt-repo" ]; then
  log "deploying the APT repository to the gh-pages branch"
  PAGES_DIR="$(mktemp -d)"
  git clone -q --depth 1 "https://github.com/$OWNER/$REPO_NAME.git" "$PAGES_DIR/repo"
  git -C "$PAGES_DIR/repo" fetch -q origin gh-pages 2>/dev/null || true
  if git -C "$PAGES_DIR/repo" rev-parse --verify origin/gh-pages >/dev/null 2>&1; then
    git -C "$PAGES_DIR/repo" checkout -q -B gh-pages origin/gh-pages
  else
    git -C "$PAGES_DIR/repo" checkout -q --orphan gh-pages
    git -C "$PAGES_DIR/repo" rm -rq --cached . 2>/dev/null || true
  fi
  rm -rf "$PAGES_DIR/repo/.git" "$PAGES_DIR/repo/"*
  cp -a "$ROOT/apt-repo/." "$PAGES_DIR/repo/"
  ( cd "$PAGES_DIR/repo" && git init -q && git add -A \
    && git -c user.name="Tahel Romero Casanova" -c user.email="tahel.romero@gmail.com" \
       commit -q -m "docs: publica el repositorio APT" \
    && git push -f "https://github.com/$OWNER/$REPO_NAME.git" HEAD:refs/heads/gh-pages )
  rm -rf "$PAGES_DIR"
fi

rm -f "$ASKPASS"

log "done"
cat <<EOF

Siguiente paso (una vez, en Settings -> Secrets and variables -> Actions):

  1. Crear el secreto APT_SIGNING_KEY con la clave privada armored en base64:
       base64 -w0 .gnupg/secret.key | tr -d '\n'
  2. Pegarlo como secreto del repositorio.

El repositorio APT quedara en:
  https://$OWNER.github.io/$REPO_NAME/

En el cliente:
  curl -fsSL https://$OWNER.github.io/$REPO_NAME/keys/minimax-code-archive-keyring.asc \
    | sudo tee /etc/apt/keyrings/minimax-code-archive-keyring.asc >/dev/null
  echo 'deb [signed-by=/etc/apt/keyrings/minimax-code-archive-keyring.asc] https://$OWNER.github.io/$REPO_NAME stable main' \
    | sudo tee /etc/apt/sources.list.d/minimax-code.list
  sudo apt update && sudo apt install minimax-code
EOF
