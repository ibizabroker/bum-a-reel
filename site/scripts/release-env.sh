#!/usr/bin/env bash
# Prints the VITE_RELEASE_* variables for the latest GitHub release, one per line.
# The Pages workflow appends this output to $GITHUB_ENV before building.
# Prints nothing when no release or no .dmg asset exists, so the site keeps its fallback link.
set -euo pipefail
repo="${REPO:-ibizabroker/bum-a-reel}"
json=$(gh api "repos/$repo/releases/latest") || exit 0
jq -r '
  (.assets | map(select(.name | test("^BumAReel-.*\\.dmg$"))) | first) as $dmg
  | select($dmg != null)
  | "VITE_RELEASE_VERSION=\(.tag_name | ltrimstr("v"))",
    "VITE_RELEASE_DMG_URL=\($dmg.browser_download_url)"
' <<< "$json"
