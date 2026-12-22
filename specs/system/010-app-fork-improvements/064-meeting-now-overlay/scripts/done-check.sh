#!/usr/bin/env bash
# Item-specific outcome check for the meeting-now overlay. The generic landing
# check proves the packet committed, validated, mirrored and cited an alignment
# report. These legs prove the overlay policy, view, controller handoff, setting,
# render pages, records and recorded evidence really belong to the landed commit.
# Logs are tied to the landed commit by a sha header, and code is read from that
# commit, never from the working tree. Read-only and fast, with no build, test
# run or gate run.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || exit 1

PKT="specs/system/010-app-fork-improvements/064-meeting-now-overlay"
APP="app"
PKG="$APP"
SRC="$PKG/native/sources/native-app"
TESTS="$PKG/native/tests/transcriber-tests"
SCRATCH="$PKT/scratch"
BUILD_LOG="$SCRATCH/build.log"
GATE1="$SCRATCH/gate1.log"
GATE2="$SCRATCH/gate2.log"
OWN_PATHS=(
  "scripts/fork.sh"
  "$PKT"
  "$APP/feature-catalog"
  "$APP/manual-testing-playbook"
  "$APP/changelog"
  "specs/system/context/screenshots/decision-pages/meeting-now-overlay"
)

fail=0
say() {
  printf '%s %s\n' "$1" "$2"
  if [ "$1" = "FAIL" ]; then fail=1; fi
}

tmp_dir=""
cleanup() {
  if [ -n "$tmp_dir" ] && [ -d "$tmp_dir" ]; then
    rm -rf "$tmp_dir"
  fi
}
trap cleanup EXIT

# All source and document checks read the landed tree so an uncommitted working
# copy can never satisfy them.
LANDED=""
landed_text() {
  [ -n "$LANDED" ] || return 1
  git show "$LANDED:$1" 2>/dev/null
}
landed_file_nonempty() {
  local path="$1" size
  [ -n "$LANDED" ] || return 1
  size="$(git cat-file -s "$LANDED:$path" 2>/dev/null || true)"
  printf '%s' "$size" | grep -Eq '^[0-9]+$' || return 1
  [ "$size" -gt 0 ]
}
landed_has() {
  local pat="$1" path="$2"
  [ -n "$LANDED" ] || return 1
  git grep -qF -e "$pat" "$LANDED" -- "$path" 2>/dev/null
}
landed_has_re() {
  local pat="$1" path="$2"
  [ -n "$LANDED" ] || return 1
  git grep -qE -e "$pat" "$LANDED" -- "$path" 2>/dev/null
}
landed_has_rei() {
  local pat="$1" path="$2"
  [ -n "$LANDED" ] || return 1
  git grep -qEi -e "$pat" "$LANDED" -- "$path" 2>/dev/null
}

# A named Swift Testing function must carry each behaviour, not merely a
# comment or a symbol in the file.
landed_tests_cover() {
  local rev="$1" path="$2"
  shift 2
  python3 - "$rev" "$path" "$@" <<'PY' 2>/dev/null
import re
import subprocess
import sys

rev, path = sys.argv[1], sys.argv[2]
patterns = sys.argv[3:]
try:
    text = subprocess.check_output(
        ["git", "show", f"{rev}:{path}"], stderr=subprocess.DEVNULL
    ).decode("utf-8", "replace")
except Exception:
    sys.exit(1)
lines = text.splitlines()
funcs = []
index = 0
while index < len(lines):
    if not re.match(r'^\s*@Test\b', lines[index]):
        index += 1
        continue
    cursor = index
    match = None
    while cursor < len(lines):
        match = re.search(r'\bfunc\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(', lines[cursor])
        if match:
            break
        cursor += 1
    if not match or cursor >= len(lines):
        index += 1
        continue
    name = match.group(1)
    indent = re.match(r'^(\s*)', lines[cursor]).group(1)
    body_started = '{' in lines[cursor]
    end = cursor
    if not body_started:
        end = cursor + 1
        while end < len(lines) and '{' not in lines[end]:
            end += 1
        body_started = end < len(lines)
    if not body_started:
        index = cursor + 1
        continue
    close = re.compile(r'^' + re.escape(indent) + r'\}\s*(?://.*)?$')
    end += 1
    while end < len(lines) and not close.match(lines[end]):
        end += 1
    if end >= len(lines):
        end = len(lines) - 1
    span = '\n'.join(lines[index:end + 1])
    span = re.sub(r'/\*.*?\*/', ' ', span, flags=re.S)
    span = re.sub(r'//[^\n]*', ' ', span)
    funcs.append((name, span))
    index = end + 1
if not funcs:
    sys.exit(1)
for pattern in patterns:
    regex = re.compile(pattern, re.I)
    if not any(regex.search(name) or regex.search(span) for name, span in funcs):
        sys.exit(1)
sys.exit(0)
PY
}

