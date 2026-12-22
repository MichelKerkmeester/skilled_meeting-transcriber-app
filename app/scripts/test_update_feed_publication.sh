#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: UPDATE FEED PUBLICATION TEST
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
# Checks the functions that put the update feed on its GitHub release. A stub stands in for gh, so
# nothing is uploaded and no network is used.
set -euo pipefail

SCRIPTS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPTS
source "${SCRIPTS}/release_publication_gate.sh"
WORK="$(mktemp -d)"
readonly WORK
trap 'rm -rf "${WORK}"' EXIT
failures=0

check() {
  local text="$1"
  shift
  if "$@"; then echo "ok    ${text}"; else echo "FAIL  ${text}"; failures=$((failures + 1)); fi
}

# A release is a folder. A tag named "broken" serves another file than the one it got.
gh() {
  echo "$*" >> "${WORK}/calls"
  case "$2" in
    upload) mkdir -p "${WORK}/$3" && cp "$4" "${WORK}/$3/"; [[ "$3" != broken ]] || echo changed > "${WORK}/$3/$(basename "$4")" ;;
    download) cp "${WORK}/$3/$5" "$7/" ;;
    view) [[ -d "${WORK}/$3" ]] ;;
    create) mkdir -p "${WORK}/$3" ;;
  esac
}
refuses() { ! "$@" > /dev/null 2>&1; }

echo "<rss/>" > "${WORK}/appcast.xml"
: > "${WORK}/empty.xml"
check "a feed is uploaded and read back" transcriber_publish_update_feed v1.0.0 "${WORK}/appcast.xml"
check "the release holds the feed" cmp -s "${WORK}/appcast.xml" "${WORK}/v1.0.0/appcast.xml"
check "a feed that differs after the upload is refused" refuses transcriber_publish_update_feed broken "${WORK}/appcast.xml"
check "an empty feed is refused" refuses transcriber_publish_update_feed v1.0.0 "${WORK}/empty.xml"
check "a missing feed is refused" refuses transcriber_publish_update_feed v1.0.0 "${WORK}/none.xml"
transcriber_ensure_feed_release preprod-feed
transcriber_ensure_feed_release preprod-feed
check "the feed release is made once" test "$(grep -c '^release create preprod-feed' "${WORK}/calls")" = 1
check "it never becomes the latest release" grep -q 'create preprod-feed --prerelease --latest=false' "${WORK}/calls"

# The feed step of a release, run for real in a scratch app folder that holds no feed yet.
FIRST="${WORK}/first/app/docs/appcast.xml"
generated() {
  cat > "${WORK}/generated.xml" <<XML
<?xml version="1.0" standalone="yes"?>
<rss xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle" version="2.0">
    <channel>
        <title>App</title>
        <item>
            <title>$1</title>
            <sparkle:version>$1</sparkle:version>
            <sparkle:shortVersionString>$1</sparkle:shortVersionString>
            <enclosure url="https://example.com/a.dmg" length="3" type="application/octet-stream" sparkle:edSignature="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=="/>
        </item>
    </channel>
</rss>
XML
}
add() { generated "$1"; echo "- Notes of $1" | transcriber_add_release_to_feed "${SCRIPTS}" "${FIRST}" "${WORK}/generated.xml" "$1"; }
valid() { "${SCRIPTS}/verify_update_flow.sh" --version "$1" --appcast "${FIRST}" --skip-dmg --require-release-notes; }
check "a first release makes the feed and adds its item" add 1.0.0
check "that feed passes the update check" valid 1.0.0
check "the next release adds to the same feed" add 1.0.1
check "it is the newest item" valid 1.0.1
check "the first release is still in it" test "$(grep -c '<sparkle:version>' "${FIRST}")" = 2
# An interrupted run reads the feed back from the metadata branch, from inside the app folder.
(
  cd "${WORK}/first"
  git init -q .
  git add app
  git -c user.name=Test -c user.email=test@example.com -c core.hooksPath=/dev/null commit -qm feed
  git update-ref refs/remotes/origin/release HEAD
)
committed() { (cd "${WORK}/first/app" && transcriber_show_release_file release docs/appcast.xml) | cmp -s - "${FIRST}"; }
check "a resumed run finds the committed feed" committed

# The feed has to be on the draft before the release turns public, on a first run and on a resumed one.
order() { awk '/^ *transcriber_publish_update_feed /{feed++} /--draft=false/{drafts++; if (feed < drafts) bad=1} END {exit !(drafts == 2 && feed == 2 && !bad)}' "$1"; }
check "release.sh publishes the feed before each publication" order "${SCRIPTS}/release.sh"
check "release-preprod.sh publishes its feed" grep -q '^transcriber_publish_update_feed "$PREPROD_FEED_TAG" "$APPCAST_PATH"' "${SCRIPTS}/release-preprod.sh"
tag="$(sed -n 's/^PREPROD_FEED_TAG="\(.*\)"/\1/p' "${SCRIPTS}/release-preprod.sh")"
check "the preproduction app reads the address the script writes to" \
  grep -q "^PREPROD_FEED_URL=\".*/releases/download/${tag}/appcast-preprod.xml\"" "${SCRIPTS}/release-preprod.sh"
# Releases that hold model files or a feed are no app version.
check "the last version is read from version tags only" \
  test "$(grep -l 'test("^v\[0-9\]")' "${SCRIPTS}"/release.sh "${SCRIPTS}"/release-preprod.sh "${SCRIPTS}"/release-alpha.sh | wc -l | tr -d ' ')" = 3

if (( failures > 0 )); then
  echo "${failures} case(s) failed"
  exit 1
fi
echo "update feed test passed"
