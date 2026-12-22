#!/usr/bin/env bash
# Item completion check for the merged meetings browser.
# Code, test, doc and render legs read the committed tree, and every build, gate and render log
# must carry a full head=<sha> bound to the packet code. Read-only and fast: no builds, no test
# suites, no gate runs and no network. Manual and VoiceOver rows are the only allowed FAILs.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }

fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; }
report() { if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi }

APP="app"
SRC="$APP/native/sources/native-app"
TESTS="$APP/native/tests/transcriber-tests"
PKT="specs/system/010-app-fork-improvements/112-merged-meetings-browser"
SCRATCH="$PKT/scratch"
CODE_PATHS=("$SRC" "$TESTS" "$APP/native/Package.swift" "scripts/fork.sh" "$APP/design-system" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md" "$APP/fork/features.tsv")
BASE_SHA="2a15bfa945c34fbc1fe05f324bf35fa2f6dd240f"

HEAD_SHA="$(git rev-parse HEAD 2>/dev/null || true)"
has_spec_trailer() {
  git log --format=%B -n 1 "$1" 2>/dev/null | grep -qx 'Spec: system/010-app-fork-improvements/112-merged-meetings-browser'
}

# 1. Branch commits carry the packet trailer and a body.
leg_commits=1
[ -n "$HEAD_SHA" ] || leg_commits=0
if [ "$leg_commits" = 1 ]; then
  count="$(git log --format=%B "$BASE_SHA..HEAD" 2>/dev/null | grep -c '^Spec: system/010-app-fork-improvements/112-merged-meetings-browser$' || true)"
  [ "${count:-0}" -ge 4 ] || leg_commits=0
  total="$(git rev-list --count "$BASE_SHA..HEAD" 2>/dev/null || echo 0)"
  [ "$total" = "$count" ] || leg_commits=0
  while IFS= read -r sha; do
    [ -n "$sha" ] || continue
    body="$(git log --format=%B -n 1 "$sha" 2>/dev/null | sed '/^Spec: /d' | sed '/^$/d')"
    lines="$(printf '%s\n' "$body" | grep -c . || true)"
    [ "${lines:-0}" -ge 2 ] || leg_commits=0
  done < <(git rev-list "$BASE_SHA..HEAD" 2>/dev/null)
fi
report "$leg_commits" "branch carries at least 4 commits with a body and the packet Spec trailer"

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
  local sha; sha="$(log_head_sha "$1" || true)"
  [ -n "$sha" ] || return 1
  sha_bound "$sha"
}

# 2. Build log: ok line, build exit 0 and a bound head.
leg_build=1
BUILD_LOG="$SCRATCH/build.log"
log_binds "$BUILD_LOG" || leg_build=0
grep -Eq '^ok[[:space:]]+[^:]+: signature, com\.(skilled\.transcriber|[a-z]+\.app), no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$BUILD_LOG" 2>/dev/null || leg_build=0
grep -q '^build exit=0$' "$BUILD_LOG" 2>/dev/null || leg_build=0
report "$leg_build" "build log holds the fork ok line and build exit 0 under a head bound to the code"

# 3. Two passing gate runs at or above 2928 tests.
leg_gate=1
for n in 1 2; do
  g="$SCRATCH/gate$n.log"
  log_binds "$g" || leg_gate=0
  tail -n 1 "$g" 2>/dev/null | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg_gate=0
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null || leg_gate=0
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed|recorded an issue|with [1-9][0-9]* failures?' "$g" 2>/dev/null; then leg_gate=0; fi
  tests="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null | tail -n 1 | awk '{print $4}')"
  [ -n "$tests" ] && [ "$tests" -ge 2928 ] 2>/dev/null || leg_gate=0
done
c1="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate1.log" 2>/dev/null | tail -n 1)"
c2="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate2.log" 2>/dev/null | tail -n 1)"
[ -n "$c1" ] && [ "$c1" = "$c2" ] || leg_gate=0
report "$leg_gate" "two bound gate runs passed with zero failures at or above 2928 tests and equal counts"