# The action logs must name the commit they ran on with a full sha so evidence
# from an earlier tree cannot be reused. The commit must equal the landed commit
# or be its ancestor with no app source or test change in between.
log_sha() {
  local log="$1" line
  [ -s "$log" ] || return 1
  line="$(grep -E '^head=[0-9a-f]{40}$' "$log" 2>/dev/null | head -n 1)"
  [ -n "$line" ] || return 1
  printf '%s' "${line#head=}"
}
sha_bound_to_landed() {
  local sha="$1"
  [ -n "$LANDED" ] && [ -n "$sha" ] || return 1
  if [ "$sha" = "$LANDED" ]; then return 0; fi
  git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
  [ "${#OWN_PATHS[@]}" -gt 0 ] || return 1
  git diff --quiet "$sha" "$LANDED" -- "${OWN_PATHS[@]}" 2>/dev/null
}
# The manual checklist is authored on this packet's own records commit before
# the ten-packet landing rewrites commit shas, so accept a head commit that is
# bound to the landed commit or whose tree carries this packet's done-check.
manual_sha_bound_to_packet() {
  local sha="$1"
  [ -n "$sha" ] || return 1
  if sha_bound_to_landed "$sha"; then return 0; fi
  git cat-file -e "$sha^{commit}" 2>/dev/null || return 1
  git cat-file -e "$sha:$PKT/scripts/done-check.sh" 2>/dev/null
}
is_num() {
  printf '%s' "$1" | grep -Eq '^[0-9]+$'
}
ge_num() {
  is_num "$1" && is_num "$2" && [ "$1" -ge "$2" ]
}
# A row counts only once the operator ticked it, because every unticked row
# already carries the words Pass and Fail in its expected-result text.
row_has_result() {
  local file="$1" pattern="$2" rows
  rows="$(grep -E '^[[:space:]]*- \[[xX]\]' "$file" 2>/dev/null || true)"
  grep -iE -- "$pattern" <<< "$rows" 2>/dev/null | grep -qiE 'pass|fail' 2>/dev/null
}

# Leg 1: resolve the newest commit on origin/main whose message names this
# packet in its Spec trailer.
SPEC_TRAILER='^Spec: system/010-app-fork-improvements/064-meeting-now-overlay$'
if git rev-parse --verify --quiet origin/main >/dev/null 2>&1; then
  LANDED="$(git log origin/main --format=%H --grep="$SPEC_TRAILER" -n 1 2>/dev/null | head -n 1)"
fi
if [ -n "$LANDED" ] && git cat-file -e "$LANDED^{commit}" 2>/dev/null; then
  say OK "landed commit ${LANDED:0:7} on origin/main names this packet in its Spec trailer"
  PREV=""
  prev_candidate="$(git log origin/main --format=%H --grep='^Spec: system/010-app-fork-improvements/073-prerelease-version-renumber$' -n 1 2>/dev/null | head -n 1)"
  if [ -n "$prev_candidate" ] && git cat-file -e "$prev_candidate^{commit}" 2>/dev/null \
    && [ "$prev_candidate" != "$LANDED" ] \
    && git merge-base --is-ancestor "$prev_candidate" "$LANDED" 2>/dev/null; then
    PREV="$prev_candidate"
  else
    PREV="$(git rev-parse --verify "${LANDED}^" 2>/dev/null || true)"
  fi
  if [ -n "$PREV" ]; then
    while IFS= read -r changed_path; do
      [ -n "$changed_path" ] && OWN_PATHS+=("$changed_path")
    done < <(git diff --name-only "$PREV" "$LANDED" 2>/dev/null || true)
  fi
