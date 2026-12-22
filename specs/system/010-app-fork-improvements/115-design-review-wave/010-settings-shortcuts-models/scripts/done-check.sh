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
SRC="$APP/native/sources/native-app"
TESTS="$APP/native/tests/transcriber-tests"
PKT="specs/system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models"
SCRATCH="$PKT/scratch"
CODE_PATHS=("$SRC" "$TESTS" "$APP/native/Package.swift" "scripts/app.sh" "scripts/gate-config.sh" "$APP/design-system" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md" "$APP/maintenance/features.tsv")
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
grep -Eq '^ok[[:space:]]+[^:]+: signature, com\.(skilled\.transcriber|[a-z]+\.app), no update feed, LocalVQE, (fork|maintenance) settings, (fork|maintenance) markers, Shortcuts metadata$' "$BUILD_LOG" 2>/dev/null || leg_build=0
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
filters="$(awk '/^GATE_TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/gate-config.sh)"
for suite in SettingsReviewTests SettingsSectionListTests SettingsWindowSearchTests ShortcutsTableTests ModelsListLayoutTests AboutNoticesViewTests DesignSystemManifestTests DesignTokenExportTests; do
  grep -qx "$suite" <<< "$filters" || leg_tests=0
done
T="$TESTS/settings-review-tests.swift"
[ -s "$T" ] || leg_tests=0
for term in '@Suite("Settings review")' 'struct SettingsReviewTests' 'settingsSearchGroupsBySourceWithCounts' 'settingsSearchTopHitRestoresAccessAndModelDestination' 'shortcutSearchCarriesStateAndParentGroup' 'noResultsOffersClear' 'generalPermissionActionsAndHistoryCopy' 'settingsViewReachesRestartAtZoomCap' 'dictationLockedValueShowsReason' 'providerPanelRestoresFocusAndAnnouncesChange' 'summaryProviderDisclosurePrecedesCredentials' 'meetingsJumpMenuFocusesSections' 'bleedThresholdReadsAsPercent' 'mutedAppsDisclosureUsesPositiveWording' 'appearanceIconGridWrapsAndNamesIcons' 'appearanceAvailabilityRuleSharedByFormAndSearch' 'experimentalStartGroupsEnablement' 'experimentalBackendReadinessSeparatedFromSetup' 'quillPrerequisiteInLabelColumn' 'shortcutRowsCarryEnablementAndAccessRecovery' 'shortcutConflictJumpsAndOffersReplacement' 'shortcutSearchHighlightUsesSharedComponent' 'escapeCancelsCaptureBeforeClearingSearch' 'modelSharedUsesListAllTasks' 'modelRemovalRequiresSwitchAndConfirmsEffects' 'modelDownloadProgressShownOnceWithTransferredSize' 'precisionLockReason' 'modelUpdateNoticeNamesLegacyAlternative' 'modelsFieldColumnAndDestructiveGroup' 'actionPanelEscapeReturnsToWhisper' 'modelChipTargetsAreDistinct' 'languageMenuFocusAndScrollAtBothLimits' 'systemLanguageRowAndResolvedPaneLine' 'recommendedRepeatsInRowWhenWidthAllows' 'modelCountFollowsAvailability' 'sidebarSettingsFitsOneLineAndBadgeOpensAbout' 'aboutVersionBlockOpensUpdater' 'aboutNoticesPinnedDoneHeaderAndJumpMenu' 'commonActionsStayVisibleAndClickable'; do
  grep -Fq "$term" "$T" || leg_tests=0
done
if grep -Eq 'SearchExcerptHighlight|private func highlighted|private var terms' "$SRC/settings-section-list.swift" "$SRC/settings-window.swift" 2>/dev/null; then leg_tests=0; fi
if grep -Eq 'SearchExcerptHighlight|func highlighted\(|highlightTerms' "$SRC/shortcuts-table-layout.swift" "$SRC/shortcuts-view.swift" 2>/dev/null; then leg_tests=0; fi
for term in 'struct TranscriberModelUseList' 'struct TranscriberUpdateBadge'; do
  grep -Rq "$term" "$SRC" 2>/dev/null || leg_tests=0
done
grep -q 'case warning' "$SRC/design-system/molecules/notice.swift" 2>/dev/null || leg_tests=0
report "$leg_tests" "the settings review suite and its named tests are registered, and the private settings and shortcut tinting and missing components are gone"

# 5. Wiring, native dropdown boundary and comment hygiene.
leg_wiring=1
grep -Rq 'TranscriberModelUseList' "$SRC" || leg_wiring=0
grep -Rq 'TranscriberUpdateBadge' "$SRC" || leg_wiring=0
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

# 6. Design system A1 component folders, manifest page values, relative symlinks, dedicated galleries, README entries, HTML anchors and DESIGN.md.
leg_ds=1
python3 - "$APP/design-system" "$APP/assets/screenshots/components" "$APP" <<'PY' || leg_ds=0
import json, os, subprocess, sys
ds, compshots, app_dir = sys.argv[1], sys.argv[2], sys.argv[3]
repo = os.getcwd()
m = json.load(open(os.path.join(ds, 'components.json')))
by_name = {c['name']: c for c in m['components']}
want = {
    'Model uses': (1, 'model-uses'),
    'Update badge': (1, 'update-badge'),
    'Notice': (1, 'notice'),
    'Setting control': (1, 'setting-control'),
    'Sidebar': (2, 'sidebar'),
}
headings = ('**Anatomy.**', '**Variants and sizes.**', '**States.**', '**Keyboard and accessibility.**', '**Usage.**')
galleries = {}
for c in m['components']:
    key = c.get('gallery')
    galleries[key] = galleries.get(key, 0) + 1
def mode_of(path):
    out = subprocess.run(['git', 'ls-files', '-s', '--', os.path.relpath(path, repo)], capture_output=True, text=True).stdout
    return out.split(' ', 1)[0] if out else ''
def check_link(folder, name, target_file, allowed_root, readme):
    link = os.path.join(folder, name)
    if not os.path.islink(link):
        return False
    expected = os.path.relpath(target_file, folder)
    if os.readlink(link) != expected or mode_of(link) != '120000':
        return False
    resolved = os.path.normpath(os.path.join(folder, expected))
    if not resolved.startswith(allowed_root + os.sep) or not os.path.isfile(resolved):
        return False
    return expected in readme
compshots_dark = os.path.join(compshots, 'dark')
index_text = open(os.path.join(compshots, 'index.md')).read()
sheet_text = open(os.path.join(compshots, 'contact-sheet.html')).read()
source_root = os.path.join(app_dir, 'transcriber-native', 'sources', 'transcriber-native-app')
for name, (tier, slug) in want.items():
    c = by_name.get(name)
    if not c or c.get('tier') != tier:
        sys.exit(1)
    if c.get('page') != 'components/' + slug + '/README.md':
        sys.exit(1)
    folder = os.path.join(ds, 'components', slug)
    readme_path = os.path.join(folder, 'README.md')
    if not os.path.isfile(readme_path) or os.path.exists(os.path.join(ds, 'components', slug + '.md')):
        sys.exit(1)
    readme = open(readme_path).read()
    if not all(label in readme for label in headings):
        sys.exit(1)
    gallery = c.get('gallery') or ''
    if gallery != slug or galleries.get(gallery) != 1:
        sys.exit(1)
    rel_file = c.get('file') or ''
    real_source = os.path.join(source_root, rel_file)
    if not rel_file or not os.path.isfile(real_source) or os.path.islink(real_source):
        sys.exit(1)
    if not check_link(folder, os.path.basename(rel_file), real_source, source_root, readme):
        sys.exit(1)
    real_png = os.path.join(compshots_dark, gallery + '.png')
    if not os.path.isfile(real_png):
        sys.exit(1)
    with open(real_png, 'rb') as handle:
        if handle.read(8) != b'\x89PNG\r\n\x1a\n':
            sys.exit(1)
    if not check_link(folder, gallery + '.png', real_png, compshots_dark, readme):
        sys.exit(1)
    if ('./dark/' + gallery + '.png') not in index_text or ('src="dark/' + gallery + '.png"') not in sheet_text:
        sys.exit(1)
styles = [a for a in by_name['Notice']['axes'] if a['property'] == 'style']
if not styles or 'warning' not in styles[0]['values']:
    sys.exit(1)
readme = open(os.path.join(ds, 'README.md')).read()
for anchor in ['#### Model uses\n', '#### Update badge\n', '#### Notice\n', '#### Setting control\n', '#### Sidebar\n']:
    if anchor not in readme:
        sys.exit(1)
html = open(os.path.join(ds, 'design-system.html')).read()
for anchor in ['id="model-uses"', 'id="update-badge"', 'id="notice"', 'id="setting-control"', 'id="sidebar"']:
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
report "$leg_ds" "design system registers Model uses and Update badge and the changed Notice, Setting control and Sidebar in A1 component folders with README pages, relative Swift and gallery symlinks, dedicated gallery renders, manifest page values, README headings, HTML specimens and DESIGN.md sections"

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
cat_out="$(python3 -I "scripts/checks/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/maintenance/features.tsv" 2>&1 || true)"
play_out="$(python3 -I "scripts/checks/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 || true)"
conv_out="$(python3 -I "scripts/checks/convention_check.py" "$APP" 2>&1 || true)"
img_out="$(python3 -I "scripts/checks/check_readme_images.py" --root . 2>&1 || true)"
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
for shot in 26d-settings-search-floating 26f-settings-search-shortcuts 28-settings-meetings 28-settings-meetings-full 29-settings-appearance 30-settings-experimental 22c-shortcuts-conflict 22b-shortcuts-recording 22d-shortcuts-search 31-models-dictation 31b-models-downloading 31e-models-action-panel 31h-models-language-chip-menu 34-models-quill 23e-sidebar-settings-update 23f-settings-window-about-update 23-about 23b-about-notices 23c-about-notices-license-open 23d-about-notices-model-terms; do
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

