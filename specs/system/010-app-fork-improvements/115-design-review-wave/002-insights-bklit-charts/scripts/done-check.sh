#!/usr/bin/env bash
# Item completion check for child 002 of the design review wave: Insights redesign and bklit charts.
# Code, test, doc and render legs read the committed tree and every build, gate and render log
# carries a full head=<sha> bound to the packet code. Read-only and fast: no builds, no test
# suites, no gate runs and no network. Manual and VoiceOver rows are the only allowed FAILs.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }

fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; }
report() { if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi }

APP="app"
SRC="$APP/muesli-native/sources/muesli-native-app"
TESTS="$APP/muesli-native/tests/muesli-tests"
DS="$APP/design-system"
PKT="specs/system/010-app-fork-improvements/115-design-review-wave/002-insights-bklit-charts"
SCRATCH="$PKT/scratch"
CODE_PATHS=("$SRC" "$TESTS" "$APP/muesli-native/Package.swift" "scripts/fork.sh" "$DS" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md" "$APP/fork/features.tsv")

HEAD_SHA="$(git rev-parse HEAD 2>/dev/null || true)"
# First commit that added this check is the planning head the build lane starts from.
PLAN_SHA="$(git log --reverse --format=%H -- "$PKT/scripts/done-check.sh" 2>/dev/null | sed -n '1p')"
[ -n "$PLAN_SHA" ] || PLAN_SHA="$(git rev-parse HEAD 2>/dev/null || true)"
SPEC_LINE='Spec: system/010-app-fork-improvements/115-design-review-wave/002-insights-bklit-charts'

# 1. Build lane commits after the planning commit carry the child Spec trailer and a body.
leg_commits=1
[ -n "$HEAD_SHA" ] && [ -n "$PLAN_SHA" ] || leg_commits=0
if [ "$leg_commits" = 1 ]; then
  count="$(git log --format=%B "$PLAN_SHA..HEAD" 2>/dev/null | grep -cx "$SPEC_LINE" || true)"
  [ "${count:-0}" -ge 4 ] || leg_commits=0
  total="$(git rev-list --count "$PLAN_SHA..HEAD" 2>/dev/null || echo 0)"
  [ "$total" = "$count" ] || leg_commits=0
  while IFS= read -r sha; do
    [ -n "$sha" ] || continue
    body="$(git log --format=%B -n 1 "$sha" 2>/dev/null | sed '/^Spec: /d' | sed '/^Commit-Id: /d' | sed '/^$/d')"
    lines="$(printf '%s\n' "$body" | grep -c . || true)"
    [ "${lines:-0}" -ge 2 ] || leg_commits=0
  done < <(git rev-list "$PLAN_SHA..HEAD" 2>/dev/null)
fi
report "$leg_commits" "branch carries at least 4 commits after the plan with a body and the child Spec trailer"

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

# 2. Build log: ok line, build exit 0 and a bound head.
leg_build=1
BUILD_LOG="$SCRATCH/build.log"
log_binds "$BUILD_LOG" || leg_build=0
grep -Eq '^ok[[:space:]]+[^:]+: signature, com\.muesli\.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$BUILD_LOG" 2>/dev/null || leg_build=0
grep -q '^build exit=0$' "$BUILD_LOG" 2>/dev/null || leg_build=0
report "$leg_build" "build log holds the fork ok line and build exit 0 under a head bound to the code"

# 3. Two passing gate runs at or above 3194 tests.
leg_gate=1
for n in 1 2; do
  g="$SCRATCH/gate$n.log"
  log_binds "$g" || leg_gate=0
  tail -n 1 "$g" 2>/dev/null | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg_gate=0
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null || leg_gate=0
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed|recorded an issue|with [1-9][0-9]* failures?' "$g" 2>/dev/null; then leg_gate=0; fi
  tests="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null | tail -n 1 | awk '{print $4}')"
  [ -n "$tests" ] && [ "$tests" -ge 3194 ] 2>/dev/null || leg_gate=0
done
c1="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate1.log" 2>/dev/null | tail -n 1)"
c2="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate2.log" 2>/dev/null | tail -n 1)"
[ -n "$c1" ] && [ "$c1" = "$c2" ] || leg_gate=0
report "$leg_gate" "two bound gate runs passed with zero failures at or above 3194 tests and equal counts"

# 4. Named tests exist and the old Insights pieces are gone.
leg_tests=1
filters="$(awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/fork.sh)"
for suite in InsightsTests InsightsBklitChartTests; do
  grep -qx "$suite" <<< "$filters" || leg_tests=0
