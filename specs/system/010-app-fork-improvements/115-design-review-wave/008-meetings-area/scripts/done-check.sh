#!/usr/bin/env bash
# Item completion check for the meetings area of the design review wave.
# Code, test, design-system, doc and render legs read the committed tree. Every build, gate and
# render log must carry a full head=<sha> bound to the packet code. Read-only and fast: no builds,
# no test suites, no gate runs and no network. Manual and VoiceOver rows are the only allowed FAILs.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }

fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; }
report() { if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi }

APP="app"
SRC="$APP/muesli-native/sources/muesli-native-app"
DS="$SRC/design-system"
TESTS="$APP/muesli-native/tests/muesli-tests"
PKT="specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area"
SCRATCH="$PKT/scratch"
SPEC_TRAILER="Spec: system/010-app-fork-improvements/115-design-review-wave/008-meetings-area"
CODE_PATHS=("$SRC" "$TESTS" "$APP/muesli-native/Package.swift" "scripts/fork.sh" "$APP/design-system" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md" "$APP/fork/features.tsv")
BASELINE_FLOOR=3194

HEAD_SHA="$(git rev-parse HEAD 2>/dev/null || true)"

# 1. Packet commits carry the trailer and a body.
leg_commits=1
[ -n "$HEAD_SHA" ] || leg_commits=0
if [ "$leg_commits" = 1 ]; then
  count="$(git log HEAD --format=%B 2>/dev/null | grep -cF "$SPEC_TRAILER" || true)"
  [ "${count:-0}" -ge 1 ] || leg_commits=0
  while IFS= read -r sha; do
    [ -n "$sha" ] || continue
    body="$(git log --format=%B -n 1 "$sha" 2>/dev/null | sed '/^Spec: /d' | sed '/^$/d')"
    lines="$(printf '%s\n' "$body" | grep -c . || true)"
    [ "${lines:-0}" -ge 2 ] || leg_commits=0
  done < <(git log HEAD --format=%H --grep="^$SPEC_TRAILER$" 2>/dev/null)
fi
report "$leg_commits" "branch carries at least one commit with a body and the packet Spec trailer"

# Log binding: a log head=<full sha> is bound when it is HEAD or an ancestor with no code diff to HEAD.
log_head_sha() {
  local log="$1" bad lines shas
  [ -s "$log" ] || return 1
  bad="$(grep -E '^head=' "$log" 2>/dev/null | grep -Ev '^head=[0-9a-f]{40}$' || true)"
  [ -z "$bad" ] || return 1
  lines="$(grep -E '^head=[0-9a-f]{40}$' "$log" 2>/dev/null || true)"
  [ -n "$lines" ] || return 1
  shas="$(printf '%s\n' "$lines" | sed 's/^head=//' | sort -u)"
  [ "$(printf '%s\n' "$shas" | grep -c .)" -eq 1 ] || return 1
  printf '%s\n' "$shas"
}
sha_bound() {
  local sha="$1"
  [ -n "$sha" ] && [ -n "$HEAD_SHA" ] || return 1
  [[ "$sha" =~ ^[0-9a-f]{40}$ ]] || return 1
  git cat-file -e "${sha}^{commit}" 2>/dev/null || return 1
  if [ "$sha" = "$HEAD_SHA" ]; then return 0; fi
  git merge-base --is-ancestor "$sha" "$HEAD_SHA" 2>/dev/null || return 1
  git diff --quiet "$sha" "$HEAD_SHA" -- "${CODE_PATHS[@]}" 2>/dev/null
}
log_binds() {
  local sha
  sha="$(log_head_sha "$1" || true)"
  [ -n "$sha" ] || return 1
  sha_bound "$sha"
}

# Build-start baseline recorded by the build lane: tests=<n>, suites=<n>, pictures=<n>.
BASE_TESTS="$BASELINE_FLOOR"
if [ -s "$SCRATCH/baseline.md" ]; then
  recorded="$(sed -n 's/^tests=//p' "$SCRATCH/baseline.md" | head -1)"
  case "$recorded" in
    ''|*[!0-9]*) ;;
    *) if [ "$recorded" -ge "$BASE_TESTS" ]; then BASE_TESTS="$recorded"; fi ;;
  esac
fi

# 2. Build log: ok line, build exit 0 and a bound head.
leg_build=1
BUILD_LOG="$SCRATCH/build.log"
log_binds "$BUILD_LOG" || leg_build=0
grep -Eq '^ok[[:space:]]+[^:]+: signature, com\.muesli\.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$BUILD_LOG" 2>/dev/null || leg_build=0
grep -q '^build exit=0$' "$BUILD_LOG" 2>/dev/null || leg_build=0
report "$leg_build" "build log holds the fork ok line and build exit 0 under a head bound to the code"

