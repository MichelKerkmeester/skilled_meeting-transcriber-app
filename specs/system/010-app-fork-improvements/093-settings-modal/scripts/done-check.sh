#!/usr/bin/env bash
# Item completion check for the Settings window: Settings, Models, Shortcuts
# and About in one separate window with a toolbar of tabs and one search, one
# route for every caller, the sidebar's Settings row and the toolbar tab list
# in the design system. Code, test, doc and render legs read the code commit
# that carries the packet Spec trailer, not the working tree. Every build and
# gate log must carry a head line whose app tree matches HEAD, so a log cannot
# be invented or reused from another tree. Read-only and fast: no builds, no
# test suites and no network. The manual and VoiceOver rows stay FAIL until the
# operator ticks them in scratch/manual.md.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }

fail=0
say() {
  echo "$1 $2"
  [ "$1" = "FAIL" ] && fail=1
}
report() {
  if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi
}

PKT="specs/system/010-app-fork-improvements/093-settings-modal"
SCRATCH="$PKT/scratch"
BASE_COMMIT="418aa70b"
MIN_TESTS=2928
RENDER_COUNT=203
SRC="app/muesli-native/sources/muesli-native-app"
CORE="app/muesli-native/sources/muesli-core"
TESTS="app/muesli-native/tests/muesli-tests"
WINDOW="$SRC/settings-window.swift"
TABS="$SRC/muesli-toolbar-tabs.swift"
LIST="$SRC/settings-section-list.swift"
CONTROLLER="$SRC/muesli-controller.swift"
SIDEBAR="$SRC/sidebar-view.swift"
ORDER="$SRC/sidebar-order.swift"
NEW_TESTS="$TESTS/settings-window-tests.swift"
RENDER_TESTS="$TESTS/screenshot-reference-render-tests.swift"

# Reads a file from a commit, or nothing.
blob() { git show "$1:$2" 2>/dev/null; }
# A here-string, not a pipe: grep -q exits early and pipefail would read the
# writer's SIGPIPE as a miss.
has() { grep -Fq -- "$3" <<< "$(blob "$1" "$2")"; }

# 0. Code commit: the feature commit with the packet Spec trailer on this branch.
CODE="$(git log HEAD --format=%H --grep='^Spec: system/010-app-fork-improvements/093-settings-modal$' \
  --grep='^feat(app): ' --all-match -n 1 2>/dev/null | sed -n '1p')"
if [ -n "$CODE" ] && git merge-base --is-ancestor "$BASE_COMMIT" "$CODE" 2>/dev/null; then
  say OK "code commit ${CODE:0:8} carries the packet Spec trailer and builds on $BASE_COMMIT"
else
  CODE=""
  say FAIL "no feat(app) commit on this branch carries the packet Spec trailer"
fi

# 1. The window, its tabs and the shared tab list in code.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in "enum SettingsTab: String, CaseIterable, Identifiable {" "struct SettingsWindowStore {" \
              'static let preferenceKey = "settings.window.tab.v1"' "static let baseSize = CGSize(width: 940, height: 640)" \
              "struct SettingsWindowSearch: Equatable {" "struct SettingsWindowContent: View {" \
              "final class SettingsPanelWindow: NSWindow {" "final class SettingsWindowController: NSObject, NSWindowDelegate {" \
              "MuesliToolbarTabs(tabs: tabs, selection: tabSelection" "onEmptyEscape: onClose"; do
    has "$CODE" "$WINDOW" "$want" || leg=0
  done
  for want in "struct MuesliToolbarTabs<ID: Hashable>: View {" "struct MuesliToolbarTabButton<ID: Hashable>: View {" \
              "enum MuesliToolbarTabsKeys {" ".onKeyPress(.leftArrow)" ".onKeyPress(.home)"; do
    has "$CODE" "$TABS" "$want" || leg=0
  done
