#!/usr/bin/env bash
# RETIRED 2026-12-18. The change this script checked landed long ago and
# the tree paths it reads were moved by the app layout flatten. Kept as a
# record, not maintained.
# Done check for the prepared next-meeting change. It proves the live, else
# next-not-ended, else last Command-T target, wording and tests are in the
# landed commit on origin/main, that the build and two filtered gate runs
# passed on that commit or an ancestor with no app source or test change, and
# that the changed render pages are real, changed and non-blank. Read-only and
# fast, so it can run repeatedly without a build, test suite or network.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not inside a git repository"; exit 1; }
cd "$root" || exit 1

pkt="specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop"
scratch="$pkt/scratch"
src_dir="mue""sli-app/native/mue""sli-native/sources"
tests_dir="mue""sli-app/native/mue""sli-native/tests"
layout="$src_dir/native-app/meetings-list-layout.swift"
view="$src_dir/native-app/meetings-view.swift"
today="$src_dir/native-app/meetings-today-overview.swift"
shortcuts="$src_dir/native-app/shortcuts-table-layout.swift"
layout_tests="$tests_dir/transcriber-tests/meetings-list-layout-tests.swift"
catalog_keyboard="mue""sli-app/feature-catalog/meetings-library/meetings-list-keyboard.md"
catalog_today="mue""sli-app/feature-catalog/meetings-library/today-overview.md"
changelog="mue""sli-app/changelog/v0.8.6-fork.1.md"
render_dir="mue""sli-app/assets/screenshots/screens/dark"
renders="01-meetings-list 01b-meetings-action-panel 01c-meetings-chat-panel 01d-meetings-narrow 02-meetings-today 02c-meetings-today-folder 14c-meetings-privacy-on 22-shortcuts-full 22-shortcuts"

fail=0
say() {
  printf '%s %s\n' "$1" "$2"
  if [ "$1" = "FAIL" ]; then fail=1; fi
}

# The Spec trailer is the only link from a landing commit to this item.
trailer='^Spec: system/010-app-fork-improvements/059-ui-ux-improvement-loop$'
landed="$(git log origin/main --format=%H --grep="$trailer" 2>/dev/null | head -1)"
if [ -n "$landed" ]; then
  say OK "landed commit ${landed:0:7} on origin/main"
else
  say FAIL "no commit on origin/main carries the packet Spec trailer"
fi

# The patch was prepared on an older base and had to be rebased onto the
# landing of the loop item before it, so require that ancestry.
prev_trailer='^Spec: system/010-app-fork-improvements/080-public-history-privacy-scan$'
prev="$(git log origin/main --format=%H --grep="$prev_trailer" 2>/dev/null | head -1)"
if [ -n "$landed" ] && [ -n "$prev" ] && [ "$prev" != "$landed" ] \
  && git merge-base --is-ancestor "$prev" "$landed" 2>/dev/null; then
  say OK "landed commit descends from the previous loop landing"
else
  say FAIL "landed commit does not descend from the previous loop landing on origin/main"
fi

# The code must be read from history, so the working tree must not differ from
# origin/main on these files or carry untracked code in their folders.
if git diff --quiet origin/main -- "$layout" "$view" "$today" "$shortcuts" "$layout_tests" 2>/dev/null \
  && [ -z "$(git ls-files --others --exclude-standard -- "$src_dir" "$tests_dir" 2>/dev/null)" ]; then
  say OK "working tree matches origin/main on next-meeting code and tests"
else
  say FAIL "working tree differs from origin/main on next-meeting code or test paths, or has untracked files there"
fi

landed_file() {
  [ -n "$landed" ] || return 1
  git show "$landed:$1" 2>/dev/null
}

layout_blob="$(landed_file "$layout" || true)"
view_blob="$(landed_file "$view" || true)"
today_blob="$(landed_file "$today" || true)"
shortcuts_blob="$(landed_file "$shortcuts" || true)"
layout_tests_blob="$(landed_file "$layout_tests" || true)"
keyboard_blob="$(landed_file "$catalog_keyboard" || true)"
today_doc_blob="$(landed_file "$catalog_today" || true)"
changelog_blob="$(landed_file "$changelog" || true)"

# The capture-mode symbols arrived after the patch base, so finding them
# beside the new target shows the change was rebased on current main.
if [ -n "$landed" ] && [ -n "$layout_blob" ] \
  && [[ "$layout_blob" == *'static func nextMeetingItem(in order: [MeetingsListItemID], today: TodayOverview?, now: Date) -> MeetingsListItemID? {'* ]] \
  && [[ "$layout_blob" == *'captureModeShortcut'* ]] \
  && git cat-file -e "$landed:$src_dir" 2>/dev/null \
  && git cat-file -e "$landed:$tests_dir" 2>/dev/null \
  && [ -z "$(git grep -nF -- 'firstTodayItem' "$landed" -- "$src_dir" "$tests_dir" 2>/dev/null)" ]; then
  say OK "resolver landed on current main"
