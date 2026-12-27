#!/usr/bin/env bash
# Build a signed APT repository from YourFlix .deb files, ready to serve as a
# static site (GitHub Pages):
#
#   scripts/build-apt-repo.sh DEB_DIR OUT_DIR KEY_ID
#
#   OUT_DIR/yourflix.gpg                          public key users install
#   OUT_DIR/pool/main/y/yourflix/*.deb
#   OUT_DIR/dists/stable/main/binary-ARCH/Packages(.gz)
#   OUT_DIR/dists/stable/{Release,InRelease,Release.gpg}
#   OUT_DIR/index.html                            setup instructions
#
# KEY_ID must be a secret key in the current GnuPG keyring (or $GNUPGHOME).
# Only dpkg-dev and gpg are needed.
set -euo pipefail

DEB_DIR=${1:?usage: build-apt-repo.sh DEB_DIR OUT_DIR KEY_ID}
OUT=${2:?usage: build-apt-repo.sh DEB_DIR OUT_DIR KEY_ID}
KEY=${3:?usage: build-apt-repo.sh DEB_DIR OUT_DIR KEY_ID}
SUITE=stable
COMPONENT=main
URL=${YOURFLIX_APT_URL:-https://itsfoss.github.io/yourflix}

shopt -s nullglob
debs=("$DEB_DIR"/*.deb)
(( ${#debs[@]} )) || { echo "No .deb files in $DEB_DIR" >&2; exit 1; }

rm -rf "$OUT"
POOL="pool/$COMPONENT/y/yourflix"
mkdir -p "$OUT/$POOL"
cp "${debs[@]}" "$OUT/$POOL/"

cd "$OUT"
mapfile -t ARCHES < <(for d in "$POOL"/*.deb; do dpkg-deb -f "$d" Architecture; done | sort -u)
for arch in "${ARCHES[@]}"; do
  dir="dists/$SUITE/$COMPONENT/binary-$arch"
  mkdir -p "$dir"
  dpkg-scanpackages --multiversion --arch "$arch" pool /dev/null 2>/dev/null > "$dir/Packages"
  gzip -9nk "$dir/Packages"
done

# The Release file lists every index with its size and checksum; apt checks the
# signature on it and then each index against it.
release="dists/$SUITE/Release"
{
  echo "Origin: YourFlix"
  echo "Label: YourFlix"
  echo "Suite: $SUITE"
  echo "Codename: $SUITE"
  echo "Date: $(LC_ALL=C date -Ru)"
  echo "Architectures: ${ARCHES[*]}"
  echo "Components: $COMPONENT"
  echo "Description: YourFlix, a media server style player for local video files"
  echo "SHA256:"
  (cd "dists/$SUITE" && find "$COMPONENT" -type f | sort | while read -r f; do
    printf ' %s %16d %s\n' "$(sha256sum "$f" | cut -d' ' -f1)" "$(stat -c %s "$f")" "$f"
  done)
} > "$release"

gpg --batch --yes --local-user "$KEY" --clearsign -o "dists/$SUITE/InRelease" "$release"
gpg --batch --yes --local-user "$KEY" --armor --detach-sign -o "dists/$SUITE/Release.gpg" "$release"
gpg --batch --yes --export "$KEY" > yourflix.gpg

# Same file as the .deb installs, so manual setup and the package agree.
cat > yourflix.sources <<EOF
Types: deb
URIs: $URL/
Suites: $SUITE
Components: $COMPONENT
Signed-By: /usr/share/keyrings/yourflix-archive-keyring.gpg
EOF

latest=$(for d in "$POOL"/*.deb; do dpkg-deb -f "$d" Version; done | sort -V | tail -1)
cat > index.html <<EOF
<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><title>YourFlix APT repository</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>body{font:16px/1.6 system-ui,sans-serif;max-width:46rem;margin:3rem auto;padding:0 1rem}pre{background:#f3f3f3;padding:1rem;overflow-x:auto}</style>
</head><body>
<h1>YourFlix APT repository</h1>
<p>Get YourFlix updates through Software Updater and <code>apt upgrade</code> on Ubuntu 24.04+, Debian 13+ and distributions based on them. Latest version: $latest.</p>
<p>Installing the .deb from <a href="https://github.com/itsfoss/yourflix/releases">GitHub releases</a> sets this up for you. To set it up by hand:</p>
<pre>sudo wget -qO /usr/share/keyrings/yourflix-archive-keyring.gpg $URL/yourflix.gpg
sudo wget -qO /etc/apt/sources.list.d/yourflix.sources $URL/yourflix.sources
sudo apt update
sudo apt install yourflix</pre>
<p>Source code and help: <a href="https://github.com/itsfoss/yourflix">github.com/itsfoss/yourflix</a></p>
</body></html>
EOF
touch .nojekyll

echo "Built APT repository in $OUT: ${#debs[@]} package(s), latest $latest, for ${ARCHES[*]}"
