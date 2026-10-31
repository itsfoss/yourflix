# YourFlix

A Netflix-style player for the movies and TV shows already on your computer. Point it at your folders and it shows them with posters, summaries, cast and ratings. Click play and the video opens right in the app, powered by mpv.

No media server, no account, nothing to keep running in the background.

> Early development. Linux only for now.

## Features

- Add any number of library folders from inside the app
- Movies and TV shows are recognised from file and folder names (`Movie Name (2010).mkv`, `Show/Season 1/Show.S01E02.mkv`, `1x02` and so on)
- Posters, backdrops, summaries, cast, genres, ratings and trailers from [TMDB](https://www.themoviedb.org/)
- **Fix Match** when a title is detected wrongly
- Continue Watching, resume where you left off, and next-episode autoplay
- Built-in player using libmpv, with hardware decoding and almost any format
- Subtitles: embedded tracks, `.srt`/`.ass`/`.vtt` files next to the video, or load one from a file; ASS styling is kept
- Audio track switching
- Keyboard shortcuts: `Space` play/pause, `←`/`→` seek 10s, `J`/`L` seek 30s, `↑`/`↓` volume, `M` mute, `F` fullscreen, `N` next episode, `Esc` back

## TMDB API key

Metadata comes from TMDB, which needs a free API key:

1. Create an account at [themoviedb.org](https://www.themoviedb.org/signup).
2. Go to [Settings → API](https://www.themoviedb.org/settings/api) and request a developer key.
3. Paste either the **API Key** or the **API Read Access Token** into YourFlix (first-run screen, or Settings).

Without a key, YourFlix still works but only shows file names.

## Building from source

Install Flutter and the build dependencies (Ubuntu/Debian):

```bash
sudo snap install flutter --classic
sudo apt install clang cmake ninja-build pkg-config build-essential libgtk-3-dev liblzma-dev libmpv-dev mpv
```

Then:

```bash
git clone https://github.com/abhishekpc/yourflix.git
cd yourflix
flutter run -d linux
```

To install it for your user, with an app menu entry (run again to update, `--uninstall` to remove):

```bash
scripts/install-local.sh
```

Or just build a release:

```bash
flutter build linux --release
./build/linux/x64/release/bundle/yourflix
```

## Where things are stored

| What | Where |
|---|---|
| Settings and API key | `~/.config/yourflix/config.json` (readable only by you) |
| Library index and watch progress | `~/.local/share/yourflix/` |
| Cached posters and images | `~/.cache/yourflix/images/` |

Your video files are never modified.

## Credits

This product uses the TMDB API but is not endorsed or certified by TMDB. Playback is powered by [mpv](https://mpv.io/) through [media_kit](https://github.com/media-kit/media-kit).

## License

GPL-3.0. See [LICENSE](LICENSE).
