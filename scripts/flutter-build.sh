#!/usr/bin/env bash
# Release build with YourFlix's built-in TMDB key, if one is available.
# Used by install-local.sh and build-deb.sh; run it directly for a plain build.
#
# The key comes from $YOURFLIX_TMDB_KEY, or else from a .tmdb-key file in the
# project root (git-ignored, so it never lands in the repository). Without one
# the app still builds, and users are asked for their own key on first run.
set -euo pipefail

cd "$(dirname "$0")/.."

key=${YOURFLIX_TMDB_KEY:-}
if [[ -z "$key" && -f .tmdb-key ]]; then
  key=$(tr -d '[:space:]' < .tmdb-key)
fi

# The app shows its version and compares it with the latest release on GitHub.
version=$(sed -n 's/^version:[[:space:]]*//p' pubspec.yaml)
defines=(--dart-define=APP_VERSION="${version%%+*}")
if [[ -n "$key" ]]; then
  defines+=(--dart-define=TMDB_KEY="$key")
  echo "Building with the built-in TMDB key."
else
  echo "No built-in TMDB key (set YOURFLIX_TMDB_KEY or create .tmdb-key). Users will need their own." >&2
fi

flutter build linux --release "${defines[@]}"