# 3. Two passing gate runs at or above the build-start baseline.
leg_gate=1
for n in 1 2; do
  g="$SCRATCH/gate$n.log"
  log_binds "$g" || leg_gate=0
  tail -n 1 "$g" 2>/dev/null | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg_gate=0
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null || leg_gate=0
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed|recorded an issue|with [1-9][0-9]* failures?' "$g" 2>/dev/null; then leg_gate=0; fi
  tests="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null | tail -n 1 | awk '{print $4}')"
  [ -n "$tests" ] && [ "$tests" -ge "$BASE_TESTS" ] 2>/dev/null || leg_gate=0
done
c1="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate1.log" 2>/dev/null | tail -n 1)"
c2="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate2.log" 2>/dev/null | tail -n 1)"
[ -n "$c1" ] && [ "$c1" = "$c2" ] || leg_gate=0
report "$leg_gate" "two bound gate runs passed with zero failures at or above the build-start baseline of $BASE_TESTS tests and equal counts"

# 4. Named tests exist, the legacy search route is gone and private tinting is gone.
leg_tests=1
filters="$(awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/fork.sh)"
for suite in MeetingsAreaDesignTests MergedMeetingsBrowserTests; do
  grep -qx "$suite" <<< "$filters" || leg_tests=0
done
T="$TESTS/meetings-area-design-tests.swift"
if [ -s "$T" ]; then
  for term in '@Suite("Meetings area design")' 'columnWidthsGiveTheActiveLevelTheRemainder' 'nestedColumnsKeepDatesAndPath' 'rootFocusDiffersFromOpenedPlace' 'rowTitleSurvivesBeforeAvatarsCollapse' 'meetingSearchUsesSharedHighlight' 'activityCountsUseSharedStyle' 'upNextShowsFullTimeRangeAndJoinExplanation' 'actionPanelExplainsRecordingOwnership' 'privacyExplainsBeforeToggle'; do
    grep -Fq "$term" "$T" || leg_tests=0
  done
else
  leg_tests=0
fi
for file in meetings-view.swift meetings-list-layout.swift activity-feed-view.swift; do
  if grep -Eq 'SearchExcerptHighlight|MuesliTheme\.searchMatch|snippetText' "$SRC/$file" 2>/dev/null; then leg_tests=0; fi
done
if grep -q 'SearchResultsView' "$SRC/dashboard-root-view.swift" 2>/dev/null; then leg_tests=0; fi
report "$leg_tests" "the meetings-area suites are registered, the named shared-highlight tests exist, no private tint remains in the 008 files and the legacy SearchResultsView route is gone"

# 5. Wiring, copy, no native dropdown boundary and comment hygiene.
leg_wiring=1
grep -q 'static let places: CGFloat = 268' "$SRC/muesli-person-card.swift" || leg_wiring=0
grep -q 'static let ancestor: CGFloat = 220' "$SRC/muesli-person-card.swift" || leg_wiring=0
grep -q 'static let rail: CGFloat = 68' "$SRC/muesli-person-card.swift" || leg_wiring=0
grep -q 'static func columnWidths(' "$SRC/meetings-list-layout.swift" || leg_wiring=0
[ -s "$DS/molecules/muesli-stats-line.swift" ] || leg_wiring=0
grep -Rq 'struct MuesliStatsLine' "$DS" || leg_wiring=0
grep -Rq 'struct MuesliPrivacyControl' "$DS" || leg_wiring=0
for term in 'Open All meetings' 'Open library root' 'Folder icon size' 'Activity type' 'Choose meetings' 'Add notes' '0 meetings' 'Capture mode'; do
  grep -RqF -- "$term" "$SRC" || leg_wiring=0
done
python3 - "$SRC" <<'PY' || leg_wiring=0
import os, re, sys
src = sys.argv[1]
targets = [
    'meetings-view.swift', 'meetings-list-layout.swift', 'meetings-folder-browser.swift',
    'muesli-person-card.swift', 'activity-feed-view.swift', 'activity-list-layout.swift',
    'activity-list-components.swift', 'dashboard-root-view.swift', 'chat-popover-chrome.swift',
    'chat-popover-metrics.swift',
]
patterns = {
    'appKitMenu': r'NSMenu\(',
    'popUpButton': r'NSPopUpButton',
    'swiftUIMenu': r'\bMenu\s*[\{\(]',
    'pickerStyleMenu': r'\.pickerStyle\(\.menu\)',
    'contextMenu': r'\.contextMenu\s*[\{\(]',
    'popover': r'\.popover\(',
}
for name in targets:
    path = os.path.join(src, name)
    if not os.path.exists(path):
        sys.exit(1)
    lines = open(path, encoding='utf-8', errors='replace').read().split('\n')
    for key, pattern in patterns.items():
        for line in lines:
            if line.strip().startswith('//'):
                continue
            if re.search(pattern, line):
                sys.exit(1)
