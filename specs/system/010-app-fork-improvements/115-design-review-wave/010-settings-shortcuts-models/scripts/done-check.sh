#!/usr/bin/env bash
# Item completion check for the settings, shortcuts and models design review child.
# Code, test, doc and render legs read the committed tree, and every build, gate and render log
# must carry a full head=<sha> bound to the packet code. Read-only and fast: no builds, no test
# suites, no gate runs and no network. Manual and VoiceOver rows are the only allowed FAILs.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }

fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; }
report() { if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi; }

APP="app"
SRC="$APP/muesli-native/sources/muesli-native-app"
TESTS="$APP/muesli-native/tests/muesli-tests"
PKT="specs/system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models"
SCRATCH="$PKT/scratch"
CODE_PATHS=("$SRC" "$TESTS" "$APP/muesli-native/Package.swift" "scripts/fork.sh" "$APP/design-system" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md" "$APP/fork/features.tsv")
CHECK_SET="specs/system/010-app-fork-improvements/112-merged-meetings-browser/scripts/check_set.py"
BASE_SHA=""
if [ -f "$SCRATCH/base-sha" ]; then BASE_SHA="$(tr -d '[:space:]' < "$SCRATCH/base-sha")"; fi
[ -n "$BASE_SHA" ] || BASE_SHA="bb70798c3de00e3d59e82845189a2fadf3da975f"
MIN_TESTS=3179

HEAD_SHA="$(git rev-parse HEAD 2>/dev/null || true)"
has_spec_trailer() {
  git log --format=%B -n 1 "$1" 2>/dev/null | grep -qx 'Spec: system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models'
}

# 1. Branch commits carry the packet trailer and a body.
leg_commits=1
[ -n "$HEAD_SHA" ] || leg_commits=0
if [ "$leg_commits" = 1 ]; then
  count="$(git log --format=%B "$BASE_SHA..HEAD" 2>/dev/null | grep -c '^Spec: system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models$' || true)"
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
grep -Eq '^ok[[:space:]]+[^:]+: signature, com\.muesli\.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$BUILD_LOG" 2>/dev/null || leg_build=0
grep -q '^build exit=0$' "$BUILD_LOG" 2>/dev/null || leg_build=0
report "$leg_build" "build log holds the fork ok line and build exit 0 under a head bound to the code"

# 3. Two passing gate runs at or above the 3179 test floor and the new suites passing.
leg_gate=1
for n in 1 2; do
  g="$SCRATCH/gate$n.log"
  log_binds "$g" || leg_gate=0
  tail -n 1 "$g" 2>/dev/null | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg_gate=0
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null || leg_gate=0
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed|recorded an issue|with [1-9][0-9]* failures?' "$g" 2>/dev/null; then leg_gate=0; fi
  tests="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null | tail -n 1 | awk '{print $4}')"
  [ -n "$tests" ] && [ "$tests" -ge "$MIN_TESTS" ] 2>/dev/null || leg_gate=0
  for suite in 'Settings review' 'Settings section list' 'Shortcuts table' 'Models list layout' 'About notices view' 'Design system manifest' 'Design system conventions' 'Design token export'; do
    grep -q "Suite \"$suite\" passed" "$g" 2>/dev/null || leg_gate=0
  done
done
c1="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate1.log" 2>/dev/null | tail -n 1)"
c2="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate2.log" 2>/dev/null | tail -n 1)"
[ -n "$c1" ] && [ "$c1" = "$c2" ] || leg_gate=0
report "$leg_gate" "two bound gate runs passed with zero failures at or above 3179 tests and equal counts, with the settings review and design-system suites passing"

# 4. Named tests exist and the private settings tinting and old behaviours are gone.
leg_tests=1
filters="$(awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/fork.sh)"
for suite in SettingsReviewTests SettingsSectionListTests SettingsWindowSearchTests ShortcutsTableTests ModelsListLayoutTests AboutNoticesViewTests DesignSystemManifestTests DesignTokenExportTests; do
  grep -qx "$suite" <<< "$filters" || leg_tests=0