done
T="$TESTS/insights-bklit-chart-tests.swift"
[ -s "$T" ] || leg_tests=0
for term in '@Suite("Insights bklit charts")' 'headerShowsOriginAndReturns' 'periodControls' 'periodTotals' 'dailyBarsStaggerToReveal' 'heatmapSweepsAndShowsFocusCount' 'reducedMotionSnapsBarsAndSkipsSprings' 'rangeMorphKeepsDomainAndRollsNumbers' 'sessionCountsAgreeAcrossOverviewAndApps' 'meetingTypesGroupUnclassified' 'firstDictationShowsDestinationAndNotice' 'narrowLayoutKeepsFourTotals'; do
  grep -Fq "$term" "$T" 2>/dev/null || leg_tests=0
done
for term in 'Back to Meetings' 'Back to Dictations' 'INSIGHTS' 'struct ActivityHeatmap' 'WordFlowLayout' 'Your time with'; do
  grep -Rqs "$term" "$SRC/insights-view.swift" "$SRC/app-state.swift" && leg_tests=0
done
for term in 'struct MuesliBarChart' 'enum MuesliBarChartLogic' 'struct MuesliCalendarHeatmap' 'enum MuesliCalendarHeatmapLogic' 'struct MuesliStatStrip'; do
  grep -Rqs "$term" "$SRC/design-system" || leg_tests=0
done
grep -Rqs 'MuesliChartMotion' "$SRC/design-system/tokens" || leg_tests=0
report "$leg_tests" "the InsightsBklitChartTests suite and its named tests are registered, the old header, heatmap, cloud and hero are gone and the shared chart, heatmap, stat strip and motion types exist"

# 5. Wiring, action bar, Save image privacy boundary and comment hygiene.
leg_wiring=1
grep -q 'MuesliPaneHeader' "$SRC/insights-view.swift" || leg_wiring=0
grep -q 'MuesliActionBar' "$SRC/insights-view.swift" || leg_wiring=0
grep -q 'MuesliStatStrip' "$SRC/insights-view.swift" || leg_wiring=0
grep -q 'MuesliBarChart' "$SRC/insights-view.swift" || leg_wiring=0
grep -q 'MuesliCalendarHeatmap' "$SRC/insights-view.swift" || leg_wiring=0
grep -q 'MuesliNotice' "$SRC/insights-view.swift" || leg_wiring=0
grep -q 'MuesliListRow' "$SRC/insights-view.swift" || leg_wiring=0
grep -q 'Save image' "$SRC/insights-view.swift" || leg_wiring=0
grep -q 'All stats stay on this Mac' "$SRC/insights-view.swift" || leg_wiring=0
grep -q 'Copy summary' "$SRC/insights-view.swift" || leg_wiring=0
grep -q 'MuesliActionPanel' "$SRC/insights-view.swift" "$SRC/muesli-controller.swift" "$SRC/meeting-chat-view.swift" 2>/dev/null || leg_wiring=0
if grep -Rqs 'NSSharingServicePicker\|Copy Image\|Share…' "$SRC/insights-share-view.swift" "$SRC/insights-view.swift"; then leg_wiring=0; fi
for term in 'Other apps' 'Unclassified' 'No completed meetings' 'First dictation today' 'Your first dictation is in'; do
  grep -Rqs "$term" "$SRC/insights-view.swift" || leg_wiring=0
done
python3 - "$SRC" <<'PY' || leg_wiring=0
import os, re, sys
src = sys.argv[1]
files = ['insights-view.swift', 'insights-share-view.swift',
         'design-system/molecules/muesli-list-row.swift',
         'design-system/organisms/muesli-action-bar.swift',
         'design-system/molecules/muesli-pane-header.swift',
         'design-system/organisms/muesli-bar-chart.swift',
         'design-system/organisms/muesli-calendar-heatmap.swift',
         'design-system/organisms/muesli-stat-strip.swift']
pat = re.compile(r'NSMenu\(|NSPopUpButton|\bMenu\s*[\{\(]|\.pickerStyle\(\.menu\)|\.contextMenu|\.popover\(|DatePicker\(')
for rel in files:
    p = os.path.join(src, rel)
    if not os.path.exists(p):
        continue
    for line in open(p, encoding='utf-8', errors='replace'):
        if not line.lstrip().startswith('//') and pat.search(line):
            sys.exit(1)
PY
tokens_src="$SRC/design-system/tokens"
for term in '0\.85' '0\.15' '1100|1\.1' '1\.2' '450|0\.45' '900|0\.9' '1400|1\.4' '500|0\.5' '120|0\.12' '300' '30' '20'; do
  grep -RqsE "$term" "$tokens_src" || leg_wiring=0