fi
report "$leg" "the Settings window, its eight tabs, last tab store, 940 by 640 size, search, content and controller, and the shared tab list with its keys are in the code commit"

# 2. Window behaviour: Escape through the responder chain, dimmed buttons, zoom, no native menu,
# and the main window keeps its page.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  window="$(blob "$CODE" "$WINDOW")"
  for want in "override func cancelOperation(_ sender: Any?) {" "standardWindowButton(.miniaturizeButton)?.isEnabled = false" \
              "standardWindowButton(.zoomButton)?.isEnabled = false" "MuesliZoom.didChangeNotification" \
              "styleMask: [.titled, .closable, .fullSizeContentView]"; do
    grep -Fq -- "$want" <<< "$window" || leg=0
  done
  for f in "$WINDOW" "$TABS" "$LIST"; do
    grep -Eq '(^|[^A-Za-z])(Menu \{|Picker\(|NSMenu|NSPopUpButton)|\.contextMenu' <<< "$(blob "$CODE" "$f")" && leg=0
    grep -Eq 'Color\(red:|Color\(hex:|#[0-9A-Fa-f]{6}|NSColor\(' <<< "$(blob "$CODE" "$f")" && leg=0
  done
  # The base page layout had a native section menu; the code commit has none.
  has "$BASE_COMMIT" "$LIST" "private var sectionMenu: some View {" || leg=0
  has "$CODE" "$LIST" "private var sectionMenu: some View {" && leg=0
  for want in "if SettingsTab.opens(tab) {" "func openSettings(_ destination: SettingsDestination? = nil, anchor: String? = nil, source: String? = nil) {" \
              "guard hasStarted else { return }"; do
    has "$CODE" "$CONTROLLER" "$want" || leg=0
  done
fi
report "$leg" "Escape closes through the responder chain, minimize and zoom are dimmed, the window follows the zoom, no native menu or raw colour is added, the section menu is gone and moved pages never change the main window's page"

# 3. One route for every caller, the sidebar row and the inspection selector.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" "$LIST" "appState.settingsWindowPresenter?()" || leg=0
  has "$CODE" "$SRC/meeting-chat-view.swift" 'controller.openSettings(.pane(.meetings), anchor: SettingsSearchIndex.anchor("Meeting summaries"), source: "Chat")' || leg=0
  has "$CODE" "$SRC/people-view.swift" 'controller.openSettings(.pane(.meetings), source: "People")' || leg=0
  has "$CODE" "$SRC/meeting-detail-view.swift" "controller.openSettings(.pane(.meetings)" || leg=0
  has "$CODE" "$SRC/dashboard-icloud-sync-button.swift" "controller.openSettings(.pane(.general)" || leg=0
  has "$CODE" "$SRC/time-turner-view.swift" "controller.openSettings(.pane(.experimental)" || leg=0
  has "$CODE" "$SRC/status-bar-controller.swift" "controller.openSettings(.pane(.experimental)" || leg=0
  for f in "$SRC/meeting-chat-view.swift" "$SRC/people-view.swift" "$SRC/dashboard-icloud-sync-button.swift" "$SRC/time-turner-view.swift"; do
    grep -Fq "selectedTab = .settings" <<< "$(blob "$CODE" "$f")" && leg=0
  done
  has "$CODE" "$ORDER" "static let footer: [DashboardTab] = [.meetingChat, .settings]" || leg=0
  has "$CODE" "$SIDEBAR" "private var settingsFootItem: some View {" || leg=0
  has "$CODE" "$SIDEBAR" "private var settingsUpdateCTA: UpdateCTA? { pendingUpdateCTA ?? modelsUpdateCTA }" || leg=0
  has "$CODE" "$CORE/ui-inspection.swift" 'case "settings", "preferences": return .settings' || leg=0
  has "$CODE" "$SRC/ui-inspection-server.swift" "case .settings: return NSApp.windows.first" || leg=0