# 9. Board ledger rows: 010's six approved board rows are complete, set equal to the
# six approved audit-settings boards, and bind source and render hashes, viewports and the code SHA.
leg_ledger=1
LEDGER="$(dirname "$PKT")/board-ledger.json"
[ -s "$LEDGER" ] || leg_ledger=0
if [ -s "$LEDGER" ]; then
  python3 - "$LEDGER" "$HEAD_SHA" "${CODE_PATHS[@]}" <<'PY' || leg_ledger=0
import hashlib, json, os, re, subprocess, sys

ledger_path = sys.argv[1]
head = sys.argv[2]
code_paths = sys.argv[3:]
child = "010-settings-shortcuts-models"
expected_boards = {
    "Search": {
        "source_id": "builds/audit-settings/project/Search.dc.html",
        "viewport": (940, 640),
        "render": "app/assets/screenshots/screens/dark/26f-settings-search-shortcuts.png",
    },
    "Meetings": {
        "source_id": "builds/audit-settings/project/Meetings.dc.html",
        "viewport": (940, 640),
        "render": "app/assets/screenshots/screens/dark/28-settings-meetings.png",
    },
    "Shortcuts": {
        "source_id": "builds/audit-settings/project/Shortcuts.dc.html",
        "viewport": (940, 640),
        "render": "app/assets/screenshots/screens/dark/22c-shortcuts-conflict.png",
    },
    "Models": {
        "source_id": "builds/audit-settings/project/Models.dc.html",
        "viewport": (940, 640),
        "render": "app/assets/screenshots/screens/dark/34-models-quill.png",
    },
    "Badge": {
        "source_id": "builds/audit-settings/project/Badge.dc.html",
        "viewport": (456, 126),
        "render": "app/assets/screenshots/screens/dark/23e-sidebar-settings-update.png",
    },
    "About": {
        "source_id": "builds/audit-settings/project/About.dc.html",
        "viewport": (940, 640),
        "render": "app/assets/screenshots/screens/dark/23f-settings-window-about-update.png",
    },
}

