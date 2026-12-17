#!/usr/bin/env bash
# Item completion check for the Chat skills menu: the grouped popover on the
# Menu panel, the slash list, the Manage skills sheet and the described-list
# parts of the design system. Code, test, doc and render legs read the code
# commit that carries the packet Spec trailer, not the working tree. Every
# build and gate log must carry a head line whose app tree matches HEAD, so a
# log cannot be invented or reused from another tree. Read-only and fast: no
# builds, no test suites and no network. The manual and VoiceOver rows stay
# FAIL until the operator ticks them in scratch/manual.md.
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

PKT="specs/system/010-app-fork-improvements/092-chat-skills-menu"
SCRATCH="$PKT/scratch"
BASE_COMMIT="11c23777"
MIN_TESTS=2928
RENDER_COUNT=205
SRC="app/muesli-native/sources/muesli-native-app"
CORE="app/muesli-native/sources/muesli-core"
TESTS="app/muesli-native/tests/muesli-tests"
VIEW="$SRC/meeting-chat-view.swift"
CHROME="$SRC/chat-popover-chrome.swift"
MODEL="$SRC/chat-skills-menu.swift"
SHEET="$SRC/chat-skills-manager-view.swift"
LIST="$SRC/muesli-list-components.swift"
MENU="$SRC/muesli-item-context-menu.swift"
NEW_TESTS="$TESTS/chat-skills-menu-tests.swift"
RENDER_TESTS="$TESTS/screenshot-reference-render-tests.swift"

# Reads a file from a commit, or nothing.
blob() { git show "$1:$2" 2>/dev/null; }
# A here-string, not a pipe: grep -q exits early and pipefail would read the
# writer's SIGPIPE as a miss.
has() { grep -Fq -- "$3" <<< "$(blob "$1" "$2")"; }

# 0. Code commit: the feature commit with the packet Spec trailer on this branch.
CODE="$(git log HEAD --format=%H --grep='^Spec: system/010-app-fork-improvements/092-chat-skills-menu$' \
  --grep='^feat(app): ' --all-match -n 1 2>/dev/null | sed -n '1p')"
if [ -n "$CODE" ] && git merge-base --is-ancestor "$BASE_COMMIT" "$CODE" 2>/dev/null; then
  say OK "code commit ${CODE:0:8} carries the packet Spec trailer and builds on $BASE_COMMIT"
else
  CODE=""
  say FAIL "no feat(app) commit on this branch carries the packet Spec trailer"
fi

# 1. Data and config in code.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" "$CORE/muesli-history-skill.swift" "public enum Source: String, CaseIterable, Sendable {" || leg=0
  has "$CODE" "$CORE/muesli-history-skill.swift" "source: personal ? .yours : .template, imported: imported)" || leg=0
  has "$CODE" "$CORE/meeting-templates.swift" 'case summary = "description"' || leg=0
  has "$CODE" "$CORE/meeting-templates.swift" 'summary: "Candidate summary: strengths, concerns and a clear signal."' || leg=0
  has "$CODE" "$CORE/custom-meeting-template-codec.swift" "summary: importedTemplate.summary ?? template.summary," || leg=0
  has "$CODE" "$SRC/models.swift" 'case chatHiddenSkillIDs = "chat_hidden_skill_ids"' || leg=0
  has "$CODE" "$SRC/models.swift" 'case chatSkillOrder = "chat_skill_order"' || leg=0
  has "$CODE" "$SRC/meeting-templates-manager-view.swift" 'if let line = lines[1..<end].first(where: { $0.hasPrefix("description:") }) {' || leg=0
  # Hiding is a menu setting: Chat's own skill list is unchanged from the base.
  git diff --quiet "$BASE_COMMIT" "$CODE" -- "$SRC/chat-skill-tool-session.swift" || leg=0
fi
report "$leg" "skills carry a source and a real line, a custom template keeps its description and origin, the config stores the hidden list and order, and Chat's own skill list is unchanged"

# 2. Shared Menu panel parts in code.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in "var subtitle: String? = nil" "var preview: String? = nil" "var isSearchOnly = false" "var note: String? = nil" \
              "struct MuesliActionPanelNotice {" "struct MuesliActionRow: View {" "struct MuesliActionSectionHeader: View {" \
              "struct MuesliActionPanelPreview: View {" "static let describedPanelWidth: CGFloat = 440" \
              "static let actionPanelTwoLineRowHeight: CGFloat = 46"; do
    has "$CODE" "$LIST" "$want" || leg=0
  done
  has "$CODE" "$MENU" "static func extraHeight(of sections: [MuesliActionSection], hasNotice: Bool) -> CGFloat {" || leg=0
  has "$CODE" "$MENU" "var notice: MuesliActionPanelNotice? = nil" || leg=0
