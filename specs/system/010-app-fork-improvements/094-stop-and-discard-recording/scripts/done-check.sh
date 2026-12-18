#!/usr/bin/env bash
# Item completion check for Stop and discard, Step A: one discard action with one
# name and one sheet on every recording surface, a discard for a stop still
# processing before its notes are saved, the shared order with discard last and
# apart from Stop, the dead participants menu removed, and the design-system
# entry. Code, test, doc and render legs read the code commit that carries the
# packet Spec trailer, not the working tree. Every build and gate log must carry
# a head line whose app tree matches HEAD, so a log cannot be invented or reused
# from another tree. Read-only and fast: no builds, no test suites and no
# network. The manual and VoiceOver rows stay FAIL until the operator ticks them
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

PKT="specs/system/010-app-fork-improvements/094-stop-and-discard-recording"
SCRATCH="$PKT/scratch"
BASE_COMMIT="35f430ca"
MIN_TESTS=2928
RENDER_COUNT=207
SRC="app/muesli-native/sources/muesli-native-app"
TESTS="app/muesli-native/tests/muesli-tests"
DISCARD="$SRC/meeting-discard.swift"
CONTROLLER="$SRC/muesli-controller.swift"
SESSION="$SRC/meeting-session.swift"
NEW_TESTS="$TESTS/meeting-discard-tests.swift"
RENDER_TESTS="$TESTS/screenshot-reference-render-tests.swift"

# Reads a file from a commit, or nothing.
blob() { git show "$1:$2" 2>/dev/null; }
# A here-string, not a pipe: grep -q exits early and pipefail would read the
# writer's SIGPIPE as a miss.
has() { grep -Fq -- "$3" <<< "$(blob "$1" "$2")"; }

# 0. Code commit: the feature commit with the packet Spec trailer on this branch.
CODE="$(git log HEAD --format=%H --grep='^Spec: system/010-app-fork-improvements/094-stop-and-discard-recording$' \
  --grep='^feat(app): ' --all-match -n 1 2>/dev/null | sed -n '1p')"
if [ -n "$CODE" ] && git merge-base --is-ancestor "$BASE_COMMIT" "$CODE" 2>/dev/null; then
  say OK "code commit ${CODE:0:8} carries the packet Spec trailer and builds on $BASE_COMMIT"
else
  CODE=""
  say FAIL "no feat(app) commit on this branch carries the packet Spec trailer"
fi

# 1. The pure values, the live and processing discard, the session gates and the persist gate.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in "enum MeetingDiscardCopy {" 'static let panelTitle = "Stop and discard…"' \
              'static let menuTitle = "Stop and Discard Recording…"' 'static let processingPanelTitle = "Discard and stop processing…"' \
              "struct MeetingDiscardSheet: Equatable {" "enum MeetingStopPhase: Equatable {" "mutating func passPersistGate() throws {" \
              "enum MeetingsMeetingActionLayout {"; do
    has "$CODE" "$DISCARD" "$want" || leg=0
  done
  for want in "@objc func discardMeetingWithConfirmation() {" "func discardProcessingMeetingWithConfirmation(id: Int64) {" \
              "static func discardAlert(for sheet: MeetingDiscardSheet)" "private func passMeetingStopPersistGate(id: Int64?, processingID: UUID) throws {" \
              "try self.passMeetingStopPersistGate(id: liveMeetingID, processingID: processingID)" \
              "private func resolveProcessingMeetingAfterDiscard(" "capture.session.discard()" "stop.task?.cancel()" \
              "private var isPresentingDiscardWarning = false" "meetingMonitor.resumeAfterDiscard(suppressingFor: discardQuietPeriod)"; do
    has "$CODE" "$CONTROLLER" "$want" || leg=0
  done
  has "$CODE" "$SESSION" "var shouldAbandonStop: (() async -> Bool)?" || leg=0
  [ "$(grep -c 'try await abandonStopIfRequested' <<< "$(blob "$CODE" "$SESSION")")" -eq 4 ] || leg=0
  has "$CODE" "$SRC/meetings-list-layout.swift" 'static let discardShortcut = MuesliShortcut(".", [.command, .option])' || leg=0