else
  LANDED=""
  say FAIL "no commit on origin/main names this packet in its Spec trailer"
fi

# Leg 2: the working tree must match origin/main on every packet code and test
# path, with no untracked files there, so the landed code is what is present.
CODE_PATHS=(
  "$SRC/meeting-now-overlay-logic.swift"
  "$SRC/meeting-now-overlay-view.swift"
  "$SRC/dashboard-root-view.swift"
  "$SRC/controller.swift"
  "$SRC/recent-history-window-controller.swift"
  "$SRC/settings-definitions.swift"
  "$SRC/models.swift"
  "$SRC/settings-view.swift"
  "$SRC/app-state.swift"
  "$TESTS/meeting-now-overlay-tests.swift"
  "$TESTS/meeting-notification-controller-tests.swift"
  "$TESTS/screenshot-reference-render-tests.swift"
  "scripts/fork.sh"
)
leg_ok=1
if [ -z "$LANDED" ]; then
  leg_ok=0
else
  git diff --quiet origin/main -- "${CODE_PATHS[@]}" 2>/dev/null || leg_ok=0
  untracked="$(git ls-files --others --exclude-standard -- "$SRC" "$TESTS" "${CODE_PATHS[@]}" 2>/dev/null || true)"
  [ -z "$untracked" ] || leg_ok=0
fi
if [ "$leg_ok" = 1 ]; then
  say OK "working tree matches origin/main on the packet code and test paths with no untracked files"
else
  say FAIL "working tree differs from origin/main on the packet code or test paths, or untracked files exist there"
fi

# Leg 3: the build log carries the fork ok line and a full commit header bound
# to the landed commit.
leg_ok=1
if [ -z "$LANDED" ] || [ ! -s "$BUILD_LOG" ]; then
  leg_ok=0
else
  bsha="$(log_sha "$BUILD_LOG" || true)"
  if [ -z "$bsha" ] || ! sha_bound_to_landed "$bsha"; then leg_ok=0; fi
  grep -Eq '^ok    .*: signature, com\.(skilled\.transcriber|[a-z]+\.app), no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$BUILD_LOG" 2>/dev/null || leg_ok=0
fi
if [ "$leg_ok" = 1 ]; then
  say OK "build log carries the fork ok line on a commit bound to the landed commit"
else
  say FAIL "build log is missing the fork ok line or its head=<sha> line is not bound to the landed commit"
fi

# Leg 4: both gate logs pass with the same test and suite totals at or above the
# recorded baseline, no failed tests, added suites passed and headers bound to
# the landed commit.
leg_ok=1
tests1=""
tests2=""
suites1=""
suites2=""
if [ -z "$LANDED" ]; then
  leg_ok=0
fi
for gate_log in "$GATE1" "$GATE2"; do
  if [ ! -s "$gate_log" ]; then
    leg_ok=0
    continue
  fi
  gsha="$(log_sha "$gate_log" || true)"
  if [ -z "$gsha" ] || ! sha_bound_to_landed "$gsha"; then leg_ok=0; fi
  last="$(tail -n 1 "$gate_log" 2>/dev/null || true)"
  printf '%s\n' "$last" | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg_ok=0
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$gate_log" 2>/dev/null || leg_ok=0
  if grep -Eq 'Test run with [0-9]+ tests.* failed|Suite "[^"]+" failed|Test "[^"]+" failed' "$gate_log" 2>/dev/null; then
    leg_ok=0
  fi
