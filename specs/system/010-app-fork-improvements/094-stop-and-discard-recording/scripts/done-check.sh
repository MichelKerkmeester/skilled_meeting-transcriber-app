#!/usr/bin/env bash
# Item completion check for the custom Menu panel family and date field (094 Step B).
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
PKT="specs/system/010-app-fork-improvements/094-stop-and-discard-recording"
SCRATCH="$PKT/scratch"
CODE_PATHS=("$SRC" "$TESTS" "$APP/native/Package.swift" "scripts/fork.sh" "$APP/design-system" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md" "$APP/fork/features.tsv")

HEAD_SHA="$(git rev-parse HEAD 2>/dev/null || true)"
has_spec_trailer() {
  git log --format=%B -n 1 "$1" 2>/dev/null | grep -qx 'Spec: system/010-app-fork-improvements/094-stop-and-discard-recording'
}

# 1. Branch commits carry the packet trailer.
leg_commits=1
[ -n "$HEAD_SHA" ] || leg_commits=0
if [ "$leg_commits" = 1 ]; then
  count="$(git log --format=%B origin/q087..HEAD 2>/dev/null | grep -c '^Spec: system/010-app-fork-improvements/094-stop-and-discard-recording$' || true)"
  [ "${count:-0}" -ge 15 ] || leg_commits=0
fi
report "$leg_commits" "branch carries at least 15 commits with the packet Spec trailer"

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

# 4. Named suites exist and are registered in TEST_FILTERS.
leg_tests=1
filters="$(awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/fork.sh)"
for suite in MenuPanelV2Tests MenuPanelTriggerTests MenuContextV2Tests StatusPanelMenuTests NotificationChevronMenuTests SettingsDefinitionOrderTests ExportFormatTests DateFieldCalendarTests FolderSectionsTests ActionCopyOrderTests NativeDropdownGuardTests; do
  grep -qx "$suite" <<< "$filters" || leg_tests=0
done
for f in menu-panel-v2-tests.swift menu-panel-trigger-tests.swift menu-context-v2-tests.swift status-panel-menu-tests.swift notification-chevron-menu-tests.swift settings-definition-order-tests.swift export-format-tests.swift date-field-calendar-tests.swift folder-sections-tests.swift action-copy-order-tests.swift native-dropdown-guard-tests.swift; do
  [ -s "$TESTS/$f" ] || leg_tests=0
done
for term in 'TranscriberMenuPanelHost' 'TranscriberPopUpButton' 'TranscriberCalendarLogic' 'TranscriberDateField' 'TranscriberFolderSections'; do
  grep -Rq "$term" "$SRC" || leg_tests=0
done
report "$leg_tests" "the eleven named suites exist and are registered, and the new shared components are present"

# 5. Native dropdown guard final state: only menu bar NSMenu and content popovers remain.
leg_guard=1
python3 - "$SRC" <<'PY' || leg_guard=0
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
report "$leg_guard" "native dropdown guard holds: only the menu bar NSMenus and the recorded content popovers remain"

# 6. Narrow header uses the Actions button and no removed header menus.
leg_header=1
grep -q 'meeting.actions.button' "$SRC/meeting-detail-view.swift" || leg_header=0
if grep -q 'compactMoreActionsMenu\|exportMenu(for:\|resumeRecordingButton' "$SRC/meeting-detail-view.swift"; then leg_header=0; fi
report "$leg_header" "narrow meeting header shows the Actions Command-K button and the old narrow menus are gone"

# 7. Design system entries, README headings, HTML anchors and mapping ledger.
leg_ds=1
python3 - "$APP/design-system" <<'PY' || leg_ds=0
import json, os, re, sys
ds = sys.argv[1]
m = json.load(open(os.path.join(ds, 'components.json')))
names = {c['name'] for c in m['components']}
for n in ['Menu panel', 'Pop-up button', 'Pull-down button', 'Date field', 'Calendar']:
    if n not in names:
        sys.exit(1)
readme = open(os.path.join(ds, 'README.md')).read()
for anchor in ['#### Menu panel', '#### Pop-up button', '#### Pull-down button', '#### Date field', '#### Calendar']:
    if anchor not in readme:
        sys.exit(1)
for heading in ['**Anatomy.**', '**Variants and sizes.**', '**States.**', '**Keyboard and accessibility.**', '**Usage.**']:
    if readme.count(heading) < 5:
        sys.exit(1)
if 'Native switches, pickers and menus keep system rendering' in readme:
    sys.exit(1)
if '### Menus' not in readme:
    sys.exit(1)
html = open(os.path.join(ds, 'design-system.html')).read()
for anchor in ['id="menu-panel"', 'id="pop-up-button"', 'id="pull-down-button"', 'id="date-field"', 'id="calendar"', 'id="status-panel"']:
    if anchor not in html:
        sys.exit(1)
if '<h3>Status Bar Menu</h3>' in html:
    sys.exit(1)
mapping = open(os.path.join(ds, 'styles/mapping.md')).read()
if 'Floating menus and the action panel' not in mapping:
    sys.exit(1)
PY
report "$leg_ds" "design system registers the five components, the README entries and Menus subsection exist, the HTML anchors and Status bar panel section exist and the mapping shadow row is corrected"

# 8. Docs and checkers at baseline.
leg_docs=1
[ -s "$APP/feature-catalog/app-shell/custom-menu-panel.md" ] || leg_docs=0
[ -s "$APP/manual-testing-playbook/app-shell/custom-menu-panel.md" ] || leg_docs=0
grep -q 'custom-menu-panel' "$APP/fork/features.tsv" || leg_docs=0
grep -q 'Custom Menu Panel' "$APP/changelog/v0.1.1.0.md" || leg_docs=0
grep -q 'Custom menus and date fields' "$APP/ARCHITECTURE.md" || leg_docs=0
grep -q 'MUE-280' "$APP/manual-testing-playbook/app-shell/custom-menu-panel.md" || leg_docs=0
cat_out="$(python3 -I "$APP/fork/conversion/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/fork/features.tsv" 2>&1 || true)"
echo "$cat_out" | grep -Eq 'entries=[0-9]+ anchors=[0-9]+ violations=1$' || leg_docs=0
play_out="$(python3 -I "$APP/fork/conversion/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 || true)"
echo "$play_out" | grep -Eq 'scenarios=280 entries=280 violations=0$' || leg_docs=0
conv_out="$(python3 -I "$APP/fork/conversion/convention_check.py" "$APP" 2>&1 || true)"
echo "$conv_out" | grep -q '^violations=0$' || leg_docs=0
img_out="$(python3 -I "$APP/fork/conversion/check_readme_images.py" --root . 2>&1 || true)"
echo "$img_out" | grep -q '^RESULT: PASS$' || leg_docs=0
report "$leg_docs" "catalog, playbook, convention and README image checkers keep their baselines at the final tree"