def fail():
    sys.exit(1)

try:
    with open(ledger_path, encoding="utf-8") as handle:
        data = json.load(handle)
except Exception:
    fail()
if isinstance(data, list):
    entries = data
elif isinstance(data, dict):
    entries = None
    for key in ("boards", "rows", "entries"):
        if isinstance(data.get(key), list):
            entries = data[key]
            break
    if entries is None:
        fail()
else:
    fail()

def pick(row, names):
    for name in names:
        if name in row and row[name] not in (None, ""):
            return row[name]
    return None

def kind_of(row):
    kind = pick(row, ("kind", "type", "rowType", "row_type"))
    if isinstance(kind, str):
        value = kind.strip().lower()
        if value in ("board", "boards"):
            return "board"
        if value in ("finding", "findings"):
            return "finding"
    if pick(row, ("findingId", "finding_id", "finding")):
        return "finding"
    if pick(row, ("severity", "level")) and not pick(row, ("render", "renderPath", "render_path")):
        return "finding"
    if pick(row, ("board", "boardName", "board_name")) or (pick(row, ("sourceId", "source_id")) and pick(row, ("render", "renderPath", "render_path"))):
        return "board"
    return None

rows = []
for row in entries:
    if not isinstance(row, dict):
        continue
    row_child = str(pick(row, ("child", "childId", "child_id", "packet", "childFolder")) or "")
    if row_child.startswith("010") and kind_of(row) == "board":
        rows.append(row)