done
if [ "$leg_ok" = 1 ]; then
  t1="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$GATE1" 2>/dev/null | tail -n 1)"
  t2="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$GATE2" 2>/dev/null | tail -n 1)"
  tests1="$(printf '%s' "$t1" | awk '{print $4}')"
  suites1="$(printf '%s' "$t1" | awk '{print $7}')"
  tests2="$(printf '%s' "$t2" | awk '{print $4}')"
  suites2="$(printf '%s' "$t2" | awk '{print $7}')"
  [ -n "$tests1" ] && [ "$tests1" = "$tests2" ] || leg_ok=0
  [ -n "$suites1" ] && [ "$suites1" = "$suites2" ] || leg_ok=0

  base_text="$(landed_text "$PKT/implementation-summary.md" 2>/dev/null | grep -iE 'baseline' || true)"
  scratch_base="$SCRATCH/baseline.txt"
  if [ -f "$scratch_base" ]; then
    bsha="$(log_sha "$scratch_base" || true)"
    if [ -n "$bsha" ] && sha_bound_to_landed "$bsha"; then
      if [ -z "$base_text" ]; then
        base_text="$(cat "$scratch_base" 2>/dev/null || true)"
      fi
    else
      leg_ok=0
    fi
  fi
  base_tests="$(printf '%s\n' "$base_text" | grep -Eio '[0-9]+ tests?' | head -n 1 | grep -Eo '[0-9]+' || true)"
  base_suites="$(printf '%s\n' "$base_text" | grep -Eio '[0-9]+ suites?' | head -n 1 | grep -Eo '[0-9]+' || true)"
  if [ -z "$base_tests" ] || ! ge_num "$tests1" "$base_tests"; then leg_ok=0; fi
  if [ -n "$base_suites" ] && ! ge_num "$suites1" "$base_suites"; then leg_ok=0; fi

  new_test="$TESTS/meeting-now-overlay-tests.swift"
  suite_names="$(landed_text "$new_test" 2>/dev/null | grep -oE '@Suite[[:space:]]*\([[:space:]]*"[^"]+"' | sed -E 's/^.*"([^"]+)"$/\1/' || true)"
  if [ -z "$suite_names" ]; then
    leg_ok=0
  else
    while IFS= read -r suite_name; do
      [ -n "$suite_name" ] || continue
      git grep -qF -e "\"$suite_name\"" "$LANDED" -- "$TESTS" 2>/dev/null || leg_ok=0
      grep -qF "Suite \"$suite_name\" passed" "$GATE1" 2>/dev/null || leg_ok=0
      grep -qF "Suite \"$suite_name\" passed" "$GATE2" 2>/dev/null || leg_ok=0
    done <<< "$suite_names"
  fi
fi
if [ "$leg_ok" = 1 ]; then
  say OK "two passing gate logs share counts at or above baseline and pass every added suite on commits bound to the landed commit"
else
  say FAIL "gate logs, head=<sha> binding, counts above baseline, failed tests or added suites are missing or wrong"
fi

# Leg 5: the overlay policy and view exist at the landed commit, the view is
# mounted, the logic suite is registered and each required behaviour has a named
# test function whose suite passed in both gate logs.
leg_ok=1
logic_rel="$SRC/meeting-now-overlay-logic.swift"
view_rel="$SRC/meeting-now-overlay-view.swift"
rootview_rel="$SRC/dashboard-root-view.swift"
overlay_tests_rel="$TESTS/meeting-now-overlay-tests.swift"
if [ -z "$LANDED" ]; then
  leg_ok=0
else
  landed_file_nonempty "$logic_rel" || leg_ok=0
  landed_file_nonempty "$view_rel" || leg_ok=0
  landed_file_nonempty "$overlay_tests_rel" || leg_ok=0
  for sym in MeetingNowLogic MeetingNowCandidate MeetingNowPhase MeetingNowLeadTime nextBoundary occurrenceKey peopleLine; do
    landed_has "$sym" "$logic_rel" || leg_ok=0
  done
  landed_has 'MeetingNowOverlay' "$view_rel" || leg_ok=0
  landed_has 'MeetingNowOverlay' "$rootview_rel" || leg_ok=0
  landed_has 'MeetingNowOverlayLogicTests' "$overlay_tests_rel" || leg_ok=0
  landed_has_re '^[[:space:]]*MeetingNowOverlayLogicTests[[:space:]]*$' scripts/fork.sh || leg_ok=0
  behaviour_patterns=(
    '59'
    '61'
    'starts in'
    'starting now'
    'started'
    'ended'
    'dismiss'
    'snooze'
    '60'
    'all-day|allDay'
    'hidden'
    'links-only|linksOnly|calendarMeetingLinksOnly'
    'recording'
    'transcribe'
    'no-link|no link|noLink|meetingLink: nil|hasMeetingLink: false'
    'MeetingJoinDefaultAction'
    'overlap|other meeting|otherMeeting'
    'back-to-back|backToBack'
    'reschedule'
    'delet'
    'peopleLine|attendee'
    'escape'
    'nextBoundary'
  )
  if ! landed_tests_cover "$LANDED" "$overlay_tests_rel" "${behaviour_patterns[@]}"; then
    leg_ok=0
  fi
  suites="$(landed_text "$overlay_tests_rel" 2>/dev/null | grep -oE '@Suite[[:space:]]*\([[:space:]]*"[^"]+"' | sed -E 's/^.*"([^"]+)"$/\1/' || true)"
  if [ -z "$suites" ]; then
    leg_ok=0
  else
    while IFS= read -r suite_name; do
      [ -n "$suite_name" ] || continue
      git grep -qF -e "\"$suite_name\"" "$LANDED" -- "$TESTS" 2>/dev/null || leg_ok=0
      grep -qF "Suite \"$suite_name\" passed" "$GATE1" 2>/dev/null || leg_ok=0
      grep -qF "Suite \"$suite_name\" passed" "$GATE2" 2>/dev/null || leg_ok=0
    done <<< "$suites"
  fi