# 9. Render log bound to the code, check set passes with plain python3.
leg_render=1
RENDER_LOG="$SCRATCH/render.log"
log_binds "$RENDER_LOG" || leg_render=0
grep -Eq 'SCREENSHOT-RENDER wrote [0-9]+ pictures' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q '^render exit=0$' "$RENDER_LOG" 2>/dev/null || leg_render=0
check_out="$(python3 "$PKT/scripts/check_set.py" "$APP/assets/screenshots" 2>&1 || true)"
echo "$check_out" | tee "$SCRATCH/check-set.log" | grep -q '^RESULT: PASS$' || leg_render=0
[ -s "$APP/assets/screenshots/screens/index.md" ] && [ -s "$APP/assets/screenshots/components/index.md" ] && [ -s "$APP/assets/screenshots/screens/contact-sheet.html" ] || leg_render=0
report "$leg_render" "render log is bound and the full screenshot set passes check_set.py with plain python3"

# 10. Manual and VoiceOver rows: the only allowed FAILs.
manual_file="$SCRATCH/manual.md"
while IFS= read -r line; do
  case "$line" in
    "- [x] "*) say OK "${line#- \[x\] }" ;;
    "- [ ] Manual: "*) say FAIL "Manual: ${line#- \[ \] Manual: }" ;;
    "- [ ] VoiceOver: "*) say FAIL "VoiceOver: ${line#- \[ \] VoiceOver: }" ;;
  esac
done < "$manual_file"

exit "$fail"
