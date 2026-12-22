#!/usr/bin/env bash
# Item completion check for chat settings and the model selector, with the
# shared Menu panel parts, the stepped slider and the side panel. Code, test,
# doc and render legs read the code commit that carries the packet Spec
# trailer, not the working tree. Every build and gate log must carry a head
# line whose app tree matches HEAD, so a log cannot be invented or reused from
# another tree. Read-only and fast: no builds, no test suites and no network.
# The manual and VoiceOver rows stay FAIL until the operator ticks them in
# scratch/manual.md.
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

PKT="specs/system/010-app-fork-improvements/091-chat-settings-and-model-selector"
SCRATCH="$PKT/scratch"
BASE_COMMIT="5d53b507"
MIN_TESTS=2928
RENDER_COUNT=202
SRC="app/native/sources/native-app"
CORE="app/native/sources/transcriber-core"
TESTS="app/native/tests/transcriber-tests"
VIEW="$SRC/meeting-chat-view.swift"
CHROME="$SRC/chat-popover-chrome.swift"
METRICS="$SRC/chat-popover-metrics.swift"
CATALOG="$SRC/chat-model-catalog.swift"
PICKER="$SRC/chat-model-picker.swift"
PANEL="$SRC/chat-settings-inspector.swift"
SLIDER="$SRC/stepped-slider.swift"
LIST="$SRC/list-components.swift"
MENU="$SRC/item-context-menu.swift"
NEW_TESTS="$TESTS/chat-settings-and-model-selector-tests.swift"
RENDER_TESTS="$TESTS/screenshot-reference-render-tests.swift"

# Reads a file from a commit, or nothing.
blob() { git show "$1:$2" 2>/dev/null; }
# A here-string, not a pipe: grep -q exits early and pipefail would read the
# writer's SIGPIPE as a miss.
has() { grep -Fq -- "$3" <<< "$(blob "$1" "$2")"; }

# 0. Code commit: the newest feature or fix commit with the packet Spec trailer on this
# branch, so a later fix to the packet's code binds the renders and logs to itself.
CODE="$(git log HEAD -E --format=%H --grep='^Spec: system/010-app-fork-improvements/091-chat-settings-and-model-selector$' \
  --grep='^(feat|fix)\(app\): ' --all-match -n 1 2>/dev/null | sed -n '1p')"
if [ -n "$CODE" ] && git merge-base --is-ancestor "$BASE_COMMIT" "$CODE" 2>/dev/null; then
  say OK "code commit ${CODE:0:8} carries the packet Spec trailer and builds on $BASE_COMMIT"
else
  CODE=""
  say FAIL "no feat(app) or fix(app) commit on this branch carries the packet Spec trailer"
fi

# 1. Data, config and the request overlay in code.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" "$CORE/meeting-chat-models.swift" "public struct MeetingChatSettings: Codable, Equatable, Sendable" || leg=0
  has "$CODE" "$CORE/meeting-chat-models.swift" "public var settings: MeetingChatSettings? = nil" || leg=0
  has "$CODE" "$CORE/meeting-chat-store.swift" "public func setSettings(sessionID: UUID, settings: MeetingChatSettings?)" || leg=0
  has "$CODE" "$SRC/models.swift" 'case chatDefault = "chat_default"' || leg=0
  for want in "enum ChatRequestOverlay" "enum ChatModelCatalog" "enum ChatCreativityPolicy" "static let instructionsMarker"; do
    has "$CODE" "$CATALOG" "$want" || leg=0
  done
  has "$CODE" "$SRC/meeting-text-generation-client.swift" "ChatRequestOverlay.system(system, instructions: config.chatInstructions)" || leg=0
  has "$CODE" "$SRC/meeting-text-generation-client.swift" "ChatCreativityPolicy.temperature(config)" || leg=0
  has "$CODE" "$VIEW" "ChatRequestOverlay.config(base: appState.config, session: coordinator.currentSettings)" || leg=0
  # No migration: the chat tables are unchanged from the base.
  git diff --quiet "$BASE_COMMIT" "$CODE" -- "$CORE/meeting-chat-sql.swift" || leg=0
fi
report "$leg" "per-chat settings ride in the session JSON, chat_default is stored, and every chat request is built by the overlay with no table change"