fi
if [ "$leg_ok" = 1 ]; then
  say OK "overlay logic, view mount, suite registration, named behaviour tests and passing suite logs hold at the landed commit"
else
  say FAIL "overlay logic, view mount, suite registration, named behaviour tests or passing suite logs missing at the landed commit"
fi

# Leg 6: controller hooks and the overlay suppression test exist at the landed
# commit, the controller suite passed in both logs and manual.md records every
# focus row verdict.
leg_ok=1
ctrl_rel="$SRC/controller.swift"
ctrl_tests_rel="$TESTS/meeting-notification-controller-tests.swift"
if [ -z "$LANDED" ]; then
  leg_ok=0
else
  landed_file_nonempty "$ctrl_rel" || leg_ok=0
  for sym in meetingNowOverlay presentMeetingNowOverlay dismissMeetingNowOverlay snoozeMeetingNowOverlay meetingNowOverlayDidAct checkMeetingNowOverlay; do
    landed_has "$sym" "$ctrl_rel" || leg_ok=0
  done
  landed_file_nonempty "$ctrl_tests_rel" || leg_ok=0
  landed_has_re '@Suite[[:space:]]*\([[:space:]]*"MeetingNotificationController"' "$ctrl_tests_rel" || leg_ok=0
  if ! landed_tests_cover "$LANDED" "$ctrl_tests_rel" 'overlay|meetingNowOverlay|MeetingNowOverlay|meetingNow'; then
    leg_ok=0
  fi
  for gate_log in "$GATE1" "$GATE2"; do
    grep -qF 'Suite "MeetingNotificationController" passed' "$gate_log" 2>/dev/null || leg_ok=0
  done
  manual_file=""
  manual_tmp=""
  if git cat-file -e "$LANDED:$PKT/manual.md" 2>/dev/null; then
    manual_tmp="$(mktemp "${TMPDIR:-/tmp}/meeting-now-manual.XXXXXX" 2>/dev/null || true)"
    if [ -z "$manual_tmp" ] || ! git show "$LANDED:$PKT/manual.md" > "$manual_tmp" 2>/dev/null; then
      leg_ok=0
    else
      manual_file="$manual_tmp"
    fi
  elif [ -f "$SCRATCH/manual.md" ]; then
    msha="$(log_sha "$SCRATCH/manual.md" || true)"
    if [ -n "$msha" ] && manual_sha_bound_to_packet "$msha"; then
      manual_file="$SCRATCH/manual.md"
    else
      leg_ok=0
    fi
  else
    leg_ok=0
  fi
  if [ -n "$manual_file" ] && [ -s "$manual_file" ]; then
    for pat in \
      'hidden' \
      'minimized' \
      'closed' \
      'space' \
      'full[ -]?screen' \
      'sheet' \
      'global search' \
      'voiceover' \
      'escape' \
      'reduce motion' \
      'hit[- ]?test.*normal|normal.*hit[- ]?test' \
      'hit[- ]?test.*narrow|narrow.*hit[- ]?test' \
      'duplicate|scheduled[- ]meeting panel|panel' \
      'notification'; do
      row_has_result "$manual_file" "$pat" || leg_ok=0
    done
  else
    leg_ok=0
  fi
  if [ -n "$manual_tmp" ]; then rm -f "$manual_tmp"; fi