fi
report "$leg" "every caller goes through openSettings, the sidebar keeps Chat and one Settings row with the merged badge, and muesli-cli ui reads the settings window"

# 4. Named tests, registered in the gate filters.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in '@Suite("Settings window tabs")' '@Suite("Settings window routing")' '@Suite("Settings window search")' \
              '@Suite("Toolbar tabs keyboard")' "func tabOrder" "func destinationTabs" "func movedPages" "func lastTabStore" \
              "func deepLink" "func updateBadgeRoute" "func escapeLayers" "func title" "func zoomedSize" "func customControlsOnly" \
              "func emptyQuery" "func settingsHits" "func shortcutHits" "func arrows" "func targets" \
              "func findTarget" "func resultInset"; do
    has "$CODE" "$NEW_TESTS" "$want" || leg=0
  done
  filters="$(blob "$CODE" scripts/fork.sh | awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/ /,"");print}')"
  for suite in SettingsWindowTabsTests SettingsWindowRoutingTests SettingsWindowSearchTests MuesliToolbarTabsKeysTests \
               SettingsSectionListTests SidebarSectionTests SidebarShortcutTests ComputerUseSettingsTests UIInspectionTests; do
    grep -qx "$suite" <<< "$filters" || leg=0
  done
fi
report "$leg" "the four new suites hold the named tab, route, Escape, title, zoom, search and key tests and sit in TEST_FILTERS with the sidebar, settings, permission and inspection suites"

# 5. Design system.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/design-system/README.md "### Settings window and toolbar tabs" || leg=0
  has "$CODE" app/design-system/README.md "Untitled UI's Tabs in its" || leg=0
  has "$CODE" app/design-system/muesli-design-system.html '<h3 id="settings-window">Settings Window and Toolbar Tabs</h3>' || leg=0
  has "$CODE" app/design-system/styles/mapping.md "Settings window, as toolbar tabs" || leg=0
  # The additions add no color: the role map is unchanged from the base.
  [ "$(blob "$BASE_COMMIT" app/design-system/styles/mapping.md | sed -n '/role-map:start/,/role-map:end/p')" \
    = "$(blob "$CODE" app/design-system/styles/mapping.md | sed -n '/role-map:start/,/role-map:end/p')" ] || leg=0
fi
report "$leg" "design system documents the Settings window and toolbar tabs in README, HTML and mapping with the reference named and no new color role"

# 6. Docs aligned.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/feature-catalog/app-shell/settings-window.md "Origin: fork-changed (settings-modal)" || leg=0
  has "$CODE" app/feature-catalog/app-shell/settings-window.md "Every caller opens the window through one route" || leg=0
  has "$CODE" app/feature-catalog/app-shell/sidebar.md 'One "Settings" row sits at the foot of the column' || leg=0
  has "$CODE" app/feature-catalog/feature-catalog.md "| \`settings-modal\` | [Settings window and panes](app-shell/settings-window.md) | fork-changed |" || leg=0
  has "$CODE" app/manual-testing-playbook/app-shell/settings-window.md "Command-comma opens the Settings window over the main window" || leg=0
  has "$CODE" app/changelog/v0.1.1.0.md "## Settings Window" || leg=0
  has "$CODE" app/ARCHITECTURE.md "SettingsWindowController" || leg=0
  has "$CODE" README.md "Settings opens in its own window" || leg=0
  grep -qx $'settings-modal\t-\tfeature' <<< "$(blob "$CODE" app/fork/features.tsv)" || leg=0
fi
report "$leg" "catalog, playbook, changelog, architecture, README and features list describe the Settings window"

# 7. Checkers at HEAD keep their baselines.
leg=1
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
git archive HEAD app README.md | tar -x -C "$tmp" 2>/dev/null || leg=0
cat_out="$(python3 -I -B "$tmp/app/fork/conversion/check_catalog_anchors.py" --catalog "$tmp/app/feature-catalog" \
  --root "$tmp/app" --features "$tmp/app/fork/features.tsv" 2>&1 | tail -1)"
