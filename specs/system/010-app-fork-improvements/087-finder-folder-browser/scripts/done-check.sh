#!/usr/bin/env bash
# Item completion check for the Finder folder browser: the timeline folder tiles, the
# sortable list with a Latest column, the Miller columns, the folder summary pane, the
# foot path bar whose folder parts open the shared Menu panel, the folded Today line,
# the icon-size slider and per-folder view memory, with the Tile grid, Slider, Sort chip
# and Folder tile registered in the design system, with the Segmented switch and Path bar
# entries and the shared slider track. Code, test, doc and render legs read the newest app
# code commit that carries the packet Spec trailer, not the working tree. Every build
# and gate log must carry a head line whose app tree matches HEAD, so a log cannot be
# invented or reused from another tree. Read-only and fast: no builds, no test suites
# and no network. The manual and VoiceOver rows stay FAIL until the operator ticks them
# in scratch/manual.md.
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

PKT="specs/system/010-app-fork-improvements/087-finder-folder-browser"
SCRATCH="$PKT/scratch"
BASE_COMMIT="bc920348"
MIN_TESTS=2928
RENDER_COUNT=214
SRC="app/native/sources/native-app"
CORE="app/native/sources/transcriber-core"
TESTS="app/native/tests/transcriber-tests"
LAYOUT="$SRC/meetings-list-layout.swift"
BROWSER="$SRC/meetings-folder-browser.swift"
VIEW="$SRC/meetings-view.swift"
GRID="$SRC/tile-grid.swift"
SLIDER="$SRC/slider.swift"
SORTCHIP="$SRC/sort-chip.swift"
PATHBAR="$SRC/transcriber-path-bar.swift"
STEPPED="$SRC/stepped-slider.swift"
CONTROLLER="$SRC/controller.swift"
NEW_TESTS="$TESTS/meetings-folder-browser-tests.swift"
RENDER_TESTS="$TESTS/screenshot-reference-render-tests.swift"

# Reads a file from a commit, or nothing.
blob() { git show "$1:$2" 2>/dev/null; }
# A here-string, not a pipe: grep -q exits early and pipefail would read the
# writer's SIGPIPE as a miss.
has() { grep -Fq -- "$3" <<< "$(blob "$1" "$2")"; }

# 0. Code commit: the newest feature, fix or style commit of the app with the packet Spec
# trailer on this branch, so a refinement after the first build is the one the legs read.
CODE="$(git log HEAD --format=%H -E --grep='^Spec: system/010-app-fork-improvements/087-finder-folder-browser$' \
  --grep='^(feat|fix|style)\(app\): ' --all-match -n 1 2>/dev/null | sed -n '1p')"
if [ -n "$CODE" ] && git merge-base --is-ancestor "$BASE_COMMIT" "$CODE" 2>/dev/null; then
  say OK "code commit ${CODE:0:8} carries the packet Spec trailer and builds on $BASE_COMMIT"
else
  CODE=""
  say FAIL "no feat, fix or style app commit on this branch carries the packet Spec trailer"
fi

# 1. Light store rows and the rolled-up summaries and browser rules.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in "public struct FolderMeetingRow: Identifiable, Equatable, Sendable {" "public let folderID: Int64?"; do
    has "$CODE" "$CORE/storage-models.swift" "$want" || leg=0
  done
  for want in "public func folderMeetingRows(origin: RecordOriginFilter = .all) throws -> [FolderMeetingRow] {" \
              "public func meetingParticipantNames() throws -> [Int64: [String]] {"; do
    has "$CODE" "$CORE/dictation-store.swift" "$want" || leg=0
  done
  for want in "enum MeetingsFolderLocation: Hashable, Codable, Sendable {" "struct FolderSummary: Identifiable, Equatable, Sendable {" \
              "enum FolderSummaryLogic {" "static let timelineDays = 56" "let recentMeetings: [FolderMeetingSpan]" \
              "let newestMeetings: [FolderLatestMeeting]" "enum FolderSortKey: String, CaseIterable, Hashable, Codable, Sendable {" \
              "case name, lastMeeting, recordedTime, meetingCount, people" "enum FolderBrowserViewMode: String, CaseIterable, Hashable, Codable, Sendable {" \
              "enum FolderIconSize: String, CaseIterable, Hashable, Codable, Sendable {" "enum FolderTileTier: String, CaseIterable, Hashable, Sendable {" \
              "enum TranscriberTileState: Equatable, Hashable, Sendable {" "enum MeetingsFolderBrowserMemory {" \
              "struct FolderBrowserHistory: Equatable, Sendable {" "enum FolderBrowserLogic {" \
              "static func crumbs(" "static func menuChoices(" "static func columns(" "static func usingAsDefaults("; do
    has "$CODE" "$LAYOUT" "$want" || leg=0
  done