PY
bad_comments="$(grep -REn '^[[:space:]]*//.*(T[0-9]{3}|packet|REQ-[0-9]|AC-[0-9]|CHK-[0-9]|specs/system|115-design-review)' "$SRC/meetings-view.swift" "$SRC/meetings-list-layout.swift" "$SRC/meetings-folder-browser.swift" "$SRC/muesli-person-card.swift" "$SRC/activity-feed-view.swift" "$SRC/activity-list-layout.swift" "$SRC/activity-list-components.swift" "$SRC/dashboard-root-view.swift" "$SRC/chat-popover-chrome.swift" "$SRC/chat-popover-metrics.swift" "$DS/molecules/muesli-stats-line.swift" "$DS/molecules/muesli-list-row.swift" "$DS/organisms/muesli-action-panel.swift" 2>/dev/null || true)"
[ -z "$bad_comments" ] || leg_wiring=0
report "$leg_wiring" "browser metrics, pure column widths, the shared Stats line, the board copy, the shared highlight use, the no-native-dropdown boundary and durable-only comments hold"

# 6. Design system entries, component pages, README headings, HTML anchors and DESIGN.md.
leg_ds=1
python3 - "$APP/design-system" <<'PY' || leg_ds=0
import json, os, re, sys
ds = sys.argv[1]
manifest = json.load(open(os.path.join(ds, 'components.json')))
by_name = {c['name']: c for c in manifest['components']}
want = ['Columns browser', 'Path bar', 'List row', 'Avatar stack', 'Person card', 'Search bar',
        'Card', 'Action panel', 'Notice', 'Pane header', 'Sort chip', 'Folder tile', 'Empty state',
        'Stats line']
readme = open(os.path.join(ds, 'README.md')).read()
html = open(os.path.join(ds, 'muesli-design-system.html')).read()
anchors = set()
for line in readme.splitlines():
    if line.startswith('#'):
        title = line.lstrip('#').strip().lower()
        kept = ''.join(c for c in title if c.isalnum() or c in ' -')
        anchors.add(kept.replace(' ', '-'))
ids = set(re.findall(r'\sid="([^"]+)"', html))
for name in want:
    c = by_name.get(name)
    if not c:
        sys.exit(1)
    if c.get('tier') not in (1, 2):
        sys.exit(1)
    page = c.get('page') or ''
    page_path = os.path.join(ds, page)
    if not page or not os.path.isfile(page_path) or os.path.getsize(page_path) == 0:
        sys.exit(1)
    readme_anchor = (c.get('readme') or '').split('#', 1)[-1]
    if readme_anchor not in anchors:
        sys.exit(1)
    html_anchor = (c.get('html') or '').split('#', 1)[-1]
    if html_anchor not in ids:
        sys.exit(1)
if '#### Stats line\n' not in readme:
    sys.exit(1)
if 'id="stats-line"' not in html:
    sys.exit(1)
if not os.path.isfile(os.path.join(ds, 'components', 'stats-line.md')):
    sys.exit(1)
design = os.path.join(ds, 'DESIGN.md')
if not os.path.isfile(design):
    sys.exit(1)
text = open(design).read().lower()
for term in ['search highlight', 'columns browser', 'stats line']:
    if term not in text:
        sys.exit(1)
PY
report "$leg_ds" "the design system registers every changed component and Stats line with its page, README heading, HTML anchor and DESIGN.md sections"

# 7. Packet docs, privacy and checkers at baseline.
leg_docs=1
for doc in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json graph-metadata.json scripts/done-check.sh scripts/check_set.py scratch/baseline.md scratch/checker-baseline.txt scratch/side-by-side.md scratch/review.md scratch/manual.md; do
  [ -s "$PKT/$doc" ] || leg_docs=0
