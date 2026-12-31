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

## Build an AppImage

This needs a few more tools, and the AppImage runtime:

```bash
sudo apt install patchelf squashfs-tools binutils
curl -fL --create-dirs -o build/appimage/runtime-x86_64 https://github.com/AppImage/type2-runtime/releases/download/20251108/runtime-x86_64
scripts/build-appimage.sh
```

The AppImage ends up in `dist/`. It includes mpv and the libraries mpv needs, taken from your system, with their licences in its `licenses` folder. Like the `.deb`, it only runs on systems as new as the one you build it on.

## The patched video plugin

YourFlix uses its own copy of `media_kit_video` with fixes for video playback on Linux. See [third_party](../third_party/README.md) for what they are and how we keep up with new versions.

## Install for your user only

This builds YourFlix and installs it in your home directory with an app menu entry. Run it again to update, or pass `--uninstall` to remove it.

```bash
scripts/install-local.sh
```

## Just run it

```bash
flutter run -d linux
```

## Windows

Windows support is experimental. Flutter can't cross-compile it, so build on Windows. You need Flutter, Visual Studio 2022 with the "Desktop development with C++" workload, and [Inno Setup](https://jrsoftware.org/isdl.php) 6.3 or newer. Then run in PowerShell:

```powershell
scripts\build-windows.ps1
```

It puts an installer and a portable zip in `dist\`. The installer is for the current user only and isn't signed, so Windows SmartScreen warns about it: click **More info**, then **Run anyway**. The video libraries are included, so there's no need to install mpv.

Without a Windows machine, run the [Windows build workflow](../.github/workflows/windows.yml): push to a branch named `windows`, open a pull request, or use **Run workflow** on the Actions tab. The files are attached to the run.

## Making a release

Pushing a version tag like `v0.1.0` runs the [release workflow](../.github/workflows/release.yml). It builds the `.deb`, tarball and AppImage on Ubuntu 24.04 and the installer and zip on Windows, then creates a draft release with all of them attached. If you add release notes as `docs/releases/X.Y.Z.md` before tagging, they go at the top of the draft. For a test version, use a tag like `v0.3.1-beta.1`. It becomes a pre-release, which the update notice and the APT repository ignore. The tag must match the version in `pubspec.yaml`, and the built-in TMDB key comes from the `TMDB_KEY` repository secret.

Publishing the draft runs the [APT repository workflow](../.github/workflows/apt-repo.yml). It rebuilds the repository at `https://itsfoss.github.io/yourflix/` from the `.deb` files of the 3 latest releases, signs it and publishes it on GitHub Pages. Users get the new version with their next system update.

### Setting up the APT repository

This is needed once, before the first release that sets up the repository on users' systems:

1. Make the signing key and store it as the `APT_SIGNING_KEY` secret. This needs `gpg` and the GitHub CLI, signed in to an account that can manage the repository's secrets:

   ```bash
   scripts/apt-signing-key.sh --backup ~/secure-folder
   ```

   Keep the backup somewhere safe and offline. Every installed copy of YourFlix trusts only this key, so losing it means asking users to install a new one.

2. In the repository's Settings -> Pages, set Source to **GitHub Actions**.
3. Run the **APT repository** workflow from the Actions tab, and check that `https://itsfoss.github.io/yourflix/` shows the setup page.
4. From then on, release as usual. With the secret set, the release workflow puts the repository's public key and source file into the `.deb`.

To build and sign a repository locally for testing, use `scripts/build-apt-repo.sh DEB_DIR OUT_DIR KEY_ID` with a throwaway key.

---

[Back to the README](../README.md) · [All docs](README.md)