done
T="$TESTS/settings-review-tests.swift"
[ -s "$T" ] || leg_tests=0
for term in '@Suite("Settings review")' 'struct SettingsReviewTests' 'settingsSearchGroupsBySourceWithCounts' 'settingsSearchTopHitRestoresAccessAndModelDestination' 'shortcutSearchCarriesStateAndParentGroup' 'noResultsOffersClear' 'generalPermissionActionsAndHistoryCopy' 'settingsViewReachesRestartAtZoomCap' 'dictationLockedValueShowsReason' 'providerPanelRestoresFocusAndAnnouncesChange' 'summaryProviderDisclosurePrecedesCredentials' 'meetingsJumpMenuFocusesSections' 'bleedThresholdReadsAsPercent' 'mutedAppsDisclosureUsesPositiveWording' 'appearanceIconGridWrapsAndNamesIcons' 'appearanceAvailabilityRuleSharedByFormAndSearch' 'experimentalStartGroupsEnablement' 'experimentalBackendReadinessSeparatedFromSetup' 'quillPrerequisiteInLabelColumn' 'shortcutRowsCarryEnablementAndAccessRecovery' 'shortcutConflictJumpsAndOffersReplacement' 'shortcutSearchHighlightUsesSharedComponent' 'escapeCancelsCaptureBeforeClearingSearch' 'modelSharedUsesListAllTasks' 'modelRemovalRequiresSwitchAndConfirmsEffects' 'modelDownloadProgressShownOnceWithTransferredSize' 'precisionLockReason' 'modelUpdateNoticeNamesLegacyAlternative' 'modelsFieldColumnAndDestructiveGroup' 'actionPanelEscapeReturnsToWhisper' 'modelChipTargetsAreDistinct' 'languageMenuFocusAndScrollAtBothLimits' 'systemLanguageRowAndResolvedPaneLine' 'recommendedRepeatsInRowWhenWidthAllows' 'modelCountFollowsAvailability' 'sidebarSettingsFitsOneLineAndBadgeOpensAbout' 'aboutVersionBlockOpensUpdater' 'aboutNoticesPinnedDoneHeaderAndJumpMenu'; do
  grep -Fq "$term" "$T" || leg_tests=0
done
if grep -Eq 'SearchExcerptHighlight|private func highlighted|private var terms' "$SRC/settings-section-list.swift" "$SRC/settings-window.swift" 2>/dev/null; then leg_tests=0; fi
if grep -Eq 'SearchExcerptHighlight|func highlighted\(|highlightTerms' "$SRC/shortcuts-table-layout.swift" "$SRC/shortcuts-view.swift" 2>/dev/null; then leg_tests=0; fi
for term in 'struct MuesliModelUseList' 'struct MuesliUpdateBadge'; do
  grep -Rq "$term" "$SRC" 2>/dev/null || leg_tests=0
done
grep -q 'case warning' "$SRC/design-system/molecules/muesli-notice.swift" 2>/dev/null || leg_tests=0
report "$leg_tests" "the settings review suite and its named tests are registered, and the private settings and shortcut tinting and missing components are gone"

# 5. Wiring, native dropdown boundary and comment hygiene.
leg_wiring=1
grep -Rq 'MuesliModelUseList' "$SRC" || leg_wiring=0
grep -Rq 'MuesliUpdateBadge' "$SRC" || leg_wiring=0
grep -Rq 'View available update' "$SRC" || leg_wiring=0
grep -Rq 'Open updater' "$SRC" || leg_wiring=0
grep -Rq 'Jump to section' "$SRC" || leg_wiring=0
grep -Rq 'Muted apps' "$SRC" || leg_wiring=0
grep -Rq 'View local models' "$SRC" || leg_wiring=0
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
added_comments="$(git diff "$BASE_SHA" HEAD -- "$SRC" "$TESTS" 2>/dev/null | grep -E '^\+[^+]' | grep -E '//' | grep -Ei '(\bq010\b|\b010-settings\b|packet|\bT0[0-9]{2}\b|\bREQ-[0-9]|\bAC-[0-9]|\bCHK-[0-9]|specs/system)' || true)"
[ -z "$added_comments" ] || leg_wiring=0
report "$leg_wiring" "model uses, update badge, View available update, Open updater, Jump to section, Muted apps and View local models are wired, no native dropdown is added and new comments name no packet or task id"