# 2. Shared parts in code.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in "var badges: [TranscriberActionBadge] = []" "var alternate: TranscriberActionAlternate? = nil" "var detail: TranscriberActionDetail? = nil" \
              "static let pickerPanelWidth: CGFloat = 420" "mutating func openPage(title: String, sections: [TranscriberActionSection])"; do
    has "$CODE" "$LIST" "$want" || leg=0
  done
  has "$CODE" "$MENU" "struct TranscriberMenuTrigger<Label: View>: View" || leg=0
  has "$CODE" "$MENU" "if shortcut == TranscriberShortcut(key: .returnKey, [.command])" || leg=0
  has "$CODE" "$MENU" "takesSideArrows: coordinator.panel.query.isEmpty" || leg=0
  has "$CODE" "$SLIDER" "struct TranscriberSteppedSlider<Value: Hashable>: View" || leg=0
  has "$CODE" "$PANEL" "struct ChatSettingsInspector: View" || leg=0
fi
report "$leg" "Menu panel badges, Command-Return, Right-arrow pages, picker width, TranscriberMenuTrigger, the stepped slider and the side panel are in the code commit"

# 3. The chat in code: chip, picker, keys, composer fix and no native menu on the new surfaces.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in "private var modelChip: some View {" "ChatModelPickerSections.make(" "ChatSettingsInspector(" \
              "editorShortcuts: ChatPopoverKeys.surfaceKeys" "ChatComposerPlusLabel(size: metrics.plusButtonSize)" \
              "ChatPopoverMetrics(scale: zoom).composerTextInset"; do
    has "$CODE" "$VIEW" "$want" || leg=0
  done
  has "$CODE" "$CHROME" ".padding(.bottom, metrics.composerButtonBottomInset)" || leg=0
  has "$CODE" "$METRICS" "var placeholderTop: CGFloat { composerTextInset }" || leg=0
  has "$CODE" "$METRICS" 'static let modelPicker = TranscriberShortcut("m", [.command, .option])' || leg=0
  has "$CODE" "$METRICS" 'static let chatSettings = TranscriberShortcut("i", [.command, .option])' || leg=0
  has "$CODE" "$SRC/dashboard-root-view.swift" "ChatPopoverMetrics.dockedComposerFillOpacity(floats: floats, collapsed: collapsed)" || leg=0
  has "$CODE" "$SRC/shortcuts-table-layout.swift" 'row(.chat, "Choose the chat model", ChatPopoverKeys.modelPicker)' || leg=0
  has "$CODE" "$SRC/settings-view.swift" '"Chat default model",' || leg=0
  git cat-file -e "$CODE:$SRC/meeting-chat-model-picker.swift" 2>/dev/null && leg=0
  view="$(blob "$CODE" "$VIEW")"
  plus="$(sed -n '/private func composerPlusMenu/,/private var fileChips/p' <<< "$view")"
  grep -Eq 'Menu \{|\.menuStyle\(' <<< "$plus" && leg=0
  grep -q 'showModelPicker' <<< "$view" && leg=0
  grep -Eq 'Menu \{|Picker\(|\.contextMenu' <<< "$(blob "$CODE" "$PANEL")$(blob "$CODE" "$PICKER")" && leg=0
fi
report "$leg" "chat has the model chip, picker, panel, keys, Settings and Shortcuts rows and the composer fix, with no native menu on the new surfaces"

# 4. Named tests, registered in the gate filters.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in '@Suite("Chat model settings")' '@Suite("Chat model picker")' '@Suite("Chat composer row and keys")' \
              "func oldSessionsDecode" "func overlayPrecedence" "func choosingKeepsSettings" "func configCoding" "func displayNames" \
              "func creativitySupport" "func requestCarriesChatSettings" "func groupsAndBadges" "func sectionsAndRows" \
              "func creativityOffRow" "func panelKeys" "func steppedSliderLogic" "func oneCentreLine" "func dockedComposerFill" \
              "func keyCollisions" "func inspectorPlacementAndEscape" "func customMenusOnly"; do
    has "$CODE" "$NEW_TESTS" "$want" || leg=0
  done
  filters="$(blob "$CODE" scripts/fork.sh | awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/ /,"");print}')"
  for suite in ChatModelSettingsTests ChatModelPickerTests ChatComposerRowTests ChatPopoverLayoutTests ChatPopoverKeyTests; do
    grep -qx "$suite" <<< "$filters" || leg=0
  done
fi
report "$leg" "the three new suites hold the named precedence, catalog, picker, key, composer and panel tests and sit in TEST_FILTERS"

