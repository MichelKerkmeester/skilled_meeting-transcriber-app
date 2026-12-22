#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: RELEASE PUBLICATION GATE
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0

# Keep the public GitHub transition behind both release-metadata gates. This is
# deliberately a small sourceable function so CI can prove a failed appcast
# validation never reaches publication without exercising signing/notarization.
transcriber_require_release_publication_ready() {
  local metadata_validated="${1:-0}"
  local metadata_pr_url="${2:-}"

  if [[ "$metadata_validated" != "1" ]]; then
    echo "ERROR: Release metadata validation did not complete; keeping the GitHub Release as a draft." >&2
    return 1
  fi
  if [[ -z "$metadata_pr_url" ]]; then
    echo "ERROR: Release metadata PR was not created; keeping the GitHub Release as a draft." >&2
    return 1
  fi
}

# The app reads its feed as a file of a GitHub release, so a feed that is only committed reaches
# nobody. The upload is read back, because an installed copy sees no other sign of a bad feed.
transcriber_publish_update_feed() {
  local tag="$1" feed="$2" check
  if [[ ! -s "$feed" ]]; then
    echo "ERROR: update feed $feed is missing or empty." >&2
    return 1
  fi
  gh release upload "$tag" "$feed" --clobber || return 1
  check="$(mktemp -d)"
  if ! gh release download "$tag" -p "$(basename "$feed")" -D "$check" --clobber >/dev/null \
    || ! cmp -s "$feed" "$check/$(basename "$feed")"; then
    rm -rf "$check"
    echo "ERROR: release $tag does not serve the update feed that was uploaded." >&2
    return 1
  fi
  rm -rf "$check"
  echo "  Update feed $(basename "$feed") is on release $tag."
}

# GitHub's "latest" address skips prereleases, so the preproduction feed has a release of its own
# that never becomes the latest one.
transcriber_ensure_feed_release() {
  local tag="$1"
  gh release view "$tag" >/dev/null 2>&1 && return 0
  gh release create "$tag" --prerelease --latest=false --title "Preproduction update feed" \
    --notes "Holds the update feed of the preproduction app. It is not an app release."
}

# The first release has no feed to add to. The marker is where the release adds its item.
transcriber_ensure_feed_file() {
  local feed="$1"
  [[ ! -e "$feed" ]] || return 0
  mkdir -p "$(dirname "$feed")"
  cat > "$feed" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle" xmlns:dc="http://purl.org/dc/elements/1.1/">
    <channel>
        <title>Skilled Transcriber</title>
        <!-- Items are added by generate_appcast or the release script -->
    </channel>
</rss>
XML
  echo "  Started a new update feed at $feed."
}

# Prints a file of the release metadata branch. The path counts from the current folder, because
# the app is a folder of its repository. It fails when that branch does not hold the file.
transcriber_show_release_file() {
  git show "origin/$1:./$2" 2>/dev/null
}

# Adds one release to the feed. The notes come from standard input, the item from generate_appcast.
transcriber_add_release_to_feed() {
  local scripts="$1" feed="$2" generated="$3" version="$4"
  python3 "$scripts/update_appcast_release_notes.py" "$generated" \
    --sparkle-version "$version" --short-version "$version" || return 1
  transcriber_ensure_feed_file "$feed"
  python3 "$scripts/merge_appcast_item.py" \
    --existing "$feed" --generated "$generated" --version "$version" --output "$feed"
}