fi
report "$leg" "the Menu panel has the description line, group note, search-only rows, notice, preview footer, shared row and header and the described width in the code commit"

# 3. The chat in code: the sparkle on the Menu panel, the slash list, the plus page and the sheet, with no native menu.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in "MuesliMenuTrigger(itemID: \"chat.skills.\" + surfaceID" "ChatSkillsButtonLabel(isOpen: skillsMenuOpen)" \
              "private var skillsMenuSections: [MuesliActionSection] {" "ChatSkillsMenu.slashGroups(query.query" \
              "MuesliActionRow(" "ChatSkillsManagerView(appState: appState, controller: controller" \
              "ChatSkillsMenu.groups(catalog, order: appState.config.chatSkillOrder,"; do
    has "$CODE" "$VIEW" "$want" || leg=0
  done
  has "$CODE" "$CHROME" "struct ChatSkillsButtonLabel: View {" || leg=0
  for want in "enum ChatSkillsMenu {" "static func slashGroups(" "static func moved(" "static func dropped(" "static func settingHidden("; do
    has "$CODE" "$MODEL" "$want" || leg=0
  done
  for want in "struct ChatSkillsManagerView: View {" "enum ChatSkillsManagerKeys {" ".draggable(skill.id)" \
              'accessibilityAction(named: "Move up")'; do
    has "$CODE" "$SHEET" "$want" || leg=0
  done
  view="$(blob "$CODE" "$VIEW")"
  grep -q 'skillMenuItems' <<< "$view" && leg=0
  button="$(sed -n '/private func skillsMenuButton/,/private var skillsTip/p' <<< "$view")"
  grep -Eq '(^|[^A-Za-z])Menu \{|\.menuStyle\(' <<< "$button" && leg=0
  grep -Eq '(^|[^A-Za-z])(Menu \{|Picker\(|NSMenu|NSPopUpButton)|\.contextMenu' <<< "$(blob "$CODE" "$MODEL")$(blob "$CODE" "$SHEET")" && leg=0
fi
report "$leg" "chat has the sparkle on the Menu panel, the grouped slash list and plus page and the Manage skills sheet, with no native menu on the new surfaces"

# 4. Named tests, registered in the gate filters.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in '@Suite("Chat skills catalog")' '@Suite("Chat skills hiding and slash list")' '@Suite("Chat skills menu panel")' \
              "func groupsBySource" "func orderInsideGroups" "func moveWithinGroup" "func dropReorders" \
              "func hiddenOnlyLeavesTheMenu" "func slashMatchesDescription" "func configCoding" "func templateDescriptionCoding" \
              "func importKeepsDescription" "func panelFilter" "func panelHeights" "func rowsAndPreview" "func managerKeys" \
              "func customMenuOnly"; do
    has "$CODE" "$NEW_TESTS" "$want" || leg=0
  done
  filters="$(blob "$CODE" scripts/fork.sh | awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/ /,"");print}')"
  for suite in ChatSkillsCatalogTests ChatSkillsSlashTests ChatSkillsPanelTests ChatModelPickerTests ChatPopoverLayoutTests; do
    grep -qx "$suite" <<< "$filters" || leg=0
  done
fi
report "$leg" "the three new suites hold the named grouping, order, hiding, slash, coding, import, panel and key tests and sit in TEST_FILTERS"

# 5. Design system.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/design-system/README.md "### Described lists and the skills menu" || leg=0
  has "$CODE" app/design-system/README.md "Untitled UI's advanced dropdown search" || leg=0
  has "$CODE" app/design-system/README.md "- **Preview footer.** \`MuesliAction.preview\`" || leg=0
  has "$CODE" app/design-system/muesli-design-system.html '<h3 id="skills-menu">Described List and Skills Menu</h3>' || leg=0
  has "$CODE" app/design-system/styles/mapping.md "Command menu, as a described list" || leg=0
  # The additions add no color: the role map is unchanged from the base.
  [ "$(blob "$BASE_COMMIT" app/design-system/styles/mapping.md | sed -n '/role-map:start/,/role-map:end/p')" \
    = "$(blob "$CODE" app/design-system/styles/mapping.md | sed -n '/role-map:start/,/role-map:end/p')" ] || leg=0
  for f in "$MODEL" "$SHEET"; do
    grep -Eq 'Color\(red:|Color\(hex:|#[0-9A-Fa-f]{6}|NSColor\(' <<< "$(blob "$CODE" "$f")" && leg=0
  done