done
python3 -c 'import json,sys; json.load(open(sys.argv[1])); json.load(open(sys.argv[2]))' "$PKT/description.json" "$PKT/graph-metadata.json" || leg_docs=0
git ls-files "$PKT" | grep -Eiq '\.(png|jpe?g|gif|webp|avif)$' && leg_docs=0
git ls-files -z "$PKT" | xargs -0 grep -EIl '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' 2>/dev/null | grep -q . && leg_docs=0
grep -Rqi 'meetings area' "$APP/changelog" 2>/dev/null || leg_docs=0
grep -RqiE 'Open library root|Folder icon size|Activity type|Choose meetings' "$APP/feature-catalog" 2>/dev/null || leg_docs=0
grep -RqiE 'Open library root|Folder icon size|Activity type|Choose meetings' "$APP/manual-testing-playbook" 2>/dev/null || leg_docs=0
base_cat="$(sed -n 's/^catalog_violations=//p' "$SCRATCH/checker-baseline.txt" 2>/dev/null | head -1)"
base_play="$(sed -n 's/^playbook_violations=//p' "$SCRATCH/checker-baseline.txt" 2>/dev/null | head -1)"
case "$base_cat" in ''|*[!0-9]*) leg_docs=0; base_cat=0 ;; esac
case "$base_play" in ''|*[!0-9]*) leg_docs=0; base_play=0 ;; esac
cat_out="$(cd "$APP" && python3 -I fork/conversion/check_catalog_anchors.py --catalog feature-catalog --root . --features fork/features.tsv 2>&1 || true)"
cat_v="$(printf '%s\n' "$cat_out" | tail -1 | grep -Eo 'violations=[0-9]+' | cut -d= -f2)"
[ -n "$cat_v" ] && [ "$cat_v" -le "$base_cat" ] 2>/dev/null || leg_docs=0
play_out="$(python3 -I "$APP/fork/conversion/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 || true)"
play_v="$(printf '%s\n' "$play_out" | tail -1 | grep -Eo 'violations=[0-9]+' | cut -d= -f2)"
[ -n "$play_v" ] && [ "$play_v" -le "$base_play" ] 2>/dev/null || leg_docs=0
conv_out="$(python3 -I "$APP/fork/conversion/convention_check.py" "$APP" 2>&1 || true)"
printf '%s\n' "$conv_out" | grep -q '^violations=0$' || leg_docs=0
img_out="$(python3 -I "$APP/fork/conversion/check_readme_images.py" --root . 2>&1 || true)"
printf '%s\n' "$img_out" | grep -q '^RESULT: PASS$' || leg_docs=0
report "$leg_docs" "packet docs exist, no image or email address is tracked in the packet, docs and changelog name the meetings area and the checkers keep their baselines"

# 8. Render log bound to the code, six board renders indexed and the check set passes with plain python3.
leg_render=1
RENDER_LOG="$SCRATCH/render.log"
log_binds "$RENDER_LOG" || leg_render=0
grep -Eq 'SCREENSHOT-RENDER wrote [0-9]+ pictures' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q '^render exit=0$' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q 'recorded an issue' "$RENDER_LOG" 2>/dev/null && leg_render=0
SHOTS="$APP/assets/screenshots/screens"
for shot in 01z-meetings-browser-all 01z1-meetings-browser-nested 01z2-meetings-browser-rail 01z3-meetings-today-actions 01z4-meetings-search-matches 01z5-meetings-global-search; do
  [ -s "$SHOTS/dark/$shot.png" ] || leg_render=0
  grep -q "$shot" "$SHOTS/index.md" || leg_render=0
  grep -q "$shot" "$SHOTS/contact-sheet.html" || leg_render=0
done
[ -s "$SCRATCH/side-by-side.md" ] || leg_render=0
for board in Browser Nested Rail Today Matches Search; do
  grep -q "$board" "$SCRATCH/side-by-side.md" 2>/dev/null || leg_render=0
done
check_out="$(python3 "$PKT/scripts/check_set.py" "$APP/assets/screenshots" 2>&1 || true)"
printf '%s\n' "$check_out" | tee "$SCRATCH/check-set.log" | grep -q '^RESULT: PASS$' || leg_render=0
report "$leg_render" "render log is bound with no issues, the six board renders are indexed, the side-by-side record names all six boards and the set passes check_set.py with plain python3"

# 9. Manual and VoiceOver rows: the only allowed FAILs.
manual_file="$SCRATCH/manual.md"
if [ -s "$manual_file" ]; then
  while IFS= read -r line; do
    case "$line" in
      "- [x] "*) say OK "${line#- \[x\] }" ;;
      "- [ ] Manual: "*) say FAIL "Manual: ${line#- \[ \] Manual: }" ;;
      "- [ ] VoiceOver: "*) say FAIL "VoiceOver: ${line#- \[ \] VoiceOver: }" ;;
    esac
  done < "$manual_file"
else
  say FAIL "scratch/manual.md is missing"
fi

exit "$fail"