fi
report "$leg" "the names, the sheet, the stop phase and the panel order are pure values, the live path calls session discard, and a processing stop has four session gates and a persist gate in the save's turn"

# 2. Surfaces: one order and one name, discard apart from Stop, the dead menu gone, no native dropdown added.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" "$SRC/meetings-view.swift" "private func meetingSections(_ meeting: MeetingRecord, title: String? = nil) -> [MuesliActionSection] {" || leg=0
  has "$CODE" "$SRC/meetings-view.swift" "controller.discardProcessingMeetingWithConfirmation(id: meeting.id)" || leg=0
  has "$CODE" "$SRC/meeting-detail-chrome.swift" "private static func dangerItems(_ state: MeetingDetailChromeState) -> [MeetingDetailActionItem] {" || leg=0
  has "$CODE" "$SRC/app-delegate.swift" "discardMeetingItem.keyEquivalentModifierMask = [.command, .option]" || leg=0
  has "$CODE" "$SRC/status-bar-controller.swift" "rows.append(contentsOf: [.separator, .discard])" || leg=0
  has "$CODE" "$SRC/notch-indicator-controller.swift" ".help(MeetingDiscardCopy.help)" || leg=0
  has "$CODE" "$SRC/floating-indicator-controller.swift" "MeetingDiscardCopy.help" || leg=0
  has "$CODE" "$SRC/today-card-action.swift" 'static let discardTitle = "Discard instead…"' || leg=0
  # The base carried a native menu with an unreachable discard row in the participants view.
  has "$BASE_COMMIT" "$SRC/meeting-participants-view.swift" "compactDiscardAction" || leg=0
  has "$CODE" "$SRC/meeting-participants-view.swift" "compactDiscardAction" && leg=0
  grep -Eq '(^|[^A-Za-z])Menu \{' <<< "$(blob "$CODE" "$SRC/meeting-participants-view.swift" | sed -n '/private var participantControl/,/private var peoplePopover/p')" && leg=0
  for old in "Discard Meeting Recording..." '"Discard Recording…"' '"Discard meeting…"' '"Discard recording…"'; do
    git grep -q -F -- "$old" "$CODE" -- "$SRC" 2>/dev/null && leg=0
  done
  for f in "$DISCARD"; do
    grep -Eq '(^|[^A-Za-z])(Menu \{|Picker\(|NSMenu|NSPopUpButton)|\.contextMenu' <<< "$(blob "$CODE" "$f")" && leg=0
    grep -Eq 'Color\(red:|Color\(hex:|#[0-9A-Fa-f]{6}|NSColor\(' <<< "$(blob "$CODE" "$f")" && leg=0
  done
  git grep -q "isAlternate = true" "$CODE" -- "$SRC/app-delegate.swift" "$SRC/status-bar-controller.swift" 2>/dev/null && leg=0
fi
report "$leg" "the Meetings panel, meeting page, Meeting menu, status bar, notch, pill and Stop warning carry the one discard name in the shared order, the old names and the dead participants menu are gone, and no native dropdown or raw colour is added"

# 3. The sheet: Cancel first on Return, the destructive button last on Command-Delete.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" "$CONTROLLER" 'actions: .discard(sheet)' || leg=0
  has "$CODE" "$CONTROLLER" 'actions: .stop' || leg=0
  controller="$(blob "$CODE" "$CONTROLLER")$(blob "$CODE" "$SRC/muesli-recording-confirmation.swift")"
  for want in 'buttons.first?.keyEquivalent = "\r"' 'buttons.last?.keyEquivalent = "\u{8}"' \
              "buttons.last?.keyEquivalentModifierMask = [.command]" "buttons.last?.hasDestructiveAction = true" \
              "let discard = alert.addButton(withTitle: StopRecordingWarning.discardTitle)" \
              "case .alertThirdButtonReturn: return .discard"; do
    grep -Fq -- "$want" <<< "$controller" || leg=0
  done
  has "$CODE" "$DISCARD" "case .live: return [Self.cancelTitle, Self.processInsteadTitle, Self.discardTitle]" || leg=0
