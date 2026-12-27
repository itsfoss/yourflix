# Getting updates

How you get new versions of YourFlix depends on how you installed it.

## The .deb package (Ubuntu, Debian and their derivatives)

Installing the `.deb` from the [Releases page](https://github.com/itsfoss/yourflix/releases) also adds the YourFlix APT repository to your system. From then on, new versions show up in Software Updater along with your other updates, or you can install them with:

```bash
sudo apt update && sudo apt upgrade
```

The package adds 2 files for this:

| File | What it is |
|---|---|
| `/etc/apt/sources.list.d/yourflix.sources` | Where apt looks for YourFlix updates: `https://itsfoss.github.io/yourflix/` |
| `/usr/share/keyrings/yourflix-archive-keyring.gpg` | The key apt uses to check that updates really come from YourFlix |

The key is only trusted for the YourFlix repository, not for your other software sources. If you don't want updates this way, delete the `.sources` file. It stays deleted when YourFlix updates. Running `sudo apt purge yourflix` removes both files along with the app.

### Setting up the repository by hand

The `.deb` does this for you, but you can also add the repository first and install YourFlix from it:

```bash
sudo wget -qO /usr/share/keyrings/yourflix-archive-keyring.gpg https://itsfoss.github.io/yourflix/yourflix.gpg
sudo wget -qO /etc/apt/sources.list.d/yourflix.sources https://itsfoss.github.io/yourflix/yourflix.sources
sudo apt update
sudo apt install yourflix
```

## The tarball (other distributions)

YourFlix tells you when a new version is out, with a link to the release page. Download the new `.tar.xz` file, extract it and run `install.sh` again. Your library and settings are kept.

## Update notices

Once a day, YourFlix asks GitHub for the number of the latest release and shows a notice on the home screen when there's a newer one. You can skip a version you don't want, or close the notice until next time.

The check sends a single request to `api.github.com`, which sees your IP address like any website does. It sends nothing about you or your library, and it never downloads or installs anything by itself. To turn it off, go to Settings -> Updates and switch off "Tell me when a new version is out". The Check now button there works either way.

## Upgrading from 0.1.2 or earlier

Versions 0.1.2 and earlier have neither the update notice nor the APT repository. Install the latest version once by hand, the same way you installed it the first time. Updates come by themselves after that.

---

[Back to the README](../README.md) · [All docs](README.md)