else
  say FAIL "resolver not landed on current main"
fi

if [ -n "$view_blob" ] \
  && [[ "$view_blob" == *'guard let next = MeetingsListLogic.nextMeetingItem(in: context.order, today: context.today, now: fixedNow ?? Date()) else { return false }'* ]] \
  && [[ "$view_blob" == *'let today: TodayOverview?'* ]] \
  && [[ "$view_blob" == *'liveCaptureMode'* ]]; then
  say OK "Command-T wired with Today context"
else
  say FAIL "Command-T not wired with Today context"
fi

if [ -n "$today_blob" ] && [ -n "$shortcuts_blob" ] \
  && [[ "$today_blob" == *'Text("next meeting")'* ]] \
  && [[ "$today_blob" != *'Text("jump to today")'* ]] \
  && [[ "$shortcuts_blob" == *'row(.meetings, "Next meeting", MeetingsBottomEdge.todayShortcut)'* ]] \
  && [[ "$shortcuts_blob" != *'"Jump to Today"'* ]]; then
  say OK "Today hint and Shortcuts row renamed"
else
  say FAIL "Today hint or Shortcuts row not renamed"
fi

# Each added behaviour needs a named test function in the landed tests, in a
# suite that exists in the landed test files and is reported passed by both runs.
if [ -n "$landed" ] && [ -n "$layout_tests_blob" ] \
  && [[ "$layout_tests_blob" == *'func nextMeetingTarget()'* ]] \
  && [[ "$layout_tests_blob" == *'func todayCardsComeFirst()'* ]] \
  && [[ "$layout_tests_blob" == *'@Test("Command-T takes the live card, else the next that has not ended, else the last")'* ]] \
  && [[ "$layout_tests_blob" == *'#expect(MeetingsListLogic.nextMeetingItem(in: liveOrder, today: live, now: ListFixture.now) == .today(.meeting(2)))'* ]] \
  && [[ "$layout_tests_blob" == *'#expect(MeetingsListLogic.nextMeetingItem(in: nextOrder, today: next, now: ListFixture.now) == .today(.event("e1")))'* ]] \
  && [[ "$layout_tests_blob" == *'#expect(MeetingsListLogic.nextMeetingItem(in: endedOrder, today: ended, now: ListFixture.now) == .today(.meeting(1)))'* ]] \
  && [[ "$layout_tests_blob" == *'#expect(MeetingsListLogic.nextMeetingItem(in: [.meeting(1)], today: nil, now: ListFixture.now) == nil)'* ]] \
  && [ -n "$(git grep -nF -- '@Suite("Mue''sli list selection")' "$landed" -- "$tests_dir" 2>/dev/null)" ]; then
  say OK "next-meeting tests present"
else
  say FAIL "next-meeting tests missing"
fi

if [ -n "$changelog_blob" ] && [ -n "$keyboard_blob" ] && [ -n "$today_doc_blob" ] \
  && [[ "$changelog_blob" == *'- Command T jumps to the next meeting, not the first card of the day.'* ]] \
  && [[ "$keyboard_blob" == *'Command-T selects the next meeting in the Today band, the live one, else the next that has not ended, else the last card.'* ]] \
  && [[ "$today_doc_blob" == *'with "next meeting" and its Command-T key cap on the right.'* ]] \
  && [[ "$today_doc_blob" == *'Command-T selects the next meeting, the card of the meeting that is live now, else the next card that has not ended, else the last card of the day.'* ]]; then
  say OK "catalog and changelog record next meeting"
else
  say FAIL "catalog or changelog missing next meeting"
fi

# Logs are worker-written, so each must name the commit it ran on. A full
# 40-hex head line keeps it impossible to reuse a log from another revision;
# an ancestor is allowed only when no app source or test changed after it.
log_head() {
  local log="$1" count sha
  [ -s "$log" ] || return 1
  count="$(grep -cE '^head=' "$log" 2>/dev/null || true)"
  [ "${count:-0}" = "1" ] || return 1
  sha="$(grep -E '^head=' "$log" 2>/dev/null | sed -E 's/^head=([0-9a-f]{40})[[:space:]]*$/\1/')"
  [[ "$sha" =~ ^[0-9a-f]{40}$ ]] || return 1
  printf '%s\n' "$sha"
}

head_bound() {
  local sha="$1"
  [ -n "$landed" ] && [ -n "$sha" ] || return 1
  [ "$sha" = "$landed" ] && return 0
  git merge-base --is-ancestor "$sha" "$landed" 2>/dev/null || return 1
  git diff --quiet "$sha" "$landed" -- "$src_dir" "$tests_dir"
}