# 4. Named tests exist and the grouping switch is gone.
leg_tests=1
filters="$(awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/fork.sh)"
for suite in MergedMeetingsBrowserTests FolderBrowserTests; do
  grep -qx "$suite" <<< "$filters" || leg_tests=0
done
grep -qx 'MeetingsListLayoutTests' <<< "$filters" && leg_tests=0
T="$TESTS/meetings-folder-browser-tests.swift"
for term in '@Suite("Merged meetings browser")' '@Test(arguments: [1.0, 1.5])' 'migrationKeepsSortAndSize' 'mergedColumns' 'weeklySections' 'avatarOverflow' 'personFilterByIdentity' 'folderEditCommitAndRevert' 'personKey'; do
  grep -Fq "$term" "$T" || leg_tests=0
done
grep -q 'sidebarLeavesTheFolderTreeToTheBrowser' "$TESTS/update-failure-guidance-tests.swift" || leg_tests=0
for term in 'MeetingsGrouping' 'Group by' 'MeetingsGroupingToggle' 'FolderBrowserPathBar' 'FolderBrowserLocationRow'; do
  grep -Rqs "$term" "$SRC" && leg_tests=0
done
for term in 'struct TranscriberPathBar' 'struct TranscriberBrowserColumns' 'struct TranscriberPersonCard' 'struct TranscriberAvatarStack' 'enum TranscriberPersonTriggerStyle' 'static func defaultView(width' 'static func migrate(' 'static func librarySummary('; do
  grep -Rq "$term" "$SRC" || leg_tests=0
done
report "$leg_tests" "the merged browser suite and its named tests are registered, and the grouping switch, key and retired header types are gone"

# 5. Wiring, people key, native dropdown boundary and comment hygiene.
leg_wiring=1
grep -q 'static let column: CGFloat = 220' "$SRC/person-card.swift" || leg_wiring=0
grep -q 'static let header: CGFloat = 40' "$SRC/person-card.swift" || leg_wiring=0
grep -q 'static let avatarLimit = 3' "$SRC/person-card.swift" || leg_wiring=0
grep -q 'personShortcut = TranscriberShortcut("p", \[.control, .command\])' "$SRC/meetings-list-layout.swift" || leg_wiring=0
grep -q '"Show person card", MeetingsBottomEdge.personShortcut' "$SRC/shortcuts-table-layout.swift" || leg_wiring=0
grep -q 'defaultView(width:' "$SRC/meetings-view.swift" || leg_wiring=0
grep -q 'TranscriberPathBar(' "$SRC/meetings-view.swift" || leg_wiring=0
grep -q 'FolderBrowserTodayLine(' "$SRC/meetings-view.swift" || leg_wiring=0
grep -q 'showsStatsLine' "$SRC/meetings-view.swift" || leg_wiring=0
grep -q 'peopleDestination' "$SRC/app-state.swift" || leg_wiring=0
python3 - "$SRC" <<'PY' || leg_wiring=0
import glob, os, re, sys
src = sys.argv[1]
patterns = {
    'appKitMenu': r'NSMenu\(',
    'popUpButton': r'NSPopUpButton',
    'swiftUIMenu': r'\bMenu\s*[\{\(]',
    'picker': r'\bPicker\s*\(',
    'pickerStyleMenu': r'\.pickerStyle\(\.menu\)',
    'popover': r'\.popover\(',
    'datePicker': r'\bDatePicker\(',
    'statusItemMenu': r'statusItem\.menu\s*=',
    'contextMenu': r'\.contextMenu\s*[\{\(]',
}
counts = {}
for path in sorted(glob.glob(os.path.join(src, '*.swift'))):
    lines = open(path, encoding='utf-8', errors='replace').read().split('\n')
    for k, p in patterns.items():
        n = sum(1 for l in lines if not l.strip().startswith('//') and re.search(p, l))
        if n:
            counts.setdefault(k, {})[os.path.basename(path)] = n