fi
report "$leg" "the discard sheet adds Cancel first on Return and the destructive button last on Command-Delete, and the Stop warning maps its third button to discard"

# 4. Named tests, registered in the gate filters.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in '@Suite("Meeting discard sheet")' '@Suite("Meeting stop phase")' '@Suite("Meeting discard order", .serialized)' \
              '@Suite("Meeting stop abandon gates", .serialized)' "func liveButtons" "func liveKeys" "func liveAnswers" \
              "func processingSheet" "func keepNotesBox" "func stopWarningDiscardInstead" "func requestDiscard" "func persistGate" \
              "func refusedAfterCommit" "func quietPeriod" "func meetingsPanelLive" "func meetingsPanelProcessing" "func meetingPage" \
              "func meetingMenu" "func statusMenu" "func oneName" "func abandonBeforeRecordingReady" "func abandonAtSummaryGate" \
              "func unabandonedStop"; do
    has "$CODE" "$NEW_TESTS" "$want" || leg=0
  done
  filters="$(blob "$CODE" scripts/fork.sh | awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/ /,"");print}')"
  for suite in MeetingDiscardSheetTests MeetingStopPhaseTests MeetingDiscardOrderTests MeetingStopAbandonGateTests \
               MeetingsListLayoutTests MeetingsNavigationTests MeetingDetailActionPanelTests ShortcutsTableTests; do
    grep -qx "$suite" <<< "$filters" || leg=0
  done
fi
report "$leg" "the four new suites hold the named sheet, phase, order and session gate tests and sit in TEST_FILTERS with the list, navigation, page panel and shortcuts suites"

# 5. Design system.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/design-system/README.md "### Stop and discard and the destructive group" || leg=0
  has "$CODE" app/design-system/README.md "destructive modal, a warning, a title that names the object" || leg=0
  has "$CODE" app/design-system/muesli-design-system.html '<h3 id="stop-and-discard">Stop and Discard</h3>' || leg=0
  has "$CODE" app/design-system/muesli-design-system.html "<tr><td>Stop and Discard Recording&hellip;</td>" || leg=0
  has "$CODE" app/design-system/styles/mapping.md "Destructive confirmation, as stop and discard" || leg=0
  # The additions add no color: the role map is unchanged from the base.
  [ "$(blob "$BASE_COMMIT" app/design-system/styles/mapping.md | sed -n '/role-map:start/,/role-map:end/p')" \
    = "$(blob "$CODE" app/design-system/styles/mapping.md | sed -n '/role-map:start/,/role-map:end/p')" ] || leg=0
fi
report "$leg" "design system documents stop and discard, its order and the sheet in README, HTML and mapping with the reference named and no new color role"

# 6. Docs aligned.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/feature-catalog/meeting-recording/discard-recording.md "Origin: fork-changed (stop-and-discard)" || leg=0
  has "$CODE" app/feature-catalog/meeting-recording/discard-recording.md "passMeetingStopPersistGate" || leg=0
  has "$CODE" app/feature-catalog/app-shell/app-menus.md "Stop and Discard Recording…" || leg=0
  has "$CODE" app/feature-catalog/app-shell/menu-bar-menu.md "StatusBarRecordingRow" || leg=0
  has "$CODE" app/feature-catalog/feature-catalog.md "| \`stop-and-discard\` | [Discard a recording](meeting-recording/discard-recording.md) | fork-changed |" || leg=0
  has "$CODE" app/manual-testing-playbook/meeting-recording/discard-recording.md "press Option-Command-period" || leg=0
  has "$CODE" app/changelog/v0.1.1.0.md "## Stop and Discard" || leg=0
  has "$CODE" app/ARCHITECTURE.md "**Stop and discard.**" || leg=0
  has "$CODE" README.md "Stop and discard, Option-Command-period" || leg=0
  grep -qx $'stop-and-discard\t-\tfeature' <<< "$(blob "$CODE" app/fork/features.tsv)" || leg=0