play_out="$(python3 -I -B "$tmp/app/fork/conversion/check_playbook_scenarios.py" --playbook "$tmp/app/manual-testing-playbook" \
  --catalog "$tmp/app/feature-catalog" 2>&1 | tail -1)"
conv_out="$(python3 -I -B "$tmp/app/fork/conversion/convention_check.py" "$tmp/app" 2>&1 | tail -1)"
img_out="$(python3 -I -B app/fork/conversion/check_readme_images.py --root . 2>&1 | tail -1)"
# The base carries one catalog finding, the agent-terminal feature row, and no other.
[[ "$cat_out" =~ violations=1$ ]] || leg=0
[[ "$play_out" == "scenarios=277 entries=277 violations=0" ]] || leg=0
[[ "$conv_out" == "violations=0" ]] || leg=0
[[ "$img_out" == "RESULT: PASS" ]] || leg=0
report "$leg" "checkers keep their baselines: catalog [$cat_out], playbook [$play_out], convention [$conv_out], README images [$img_out]"

# Log binding: a log is bound when its head line names a commit whose app tree and
# gate filters equal HEAD's.
bound() {
  local log="$1" sha
  [ -s "$log" ] || return 1
  sha="$(sed -n '1s/^head=\([0-9a-f]\{40\}\)$/\1/p' "$log")"
  [ -n "$sha" ] && git cat-file -e "${sha}^{commit}" 2>/dev/null || return 1
  git merge-base --is-ancestor "$sha" HEAD 2>/dev/null || return 1
  git diff --quiet "$sha" HEAD -- app/muesli-native scripts/fork.sh 2>/dev/null
}

# 8. Build log.
leg=0
if bound "$SCRATCH/build.log" && grep -q '^ok    .*Skilled Transcriber.app: signature' "$SCRATCH/build.log" \
   && grep -q '^build exit=0' "$SCRATCH/build.log"; then
  leg=1
fi
report "$leg" "scratch/build.log is bound to HEAD's app tree, prints the fork.sh ok line and build exit=0"

# 9. Two gate logs.
for n in 1 2; do
  leg=0
  count=""
  log="$SCRATCH/gate$n.log"
  if bound "$log" && grep -q '^gate exit=0' "$log"; then
    line="$(grep -oE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" | tail -1)"
    count="$(sed -E 's/Test run with ([0-9]+) tests.*/\1/' <<< "$line")"
    if [[ "$count" =~ ^[0-9]+$ ]] && [ "$count" -ge "$MIN_TESTS" ] \
       && ! grep -qE 'Test run with [0-9]+ tests? in [0-9]+ suites? failed|issue[s]? recorded' "$log" \
       && grep -q 'Suite "Settings window tabs" passed' "$log" \
       && grep -q 'Suite "Settings window routing" passed' "$log" \
       && grep -q 'Suite "Settings window search" passed' "$log" \
       && grep -q 'Suite "Toolbar tabs keyboard" passed' "$log" \
       && grep -q 'Suite "Sidebar sections" passed' "$log"; then
      leg=1
    fi
  fi
  report "$leg" "scratch/gate$n.log is bound to HEAD's app tree, passes with ${count:-no} tests at or above $MIN_TESTS and runs the four new suites and the sidebar suite"
done

# 10. Render pages: the settings window pictures at HEAD, indexed, on the contact sheet, nonblank,
# and drawn under a synthetic home with the index Head naming the code commit.
leg=1
shots="26-settings-general 26d-settings-search-floating 26f-settings-search-shortcuts 26e-settings-window-zoom 31-models-dictation 22-shortcuts 23-about 23e-sidebar-settings-update 23f-settings-window-about-update"
for s in $shots; do
  git cat-file -e "HEAD:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null || leg=0
  has HEAD app/assets/screenshots/screens/index.md "| $s |" || leg=0
  has HEAD app/assets/screenshots/screens/contact-sheet.html "dark/$s.png" || leg=0
