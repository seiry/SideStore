#!/bin/bash
# Usage: fork/release.sh
set -euo pipefail

repo=seiry/SideStore
branch=LiveContainerSupport
cd "$(dirname "$0")/.."

[ -z "$(git status --porcelain)" ] || { echo "Commit or stash your changes first" >&2; exit 1; }
head=$(git rev-parse HEAD)
[ "$head" = "$(gh api "repos/$repo/commits/$branch" -q .sha)" ] || { echo "HEAD is not $repo $branch" >&2; exit 1; }

last=$(gh release list -R "$repo" -L 100 --json tagName -q '.[].tagName' | sed -nE 's/^both-app-groups-([0-9]+)$/\1/p' | sort -n | tail -1)
tag="both-app-groups-$(( ${last:-0} + 1 ))"
log=$(mktemp)
echo "Building $tag, log in $log"
{ make -B build BUILD_CONFIG=Release && make -B fakesign && make -B ipa; } > "$log" 2>&1 \
    || { grep 'error:' "$log" >&2; exit 1; }

shasum -a 256 SideStore.ipa
gh release create "$tag" SideStore.ipa -R "$repo" --target "$head" --latest --title "$tag" \
    --generate-notes --notes-start-tag "both-app-groups-$last"