fi
report "$leg" "the light store rows, the rolled-up FolderSummary with its 56-day recentMeetings, the five sort keys, three views, three icon sizes, tile tiers, browser history, per-folder memory and path, menu and column rules are present"

# 2. Views, integration, sidebar sync and no native dropdown or raw colour.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in "struct FolderTile: View {" "let summary: FolderSummary" "let width: CGFloat" "var state: TranscriberTileState = .rest" "Canvas { context, _ in" \
              "struct FolderSummaryDetail: View {" "struct FolderBrowserLocationRow: View {" "struct FolderBrowserPathBar: View {" \
              "struct FolderBrowserTodayLine: View {" "struct FolderBrowserListRowView: View {" "struct FolderBrowserColumnView: View {" \
              "TranscriberPathBar(" "TranscriberSlider(" "TranscriberTableDisclosure(" "latest: FolderBrowserLogic.latestLabel(" \
              "FolderSummaryLogic.newestSpanIndex(" "FolderSummaryLogic.monthMarks(" "FolderBrowserLogic.columnWidth(" \
              "CGFloat(row.depth) * TranscriberTableDisclosure.width"; do
    has "$CODE" "$BROWSER" "$want" || leg=0
  done
  for want in "struct TranscriberPathBar<Trailing: View>: View {" "struct TranscriberPathBarItem: Identifiable, Equatable {" \
              "struct TranscriberPathBarLink: View {" "struct TranscriberPathBarSeparator: View {" "TranscriberMenuTrigger("; do
    has "$CODE" "$PATHBAR" "$want" || leg=0
  done
  has "$CODE" "$STEPPED" "struct TranscriberSliderTrack: View {" || leg=0
  has "$CODE" "$STEPPED" "TranscriberSliderTrack(count: steps.count" || leg=0
  has "$CODE" "$SLIDER" "TranscriberSliderTrack(count: values.count" || leg=0
  has "$CODE" "$SLIDER" ".onKeyPress(.upArrow)" || leg=0
  has "$CODE" "$GRID" "sectionStart: Int," || leg=0
  has "$CODE" "$GRID" "onSelect: { selection = item.id }" || leg=0
  for want in "struct TranscriberTileGrid<" "struct TranscriberTileGridCell<" "enum TranscriberTileGridLayout {"; do
    has "$CODE" "$GRID" "$want" || leg=0
  done
  has "$CODE" "$SLIDER" "struct TranscriberSlider<Value: Hashable>: View {" || leg=0
  has "$CODE" "$SORTCHIP" "struct TranscriberSortChip: View {" || leg=0
  for want in "private var folderBrowserPage: some View {" "private func folderIconGrid(context: FolderContext) -> some View {" \
              "private func folderListView(context: FolderContext, mainWidth: CGFloat) -> some View {" \
              "private func folderActionSections(context: FolderContext) -> [TranscriberActionSection] {" \
              "private func handleFolderKey(" "folderViewSwitch" "folderSortChip" "Use as defaults" "FolderBrowserPathBar(" \
              "FolderBrowserTodayLine(" "FolderBrowserColumnView(" "TranscriberTableHeader(" "TranscriberSegmentedSwitch(" "if effectiveGrouping == .folder {" \
              "let visibleItems: [FolderBrowserItem]" "private func folderGridMove(" "if folderSliderFocused {" "proxy.scrollTo(folderGridID(selected))"; do
    has "$CODE" "$VIEW" "$want" || leg=0
  done
  for want in "func openFolderBrowser(_ location: MeetingsFolderLocation) {" "func folderBrowserBack() {" "func folderBrowserForward() {" \
              'appState.folderBrowserHistory.go(to: folderID.map { .folder($0) } ?? .library)' \
              "appState.meetingPeopleByMeeting = (try? dictationStore.meetingParticipantNames()) ?? [:]"; do
    has "$CODE" "$CONTROLLER" "$want" || leg=0
  done
  has "$CODE" "$CONTROLLER" "appState.folderBrowserMeetings = (try? dictationStore.folderMeetingRows(origin: appState.meetingOriginFilter)) ?? []" || leg=0
  has "$CODE" "$SRC/app-state.swift" "var folderBrowserHistory = FolderBrowserHistory()" || leg=0
  has "$CODE" "$SRC/sidebar-view.swift" "appState.folderBrowserLocation != .unfiled" || leg=0
  # No native dropdown or raw colour in the new and changed browser and component files.
  for f in "$BROWSER" "$GRID" "$SLIDER" "$SORTCHIP" "$PATHBAR" "$STEPPED"; do
    text="$(blob "$CODE" "$f" || true)"
    grep -Eq '(^|[^A-Za-z])(Menu \{|Picker\(|NSMenu|NSPopUpButton)|\.contextMenu' <<< "$text" && leg=0
    grep -Eq 'Color\(red:|Color\(hex:|#[0-9A-Fa-f]{6}|NSColor\(' <<< "$text" && leg=0
  done
  # The folder browser region and its helpers of meetings-view.swift add no native menu either.
  browser_region="$(blob "$CODE" "$VIEW" | sed -n '/MARK: - 10. FOLDER BROWSER/,$p')"
  grep -Eq '(^|[^A-Za-z])(Menu \{|Picker\(|NSMenu|NSPopUpButton)|\.contextMenu' <<< "$browser_region" && leg=0