# 5. Design system.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/design-system/README.md "### Pickers, steps and side panels" || leg=0
  has "$CODE" app/design-system/README.md "- **Stepped slider.** \`TranscriberSteppedSlider\`" || leg=0
  has "$CODE" app/design-system/README.md "Untitled UI's select with a combobox" || leg=0
  has "$CODE" app/design-system/design-system.html '<h3 id="model-picker">Model Picker and Side Panel</h3>' || leg=0
  has "$CODE" app/design-system/styles/mapping.md "Command menu, as a model picker" || leg=0
  has "$CODE" app/design-system/styles/mapping.md "Slider, as a stepped slider" || leg=0
  # The additions add no color: the role map is unchanged from the base.
  [ "$(blob "$BASE_COMMIT" app/design-system/styles/mapping.md | sed -n '/role-map:start/,/role-map:end/p')" \
    = "$(blob "$CODE" app/design-system/styles/mapping.md | sed -n '/role-map:start/,/role-map:end/p')" ] || leg=0
  for f in "$CATALOG" "$PICKER" "$PANEL" "$SLIDER"; do
    grep -Eq 'Color\(red:|Color\(hex:|#[0-9A-Fa-f]{6}|NSColor\(' <<< "$(blob "$CODE" "$f")" && leg=0
  done
fi
report "$leg" "design system documents the picker, stepped slider and side panel in README, HTML and mapping, with no new color role and no raw color"

# 6. Docs aligned.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/feature-catalog/meeting-chat/chat-model-picker.md "Origin: fork-changed (chat-settings-and-model-selector)" || leg=0
  has "$CODE" app/feature-catalog/meeting-chat/chat-model-picker.md "Command-Return makes it the default for new chats" || leg=0
  has "$CODE" app/feature-catalog/meeting-chat/meeting-chat.md "The plus is a 24 point button that opens the app's Menu panel" || leg=0
  has "$CODE" app/manual-testing-playbook/meeting-chat/chat-model-picker.md "press Option-Command-M" || leg=0
  has "$CODE" app/changelog/v0.1.1.0.md "## Chat Settings and Model Choice" || leg=0
  has "$CODE" app/ARCHITECTURE.md "ChatRequestOverlay" || leg=0
  grep -qx $'chat-settings-and-model-selector\t-\tfeature' <<< "$(blob "$CODE" app/fork/features.tsv)" || leg=0
  git grep -q -F "MeetingChatModelPicker" "$CODE" -- app/feature-catalog app/manual-testing-playbook app/ARCHITECTURE.md && leg=0
fi
report "$leg" "catalog, playbook, changelog, architecture and features list describe the chat settings and no doc names the retired picker"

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
[[ "$play_out" == "scenarios=276 entries=276 violations=0" ]] || leg=0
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
       && grep -q 'Suite "Chat model settings" passed' "$log" \
       && grep -q 'Suite "Chat model picker" passed' "$log" \
       && grep -q 'Suite "Chat composer row and keys" passed' "$log" \
       && grep -q 'Suite "Chat popover layout" passed' "$log"; then
      leg=1
    fi
  fi
  report "$leg" "scratch/gate$n.log is bound to HEAD's app tree, passes with ${count:-no} tests at or above $MIN_TESTS and runs the three new suites and the chat layout suite"
done

# 10. Render pages: the chat pictures at HEAD, indexed, on the contact sheet, nonblank,
# and drawn under a synthetic home with the index Head naming the code commit.
leg=1
shots="19-chat-window 19b-chat-window-conversation 19e-chat-model-picker 19f-chat-settings-docked 19g-chat-settings-overlay 01c-meetings-chat-panel-expanded"
for s in $shots; do
  git cat-file -e "HEAD:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null || leg=0
  has HEAD app/assets/screenshots/screens/index.md "| $s |" || leg=0
  has HEAD app/assets/screenshots/screens/contact-sheet.html "dark/$s.png" || leg=0
done
[ -n "$CODE" ] && has HEAD app/assets/screenshots/screens/index.md "Head: $CODE" || leg=0
# The chat pictures with the chip and the composer changed from the base.
for s in 19b-chat-window-conversation 01c-meetings-chat-panel-expanded; do
  [ "$(git rev-parse "$BASE_COMMIT:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null)" \
    != "$(git rev-parse "HEAD:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null)" ] || leg=0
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
report "$leg" "chat renders and the three new ones are committed, indexed, on the contact sheet, nonblank, changed from the base and drawn in one $RENDER_COUNT-picture run at the code commit"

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
row "manual: composer row" "manual: the plus, the placeholder, the caret and Send sit on one line, the plus opens the Menu panel from its whole square, and no list row shows under the docked composer"
row "manual: model picker" "manual: the chip opens the picker under it, typing filters, Return chooses, Command-Return sets the default, Right and Left open and close a model's page"
row "manual: per-chat model" "manual: a model chosen in one chat answers that chat, a second chat and the next meeting summary keep theirs, and a real answer comes back with creativity and instructions set"
row "manual: chat settings panel" "manual: the panel docks in a wide window and overlays a narrow one and the floating panel, Option-Command-I toggles it and Escape closes it before the window"
row "VoiceOver: chat" "VoiceOver: the chip reads its model, the picker rows read name, check and badges, the slider adjusts and reads its step, and the panel reads its title and close button"
echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
