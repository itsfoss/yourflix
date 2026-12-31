#!/usr/bin/env bash
# Tells whether media_kit has changed since our patched copy of media_kit_video
# (third_party/media_kit_video) was last compared with it: a new release on
# pub.dev, a change to its Linux code, or news on a pull request we follow.
#
#   scripts/check-media-kit.sh            report what is new
#   scripts/check-media-kit.sh --update   record the current state as reviewed
#
# What was last reviewed is in third_party/media_kit_video.upstream.json. Prints
# Markdown and exits 0 when nothing is new and 10 when something is. Any other
# status means the check itself failed. .github/workflows/media-kit.yml runs it
# every week.
#
# Needs curl and jq. GITHUB_TOKEN is optional and raises GitHub's rate limit.
set -euo pipefail

cd "$(dirname "$0")/.."
state=${MEDIA_KIT_STATE:-third_party/media_kit_video.upstream.json}

case "${1:-}" in
  ''|--update) ;;
  *) echo "Usage: $0 [--update]" >&2; exit 1 ;;
esac

fetch() { curl -fsSL --retry 3 --max-time 30 "$@"; }
github() {
  local auth=()
  [[ -z "${GITHUB_TOKEN:-}" ]] || auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
  fetch -H 'Accept: application/vnd.github+json' "${auth[@]}" "https://api.github.com/repos/$repo/$1"
}

package=$(jq -er .package "$state")
repo=$(jq -er .repository "$state")
path=$(jq -er .linux_path "$state")
old_version=$(jq -er .version "$state")
old_commit=$(jq -er .linux_commit "$state")

version=$(fetch "https://pub.dev/api/packages/$package" | jq -er .latest.version)
commit=$(github "commits?path=$path&per_page=1" | jq -er '.[0].sha')

new=$(jq --arg v "$version" --arg c "$commit" '.version = $v | .linux_commit = $c' "$state")
news=()
if [[ "$version" != "$old_version" ]]; then
  news+=("- **New release:** $package $version (last reviewed: $old_version). [Changelog](https://pub.dev/packages/$package/changelog)")
fi
if [[ "$commit" != "$old_commit" ]]; then
  news+=("- **Linux code changed** on the main branch: [commits](https://github.com/$repo/commits/HEAD/$path), last reviewed at \`${old_commit:0:10}\`, now \`${commit:0:10}\`")
fi

while IFS=$'\t' read -r number old_state old_head note; do
  # Assigned on its own line, so that a failed request ends the script.
  pr=$(github "pulls/$number")
  IFS=$'\t' read -r now head < <(jq -r '[if .merged then "merged" else .state end, .head.sha] | @tsv' <<< "$pr")
  link="[PR $number](https://github.com/$repo/pull/$number) ($note)"
  if [[ "$now" != "$old_state" ]]; then
    news+=("- **$link** is now **$now** (was $old_state)")
  elif [[ "$head" != "$old_head" ]]; then
    news+=("- **$link** has new commits: \`${old_head:0:10}\` → \`${head:0:10}\`")
  fi
  new=$(jq --argjson n "$number" --arg s "$now" --arg h "$head" \
    '(.pull_requests[] | select(.number == $n)) |= (.state = $s | .head = $h)' <<< "$new")
done < <(jq -r '.pull_requests[] | [.number, .state, .head, .note] | @tsv' "$state")

if [[ "${1:-}" == --update ]]; then
  # Same layout as before: one line per pull request.
  jq -r '"{",
    (to_entries | map(select(.key != "pull_requests")) | .[] | "  \(.key | tojson): \(.value | tojson),"),
    "  \"pull_requests\": [",
    (.pull_requests | map("    " + tojson) | join(",\n")),
    "  ]", "}"' <<< "$new" > "$state.tmp"
  mv "$state.tmp" "$state"
  echo "Recorded the current state of media_kit in $state."
  exit 0
fi

if [[ ${#news[@]} -eq 0 ]]; then
  echo "Nothing new in media_kit since the last review."
  exit 0
fi

printf '%s\n' "media_kit has changed since our patched copy was last compared with it:" "" "${news[@]}" "" \
  "See [third_party/README.md](https://github.com/itsfoss/yourflix/blob/main/third_party/README.md) for what we patch and how to update it. After reviewing, run \`scripts/check-media-kit.sh --update\` and commit the result."
exit 10
