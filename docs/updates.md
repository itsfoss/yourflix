# Getting updates

How you get new versions of YourFlix depends on how you installed it.

## The .deb package (Ubuntu, Debian and their derivatives)

YourFlix tells you when a new version is out. Download the new `.deb` file from the [Releases page](https://github.com/itsfoss/yourflix/releases) and install it the same way as before:

```bash
sudo apt install ./yourflix_*_amd64.deb
```

Your library and settings are kept. An APT repository is in the works, so that later versions arrive through Software Updater along with your other updates.

## The AppImage

YourFlix tells you when a new version is out, with a link to the release page. Download the new AppImage, make it executable and use it instead of the old one. Your library and settings are kept.

## The tarball

YourFlix tells you when a new version is out, with a link to the release page. Download the new `.tar.xz` file, extract it and run `install.sh` again. Your library and settings are kept.

## Windows (experimental)

YourFlix tells you when a new version is out, with a link to the release page. Download the new installer and run it over the old version. If you use the portable zip, extract the new one and delete the old folder. Your library and settings are kept.

## Update notices

Once a day, YourFlix asks GitHub for the number of the latest release and shows a notice on the home screen when there's a newer one. You can skip a version you don't want, or close the notice until next time.

The check sends a single request to `api.github.com`, which sees your IP address like any website does. It sends nothing about you or your library, and it never downloads or installs anything by itself. To turn it off, go to Settings -> Updates and switch off "Tell me when a new version is out". The Check now button there works either way.

## Upgrading from 0.1.2 or earlier

Versions 0.1.2 and earlier don't have the update notice. Install the latest version once by hand, the same way you installed it the first time. After that, YourFlix tells you about new versions.

---

[Back to the README](../README.md) · [All docs](README.md)