fi
report "$leg" "catalog, playbook, changelog, architecture, README and features list describe stop and discard"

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
       && grep -q 'Suite "Meeting discard sheet" passed' "$log" \
       && grep -q 'Suite "Meeting stop phase" passed' "$log" \
       && grep -q 'Suite "Meeting discard order" passed' "$log" \
       && grep -q 'Suite "Meeting stop abandon gates" passed' "$log" \
       && grep -q 'Suite "Meeting detail action panel" passed' "$log"; then
      leg=1
    fi
  fi
  report "$leg" "scratch/gate$n.log is bound to HEAD's app tree, passes with ${count:-no} tests at or above $MIN_TESTS and runs the four new suites and the page panel suite"
done

# 10. Render pages: the discard pictures at HEAD, indexed, on the contact sheet, nonblank,
# and drawn under a synthetic home with the index Head naming the code commit.
leg=1
screens="02j-meetings-today-live-actions 07d-meeting-recording-action-panel 10c-meeting-processing-discard"
components="meeting-discard-sheet meeting-discard-sheet-processing today-card-stop-warning"
for s in $screens; do
  git cat-file -e "HEAD:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null || leg=0
  has HEAD app/assets/screenshots/screens/index.md "| $s |" || leg=0
  has HEAD app/assets/screenshots/screens/contact-sheet.html "dark/$s.png" || leg=0
  git cat-file -e "$BASE_COMMIT:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null && leg=0
done
for s in $components; do
  git cat-file -e "HEAD:app/assets/screenshots/components/dark/$s.png" 2>/dev/null || leg=0
  has HEAD app/assets/screenshots/components/index.md "| $s |" || leg=0
  has HEAD app/assets/screenshots/screens/contact-sheet.html "components/dark/$s.png" || leg=0
done
for s in meeting-discard-sheet meeting-discard-sheet-processing; do
  git cat-file -e "$BASE_COMMIT:app/assets/screenshots/components/dark/$s.png" 2>/dev/null && leg=0
done
[ -n "$CODE" ] && has HEAD app/assets/screenshots/screens/index.md "Head: $CODE" || leg=0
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
report "$leg" "discard renders and the re-taken Stop warning are committed, indexed, on the contact sheet, nonblank, new against the base, and drawn in one $RENDER_COUNT-picture run at the code commit"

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
row "manual: live discard" "manual: on a throwaway recording, Option-Command-period in Meetings opens the sheet, Return cancels and the timer keeps running, Command-Delete discards, the card leaves Today and nothing appears in Meetings"
row "manual: every surface" "manual: the meeting page panel, the Meeting menu, the status bar menu, the notch and the pill each discard the same way, with Stop first and discard last and apart"
row "manual: discard instead" "manual: Command-period, then Discard instead on the Stop warning, opens the discard sheet once the warning closes, with the same result"
row "manual: processing discard" "manual: Stop and confirm, then during Transcribing Option-Command-period and confirm: no notes appear, the hook log shows no run and no export file appears"
row "manual: notes, prompt and key" "manual: with written notes and Keep ticked the meeting stays note-only with no audio, a discarded calendar recording brings no Record this meeting prompt back while the event runs, and no system service claims Option-Command-period"
row "manual: default button" "manual: how macOS 26 draws the sheet's default Cancel button, and whether Return on Cancel stays the operator's choice"
row "VoiceOver: discard" "VoiceOver: the discard sheet reads its title and Cancel first, and the discard rows read their name and key in the panels and menus"
echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