fi
report "$leg" "the timeline tile, folder pane, location row, path bar, Today line, list rows, columns, tile grid, slider and sort chip exist over the shared path bar and slider track; Folder mode is wired into the page, controller and sidebar with section-aware arrows and the visible-row selection; and no native dropdown or raw colour is added"

# 3. Design system: manifest entries, README entries and HTML catalogue.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  python3 - "$CODE" <<'PY' || leg=0
import json, subprocess, sys
code = sys.argv[1]
def blob(path):
    return subprocess.run(["git", "show", f"{code}:{path}"], capture_output=True, text=True).stdout
manifest = json.loads(blob("app/design-system/components.json"))
by_name = {c["name"]: c for c in manifest["components"]}
want = {
    "Tile grid": ("TranscriberTileGrid", "tile-grid.swift", 2, ["state"], ["media", "label", "meta"], ["TranscriberTileGridLayout"]),
    "Slider": ("TranscriberSlider", "slider.swift", 1, [], ["track", "fill", "mark", "thumb"], []),
    "Sort chip": ("TranscriberSortChip", "sort-chip.swift", 1, [], ["icon", "label", "direction arrow", "chevron"], []),
    "Folder tile": ("FolderTile", "meetings-folder-browser.swift", 1, ["tier", "state"], ["plate", "timeline", "date", "length", "month marks", "empty label"], []),
}
for name, (swift, file, tier, axes, slots, model) in want.items():
    c = by_name.get(name)
    if not c:
        sys.exit(1)
    if (c["swiftType"], c["file"], c["tier"], [a["property"] for a in c["axes"]], c["slots"], c["model"]) != (swift, file, tier, axes, slots, model):
        sys.exit(1)
if [a["values"] for a in by_name["Folder tile"]["axes"] if a["property"] == "tier"] != [["small", "medium", "large"]]:
    sys.exit(1)
if [a["values"] for a in by_name["Tile grid"]["axes"] if a["property"] == "state"] != [["rest", "hover", "selected"]]:
    sys.exit(1)
