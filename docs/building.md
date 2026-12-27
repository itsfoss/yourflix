# Building from source

You need this only if you want to change YourFlix or build it yourself. For normal use, download a ready package from the [Releases page](https://github.com/itsfoss/yourflix/releases).

## Build dependencies

On Ubuntu or Debian, install Flutter and the build dependencies:

```bash
sudo snap install flutter --classic
sudo apt install clang cmake ninja-build pkg-config build-essential libgtk-3-dev liblzma-dev libmpv-dev mpv dpkg-dev fakeroot
```

Then get the code:

```bash
git clone https://github.com/itsfoss/yourflix.git
cd yourflix
```

The repository uses SHA-256 commit IDs, so you need git 2.29 or newer to clone it.

## Build a .deb package or tarball

```bash
scripts/build-deb.sh
scripts/build-tarball.sh
```

Both end up in `dist/`. The `.deb` takes its dependencies from the machine you build it on, so build it on the oldest release you want to support.

## Install for your user only

This builds YourFlix and installs it in your home directory with an app menu entry. Run it again to update, or pass `--uninstall` to remove it.

```bash
scripts/install-local.sh
```

## Just run it

```bash
flutter run -d linux
```

## Making a release

Pushing a version tag like `v0.1.0` runs the [release workflow](../.github/workflows/release.yml). It builds both packages on Ubuntu 24.04 and creates a draft release with them attached. The tag must match the version in `pubspec.yaml`, and the built-in TMDB key comes from the `TMDB_KEY` repository secret.

---

[Back to the README](../README.md) · [All docs](README.md)