# 6. Design system entries, component pages, README headings, HTML specimens and DESIGN.md.
leg_ds=1
python3 - "$APP/design-system" <<'PY' || leg_ds=0
import json, os, sys
ds = sys.argv[1]
m = json.load(open(os.path.join(ds, 'components.json')))
by_name = {c['name']: c for c in m['components']}
want = {'Model uses': 1, 'Update badge': 1, 'Notice': 1, 'Setting control': 1, 'Sidebar': 2}
for name, tier in want.items():
    c = by_name.get(name)
    if not c or c['tier'] != tier:
        sys.exit(1)
styles = [a for a in by_name['Notice']['axes'] if a['property'] == 'style']
if not styles or 'warning' not in styles[0]['values']:
    sys.exit(1)
for page in ['model-uses.md', 'update-badge.md', 'notice.md', 'setting-control.md', 'sidebar.md']:
    if not os.path.isfile(os.path.join(ds, 'components', page)):
        sys.exit(1)
readme = open(os.path.join(ds, 'README.md')).read()
for anchor in ['#### Model uses\n', '#### Update badge\n', '#### Notice\n', '#### Setting control\n', '#### Sidebar\n']:
    if anchor not in readme:
        sys.exit(1)
html = open(os.path.join(ds, 'muesli-design-system.html')).read()
for anchor in ['id="model-uses"', 'id="update-badge"']:
    if anchor not in html:
        sys.exit(1)
design_path = os.path.join(ds, 'DESIGN.md')
if not os.path.isfile(design_path) or os.path.getsize(design_path) == 0:
    sys.exit(1)
design = open(design_path).read()
for term in ['Model uses', 'Update badge', 'Settings', 'Shortcuts', 'Models', 'About']:
    if term not in design:
        sys.exit(1)
PY
report "$leg_ds" "design system registers Model uses and Update badge, logs the Notice warning style and changed Setting control and Sidebar entries, keeps the component pages, README headings, HTML specimens and DESIGN.md sections"

# 7. Docs, privacy and checkers at or better than the build baseline.
leg_docs=1
grep -q 'Muted apps' "$APP/feature-catalog/app-shell/settings-window.md" || leg_docs=0
grep -q 'Muted apps' "$APP/manual-testing-playbook/app-shell/settings-window.md" || leg_docs=0
grep -q 'View available update' "$APP/feature-catalog/app-shell/about-screen.md" || leg_docs=0
grep -q 'shared search highlight' "$APP/ARCHITECTURE.md" || leg_docs=0
for doc in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json graph-metadata.json scripts/done-check.sh; do
  [ -s "$PKT/$doc" ] || leg_docs=0