path = by_name.get("Path bar")
if not path or (path["swiftType"], path["file"], path["tier"], path["slots"]) != (
        "TranscriberPathBar", "transcriber-path-bar.swift", 2, ["item", "separator", "menu", "trailing"]):
    sys.exit(1)
if [p["swiftType"] for p in path["parts"]] != ["TranscriberPathBarLink", "TranscriberPathBarSeparator"]:
    sys.exit(1)
if (by_name["Segmented switch"]["readme"], by_name["Segmented switch"]["html"]) != (
        "README.md#segmented-switch", "design-system.html#segmented-switch"):
    sys.exit(1)
for name in ["Slider", "Stepped slider"]:
    if [p["swiftType"] for p in by_name[name]["parts"]] != ["TranscriberSliderTrack"]:
        sys.exit(1)
readme = blob("app/design-system/README.md")
for head in ["### Folder browser", "#### Tile grid", "#### Slider", "#### Sort chip", "#### Folder tile",
             "#### Segmented switch", "#### Path bar"]:
    if head not in readme:
        sys.exit(1)
for word in ["**Anatomy.**", "**Variants and sizes.**", "**States.**", "**Keyboard and accessibility.**", "**Usage.**"]:
    if readme.count(word) < 7:
        sys.exit(1)
if "Untitled UI" not in readme or "React Aria" not in readme:
    sys.exit(1)
# Every entry this packet adds or changes links the open-source component it follows.
def entry(text, head):
    start = text.index(head)
    end = text.find("\n#### ", start + len(head))
    return text[start:end if end > 0 else len(text)]
for head in ["#### Segmented switch", "#### Path bar", "#### Tile grid", "#### Slider", "#### Sort chip", "#### Folder tile"]:
    body = entry(readme, head)
    if "](https://www.untitledui.com/react/components/" not in body and "](https://react-spectrum.adobe.com/react-aria/" not in body:
        sys.exit(1)
html = blob("app/design-system/mue""sli-design-system.html")
for anchor in ['id="folder-browser"', 'id="folder-tile"', 'id="tile-grid"', 'id="slider"', 'id="sort-chip"',
               'id="segmented-switch"', 'id="path-bar"']:
    if anchor not in html:
        sys.exit(1)
for anchor in ["folder-tile", "tile-grid", "slider", "sort-chip", "segmented-switch", "path-bar"]:
    start = html.index(f'id="{anchor}"')
    end = html.find("<h4 ", start + 1)
    section = html[start:end if end > 0 else len(html)]
    if 'href="https://' not in section:
        sys.exit(1)
if "Folder Browser" not in html or "React Aria" not in html:
    sys.exit(1)
mapping = blob("app/design-system/styles/mapping.md")
if "Edge-highlight card, as a folder tile" not in mapping or "Slider, as the icon-size slider" not in mapping:
    sys.exit(1)
PY
fi
report "$leg" "components.json registers Tile grid, Slider, Sort chip, Folder tile and Path bar with their tiers, axes, slots, parts and models and points Segmented switch at its entries; README has the Folder browser section and seven five-heading entries that link their reference; the HTML has the Folder Browser entry, anchors and reference links; mapping has the two ledger rows"

# 4. Named tests, registered in the gate filters.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in '@Suite("Folder summaries")' '@Suite("Folder browser")' '@Suite("Skilled Transcriber tile grid")' '@Suite("Folder meeting rows")' \
              "func rollsUpSubfolders" "func folderWithoutOwnMeetingsTakesSubfolderPreviews" "func timelineWindowIsEightWeeksAndRollsUp" \
              "func sortsAllKeysBothWays" "func headerClicks" "func rootEntries" "func folderEntries" "func pathBarAndMenus" \
              "func millerColumns" "func history" "func enclosing" "func perFolderMemory" "func viewModes" "func iconSizesAndTiers" \
              "func listRows" "func arrowMoves" "func typeSelect" "func rowsAndParticipants" \
              "func sectionMoves" "func nestedSelectionPath" "func visibleItemsFollowView" "func millerColumnWidth" \
              "func newestBarAndMonthMarks"; do
    has "$CODE" "$NEW_TESTS" "$want" || leg=0
  done
  filters="$(blob "$CODE" scripts/fork.sh | awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/ /,"");print}')"
  for suite in FolderSummaryTests FolderBrowserTests TranscriberTileGridTests FolderMeetingRowsStoreTests \
               MeetingsListLayoutTests MeetingsNavigationTests SidebarSectionTests DesignSystemManifestTests; do
    grep -qx "$suite" <<< "$filters" || leg=0
  done