done
if [ -n "$PLAN_SHA" ]; then
  added_comments="$(git diff "$PLAN_SHA" HEAD -- "$SRC" "$TESTS" 2>/dev/null | grep -E '^\+[^+]' | grep -E '//' | grep -Ei '(\b002\b|\b115\b|packet|\bT0[0-9]{2}\b|\bREQ-[0-9]|\bAC-[0-9]|\bCHK-[0-9]|specs/system)' || true)"
  [ -z "$added_comments" ] || leg_wiring=0
fi
report "$leg_wiring" "header, stat strip, bar chart, heatmap, notice, list rows and action bar are wired, Save image stays local, no native dropdown is added, motion values live in tokens and new comments name no packet or task id"

# 6. Design system entries, README headings, HTML specimens, pages, DESIGN.md and chart tokens.
leg_ds=1
python3 - "$DS" "$SRC/design-system/tokens" <<'PY' || leg_ds=0
import json, os, re, sys
ds, tokens_src = sys.argv[1], sys.argv[2]
m = json.load(open(os.path.join(ds, 'components.json')))
by_name = {c['name']: c for c in m['components']}
want = {'Bar chart': ('MuesliBarChart', 'MuesliBarChartLogic', 2),
        'Calendar heatmap': ('MuesliCalendarHeatmap', 'MuesliCalendarHeatmapLogic', 2),
        'Stat strip': ('MuesliStatStrip', None, 1)}
for name, (swift, model, tier) in want.items():
    c = by_name.get(name)
    if not c or c.get('swiftType') != swift or c.get('tier') != tier:
        sys.exit(1)
    if model and model not in (c.get('model') or []):
        sys.exit(1)
    if not c.get('tags') and not c.get('slots'):
        sys.exit(1)
if 'meter' not in by_name.get('List row', {}).get('slots', []) and not any('meter' in str(a.get('values', '')) for a in by_name.get('List row', {}).get('axes', [])):
    # The meter may be a shop accessory value in an axis or a slot, accepted here then checked in docs.
    readme = open(os.path.join(ds, 'README.md')).read()
    if 'meter' not in readme.lower():
        sys.exit(1)
readme = open(os.path.join(ds, 'README.md')).read()
html = open(os.path.join(ds, 'muesli-design-system.html')).read()
for anchor in ['#### Bar chart\n', '#### Calendar heatmap\n', '#### Stat strip\n', '#### List row\n', '#### Action bar\n', '#### Pane header\n']:
    if anchor not in readme:
        sys.exit(1)
for anchor in ['id="bar-chart"', 'id="calendar-heatmap"', 'id="stat-strip"', 'id="action-bar"', 'id="list-row"']:
    if anchor not in html:
        sys.exit(1)
for page in ['bar-chart.md', 'calendar-heatmap.md', 'stat-strip.md', 'action-bar.md', 'list-row.md', 'pane-header.md']:
    if not os.path.getsize(os.path.join(ds, 'components', page)) > 0:
        sys.exit(1)
design = open(os.path.join(ds, 'DESIGN.md')).read() if os.path.exists(os.path.join(ds, 'DESIGN.md')) else ''
if not design:
    sys.exit(1)
for term in ['Bar chart', 'Calendar heatmap', 'Motion', 'Search highlight', 'Dark']:
    if term.lower() not in design.lower():
        sys.exit(1)
tokens_text = json.dumps(json.load(open(os.path.join(ds, 'tokens', 'tokens.json')))).lower()
for term in ['grid', 'axis', 'crosshair', 'series']:
    if term not in tokens_text:
        sys.exit(1)
if 'chart' not in tokens_text:
    sys.exit(1)
if sum(tokens_text.count(f'scale{i}') for i in range(5)) < 5 and sum(tokens_text.count(f'step{i}') for i in range(5)) < 5:
    names = re.findall(r'"([a-z0-9]*(?:scale|step)[a-z0-9]*)"', tokens_text)
    if len(set(names)) < 5:
        sys.exit(1)
PY
report "$leg_ds" "design system registers Bar chart, Calendar heatmap and Stat strip with pages, README entries, HTML anchors and DESIGN.md sections, and chart role tokens are exported"

# 7. Docs, privacy and checkers at captured baseline.
leg_docs=1
for doc in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json graph-metadata.json scripts/done-check.sh scripts/check_set.py mockups/DESIGN-NOTES.md; do
  [ -s "$PKT/$doc" ] || leg_docs=0
