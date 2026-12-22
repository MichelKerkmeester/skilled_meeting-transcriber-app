#!/usr/bin/env bash
# Item completion check for the responsive sidebar overlay.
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
PKT="specs/system/010-app-fork-improvements/109-responsive-sidebar-overlay"
SCRATCH="$PKT/scratch"
CODE_PATHS=("$SRC" "$TESTS" "$APP/native/Package.swift" "scripts/fork.sh" "$APP/design-system" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md" "$APP/fork/features.tsv")
BASE_SHA="53f4954860f1d6b9db6760776e2a5e362f7caada"

HEAD_SHA="$(git rev-parse HEAD 2>/dev/null || true)"
has_spec_trailer() {
  git log --format=%B -n 1 "$1" 2>/dev/null | grep -qx 'Spec: system/010-app-fork-improvements/109-responsive-sidebar-overlay'
}

# 1. Branch commits carry the packet trailer and a body.
leg_commits=1
[ -n "$HEAD_SHA" ] || leg_commits=0
if [ "$leg_commits" = 1 ]; then
  count="$(git log --format=%B "$BASE_SHA..HEAD" 2>/dev/null | grep -c '^Spec: system/010-app-fork-improvements/109-responsive-sidebar-overlay$' || true)"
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

# 4. Named suites exist and are registered in TEST_FILTERS.
leg_tests=1
filters="$(awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/fork.sh)"
for suite in ResponsiveSidebarTests OverlayDismissLayerTests SidebarToggleShortcutTests; do
  grep -qx "$suite" <<< "$filters" || leg_tests=0
done
[ -s "$TESTS/responsive-sidebar-tests.swift" ] || leg_tests=0
[ -s "$TESTS/window-appearance-tests.swift" ] || leg_tests=0
for term in '@Suite("Responsive sidebar")' '@Suite("Overlay dismiss layer")' 'breakpointComparesUnzoomedPoints' 'compactStartsWithRail' 'outsideInteractionClosesOverlay' 'collapseButtonClosesOverlay' 'escapeClosesOverlay' 'destinationChoiceClosesOverlay' 'leavingCompactClosesOverlay' 'wideModeMemoryAcrossCompactRoundTrip' 'detailWidthUnchangedWhileOverlayOpen' 'protectedFrameGeometry' '@Suite("Sidebar toggle shortcut")' 'shortcutConstant' 'viewMenuOwnsTheShortcut' 'toggleInRegularMode' 'toggleInCompactMode' 'hiddenSidebarIgnoresTheToggle' 'panelRow' 'shortcutsTableRowIsStable' 'textInputTakesEscapeFirst'; do
  grep -Rq "$term" "$TESTS/responsive-sidebar-tests.swift" || leg_tests=0
done
for term in 'DashboardSidebarPresentation' 'DashboardSidebarOverlay' 'TranscriberOverlayDismissLayer' 'TranscriberOverlayDismissGeometry' 'usesCompactSidebar' 'sidebarOverlayBreakpoint' 'DashboardSidebarCommand'; do
  grep -Rq "$term" "$SRC" || leg_tests=0
done
report "$leg_tests" "the three named suites exist and are registered, and the responsive sidebar components and toggle command are present"

# 5. Responsive behaviour wiring and native dropdown boundary.
leg_wiring=1
grep -q 'DashboardContentLayout' "$SRC/dashboard-root-view.swift" || leg_wiring=0
grep -q 'usesCompactSidebar' "$SRC/dashboard-root-view.swift" || leg_wiring=0
grep -q 'detailWidth' "$SRC/dashboard-root-view.swift" || leg_wiring=0
grep -q 'DashboardSidebarOverlay' "$SRC/dashboard-root-view.swift" || leg_wiring=0
grep -q 'presentation.outsideInteraction()' "$SRC/dashboard-root-view.swift" || leg_wiring=0
grep -q 'presentation.escapePressed()' "$SRC/dashboard-root-view.swift" || leg_wiring=0
grep -q 'onDestinationChosen' "$SRC/sidebar-view.swift" || leg_wiring=0
grep -q 'backgroundRaised' "$SRC/dashboard-sidebar-overlay.swift" || leg_wiring=0
grep -q 'accessibilityHidden(true)' "$SRC/dashboard-sidebar-overlay.swift" || leg_wiring=0
grep -q 'accessibilityLabel("Sidebar")' "$SRC/dashboard-sidebar-overlay.swift" || leg_wiring=0
grep -q 'reduceMotion' "$SRC/dashboard-sidebar-overlay.swift" || leg_wiring=0
grep -q 'TranscriberOverlayDismissLayer' "$SRC/dashboard-sidebar-overlay.swift" || leg_wiring=0
grep -q 'TranscriberOverlayDismissTrigger' "$SRC/overlay-dismiss-layer.swift" || leg_wiring=0
grep -q 'textInputTakesEscape' "$SRC/overlay-dismiss-layer.swift" || leg_wiring=0
grep -q 'static let shortcut = TranscriberShortcut("s", \[.control, .command\])' "$SRC/dashboard-sidebar-presentation.swift" || leg_wiring=0
grep -q 'TranscriberMotion.perform' "$SRC/dashboard-sidebar-presentation.swift" || leg_wiring=0
grep -q 'keyEquivalent: DashboardSidebarCommand.menuKeyEquivalent' "$SRC/app-delegate.swift" || leg_wiring=0
grep -q 'AppDelegate.toggleDashboardSidebar' "$SRC/app-delegate.swift" || leg_wiring=0
grep -q 'DashboardSidebarCommand.helpText' "$SRC/sidebar-view.swift" || leg_wiring=0
grep -q 'onExitCommand' "$SRC/sidebar-view.swift" || leg_wiring=0
grep -q 'sidebarPresentation: sidebarPresentation' "$SRC/recent-history-window-controller.swift" || leg_wiring=0
grep -q 'update(isHidden:' "$SRC/dashboard-root-view.swift" || leg_wiring=0
grep -q '\.environment(sidebarPresentation)' "$SRC/dashboard-root-view.swift" || leg_wiring=0
grep -q 'withAnimation(.easeInOut(duration: 0.22))' "$SRC/dashboard-root-view.swift" && leg_wiring=0
panel_sites="$(grep -c 'DashboardSidebarCommand.panelSections(dashboardSidebar)' "$SRC"/*.swift | awk -F: '{s+=$2} END {print s+0}')"
[ "$panel_sites" -ge 10 ] || leg_wiring=0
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
report "$leg_wiring" "responsive sidebar wiring, overlay accessibility and motion, the Control-Command-S menu, tooltip and panel wiring, the text input Escape guard and the native dropdown boundary hold"

# 6. Design system entries, README headings, HTML anchors and mapping ledger.
leg_ds=1
python3 - "$APP/design-system" <<'PY' || leg_ds=0
import json, os, sys
ds = sys.argv[1]
m = json.load(open(os.path.join(ds, 'components.json')))
by_name = {c['name']: c for c in m['components']}
for n in ['Sidebar', 'Sidebar overlay', 'Overlay dismiss layer']:
    if n not in by_name:
        sys.exit(1)
if by_name['Sidebar']['tier'] != 2 or by_name['Sidebar']['axes'][0]['values'] != ['inline', 'rail', 'overlay']:
    sys.exit(1)
if by_name['Sidebar overlay']['tier'] != 2 or by_name['Sidebar overlay']['axes'][0]['values'] != ['closed', 'open']:
    sys.exit(1)
if by_name['Overlay dismiss layer']['tier'] != 1 or by_name['Overlay dismiss layer']['axes'][0]['values'] != ['outsideClick', 'escape']:
    sys.exit(1)
readme = open(os.path.join(ds, 'README.md')).read()
for anchor in ['#### Sidebar\n', '#### Sidebar overlay\n', '#### Overlay dismiss layer\n', '### Responsive sidebar']:
    if anchor not in readme:
        sys.exit(1)
if readme.count('**Anatomy.**') < 3 or readme.count('**Variants and sizes.**') < 3 or readme.count('**States.**') < 3 or readme.count('**Keyboard and accessibility.**') < 3 or readme.count('**Usage.**') < 3:
    sys.exit(1)
for ref in ['shadcn/ui Sidebar', 'Untitled UI', 'React Aria', 'Radix Primitives']:
    if ref not in readme:
        sys.exit(1)
links = ['https://ui.shadcn.com/docs/components/sidebar', 'https://ui.shadcn.com/docs/components/sheet',
         'https://www.untitledui.com/react/components/sidebar-navigations',
         'https://react-spectrum.adobe.com/react-aria/useModalOverlay.html',
         'https://github.com/radix-ui/primitives/blob/main/packages/react/dismissable-layer/src/dismissable-layer.tsx']
if 'DashboardSidebarCommand' not in by_name['Sidebar']['model'] or 'Control-Command-S' not in readme:
    sys.exit(1)
html = open(os.path.join(ds, 'design-system.html')).read()
for link in links:
    if link not in readme or link not in html:
        sys.exit(1)
if 'Control-Command-S' not in html:
    sys.exit(1)
for anchor in ['id="sidebar"', 'id="sidebar-overlay"', 'id="overlay-dismiss-layer"']:
    if anchor not in html:
        sys.exit(1)
mapping = open(os.path.join(ds, 'styles/mapping.md')).read()
if 'Sidebar, as a compact overlay' not in mapping:
    sys.exit(1)
PY
report "$leg_ds" "design system registers Sidebar, Sidebar overlay and Overlay dismiss layer with the toggle command, the README entries and HTML specimens link their references and name Control-Command-S, and the mapping ledger row exists"

# 7. Docs and checkers at baseline.
leg_docs=1
[ -s "$APP/feature-catalog/app-shell/sidebar-overlay.md" ] || leg_docs=0
[ -s "$APP/manual-testing-playbook/app-shell/sidebar-overlay.md" ] || leg_docs=0
grep -q 'responsive-sidebar-overlay' "$APP/fork/features.tsv" || leg_docs=0
grep -q 'Responsive Sidebar Overlay' "$APP/changelog/v0.1.1.0.md" || leg_docs=0
grep -q 'Responsive dashboard sidebar' "$APP/ARCHITECTURE.md" || leg_docs=0
grep -q 'MUE-281' "$APP/manual-testing-playbook/app-shell/sidebar-overlay.md" || leg_docs=0
grep -q 'Responsive sidebar overlay' "$APP/feature-catalog/feature-catalog.md" || leg_docs=0
for doc in "$APP/feature-catalog/app-shell/sidebar-overlay.md" "$APP/feature-catalog/app-shell/sidebar.md" "$APP/feature-catalog/app-shell/app-menus.md" "$APP/manual-testing-playbook/app-shell/sidebar-overlay.md" "$APP/manual-testing-playbook/app-shell/sidebar.md" "$APP/changelog/v0.1.1.0.md" "$APP/ARCHITECTURE.md"; do
  grep -q 'Control-Command-S' "$doc" || leg_docs=0
done
for doc in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json graph-metadata.json goal.md decision.md scripts/done-check.sh scripts/check_set.py research/research.md; do
  [ -s "$PKT/$doc" ] || leg_docs=0
done
python3 -c 'import json,sys; json.load(open(sys.argv[1])); json.load(open(sys.argv[2]))' "$PKT/description.json" "$PKT/graph-metadata.json" || leg_docs=0
cat_out="$(python3 -I "$APP/fork/conversion/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/fork/features.tsv" 2>&1 || true)"
echo "$cat_out" | grep -Eq 'entries=281 anchors=1118 violations=1$' || leg_docs=0
play_out="$(python3 -I "$APP/fork/conversion/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 || true)"
echo "$play_out" | grep -Eq 'scenarios=281 entries=281 violations=0$' || leg_docs=0
conv_out="$(python3 -I "$APP/fork/conversion/convention_check.py" "$APP" 2>&1 || true)"
echo "$conv_out" | grep -q '^violations=0$' || leg_docs=0
img_out="$(python3 -I "$APP/fork/conversion/check_readme_images.py" --root . 2>&1 || true)"
echo "$img_out" | grep -q '^RESULT: PASS$' || leg_docs=0
report "$leg_docs" "packet docs exist and the catalog, playbook, convention and README image checkers keep their baselines at the final tree"