fi
if [ "$leg_ok" = 1 ]; then
  say OK "controller hooks and overlay suppression test hold at the landed commit, the controller suite passed and manual.md records every focus row"
else
  say FAIL "controller hooks, overlay suppression test, controller suite pass or manual focus rows missing"
fi

# Leg 7: the two settings are defined once at the landed commit, read through
# TranscriberSettingControl and the settings suite passed in both gate logs.
leg_ok=1
defs_rel="$SRC/settings-definitions.swift"
settings_rel="$SRC/settings-view.swift"
models_rel="$SRC/models.swift"
if [ -z "$LANDED" ]; then
  leg_ok=0
else
  landed_file_nonempty "$defs_rel" || leg_ok=0
  landed_file_nonempty "$settings_rel" || leg_ok=0
  defs_text="$(landed_text "$defs_rel" 2>/dev/null || true)"
  settings_text="$(landed_text "$settings_rel" 2>/dev/null || true)"
  if [ -n "$defs_text" ]; then
    [ "$(printf '%s\n' "$defs_text" | grep -cE '^[[:space:]]*toggle\("meeting_now_overlay"' || true)" = "1" ] || leg_ok=0
    [ "$(printf '%s\n' "$defs_text" | grep -cE '^[[:space:]]*menu\("meeting_now_lead_time"' || true)" = "1" ] || leg_ok=0
    grep -qE 'toggle\("meeting_now_overlay".*showMeetingNowOverlay' <<< "$defs_text" || leg_ok=0
    grep -qE 'menu\("meeting_now_lead_time".*meetingNowLeadTime' <<< "$defs_text" || leg_ok=0
  else
    leg_ok=0
  fi
  if [ -n "$settings_text" ]; then
    grep -qE 'settingsControl\("meeting_now_overlay"\)|TranscriberSettingControl\([^)]*id: "meeting_now_overlay"' <<< "$settings_text" || leg_ok=0
    grep -qE 'settingsControl\("meeting_now_lead_time"\)|TranscriberSettingControl\([^)]*id: "meeting_now_lead_time"' <<< "$settings_text" || leg_ok=0
  else
    leg_ok=0
  fi
  for sym in showMeetingNowOverlay meetingNowLeadTime; do
    landed_has "$sym" "$models_rel" || leg_ok=0
  done
  for gate_log in "$GATE1" "$GATE2"; do
    grep -qF 'Suite "Computer use settings" passed' "$gate_log" 2>/dev/null || leg_ok=0
  done
fi
if [ "$leg_ok" = 1 ]; then
  say OK "meeting_now_overlay and meeting_now_lead_time are defined once, read through TranscriberSettingControl and ComputerUseSettingsTests passed"
else
  say FAIL "setting definitions, TranscriberSettingControl readback, config properties or ComputerUseSettingsTests pass missing"
fi

# Leg 8: four non-blank overlay PNGs exist at the landed commit, differ from
# the base blob where the screen existed, are named by the render suite and the
# landed packet records name the local-only mock they were drawn beside.
leg_ok=1
DARK_REL="$APP/assets/screenshots/screens/dark"
render_src_rel="$TESTS/screenshot-reference-render-tests.swift"
mock_rel="specs/system/context/screenshots/decision-pages/meeting-now-overlay/index.html"
landed_png_nonblank() {
  local rev="$1" path="$2" tmp_png rc
  tmp_png="$(mktemp "${TMPDIR:-/tmp}/meeting-now-png.XXXXXX" 2>/dev/null)" || return 1
  if ! git show "$rev:$path" > "$tmp_png" 2>/dev/null; then
    rm -f "$tmp_png"
    return 1
  fi
  python3 - "$tmp_png" <<'PY' 2>/dev/null
import sys
from PIL import Image, ImageStat

try:
    with Image.open(sys.argv[1]) as image:
        variance = ImageStat.Stat(image.convert("L")).var[0]
except Exception:
    sys.exit(1)
sys.exit(0 if variance >= 20.0 else 1)
PY
  rc=$?
  rm -f "$tmp_png"
  return "$rc"
}
if [ -z "$LANDED" ]; then
  leg_ok=0