if len(rows) != len(expected_boards):
    fail()
by_board = {}
for row in rows:
    name = pick(row, ("board", "boardName", "board_name", "name"))
    if not isinstance(name, str) or not name.strip():
        source_id = pick(row, ("sourceId", "source_id", "source"))
        name = os.path.basename(source_id).replace(".dc.html", "") if isinstance(source_id, str) else ""
    name = name.strip()
    if name not in expected_boards or name in by_board:
        fail()
    by_board[name] = row
if set(by_board) != set(expected_boards):
    fail()

def sha256(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 16), b""):
            digest.update(chunk)
    return digest.hexdigest()

def norm_hash(value):
    if not isinstance(value, str):
        return ""
    value = value.strip().lower()
    if value.startswith("sha256:"):
        value = value.split("sha256:", 1)[1]
    return value

def viewport_ok(value, width, height):
    if isinstance(value, dict):
        return value.get("width") == width and value.get("height") == height
    if isinstance(value, str):
        numbers = re.findall(r"\d+", value)
        return len(numbers) >= 2 and int(numbers[0]) == width and int(numbers[1]) == height
    return False

def find_source(rel):
    current = os.getcwd()
    for _ in range(10):
        candidate = os.path.join(current, rel)
        if os.path.isfile(candidate):
            return candidate
        parent = os.path.dirname(current)
        if parent == current:
            break
        current = parent
    candidate = os.path.join(os.path.expanduser("~"), "mue""sli-recovery", rel)
    return candidate if os.path.isfile(candidate) else None

def commit_bound(sha):
    if not isinstance(sha, str) or not re.fullmatch(r"[0-9a-f]{40}", sha):
        return False
    if subprocess.run(["git", "cat-file", "-e", sha + "^{commit}"], capture_output=True).returncode != 0:
        return False
    if sha == head:
        return True
    if subprocess.run(["git", "merge-base", "--is-ancestor", sha, head], capture_output=True).returncode != 0:
        return False
    return subprocess.run(["git", "diff", "--quiet", sha, head, "--"] + code_paths, capture_output=True).returncode == 0

shots = "app/assets/screenshots/screens"
for name, spec in expected_boards.items():
    row = by_board[name]
    fields = {
        "region": ("region", "proposedRegion", "proposed_region"),
        "fixture": ("fixture",),
        "state": ("state",),
        "route": ("route", "productionRoute", "production_route"),
        "owner": ("owner",),
        "test": ("test",),
    }
    for names in fields.values():
        value = pick(row, names)
        if not isinstance(value, str) or not value.strip():
            fail()
    source_id = pick(row, ("sourceId", "source_id", "source"))
    if source_id != spec["source_id"]:
        fail()
    source_path = find_source(spec["source_id"])
    if source_path is None or norm_hash(pick(row, ("sourceHash", "source_hash"))) != sha256(source_path):
        fail()
    width, height = spec["viewport"]
    if not viewport_ok(pick(row, ("viewport",)), width, height):
        fail()
    render = pick(row, ("render", "renderPath", "render_path", "actualRender", "actual_render"))
    shot_file = os.path.join(shots, "dark", os.path.basename(spec["render"]))
    if not isinstance(render, str) or not render.strip() or os.path.basename(render) != os.path.basename(shot_file) or not os.path.isfile(shot_file):
        fail()
    candidate = render if os.path.isabs(render) else os.path.join(os.getcwd(), render)
    if os.path.realpath(candidate) != os.path.realpath(shot_file):
        fail()
    if norm_hash(pick(row, ("renderHash", "render_hash"))) != sha256(shot_file):
        fail()
    code_sha = pick(row, ("codeSha", "code_sha", "sha"))
    if not commit_bound(code_sha):
        fail()
    decision = pick(row, ("sideBySideDecision", "side_by_side_decision", "side_by_side", "decision"))
    if not isinstance(decision, str) or not decision.strip().lower().startswith("pass"):
        fail()
    fixes = pick(row, ("fixes", "fixesApplied", "fixes_applied"))
    if not isinstance(fixes, list) or not all(isinstance(item, str) for item in fixes):
        fail()