# 8. Render log bound to the code, new compact renders and check set passes with plain python3.
leg_render=1
RENDER_LOG="$SCRATCH/render.log"
log_binds "$RENDER_LOG" || leg_render=0
grep -Eq 'SCREENSHOT-RENDER wrote 217 pictures' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q '^render exit=0$' "$RENDER_LOG" 2>/dev/null || leg_render=0
[ -s "$APP/assets/screenshots/screens/dark/01s-sidebar-compact-rail-600.png" ] || leg_render=0
[ -s "$APP/assets/screenshots/screens/dark/01t-sidebar-compact-overlay-600.png" ] || leg_render=0
grep -q '01s-sidebar-compact-rail-600' "$APP/assets/screenshots/screens/index.md" || leg_render=0
grep -q '01t-sidebar-compact-overlay-600' "$APP/assets/screenshots/screens/index.md" || leg_render=0
grep -q '01s-sidebar-compact-rail-600' "$APP/assets/screenshots/screens/contact-sheet.html" || leg_render=0
grep -q '01t-sidebar-compact-overlay-600' "$APP/assets/screenshots/screens/contact-sheet.html" || leg_render=0
check_out="$(python3 "$PKT/scripts/check_set.py" "$APP/assets/screenshots" 2>&1 || true)"
echo "$check_out" | tee "$SCRATCH/check-set.log" | grep -q '^RESULT: PASS$' || leg_render=0
[ -s "$APP/assets/screenshots/screens/index.md" ] && [ -s "$APP/assets/screenshots/components/index.md" ] && [ -s "$APP/assets/screenshots/screens/contact-sheet.html" ] || leg_render=0
report "$leg_render" "render log is bound, the two 600 point compact renders are indexed and the full screenshot set passes check_set.py with plain python3"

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