expected = {
    'appKitMenu': {'app-delegate.swift': 7},
    'popover': {'dictionary-view.swift': 1, 'insights-view.swift': 1, 'meeting-chat-view.swift': 1,
                'meeting-detail-view.swift': 1, 'meeting-participants-view.swift': 2,
                'time-turner-recap-view.swift': 1, 'time-turner-view.swift': 1},
}
sys.exit(0 if counts == expected else 1)
PY
added_comments="$(git diff "$BASE_SHA" HEAD -- "$SRC" "$TESTS" 2>/dev/null | grep -E '^\+[^+]' | grep -E '//' | grep -Ei '(\bq112\b|packet|\bT0[0-9]{2}\b|\bREQ-[0-9]|\bAC-[0-9]|\bCHK-[0-9]|specs/system)' || true)"
[ -z "$added_comments" ] || leg_wiring=0
report "$leg_wiring" "browser metrics, the person key and its shortcuts row, the header, Up next line and figures line are wired, no native dropdown is added and new comments name no packet or task id"

# 6. Design system entries, README headings, HTML specimens and reference links.
leg_ds=1
python3 - "$APP/design-system" <<'PY' || leg_ds=0
import json, os, sys
ds = sys.argv[1]
m = json.load(open(os.path.join(ds, 'components.json')))
by_name = {c['name']: c for c in m['components']}
want = {'Columns browser': (2, ['icons', 'list', 'columns']), 'Path bar': (1, None),
        'Avatar stack': (1, None), 'Person card': (2, ['avatar', 'chip'])}
for name, (tier, values) in want.items():
    c = by_name.get(name)
    if not c or c['tier'] != tier:
        sys.exit(1)
    if values and c['axes'][0]['values'] != values:
        sys.exit(1)
if any('folder' in s for s in by_name['Sidebar']['slots']):
    sys.exit(1)
readme = open(os.path.join(ds, 'README.md')).read()
for anchor in ['#### Columns browser\n', '#### Path bar\n', '#### Avatar stack\n', '#### Person card\n', '### Folder browser']:
    if anchor not in readme:
        sys.exit(1)
html = open(os.path.join(ds, 'design-system.html')).read()
for anchor in ['id="columns-browser"', 'id="path-bar"', 'id="avatar-stack"', 'id="person-card"']:
    if anchor not in html:
        sys.exit(1)
links = ['https://www.untitledui.com/react/components/breadcrumbs', 'https://www.untitledui.com/react/components/avatars',
         'https://www.untitledui.com/react/components/sidebar-navigations', 'https://ui.shadcn.com/docs/components/avatar',
         'https://ui.shadcn.com/docs/components/hover-card', 'https://www.radix-ui.com/primitives/docs/components/hover-card',
         'https://react-spectrum.adobe.com/react-aria/GridList.html', 'https://react-spectrum.adobe.com/react-aria/Breadcrumbs.html',
         'https://react-spectrum.adobe.com/react-aria/Popover.html']
for link in links:
    if link not in readme or link not in html:
        sys.exit(1)
PY
report "$leg_ds" "design system registers Columns browser, Path bar, Avatar stack and Person card, the Sidebar has no folder slots, and README entries and HTML specimens link Untitled UI, shadcn/ui, Radix and React Aria"

# 7. Docs, privacy and checkers at baseline.
leg_docs=1
grep -q 'Merged Meetings Browser' "$APP/changelog/v0.1.1.0.md" || leg_docs=0
grep -q 'Meetings List Grouping' "$APP/changelog/v0.1.1.0.md" && leg_docs=0
grep -q 'Control-Command-P' "$APP/feature-catalog/meetings-library/folder-browser.md" || leg_docs=0
grep -q 'Control-Command-P' "$APP/manual-testing-playbook/meetings-library/folder-browser.md" || leg_docs=0
grep -q 'All meetings' "$APP/ARCHITECTURE.md" || leg_docs=0
[ "$(grep -Rh 'meetings_grouping' "$SRC" | grep -vc 'removeObject(forKey: "meetings_grouping")')" = 0 ] || leg_docs=0
for doc in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json graph-metadata.json goal.md scripts/done-check.sh scripts/check_set.py mockups/DESIGN-NOTES.md; do
  [ -s "$PKT/$doc" ] || leg_docs=0