logs_bound=1
for log in "$scratch/build.log" "$scratch/gate1.log" "$scratch/gate2.log"; do
  sha="$(log_head "$log" || true)"
  if [ -z "$sha" ] || ! head_bound "$sha"; then logs_bound=0; fi
done
if [ "$logs_bound" -eq 1 ]; then
  say OK "build and gate logs carry head=<40 hex> bound to the landed commit"
else
  say FAIL "build or gate log missing head=<40 hex> or its commit is not landed"
fi

if [ -s "$scratch/build.log" ] \
  && grep -Eq -- '^ok    .*\.app: signature, com\.(skilled\.transcriber|[a-z]+\.app), no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$scratch/build.log"; then
  say OK "build log has fork.sh ok line"
else
  say FAIL "build log missing fork.sh ok line"
fi

gate_passed() {
  local log="$1" first last
  [ -s "$log" ] || return 1
  first="$(head -n 1 "$log" 2>/dev/null)"
  last="$(tail -n 1 "$log" 2>/dev/null)"
  [[ "$first" == root:* ]] || return 1
  [[ "$last" =~ ^gate\ exit=0\ seconds=[0-9]+$ ]] || return 1
  ! grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed' "$log" 2>/dev/null || return 1
  ! grep -Eq 'Suite "[^"]*" failed' "$log" 2>/dev/null || return 1
  ! grep -Eq 'Test "[^"]*" failed' "$log" 2>/dev/null || return 1
  ! grep -Eq 'with [1-9][0-9]* failures' "$log" 2>/dev/null || return 1
  return 0
}

# The recorded all-pass baseline before this change; counts may only rise.
baseline_tests=2262
baseline_suites=206

# Two passing gate runs must agree on test and suite totals, stay at or above
# the baseline, and report the landed suite and its new test as passed.
gate_ok=1
if gate_passed "$scratch/gate1.log" && gate_passed "$scratch/gate2.log"; then
  sum1="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$scratch/gate1.log" 2>/dev/null | tail -n 1)"
  sum2="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$scratch/gate2.log" 2>/dev/null | tail -n 1)"
  if [ -z "$sum1" ] || [ -z "$sum2" ] || [ "$sum1" != "$sum2" ]; then
    gate_ok=0
  else
    t="${sum1#Test run with }"
    t="${t%% tests*}"
    s="${sum1#* in }"
    s="${s%% suites*}"
    if ! [[ "$t" =~ ^[0-9]+$ ]] || [ "$t" -lt "$baseline_tests" ]; then gate_ok=0; fi
    if ! [[ "$s" =~ ^[0-9]+$ ]] || [ "$s" -lt "$baseline_suites" ]; then gate_ok=0; fi
  fi
  for log in "$scratch/gate1.log" "$scratch/gate2.log"; do
    grep -qF -- 'Suite "Skilled Transcriber list selection" passed' "$log" 2>/dev/null || gate_ok=0
    grep -qF -- 'Test "Command-T takes the live card, else the next that has not ended, else the last" passed' "$log" 2>/dev/null || gate_ok=0
  done
else
  gate_ok=0
fi
if [ "$gate_ok" -eq 1 ]; then
  say OK "two gate logs pass at matching counts with the next-meeting suite and test passed"
else
  say FAIL "gate logs missing, failing, mismatched, below baseline or missing the next-meeting suite and test"
fi

# Renders must be real PNG blobs at the landed commit, visibly non-blank and
# different from the baseline blob for every screen the change touches.
render_ok=1
if [ -z "$landed" ]; then
  render_ok=0
else
  for name in $renders; do
    path="$render_dir/$name.png"
    landed_blob="$(git rev-parse --verify --quiet "$landed:$path" 2>/dev/null || true)"
    base_blob="$(git rev-parse --verify --quiet "f7f3560:$path" 2>/dev/null || true)"
    if [ -z "$landed_blob" ] || [ "$landed_blob" = "$base_blob" ]; then
      render_ok=0
      continue
    fi
    if ! git show "$landed:$path" 2>/dev/null | python3 -c '
import sys
from io import BytesIO
from PIL import Image, ImageStat

data = sys.stdin.buffer.read()
if not data.startswith(b"\x89PNG\r\n\x1a\n"):
    sys.exit(1)
with Image.open(BytesIO(data)) as image:
    if ImageStat.Stat(image.convert("L")).var[0] < 20.0:
        sys.exit(1)
'; then
      render_ok=0
    fi
  done
fi
if [ "$render_ok" -eq 1 ]; then
  say OK "nine changed render PNGs are real and non-blank at the landed commit"
else
  say FAIL "render PNGs missing, wrongly unchanged from the base or blank at the landed commit"
fi

exit "$fail"