fi
report "$leg" "design system documents the described list in README, HTML and mapping with the reference named, with no new color role and no raw color"

# 6. Docs aligned.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/feature-catalog/meeting-chat/chat-skills.md "Origin: fork-added (chat-skills-menu)" || leg=0
  has "$CODE" app/feature-catalog/meeting-chat/chat-skills.md "Hiding a skill removes it from the menu, the \"/\" list and the plus menu only." || leg=0
  has "$CODE" app/feature-catalog/meeting-chat/meeting-chat.md "[chat-skills.md](chat-skills.md)" || leg=0
  has "$CODE" app/feature-catalog/feature-catalog.md "See [\`meeting-chat/chat-skills.md\`](meeting-chat/chat-skills.md)" || leg=0
  has "$CODE" app/manual-testing-playbook/meeting-chat/chat-skills.md "# MUE-277 -- Chat skills" || leg=0
  has "$CODE" app/manual-testing-playbook/manual-testing-playbook.md "| MUE-277 | Chat skills | Meeting chat |" || leg=0
  has "$CODE" app/changelog/v0.1.1.0.md "## Chat Skills Menu" || leg=0
  has "$CODE" app/ARCHITECTURE.md "ChatSkillsManagerView" || leg=0
  grep -qx $'chat-skills-menu\t-\tfeature' <<< "$(blob "$CODE" app/fork/features.tsv)" || leg=0
fi
report "$leg" "catalog, playbook, changelog, architecture and features list describe the skills menu"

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
       && grep -q 'Suite "Chat skills catalog" passed' "$log" \
       && grep -q 'Suite "Chat skills hiding and slash list" passed' "$log" \
       && grep -q 'Suite "Chat skills menu panel" passed' "$log" \
       && grep -q 'Suite "Chat popover layout" passed' "$log"; then
      leg=1
    fi
  fi
  report "$leg" "scratch/gate$n.log is bound to HEAD's app tree, passes with ${count:-no} tests at or above $MIN_TESTS and runs the three new suites and the chat layout suite"
done

# 10. Render pages: the chat pictures at HEAD, indexed, on the contact sheet, nonblank,
# and drawn under a synthetic home with the index Head naming the code commit.
leg=1
shots="19-chat-window 19b-chat-window-conversation 19i-chat-skills-menu 19j-chat-skills-slash 19k-chat-skills-manager"
for s in $shots; do
  git cat-file -e "HEAD:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null || leg=0
  has HEAD app/assets/screenshots/screens/index.md "| $s |" || leg=0
  has HEAD app/assets/screenshots/screens/contact-sheet.html "dark/$s.png" || leg=0
done
[ -n "$CODE" ] && has HEAD app/assets/screenshots/screens/index.md "Head: $CODE" || leg=0
# The three skills pictures are new: the base has none of them.
for s in 19i-chat-skills-menu 19j-chat-skills-slash 19k-chat-skills-manager; do
  git cat-file -e "$BASE_COMMIT:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null && leg=0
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
report "$leg" "chat renders and the three new skills ones are committed, indexed, on the contact sheet, nonblank, new against the base and drawn in one $RENDER_COUNT-picture run at the code commit"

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
row "manual: skills menu" "manual: the sparkle opens the grouped menu under it with the tip on a first open, typing filters on the line too, Return tags the skill without sending and Escape closes"
row "manual: slash list" "manual: / shows the same groups with a line per row, a hidden skill appears only for a search and is marked Hidden, and Return or Tab tags it"
row "manual: manage skills" "manual: Manage skills opens the sheet, Show in menu hides and shows, drag and Option-Command arrows reorder inside a group, and Edit, Duplicate and Delete reach the editor and the confirmation"
row "manual: import keeps description" "manual: importing a SKILL.md with a description shows that line under the skill and marks it Imported"
row "VoiceOver: skills" "VoiceOver: the sparkle reads Skills, rows read title, line and badges, the group headers and the preview read, and the sheet's rows read their state and offer show, hide and move actions"
echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
