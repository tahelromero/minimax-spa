#!/usr/bin/env bash
# Export the APT repository signing key so it can be stored as a GitHub secret.
#
# The private key never enters git: it stays in .gnupg/ (gitignored) and is
# only exported on demand, on the machine that builds.
#
#   ./scripts/export-signing-key.sh            # writes .gnupg/secret.key.asc (0600)
#   ./scripts/export-signing-key.sh --print    # also prints the base64 blob
#
# GitHub: Settings -> Secrets and variables -> Actions -> New repository secret
#   name:  APT_SIGNING_KEY
#   value: the base64 blob printed by --print
#
# SPDX-License-Identifier: MIT

set -Eeuo pipefail
. "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

export GNUPGHOME="${GNUPGHOME:-$ROOT/.gnupg}"
[ -d "$GNUPGHOME" ] || die "no GNUPGHOME at $GNUPGHOME"

FINGERPRINT="$(gpg --list-secret-keys --with-colons | awk -F: '/^fpr/{print $10; exit}')"
[ -n "$FINGERPRINT" ] || die "no secret key found in $GNUPGHOME"

OUT="$GNUPGHOME/secret.key.asc"
gpg --batch --yes --armor --export-secret-keys "$FINGERPRINT" > "$OUT"
chmod 600 "$OUT"

log "private key exported to $OUT (0600)"
log "fingerprint: $FINGERPRINT"

if [ "${1:-}" = "--print" ]; then
  echo
  echo "--- base64 blob for the APT_SIGNING_KEY secret ---"
  base64 -w0 "$OUT"
  echo
  echo
  echo "--- create the secret ---"
  echo "gh secret set APT_SIGNING_KEY --repo <owner>/minimax-spa < $OUT"
fi