done
python3 -c 'import json,sys; json.load(open(sys.argv[1])); json.load(open(sys.argv[2]))' "$PKT/description.json" "$PKT/graph-metadata.json" || leg_docs=0
git ls-files "$PKT" | grep -Eiq '\.(png|jpe?g|gif|webp|avif)$' && leg_docs=0
git ls-files -z "$PKT" | xargs -0 grep -EIl '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' 2>/dev/null | grep -q . && leg_docs=0
cat_out="$(python3 -I "$APP/fork/conversion/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/fork/features.tsv" 2>&1 || true)"
echo "$cat_out" | grep -Eq 'entries=281 anchors=1109 violations=1$' || leg_docs=0
play_out="$(python3 -I "$APP/fork/conversion/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 || true)"
echo "$play_out" | grep -Eq 'scenarios=281 entries=281 violations=0$' || leg_docs=0
conv_out="$(python3 -I "$APP/fork/conversion/convention_check.py" "$APP" 2>&1 || true)"
echo "$conv_out" | grep -q '^violations=0$' || leg_docs=0
img_out="$(python3 -I "$APP/fork/conversion/check_readme_images.py" --root . 2>&1 || true)"
echo "$img_out" | grep -q '^RESULT: PASS$' || leg_docs=0
report "$leg_docs" "packet docs exist, no image or email address is tracked in the packet, product docs name the merged browser and the checkers keep their baselines"

# 8. Render log bound to the code, the browser renders indexed and the check set passes with plain python3.
leg_render=1
RENDER_LOG="$SCRATCH/render.log"
log_binds "$RENDER_LOG" || leg_render=0
grep -Eq 'SCREENSHOT-RENDER wrote 223 pictures' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q '^render exit=0$' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q 'recorded an issue' "$RENDER_LOG" 2>/dev/null && leg_render=0
SHOTS="$APP/assets/screenshots/screens"
for shot in 01u-browser-all 01v-browser-nested 01w-browser-rail 01x-browser-person 01y-browser-columns-root; do
  [ -s "$SHOTS/dark/$shot.png" ] || leg_render=0
  grep -q "$shot" "$SHOTS/index.md" || leg_render=0
  grep -q "$shot" "$SHOTS/contact-sheet.html" || leg_render=0
done
[ -e "$SHOTS/dark/01k-meetings-group-by-toggle.png" ] && leg_render=0
grep -q '01k-meetings-group-by-toggle' "$SHOTS/index.md" "$SHOTS/contact-sheet.html" && leg_render=0
check_out="$(python3 "$PKT/scripts/check_set.py" "$APP/assets/screenshots" 2>&1 || true)"
echo "$check_out" | tee "$SCRATCH/check-set.log" | grep -q '^RESULT: PASS$' || leg_render=0
report "$leg_render" "render log is bound with no issues, the five browser renders are indexed, the Group by render is retired and the set passes check_set.py with plain python3"

# 9. Manual and VoiceOver rows: the only allowed FAILs.
manual_file="$SCRATCH/manual.md"
while IFS= read -r line; do
  case "$line" in
    "- [x] "*) say OK "${line#- \[x\] }" ;;
    "- [ ] Manual: "*) say FAIL "Manual: ${line#- \[ \] Manual: }" ;;
    "- [ ] VoiceOver: "*) say FAIL "VoiceOver: ${line#- \[ \] VoiceOver: }" ;;
  esac
done < "$manual_file"

exit "$fail"
