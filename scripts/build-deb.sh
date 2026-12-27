#!/usr/bin/env bash
# Build a release and package it as a .deb in dist/:
#   /opt/yourflix/                    the app bundle
#   /usr/bin/yourflix                 command to start it
#   /usr/share/applications/          launcher entry
#   /usr/share/icons/hicolor/...      icon
#
# Dependencies (libmpv, GTK, glibc and so on) are worked out with
# dpkg-shlibdeps from what the binaries actually link against, so the package
# fits the distribution it was built on. Build on the oldest release you want
# to support: a .deb built on a newer Ubuntu or Debian may ask for library
# versions an older one does not have.
#
# Maintainer is taken from DEBFULLNAME and DEBEMAIL, or from git config.
# Pass --no-build to package the existing release build without rebuilding.
set -euo pipefail

APP_ID=io.github.abhishekpc.YourFlix
PKG=yourflix

cd "$(dirname "$0")/.."

for tool in dpkg-deb dpkg-shlibdeps fakeroot; do
  command -v "$tool" >/dev/null || {
    echo "Missing $tool. Install it with: sudo apt install dpkg-dev fakeroot" >&2
    exit 1
  }
done

# pubspec version is like 1.2.3+4: the part before + is the app version,
# the build number becomes the Debian revision.
PUB_VERSION=$(sed -n 's/^version:[[:space:]]*//p' pubspec.yaml)
APP_VERSION=${PUB_VERSION%%+*}
BUILD_NO=1
[[ "$PUB_VERSION" == *+* ]] && BUILD_NO=${PUB_VERSION##*+}
DEB_VERSION="$APP_VERSION-$BUILD_NO"
ARCH=$(dpkg --print-architecture)

MAINT_NAME=${DEBFULLNAME:-$(git config user.name || true)}
MAINT_EMAIL=${DEBEMAIL:-$(git config user.email || true)}
if [[ -z "$MAINT_NAME" || -z "$MAINT_EMAIL" ]]; then
  echo "Set DEBFULLNAME and DEBEMAIL (or git user.name and user.email) for the Maintainer field." >&2
  exit 1
fi

if [[ "${1:-}" != "--no-build" ]]; then
  scripts/flutter-build.sh
fi

BUNDLE=build/linux/x64/release/bundle
[[ -x "$BUNDLE/$PKG" ]] || { echo "No release build in $BUNDLE. Run without --no-build." >&2; exit 1; }

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
ROOT="$WORK/$PKG"

mkdir -p "$ROOT/DEBIAN" "$ROOT/opt/$PKG" "$ROOT/usr/bin" \
  "$ROOT/usr/share/applications" "$ROOT/usr/share/icons/hicolor/scalable/apps" \
  "$ROOT/usr/share/doc/$PKG"

cp -r "$BUNDLE/." "$ROOT/opt/$PKG/"
ln -s "/opt/$PKG/$PKG" "$ROOT/usr/bin/$PKG"
install -m 644 "linux/$APP_ID.svg" "$ROOT/usr/share/icons/hicolor/scalable/apps/$APP_ID.svg"
install -m 644 LICENSE "$ROOT/usr/share/doc/$PKG/copyright"

cat > "$ROOT/usr/share/applications/$APP_ID.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=YourFlix
Comment=Watch your movie and TV library
Exec=/opt/$PKG/$PKG
Icon=$APP_ID
Terminal=false
Categories=AudioVideo;Video;Player;
Keywords=movies;tv;shows;video;player;mpv;
StartupWMClass=$APP_ID
EOF

# Strip debug symbols from the launcher and plugins. Flutter ships libapp.so
# and libflutter_linux_gtk.so already stripped; leave them as they are.
find "$ROOT/opt/$PKG" -type f \( -name 'lib*_plugin.so' -o -name "$PKG" \) -exec strip --strip-unneeded {} +

# System files must not be group- or world-writable, whatever the umask.
find "$ROOT" -type d -exec chmod 755 {} +
find "$ROOT" -type f -exec chmod go-w {} +

# Work out library dependencies. dpkg-shlibdeps needs a debian/control to run in.
mkdir -p "$WORK/debian"
printf 'Source: %s\n\nPackage: %s\nArchitecture: any\n' "$PKG" "$PKG" > "$WORK/debian/control"
mapfile -t ELF_FILES < <(find "$ROOT/opt/$PKG" -type f \( -name '*.so' -o -name "$PKG" \))
DEPENDS=$(cd "$WORK" && dpkg-shlibdeps -O -l"$ROOT/opt/$PKG/lib" \
  --ignore-missing-info "${ELF_FILES[@]/#$WORK\//}" 2>/dev/null \
  | sed -n 's/^shlibs:Depends=//p')
[[ -n "$DEPENDS" ]] || { echo "dpkg-shlibdeps found no dependencies; something is wrong." >&2; exit 1; }

INSTALLED_KB=$(du -sk --exclude=DEBIAN "$ROOT" | cut -f1)

cat > "$ROOT/DEBIAN/control" <<EOF
Package: $PKG
Version: $DEB_VERSION
Architecture: $ARCH
Maintainer: $MAINT_NAME <$MAINT_EMAIL>
Installed-Size: $INSTALLED_KB
Depends: $DEPENDS
Section: video
Priority: optional
Homepage: https://github.com/itsfoss/yourflix
Description: Netflix-style player for your local movie and TV library
 Point YourFlix at your folders and it shows your movies and TV shows with
 posters, summaries, cast and ratings from TMDB. Videos play inside the app,
 powered by mpv. No media server, no account.
EOF

mkdir -p dist
OUT="dist/${PKG}_${DEB_VERSION}_${ARCH}.deb"
fakeroot dpkg-deb --build --root-owner-group -Zxz "$ROOT" "$OUT" >/dev/null

echo "Built $OUT ($(du -h "$OUT" | cut -f1))"
echo "Depends: $DEPENDS"
echo "Install with: sudo apt install ./$OUT"