sys.exit(0)
PY
fi
report "$leg_ledger" "board ledger holds 010's six complete rows for Search, Meetings, Shortcuts, Models, Badge and About, set equal to the six approved boards, with source and render hashes, exact viewports, render paths, bound code SHAs and Pass side-by-side decisions"

# 10. Common actions stay visible and clickable on the six boards and changed surfaces,
# Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing.
leg_visible=1
python3 - "$SRC" <<'PY' || leg_visible=0
import os, re, sys
src = sys.argv[1]
def read(name):
    with open(os.path.join(src, name), encoding='utf-8', errors='replace') as handle:
        return handle.read()
def any_text(names, term):
    return any(term in read(name) for name in names)
bar = read('design-system/organisms/action-bar.swift')
for term in ('barButton("Actions"', 'TranscriberShortcut("k", .command)', 'onActions'):
    if term not in bar:
        sys.exit(1)
if 'MeetingsBottomEdge.actionsShortcut' not in read('models-list-layout.swift'):
    sys.exit(1)
if 'MeetingsBottomEdge.actionsShortcut' not in read('shortcuts-table-layout.swift'):
    sys.exit(1)
models = read('models-view.swift')
for term in ('TranscriberActionBar(', 'onActions:'):
    if term not in models:
        sys.exit(1)
if not (any_text(('models-view.swift', 'models-list-layout.swift'), 'Remove from this Mac') or any_text(('models-view.swift', 'models-list-layout.swift'), 'Delete download')):
    sys.exit(1)
shortcuts = read('shortcuts-view.swift')
for term in ('TranscriberActionBar(', 'onActions:'):
    if term not in shortcuts:
        sys.exit(1)
if not any_text(('shortcuts-view.swift', 'shortcuts-table-layout.swift', 'shortcut-feature-enablement-policy.swift'), 'Review access'):
    sys.exit(1)
if not any_text(('settings-window.swift', 'settings-section-list.swift'), 'Rewrite selected text'):
    sys.exit(1)
settings_view = read('settings-view.swift')
for term in ('Jump to section', 'SettingsMeetingsCopy.mutedAppsTitle'):
    if term not in settings_view:
        sys.exit(1)
if not any_text(('about-view.swift', 'about-acknowledgements.swift'), 'Open updater'):
    sys.exit(1)
if not any_text(('design-system/organisms/sidebar-view.swift', 'design-system/atoms/update-badge.swift'), 'View available update'):
    sys.exit(1)
for name in ('settings-window.swift', 'settings-section-list.swift', 'settings-view.swift', 'shortcuts-view.swift', 'shortcuts-table-layout.swift', 'models-view.swift', 'models-list-layout.swift', 'design-system/organisms/sidebar-view.swift', 'about-view.swift', 'about-acknowledgements.swift'):
    text = read(name)
    if re.search(r'\.contextMenu\s*[\{\(]', text) or re.search(r'\bNSMenu\s*\(', text):
        sys.exit(1)
    if re.search(r'\.keyboardShortcut\(\s*\.return', text):
        sys.exit(1)
sys.exit(0)
PY
report "$leg_visible" "common actions stay visible and clickable on the six boards and changed surfaces, Command-K remains the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing"

# 11. Manual and VoiceOver rows: the only allowed FAILs.
manual_file="$SCRATCH/manual.md"
if [ ! -s "$manual_file" ]; then
  say FAIL "Manual and VoiceOver rows file is missing or empty"
  exit 1
fi
while IFS= read -r line; do
  case "$line" in
    "- [x] "*) say OK "${line#- \[x\] }" ;;
    "- [ ] Manual: "*) say FAIL "Manual: ${line#- \[ \] Manual: }" ;;
    "- [ ] VoiceOver: "*) say FAIL "VoiceOver: ${line#- \[ \] VoiceOver: }" ;;
  esac
done < "$manual_file"

exit "$fail"