done
python3 -c 'import json,sys; json.load(open(sys.argv[1])); json.load(open(sys.argv[2]))' "$PKT/description.json" "$PKT/graph-metadata.json" || leg_docs=0
git ls-files "$PKT" | grep -Eiq '\.(png|jpe?g|gif|webp|avif)$' && leg_docs=0
git ls-files -z "$PKT" | xargs -0 grep -EIl '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' 2>/dev/null | grep -q . && leg_docs=0
cat_out="$(python3 -I "$APP/fork/conversion/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/fork/features.tsv" 2>&1 || true)"
play_out="$(python3 -I "$APP/fork/conversion/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 || true)"
conv_out="$(python3 -I "$APP/fork/conversion/convention_check.py" "$APP" 2>&1 || true)"
img_out="$(python3 -I "$APP/fork/conversion/check_readme_images.py" --root . 2>&1 || true)"
violations() { printf '%s\n' "$1" | grep -Eo 'violations=[0-9]+' | tail -n 1 | cut -d= -f2; }
base_cat="$(grep -E '^catalog=' "$SCRATCH/baseline.txt" 2>/dev/null | sed 's/^catalog=//' | tail -n 1)"
base_play="$(grep -E '^playbook=' "$SCRATCH/baseline.txt" 2>/dev/null | sed 's/^playbook=//' | tail -n 1)"
base_conv="$(grep -E '^convention=' "$SCRATCH/baseline.txt" 2>/dev/null | sed 's/^convention=//' | tail -n 1)"
base_cat_v="$(violations "${base_cat:-entries=280 anchors=1114 violations=40}")"
base_play_v="$(violations "${base_play:-scenarios=280 entries=280 violations=0}")"
base_conv_v="$(violations "${base_conv:-files=1119 skipped=12 violations=0}")"
cur_cat_v="$(violations "$cat_out")"
cur_play_v="$(violations "$play_out")"
cur_conv_v="$(violations "$conv_out")"
[ -n "$base_cat_v" ] && [ -n "$cur_cat_v" ] && [ "$cur_cat_v" -le "$base_cat_v" ] || leg_docs=0
[ -n "$base_play_v" ] && [ -n "$cur_play_v" ] && [ "$cur_play_v" -le "$base_play_v" ] || leg_docs=0
[ "$cur_play_v" = "0" ] || leg_docs=0
[ -n "$base_conv_v" ] && [ -n "$cur_conv_v" ] && [ "$cur_conv_v" -le "$base_conv_v" ] || leg_docs=0
echo "$img_out" | grep -q '^RESULT: PASS$' || leg_docs=0
echo "$img_out" | grep -Eq 'missing=0 unlisted=0 moving=0 stale=0' || leg_docs=0
report "$leg_docs" "packet docs exist, no image or email address is tracked in the packet, product docs name the changes and the checkers are at or better than the build baseline with README images passing"

# 8. Render log bound to the code, the board checks, the recaptured states and check_set.py.
leg_render=1
RENDER_LOG="$SCRATCH/render.log"
log_binds "$RENDER_LOG" || leg_render=0
grep -Eq 'SCREENSHOT-RENDER wrote [0-9]+ pictures' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q '^render exit=0$' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q 'recorded an issue' "$RENDER_LOG" 2>/dev/null && leg_render=0
SHOTS="$APP/assets/screenshots/screens"
for shot in 26d-settings-search-floating 26f-settings-search-shortcuts 28-settings-meetings 28-settings-meetings-full 29-settings-appearance 30-settings-experimental 22-shortcuts-conflict 22b-shortcuts-recording 22d-shortcuts-search 31-models-dictation 31b-models-downloading 31e-models-action-panel 31h-models-language-chip-menu 34-models-quill 23e-sidebar-settings-update 23f-settings-window-about-update 23-about 23b-about-notices 23c-about-notices-license-open 23d-about-notices-model-terms; do
  [ -s "$SHOTS/dark/$shot.png" ] || leg_render=0
  grep -q "$shot" "$SHOTS/index.md" || leg_render=0
  grep -q "$shot" "$SHOTS/contact-sheet.html" || leg_render=0
done
for pair in '22b-shortcuts-recording 22-shortcuts' '22d-shortcuts-search 22-shortcuts' '23c-about-notices-license-open 23b-about-notices'; do
  set -- $pair
  cmp -s "$SHOTS/dark/$1.png" "$SHOTS/dark/$2.png" && leg_render=0
done
BOARD="$SCRATCH/board-check.md"
[ -s "$BOARD" ] || leg_render=0
for board in Search Meetings Shortcuts Models Badge About; do
  grep -q "$board" "$BOARD" 2>/dev/null || leg_render=0
done
check_out="$(python3 "$CHECK_SET" "$APP/assets/screenshots" 2>&1 || true)"
echo "$check_out" | tee "$SCRATCH/check-set.log" | grep -q '^RESULT: PASS$' || leg_render=0
report "$leg_render" "render log is bound with no issues, the changed renders are indexed, the three gap states are recaptured, all six boards have a side-by-side record and the set passes check_set.py with plain python3"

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