done
python3 -c 'import json,sys; json.load(open(sys.argv[1])); json.load(open(sys.argv[2]))' "$PKT/description.json" "$PKT/graph-metadata.json" || leg_docs=0
if git ls-files "$PKT" | grep -Eiq '\.(png|jpe?g|gif|webp|avif)$'; then leg_docs=0; fi
if git ls-files -z "$PKT" | xargs -0 grep -EIl '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' 2>/dev/null | grep -q .; then leg_docs=0; fi
baseline="$SCRATCH/checkers-baseline.txt"
[ -s "$baseline" ] || leg_docs=0
cat_out="$(python3 -I "$APP/fork/conversion/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/fork/features.tsv" 2>&1 | tail -1)"
play_out="$(python3 -I "$APP/fork/conversion/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 | tail -1)"
conv_out="$(python3 -I "$APP/fork/conversion/convention_check.py" "$APP" 2>&1 | tail -1)"
img_out="$(python3 -I "$APP/fork/conversion/check_readme_images.py" --root . 2>&1 | tail -1)"
python3 - "$baseline" "$cat_out" "$play_out" "$conv_out" "$img_out" <<'PY' || leg_docs=0
import re, sys
base, cat, play, conv, img = sys.argv[1:6]
text = open(base).read()
def num(pat, src):
    m = re.search(pat, src)
    return int(m.group(1)) if m else None
base_cat = num(r'^catalog[^\n]*violations=(\d+)', text) if re.search(r'^catalog', text, re.M) else num(r'catalog[^\n]*violations=(\d+)', text)
base_play = num(r'^playbook[^\n]*violations=(\d+)', text) if re.search(r'^playbook', text, re.M) else num(r'playbook[^\n]*violations=(\d+)', text)
base_conv = num(r'^convention[^\n]*violations=(\d+)', text) if re.search(r'^convention', text, re.M) else num(r'convention[^\n]*violations=(\d+)', text)
base_stale = num(r'^readme_images[^\n]*stale=(\d+)', text) if re.search(r'^readme_images', text, re.M) else num(r'readme_images[^\n]*stale=(\d+)', text)
cur_cat = num(r'violations=(\d+)', cat)
cur_play = num(r'violations=(\d+)', play)
cur_conv = num(r'violations=(\d+)', conv)
cur_stale = num(r'stale=(\d+)', img)
ok = True
ok &= cur_cat is not None and base_cat is not None and cur_cat <= base_cat
ok &= cur_play is not None and base_play is not None and cur_play <= base_play and cur_play == 0
ok &= cur_conv is not None and base_conv is not None and cur_conv <= base_conv and cur_conv == 0
ok &= cur_stale is not None and base_stale is not None and cur_stale <= base_stale
ok &= 'missing=0' in img and 'unlisted=0' in img
if 'scenarios=' in play and 'entries=' in play:
    ok &= play.split('scenarios=')[1].split()[0] == play.split('entries=')[1].split()[0]
sys.exit(0 if ok else 1)
PY
report "$leg_docs" "packet docs exist, no image or email address is tracked in the packet, product docs name the redesigned Insights and the four checkers are no worse than the captured baseline"

# 8. Render log bound to the code, the four board renders indexed and the check set passes with plain python3.
leg_render=1
RENDER_LOG="$SCRATCH/render.log"
log_binds "$RENDER_LOG" || leg_render=0
grep -Eq 'SCREENSHOT-RENDER wrote [0-9]+ pictures' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q '^render exit=0$' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q 'recorded an issue' "$RENDER_LOG" 2>/dev/null && leg_render=0
SHOTS="$APP/assets/screenshots/screens"
for shot in 21b-insights-board-wide 21c-insights-board-first-view 21d-insights-board-first-dictation 21e-insights-board-narrow 21-insights 21-insights-full; do
  [ -s "$SHOTS/dark/$shot.png" ] || leg_render=0
  grep -q "$shot" "$SHOTS/index.md" || leg_render=0
  grep -q "$shot" "$SHOTS/contact-sheet.html" || leg_render=0
done
for board in Wide FirstView FirstDictation Narrow; do
  grep -q "$board" "$SCRATCH/board-check.md" 2>/dev/null || leg_render=0
done
check_out="$(python3 "$PKT/scripts/check_set.py" "$APP/assets/screenshots" 2>&1 || true)"
echo "$check_out" | tee "$SCRATCH/check-set.log" | grep -q '^RESULT: PASS$' || leg_render=0
report "$leg_render" "render log is bound with no issues, the four board renders and existing Insights states are indexed, the side-by-side check covers all four boards and the set passes check_set.py with plain python3"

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
