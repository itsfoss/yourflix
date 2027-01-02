# Where things are stored

| What | Where |
|---|---|
| Settings and your own API keys | `~/.config/yourflix/config.json` (readable only by you) |
| Library index, watch progress and personal ratings | `~/.local/share/yourflix/` |
| Cached posters and images | `~/.cache/yourflix/images/` |

On Windows, settings are in `%APPDATA%\YourFlix\config.json`, and the library index, watch progress, personal ratings and images are in `%LOCALAPPDATA%\YourFlix\`.

Personal ratings are stored in `ratings.json` alongside watch progress. Movie ratings use the file path, so moving or renaming a movie separates it from its rating. TV shows use the series ID. Each show has one rating across all seasons, even when you add episodes or reset playback progress.

Settings -> Storage shows how much space each of these takes. It's measured in the background when you open Settings, so it doesn't slow anything down. Your video files aren't counted.

Once your library is loaded, details and images are cached in these folders, so YourFlix works without an internet connection. Fetching details for new titles, Refresh all details and watching trailers need one.

Uninstalling YourFlix keeps these folders. Delete them if you want to remove your library and settings too.

---

[Back to the README](../README.md) · [All docs](README.md)