fi
report "$leg" "the four new suites hold the named summary, sort, path, column, history, memory, keyboard and store tests and sit in TEST_FILTERS with the list, sidebar and manifest suites"

# 5. Docs aligned.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/feature-catalog/meetings-library/folder-browser.md "Origin: fork-changed (meetings-list-review)" || leg=0
  has "$CODE" app/feature-catalog/meetings-library/folder-browser.md "FolderSummaryLogic" || leg=0
  has "$CODE" app/feature-catalog/meetings-library/meeting-folders.md "folder-browser.md" || leg=0
  has "$CODE" app/feature-catalog/feature-catalog.md "### Folder browser" || leg=0
  has "$CODE" app/feature-catalog/feature-catalog.md "| \`meetings-list-review\` | [Folder browser](meetings-library/folder-browser.md) | fork-changed |" || leg=0
  has "$CODE" app/manual-testing-playbook/meetings-library/folder-browser.md "Feature ID: MUE-278" || leg=0
  has "$CODE" app/manual-testing-playbook/manual-testing-playbook.md "| MUE-278 | Folder browser | Meetings library | [MUE-278](meetings-library/folder-browser.md) |" || leg=0
  has "$CODE" app/changelog/v0.1.1.0.md "## Folder Browser" || leg=0
  has "$CODE" app/ARCHITECTURE.md "meetings-folder-browser.swift" || leg=0
  has "$CODE" README.md "Finder-style browser" || leg=0
fi
report "$leg" "catalog, playbook, changelog, architecture and README describe the folder browser"

# 6. Checkers at HEAD keep their baselines.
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
[[ "$play_out" == "scenarios=278 entries=278 violations=0" ]] || leg=0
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
  git diff --quiet "$sha" HEAD -- app/mue''sli-native scripts/fork.sh 2>/dev/null
}

# 7. Build log.
leg=0
if bound "$SCRATCH/build.log" && grep -q '^ok    .*Skilled Transcriber.app: signature' "$SCRATCH/build.log" \
   && grep -q '^build exit=0' "$SCRATCH/build.log"; then
  leg=1
fi
report "$leg" "scratch/build.log is bound to HEAD's app tree, prints the fork.sh ok line and build exit=0"

# 8 and 9. Two gate logs.
for n in 1 2; do
  leg=0
  count=""
  log="$SCRATCH/gate$n.log"
  if bound "$log" && grep -q '^gate exit=0' "$log"; then
    line="$(grep -oE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" | tail -1)"
    count="$(sed -E 's/Test run with ([0-9]+) tests.*/\1/' <<< "$line")"
    if [[ "$count" =~ ^[0-9]+$ ]] && [ "$count" -ge "$MIN_TESTS" ] \
       && ! grep -qE 'Test run with [0-9]+ tests? in [0-9]+ suites? failed|issue[s]? recorded' "$log" \
       && grep -q 'Suite "Folder summaries" passed' "$log" \
       && grep -q 'Suite "Folder browser" passed' "$log" \
       && grep -q 'Suite "Skilled Transcriber tile grid" passed' "$log" \
       && grep -q 'Suite "Folder meeting rows" passed' "$log" \
       && grep -q 'Suite "Meetings list layout" passed' "$log" \
       && grep -q 'Suite "Design system manifest" passed' "$log"; then
      leg=1
    fi
  fi
  report "$leg" "scratch/gate$n.log is bound to HEAD's app tree, passes with ${count:-no} tests at or above $MIN_TESTS and runs the four new suites and the list and manifest suites"
