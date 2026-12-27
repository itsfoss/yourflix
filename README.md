# YourFlix

A media server style interface for the movies and TV shows already on your computer, without the media server.

![YourFlix home screen](docs/screenshots/home.jpg)

## Why YourFlix

Jellyfin, Plex and Emby give your video collection a lovely interface with posters, summaries and "continue watching". But they're servers. You install them, keep them running, set up users and libraries, and open a browser or a client app to watch.

That makes sense if you stream to your TV and phone from a homelab. Not everyone wants that. Sometimes you just want to enjoy the movies and shows sitting on your own disk.

YourFlix is a regular desktop app. Point it at your folders and it shows your collection with posters, cast and ratings, and plays videos right inside the app. There's no server, no account, and nothing running in the background once you close it.

> YourFlix is in early development and runs on Linux only for now.

## Features

- Add any number of library folders from inside the app
- Movies and TV shows are recognised from file and folder names (`Movie Name (2010).mkv`, `Show/Season 1/Show.S01E02.mkv`, `1x02` and so on)
- Posters, backdrops, summaries, cast, genres, ratings, trailers and episode thumbnails from [TMDB](https://www.themoviedb.org/)
- Works out of the box with a built-in TMDB key, or use your own
- Fix Match when a title is detected wrongly
- Continue Watching, resume where you left off, and next-episode autoplay
- Works offline once your library is loaded: details and images are cached on your computer
- Built-in player using libmpv, with hardware decoding and support for almost any format
- Subtitles: embedded tracks, `.srt`/`.ass`/`.vtt` files next to the video, or load one from a file; ASS styling is kept
- Audio track switching
- Keyboard shortcuts: `Space` play/pause, `←`/`→` seek 10s, `J`/`L` seek 30s, `↑`/`↓` volume, `M` mute, `F` fullscreen, `N` next episode, `Esc` back
- Your video files are never modified

## Screenshots

Your library, with Continue Watching, Recently Added, Movies, TV Shows and genre rows:

![Library rows](docs/screenshots/library.jpg)

Movie details, with resume, trailer, Fix Match and cast:

![Movie details](docs/screenshots/movie.jpg)

TV shows list their episodes with thumbnails, summaries and what you've already watched:

![Episode list](docs/screenshots/episodes.jpg)

## Installing

Download the latest version from the [Releases page](https://github.com/itsfoss/yourflix/releases).

### Ubuntu, Debian and their derivatives

Download the `.deb` file and install it:

```bash
sudo apt install ./yourflix_*_amd64.deb
```

It works on Ubuntu 24.04 and newer, Debian 13 and newer, and distributions based on them, like Linux Mint 22 and Pop!_OS 24.04. YourFlix then shows up in your app menu.

### Other distributions

Download the `.tar.xz` file. YourFlix uses your system's mpv library to play videos, so install mpv from your distribution's packages first. Then extract the archive and run the installer:

```bash
tar -xJf yourflix-*-linux-x64.tar.xz
cd yourflix-*-linux-x64
./install.sh
```

This installs YourFlix in your home directory with an app menu entry, no root needed. To update, run `install.sh` from a newer download. To remove it, run `./install.sh --uninstall`.

Each release also has a `SHA256SUMS` file if you want to verify your download.

## Building from source

### Build dependencies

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

### Build a .deb package or tarball

```bash
scripts/build-deb.sh
scripts/build-tarball.sh
```

Both end up in `dist/`. The `.deb` takes its dependencies from the machine you build it on, so build it on the oldest release you want to support.

### Install for your user only

This builds YourFlix and installs it in your home directory with an app menu entry. Run it again to update, or pass `--uninstall` to remove it.

```bash
scripts/install-local.sh
```

### Just run it

```bash
flutter run -d linux
```

### Making a release

Pushing a version tag like `v0.1.0` runs the [release workflow](.github/workflows/release.yml). It builds both packages on Ubuntu 24.04 and creates a draft release with them attached. The tag must match the version in `pubspec.yaml`, and the built-in TMDB key comes from the `TMDB_KEY` repository secret.

## Naming your files

YourFlix finds titles from file and folder names, so a little tidiness helps it pick the right movie or show.

```
Movies/
  Sintel (2010).mkv
  Big Buck Bunny (2008)/Big Buck Bunny (2008).mp4
TV/
  Pioneer One/
    Season 1/
      Pioneer.One.S01E01.mkv
      Pioneer.One.S01E02.mkv
```

The year matters for movies with common names or remakes. Without it, YourFlix takes TMDB's top result, which isn't always the one you have. If a title still comes out wrong, open it and use Fix Match to pick the right one.

Release tags like `1080p`, `x264` or `[group]` are ignored, so you don't have to rename everything.

## TMDB API key

Posters and details come from TMDB. Release builds include a YourFlix API key, so this works out of the box.

You can use your own free key instead in Settings. That also keeps things working if the built-in key ever stops working:

1. Create an account at [themoviedb.org](https://www.themoviedb.org/signup).
2. Go to [Settings -> API](https://www.themoviedb.org/settings/api) and request a developer key.
3. Paste either the API Key or the API Read Access Token into YourFlix Settings.

Builds without a built-in key walk you through these steps on first run. Without any key, YourFlix still works but only shows file names.

### Building with the built-in key

The key isn't in this repository. The build scripts read it from the `YOURFLIX_TMDB_KEY` environment variable, or from a `.tmdb-key` file in the project root (git-ignored), and compile it in with `--dart-define=TMDB_KEY=...`.

If you fork YourFlix, please register your own key for your builds.

## Where things are stored

| What | Where |
|---|---|
| Settings and your own API key | `~/.config/yourflix/config.json` (readable only by you) |
| Library index and watch progress | `~/.local/share/yourflix/` |
| Cached posters and images | `~/.cache/yourflix/images/` |

## Ideas for the future

These are ideas, not promises. Some may never happen.

- A tab or some other way to browse movies by category
- An option to add an OpenSubtitles API key and download subtitles automatically
- An About section with links to this repository, a proper help page and FAQs
- Import and export of your library data and watch progress
- A maintenance check that removes unused thumbnail images and gets the disk space back

Have an idea or found a bug? [Open an issue](https://github.com/itsfoss/yourflix/issues).

## Made with AI assistance

YourFlix was developed with the help of AI coding tools. It's young software, so expect some rough edges. Bug reports are welcome.

## Credits

This product uses the TMDB API but is not endorsed or certified by TMDB.

Playback is powered by [mpv](https://mpv.io/) through [media_kit](https://github.com/media-kit/media-kit). The interface is built with [Flutter](https://flutter.dev/).

The screenshots show Blender Studio's [open movies](https://studio.blender.org/films/) (CC BY) and the series [Pioneer One](https://en.wikipedia.org/wiki/Pioneer_One) (CC BY-NC-SA), with artwork from TMDB.

## License

GPL-3.0. See [LICENSE](LICENSE).
