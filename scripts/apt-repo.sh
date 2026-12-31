#!/usr/bin/env bash
# Generate a signed APT repository for the Linux packages.
#
# Layout (standard Debian):
#   pool/main/m/minimax-code/*.deb
#   dists/<dist>/main/binary-amd64/Packages{,.gz}
#   dists/<dist>/Release{,.gpg}   + dists/<dist>/InRelease
#
# SPDX-License-Identifier: MIT

set -Eeuo pipefail
. "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

OUT=""
DIST_NAME="stable"
CODENAME="stable"
SUITE="MiniMax Code Linux"
COMPONENTS="main"
ARCHES="amd64"
SIGN_KEY=""
FLAT_DIR=""

while [ $# -gt 0 ]; do
  case "$1" in
    --out)        OUT="$2"; shift 2 ;;
    --dist)       DIST_NAME="$2"; shift 2 ;;
    --codename)   CODENAME="$2"; shift 2 ;;
    --suite)      SUITE="$2"; shift 2 ;;
    --sign-key)   SIGN_KEY="$2"; shift 2 ;;
    --flat)       FLAT_DIR="$2"; shift 2 ;;
    *) die "unknown argument: $1" ;;
  esac
done

[ -n "$OUT" ] || die "usage: apt-repo.sh --out DIR [--dist stable] [--sign-key FPR]"
require_cmd apt-ftparchive gzip gpg dpkg-scanpackages

[ -d "$DIST" ] || die "no packages in $DIST (run scripts/build.sh first)"

mkdir -p "$OUT/pool/main/m/$PKG_NAME" "$OUT/dists/$DIST_NAME/$COMPONENTS/binary-amd64" "$OUT/keys"

log "copying packages into the pool"
rm -f "$OUT/pool/main/m/$PKG_NAME"/*.deb "$OUT/pool/main/m/$PKG_NAME"/*.rpm
cp -f "$DIST"/*.deb "$OUT/pool/main/m/$PKG_NAME/" 2>/dev/null || true
cp -f "$DIST"/*.rpm "$OUT/pool/main/m/$PKG_NAME/" 2>/dev/null || true

# An empty repository is worse than no repository: apt would silently find no
# candidate package. Fail loudly instead.
if ! compgen -G "$OUT/pool/main/m/$PKG_NAME/*.deb" > /dev/null; then
  die "no .deb found in $DIST - nothing to publish (run scripts/build.sh first)"
fi

log "generating Packages indexes"
# apt-ftparchive must run from inside the repository root: otherwise the
# "Filename:" field becomes an absolute path and apt resolves it relative to
# the repository root again, producing a doubled path and a failed download.
for arch in $ARCHES; do
  dir="dists/$DIST_NAME/$COMPONENTS/binary-$arch"
  mkdir -p "$OUT/$dir"
  ( cd "$OUT" && apt-ftparchive --arch "$arch" packages pool/main > "$dir/Packages" )
  gzip -9kf "$OUT/$dir/Packages"
  cp -f "$OUT/$dir/Packages" "$OUT/$dir/Packages.xz" 2>/dev/null || true
  apt-ftparchive --arch "$arch" release "$OUT/dists/$DIST_NAME" > "$OUT/$dir/Release" 2>/dev/null || true
done

log "generating the Release file"
apt-ftparchive \
  -o "APT::FTPArchive::Release::Suite=$SUITE" \
  -o "APT::FTPArchive::Release::Codename=$CODENAME" \
  -o "APT::FTPArchive::Release::Components=$COMPONENTS" \
  -o "APT::FTPArchive::Release::Architectures=$ARCHES" \
  -o "APT::FTPArchive::Release::Origin=MiniMax Code Linux" \
  -o "APT::FTPArchive::Release::Label=MiniMax Code Linux" \
  -o "APT::FTPArchive::Release::Description=Unofficial Linux packages for the MiniMax Code desktop app" \
  release "$OUT/dists/$DIST_NAME" > "$OUT/dists/$DIST_NAME/Release"

if [ -n "$SIGN_KEY" ]; then
  export GNUPGHOME="${GNUPGHOME:-$ROOT/.gnupg}"
  log "signing with key $SIGN_KEY"
  gpg --batch --yes --local-user "$SIGN_KEY" --clearsign \
      -o "$OUT/dists/$DIST_NAME/InRelease" "$OUT/dists/$DIST_NAME/Release"
  gpg --batch --yes --local-user "$SIGN_KEY" --detach-sign --armor \
      -o "$OUT/dists/$DIST_NAME/Release.gpg" "$OUT/dists/$DIST_NAME/Release"

  log "exporting the public key"
  gpg --batch --yes --armor --export "$SIGN_KEY" > "$OUT/keys/minimax-code-archive-keyring.asc"
  gpg --batch --yes --export "$SIGN_KEY" | gpg --dearmor > "$OUT/keys/minimax-code-archive-keyring.gpg"
else
  warn "no --sign-key given: the repository will be UNSIGNED (apt will refuse it)"
fi

# apt fetches repository files as the unprivileged "_apt" user, so every
# directory and file must be world readable.
find "$OUT" -type d -exec chmod 755 {} +
find "$OUT" -type f -exec chmod 644 {} +

# --- flat repository -------------------------------------------------------
# A flat repository keeps the index and the pool side by side at the repository
# root. That matters on GitHub: the download directory of a release is a stable
# URL prefix, so that very directory can serve as an APT repository (the .deb
# sits next to Packages). A git branch cannot do this: GitHub blocks files
# larger than 100 MB, and the .deb is around 340 MB.
if [ -n "$FLAT_DIR" ]; then
  log "building the flat repository in $FLAT_DIR"
  rm -rf "$FLAT_DIR"
  mkdir -p "$FLAT_DIR"
  for f in "$DIST"/*.deb "$DIST"/*.rpm; do
    [ -e "$f" ] && cp -f "$f" "$FLAT_DIR/"
  done
  compgen -G "$FLAT_DIR/*.deb" > /dev/null || die "no .deb to publish in the flat repository"

  # The Filename field must be relative to the repository root.
  sed -E 's|^Filename: .*/(.*)$|Filename: \1|' \
    "$OUT/dists/$DIST_NAME/$COMPONENTS/binary-amd64/Packages" > "$FLAT_DIR/Packages"
  gzip -9kf "$FLAT_DIR/Packages"

  # NOTE: the redirect target must be relative to the directory we cd into,
  # otherwise it resolves against the new working directory twice.
  ( cd "$FLAT_DIR" && apt-ftparchive \
      -o "APT::FTPArchive::Release::Suite=$SUITE" \
      -o "APT::FTPArchive::Release::Codename=$CODENAME" \
      -o "APT::FTPArchive::Release::Architectures=$ARCHES" \
      release . > Release )

  if [ -n "$SIGN_KEY" ]; then
    gpg --batch --yes --local-user "$SIGN_KEY" --clearsign \
        -o "$FLAT_DIR/InRelease" "$FLAT_DIR/Release"
    gpg --batch --yes --local-user "$SIGN_KEY" --detach-sign --armor \
        -o "$FLAT_DIR/Release.gpg" "$FLAT_DIR/Release"
  fi
  find "$FLAT_DIR" -type d -exec chmod 755 {} +
  find "$FLAT_DIR" -type f -exec chmod 644 {} +
  log "flat repository ready in $FLAT_DIR"
fi

log "repository ready at $OUT"
find "$OUT" -maxdepth 3 -type d | sort