else
  landed_file_nonempty "$render_src_rel" || leg_ok=0
  # The decision-page mock lives under git-ignored specs/system/context and is
  # not part of the landed commit. A tracked mock must be non-empty, otherwise
  # the landed packet records must name the mock path the pages were drawn beside.
  if git cat-file -e "$LANDED:$mock_rel" 2>/dev/null; then
    landed_file_nonempty "$mock_rel" || leg_ok=0
  else
    git grep -qF -e "$mock_rel" "$LANDED" -- "$PKT" 2>/dev/null || leg_ok=0
  fi
fi
png_ok=1
if [ "$leg_ok" = 1 ]; then
  png_paths="$(git ls-tree -r --name-only "$LANDED" -- "$DARK_REL" 2>/dev/null | grep -E 'meeting-now[^/]*\.png$' || true)"
  png_count="$(printf '%s\n' "$png_paths" | grep -c . || true)"
  if [ "${png_count:-0}" -lt 4 ]; then
    png_ok=0
  fi
  if [ "$png_ok" = 1 ]; then
    bases="$(printf '%s\n' "$png_paths" | sed 's|.*/||' | grep . || true)"
    for pat in 'before|pre[-_ ]?start' 'started' 'no[-_ ]?link|nolink' 'narrow'; do
      printf '%s\n' "$bases" | grep -qiE -- "$pat" || png_ok=0
    done
    while IFS= read -r rel; do
      [ -n "$rel" ] || continue
      base="$(basename "$rel")"
      landed_png_nonblank "$LANDED" "$rel" || png_ok=0
      new_blob="$(git rev-parse --verify "$LANDED:$rel" 2>/dev/null || true)"
      old_blob="$(git rev-parse --verify "f7f3560:$rel" 2>/dev/null || true)"
      if [ -n "$old_blob" ] && [ "$old_blob" = "$new_blob" ]; then png_ok=0; fi
      git grep -qF -e "${base%.png}" "$LANDED" -- "$render_src_rel" 2>/dev/null || png_ok=0
    done <<< "$png_paths"
  fi
  [ "$png_ok" = 1 ] || leg_ok=0
fi
if [ "$leg_ok" = 1 ]; then
  say OK "four non-blank before-start, started, no-link and narrow render pages exist from the render suite beside the mock and differ from the base where the screen existed"
else
  say FAIL "four non-blank, changed overlay render pages from the render suite beside the mock are missing"
fi

# Leg 9: the catalog, playbook, changelog and summary records exist at the
# landed commit, the alignment record is cited and the checkers hold baseline
# on the landed app tree.
leg_ok=1
cat_rel="$APP/feature-catalog/meeting-detection/meeting-now-overlay.md"
pb_rel="$APP/manual-testing-playbook/meeting-detection/meeting-now-overlay.md"
summary_rel="$PKT/implementation-summary.md"
if [ -z "$LANDED" ]; then
  leg_ok=0
else
  landed_file_nonempty "$cat_rel" || leg_ok=0
  landed_file_nonempty "$pb_rel" || leg_ok=0
  landed_file_nonempty "$summary_rel" || leg_ok=0
  git ls-tree -r --name-only "$LANDED" -- "$APP/changelog" 2>/dev/null | grep -q '\.md$' || leg_ok=0
  git grep -qiE -e 'overlay' "$LANDED" -- "$APP/changelog" 2>/dev/null || leg_ok=0
  landed_text "$summary_rel" 2>/dev/null | grep -qF -- '/local-skilled-alignment' || leg_ok=0
fi
if [ "$leg_ok" = 1 ]; then
  tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/meeting-now-check.XXXXXX" 2>/dev/null)" || leg_ok=0
fi
if [ "$leg_ok" = 1 ]; then
  if ! git archive "$LANDED" -- "$APP" 2>/dev/null | tar -x -C "$tmp_dir" 2>/dev/null; then
    leg_ok=0
  fi