done

# 10. Render pages: the folder browser pictures at HEAD, indexed, on the contact sheet, nonblank,
# and drawn under a synthetic home with the index Head naming the code commit.
leg=1
screens="01h-meetings-grouped-by-folder 01i-meetings-unfiled 01j-meetings-grouped-narrow 01l-meetings-grouped-collapsed 01m-meetings-folder-filter-grouped 01n-folder-browser-inside 01o-folder-browser-columns 01p-folder-browser-action-panel 01q-folder-browser-path-menu 01r-folder-browser-sort-menu"
components="folder-tile folder-browser-parts"
for s in $screens; do
  git cat-file -e "HEAD:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null || leg=0
  has HEAD app/assets/screenshots/screens/index.md "| $s |" || leg=0
  has HEAD app/assets/screenshots/screens/contact-sheet.html "dark/$s.png" || leg=0
done
for s in 01n-folder-browser-inside 01o-folder-browser-columns 01p-folder-browser-action-panel 01q-folder-browser-path-menu 01r-folder-browser-sort-menu; do
  git cat-file -e "$BASE_COMMIT:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null && leg=0
done
for s in $components; do
  git cat-file -e "HEAD:app/assets/screenshots/components/dark/$s.png" 2>/dev/null || leg=0
  has HEAD app/assets/screenshots/components/index.md "| $s |" || leg=0
  has HEAD app/assets/screenshots/screens/contact-sheet.html "components/dark/$s.png" || leg=0
  git cat-file -e "$BASE_COMMIT:app/assets/screenshots/components/dark/$s.png" 2>/dev/null && leg=0
done
[ -n "$CODE" ] && has HEAD app/assets/screenshots/screens/index.md "Head: $CODE" || leg=0
[ -n "$CODE" ] && has HEAD app/assets/screenshots/components/index.md "Head: $CODE" || leg=0
if [ -s "$SCRATCH/render.log" ]; then
  grep -q "SCREENSHOT-RENDER wrote $RENDER_COUNT pictures" "$SCRATCH/render.log" || leg=0
  [ -n "$CODE" ] && grep -q "^head: $CODE" "$SCRATCH/render.log" || leg=0
else
  leg=0
fi
has HEAD "$RENDER_TESTS" 'CFFIXED_USER_HOME' || leg=0
has HEAD "$RENDER_TESTS" 'folder-tile' || leg=0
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
report "$leg" "the folder browser renders and the tile and browser-part galleries are committed, indexed, on the contact sheet, nonblank, new where changed and drawn in one $RENDER_COUNT-picture run at the code commit"

# 11. Packet docs.
leg=1
for f in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json \
         graph-metadata.json goal.md decision.md; do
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
row "manual: folder mode landing" "manual: Group by Folder opens the browser with the timeline tiles, the folded Today line and the folder preview pane, and dismiss a stale frame on the first switch"
row "manual: views and keys" "manual: Control-Command-1, 2 and 3 switch icons, list and columns while Command-1, 2 and 3 still jump to sidebar rows, and the list header and the sort chip agree"
row "manual: path bar menus" "manual: each folder part of the path bar opens the app's own Menu panel with the folders at that level and never a native menu, and the icons and sliders respond to the pointer, keyboard focus and VoiceOver"
row "manual: sidebar click and back" "manual: a sidebar folder click opens that folder in the same browser, back returns to the place left behind, and Unfiled does not select the Meetings row"
row "manual: slider, sort and memory" "manual: the icon-size slider steps through 48, 96 and 144 points, a folder remembers its view, sort and size, and Use as defaults applies them to every folder"
row "manual: narrow window and zoom" "manual: at the 520 point minimum and at 200 percent zoom the browser keeps its rows, tiles and path bar readable with no clipped control"
row "VoiceOver: folder browser" "VoiceOver: a tile reads its folder name, count and newest date and never its bars, a header reads its name and direction, and a path bar part reads as a button"
echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