done
[ -n "$CODE" ] && has HEAD app/assets/screenshots/screens/index.md "Head: $CODE" || leg=0
# The four window pictures are new, and the narrow page pictures the window retired are gone.
for s in 26e-settings-window-zoom 26f-settings-search-shortcuts 23e-sidebar-settings-update 23f-settings-window-about-update; do
  git cat-file -e "$BASE_COMMIT:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null && leg=0
done
for s in 26b-settings-general-narrow 26c-settings-general-minimum 28b-settings-meetings-narrow 31d-models-narrow 31f-models-minimum 31j-models-row-chips-narrow; do
  git cat-file -e "HEAD:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null && leg=0
done
if [ -s "$SCRATCH/render.log" ]; then
  grep -q "SCREENSHOT-RENDER wrote $RENDER_COUNT pictures" "$SCRATCH/render.log" || leg=0
  [ -n "$CODE" ] && grep -q "^head: $CODE" "$SCRATCH/render.log" || leg=0
else
  leg=0
fi
has HEAD "$RENDER_TESTS" 'CFFIXED_USER_HOME' || leg=0
python3 - "$tmp/app/assets/screenshots" <<'PY' || leg=0
import re, sys
from pathlib import Path
try:
    from PIL import Image, ImageStat
except Exception:
    sys.exit(0)
root = Path(sys.argv[1])
pngs = {p.relative_to(root).as_posix() for p in root.rglob("*.png")}
linked = set()
for index in root.rglob("index.md"):
    for target in re.findall(r"\]\(\./([^)]+\.png)\)", index.read_text()):
        linked.add((index.parent.relative_to(root) / target).as_posix())
blank = [p for p in pngs if ImageStat.Stat(Image.open(root / p).convert("L")).var[0] < 20.0]
sys.exit(0 if pngs and pngs == linked and not blank else 1)
PY
report "$leg" "settings window renders and the four new ones are committed, indexed, on the contact sheet, nonblank, new against the base, the retired narrow ones gone, and drawn in one $RENDER_COUNT-picture run at the code commit"

# 11. Packet docs.
leg=1
for f in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json \
         graph-metadata.json goal.md decision.md research/research.md; do
  [ -s "$PKT/$f" ] || leg=0
done
[ -d "$PKT/research/references" ] && leg=0
grep -Eq '\.(jpe?g|webp)$' <<< "$(git ls-files "$PKT")" && leg=0
report "$leg" "packet docs are present and no third-party reference image is tracked"

# 12. Manual checks in the running app, the operator's after an install.
manual="$SCRATCH/manual.md"
row() {
  if [ -s "$manual" ] && grep -Fq -- "- [x] $1" "$manual"; then
    say OK "$2"
  else
    say FAIL "$2 (operator: tick '$1' in scratch/manual.md after checking the installed app)"
  fi
}
row "manual: settings window" "manual: Command-comma opens the separate Settings window over the main window, which keeps its page, with the eight tabs and the search, minimize and zoom dimmed, and the window follows a zoom step"
row "manual: settings keys" "manual: Escape and Command-W close the window, it reopens on the last tab, Left and Right move between tabs, and Escape while the shortcut recorder records cancels the recording without closing"
row "manual: settings search" "manual: Command-F in the window focuses the toolbar search without raising the main window, typing shows counts on the tabs and lists settings then shortcuts with their key caps, Return opens the first hit, and Escape clears before it closes"
row "manual: sidebar settings row" "manual: the sidebar shows Chat, Terminal and one Settings row at the foot, the row opens the window, carries Update when an update waits and opens that tab, and Chat's Connect a provider opens Meetings at Meeting summaries"
row "VoiceOver: settings tabs" "VoiceOver: the toolbar reads Settings tabs, each tab its name, place and badge with the selected one marked, and the Settings row reads its name and hint"
echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