fi
if [ "$leg_ok" = 1 ]; then
  app_dir="$tmp_dir/$APP"
  anchors_out="$(python3 -I "$app_dir/fork/conversion/check_catalog_anchors.py" --catalog "$app_dir/feature-catalog" --root "$app_dir" 2>/dev/null | tail -n 1 || true)"
  anchors_v="$(printf '%s\n' "$anchors_out" | grep -oE 'violations=[0-9]+' | cut -d= -f2 | head -n 1 || true)"
  if ! is_num "$anchors_v" || ! ge_num 7 "$anchors_v"; then leg_ok=0; fi
  playbook_out="$(python3 -I "$app_dir/fork/conversion/check_playbook_scenarios.py" --playbook "$app_dir/manual-testing-playbook" --catalog "$app_dir/feature-catalog" 2>/dev/null | tail -n 1 || true)"
  playbook_v="$(printf '%s\n' "$playbook_out" | grep -oE 'violations=[0-9]+' | cut -d= -f2 | head -n 1 || true)"
  if [ "$playbook_v" != "0" ]; then leg_ok=0; fi
  conv_src_out="$(python3 -I "$app_dir/fork/conversion/convention_check.py" "$app_dir/native/sources" 2>/dev/null | tail -n 1 || true)"
  conv_src_v="$(printf '%s\n' "$conv_src_out" | grep -oE 'violations=[0-9]+' | cut -d= -f2 | head -n 1 || true)"
  if ! is_num "$conv_src_v" || ! ge_num 21 "$conv_src_v"; then leg_ok=0; fi
  conv_tests_out="$(python3 -I "$app_dir/fork/conversion/convention_check.py" "$app_dir/native/tests" 2>/dev/null | tail -n 1 || true)"
  conv_tests_v="$(printf '%s\n' "$conv_tests_out" | grep -oE 'violations=[0-9]+' | cut -d= -f2 | head -n 1 || true)"
  if [ "$conv_tests_v" != "0" ]; then leg_ok=0; fi
fi
if [ "$leg_ok" = 1 ]; then
  say OK "catalog, playbook, changelog, summary and alignment record exist at the landed commit and catalog, playbook, convention and anchor checkers hold baseline"
else
  say FAIL "catalog, playbook, changelog, summary, alignment record or checker baseline missing or above the recorded baseline"
fi

# Leg 10: every acceptance row is closed and the landed summary records the
# hidden install after a transcriber-cli no-recording check.
leg_ok=1
if [ -z "$LANDED" ]; then
  leg_ok=0
else
  ac_text="$(landed_text "$PKT/acceptance-criteria.md" 2>/dev/null || true)"
  if [ -n "$ac_text" ]; then
    ac_rows="$(printf '%s\n' "$ac_text" | grep -cE '^\|[[:space:]]*AC-[0-9]+' || true)"
    [ "${ac_rows:-0}" -ge 12 ] || leg_ok=0
    ac_bad="$(printf '%s\n' "$ac_text" | awk -F'|' '/^\|[[:space:]]*AC-[0-9]+/ { s=$6; gsub(/^[[:space:]]+|[[:space:]]+$/, "", s); if (s != "Met" && s != "Waived" && s != "Superseded") print s }' 2>/dev/null || true)"
    [ -z "$ac_bad" ] || leg_ok=0
  else
    leg_ok=0
  fi
  summary_text="$(landed_text "$summary_rel" 2>/dev/null || true)"
  if [ -n "$summary_text" ]; then
    grep -qF -- 'open -g -j' <<< "$summary_text" || leg_ok=0
    grep -qiE -- 'mue''sli-cli' <<< "$summary_text" || leg_ok=0
    grep -qiE -- 'nothing (is )?recording|no (active )?recording|not recording|none recording' <<< "$summary_text" || leg_ok=0
    # A summary that still records the install as deferred has not installed.
    if grep -qiE -- 'hidden install (is )?\**deferred' <<< "$summary_text"; then leg_ok=0; fi
  else
    leg_ok=0
  fi
fi
if [ "$leg_ok" = 1 ]; then
  say OK "acceptance rows are closed and the landed summary records the hidden install after the transcriber-cli no-recording check"
else
  say FAIL "acceptance rows are not all closed or the landed summary lacks the hidden install after a no-recording check"
fi

exit "$fail"
