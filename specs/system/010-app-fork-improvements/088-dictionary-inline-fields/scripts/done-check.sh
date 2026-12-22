#!/usr/bin/env bash
# Item completion check for the Dictionary editable table and the shared
# inline-table component. Code, test, doc and render legs read the code commit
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

PKT="specs/system/010-app-fork-improvements/088-dictionary-inline-fields"
SCRATCH="$PKT/scratch"
BASE_COMMIT="b57d455b"
MIN_TESTS=2928
SRC="app/native/sources"
TESTS="app/native/tests/transcriber-tests"
VIEW="$SRC/native-app/dictionary-view.swift"
LAYOUT="$SRC/native-app/dictionary-list-layout.swift"
CORE="$SRC/transcriber-core/dictionary-browser.swift"
TABLE_RULES="$SRC/native-app/inline-table-layout.swift"
TABLE_VIEWS="$SRC/native-app/transcriber-inline-table.swift"
FIELD="$SRC/native-app/control-styles.swift"
TABLE_TESTS="$TESTS/dictionary-table-tests.swift"
SHARED_TESTS="$TESTS/inline-table-tests.swift"
RENDER_TESTS="$TESTS/screenshot-reference-render-tests.swift"

# Reads a file from a commit, or nothing.
blob() { git show "$1:$2" 2>/dev/null; }
# A here-string, not a pipe: grep -q exits early and pipefail would read the
# writer's SIGPIPE as a miss.
has() { grep -Fq -- "$3" <<< "$(blob "$1" "$2")"; }

# 0. Code commit: the feature commit with the packet Spec trailer on this branch.
CODE="$(git log HEAD --format=%H --grep='^Spec: system/010-app-fork-improvements/088-dictionary-inline-fields$' \
  --grep='^feat(app): ' --all-match -n 1 2>/dev/null | sed -n '1p')"
if [ -n "$CODE" ] && git merge-base --is-ancestor "$BASE_COMMIT" "$CODE" 2>/dev/null; then
  say OK "code commit ${CODE:0:8} carries the packet Spec trailer and builds on $BASE_COMMIT"
else
  CODE=""
  say FAIL "no feat(app) commit on this branch carries the packet Spec trailer"
fi

# 1. Shared component in code.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in "enum TranscriberInlineTableMetrics" "struct TranscriberTableColumn<" "static func layout<" "static func headerClick<" \
              "enum TranscriberInlineTableFocus" "struct TranscriberInlineEdit<" "var escape: Escape"; do
    has "$CODE" "$TABLE_RULES" "$want" || leg=0
  done
  for want in "enum TranscriberInlineCellState" "func transcriberInlineCell(" "struct TranscriberInlineTextCell<" \
              "struct TranscriberTableHeader<" "struct TranscriberTableSortChip<" "struct TranscriberInlineMeter"; do
    has "$CODE" "$TABLE_VIEWS" "$want" || leg=0
  done
  has "$CODE" "$FIELD" "restingText: AttributedString? = nil" || leg=0
fi
report "$leg" "shared inline-table rules and views are in the code commit, and transcriberField takes a resting text"

# 2. Dictionary table in code.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in "public enum DictionarySortKey" "public struct DictionarySort: Hashable" "public func clicked(" \
              "private static func sortedMissingLast<"; do
    has "$CODE" "$CORE" "$want" || leg=0
  done
  for want in "enum DictionaryTable" "typealias DictionaryCell" "static func stepped(" "cellFocused: Bool" \
              "case moveUp, moveDown, edit, commitCell, escapeCell"; do
    has "$CODE" "$LAYOUT" "$want" || leg=0
  done
  for want in "struct DictionaryTableRow" "struct DictionaryMatchCell" "struct DictionaryTagsCell" \
              "struct DictionaryNewWordRow" "struct DictionaryThresholdPopover" "TranscriberTableHeader(" \
              "TranscriberTableSortChip(" "private func escapeCell()" "private func moveFocus("; do
    has "$CODE" "$VIEW" "$want" || leg=0
  done
  # The old edit row and its two-tag chips are gone.
  grep -Eq "struct DictionaryEditRow|struct DictionaryWordChips" <<< "$(blob "$CODE" "$VIEW")" && leg=0
  # The replacement and band filters stay.
  has "$CODE" "$VIEW" 'Section("Show")' || leg=0
  has "$CODE" "$VIEW" 'Section("Threshold")' || leg=0
fi
report "$leg" "Dictionary table, cells, new word row, Match popover and keys are in the code commit, with the filters kept"

# 3. Named tests, registered in the gate filters.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in '@Suite("Dictionary table")' "func everyColumnSorts" "func legacySortsStay" "func headerClicks" \
              "func savingACellKeepsTheRest" "func commitAndRevert" "func thresholdSteps" \
              "func narrowWindowKeepsTheEditableCells" "func tabWalksTheTable" "func cellKeys" "func addedLabels"; do
    has "$CODE" "$TABLE_TESTS" "$want" || leg=0
  done
  for want in '@Suite("Skilled Transcriber inline table")' "func wideTableSharesTheSpareWidth" "func narrowTableDropsInOrder" \
              "func headerClickSortsAndReverses" "func tabOrder" "func commitSavesChangedText" "func emptyCells" \
              "func escapeRevertsThenLeaves" "func cellChrome"; do
    has "$CODE" "$SHARED_TESTS" "$want" || leg=0
  done
  filters="$(blob "$CODE" scripts/fork.sh | awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/ /,"");print}')"
  for suite in DictionaryTableTests TranscriberInlineTableTests DictionaryBrowserTests; do
    grep -qx "$suite" <<< "$filters" || leg=0
  done
fi
report "$leg" "DictionaryTableTests and TranscriberInlineTableTests hold the named sorting, commit, revert and keyboard tests and sit in TEST_FILTERS"

# 4. Design system.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/design-system/README.md "### Editable tables" || leg=0
  has "$CODE" app/design-system/README.md "transcriber-inline-table.swift" || leg=0
  has "$CODE" app/design-system/design-system.html 'id="editable-table"' || leg=0
  has "$CODE" app/design-system/styles/mapping.md "Inset input field, as a table cell" || leg=0
  # The component adds no color: the role map is unchanged from the base.
  [ "$(blob "$BASE_COMMIT" app/design-system/styles/mapping.md | sed -n '/role-map:start/,/role-map:end/p')" \
    = "$(blob "$CODE" app/design-system/styles/mapping.md | sed -n '/role-map:start/,/role-map:end/p')" ] || leg=0
  # No raw color in the new code.
  for f in "$TABLE_RULES" "$TABLE_VIEWS"; do
    grep -Eq 'Color\(red:|#[0-9A-Fa-f]{6}|NSColor\(' <<< "$(blob "$CODE" "$f")" && leg=0
  done
fi
report "$leg" "design system documents the editable table in README, HTML and mapping, with no new color role and no raw color"

# 5. Docs aligned.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/feature-catalog/dictionary/dictionary-screen.md "The page is an editable table" || leg=0
  has "$CODE" app/feature-catalog/dictionary/dictionary-search-sort.md "A click on a column header sorts by it" || leg=0
  has "$CODE" app/feature-catalog/dictionary/matching-threshold.md "Left and Right arrows step the threshold" || leg=0
  has "$CODE" app/manual-testing-playbook/dictionary/dictionary-screen.md "Click the **Added** column header." || leg=0
  has "$CODE" app/manual-testing-playbook/dictionary/matching-threshold.md "press the Right Arrow key twice" || leg=0
  has "$CODE" app/changelog/v0.1.1.0.md "## Dictionary Table" || leg=0
  has "$CODE" README.md "a dictionary of custom words you edit in place in a sortable table" || leg=0
  git grep -q -F "**Replace with**" "$CODE" -- app/manual-testing-playbook && leg=0
fi
report "$leg" "catalog, playbook, changelog and README describe the table and no playbook step names the old Replace with field"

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

# 7. Build log.
leg=0
if bound "$SCRATCH/build.log" && grep -q '^ok    .*Skilled Transcriber.app: signature' "$SCRATCH/build.log" \
   && grep -q '^build exit=0' "$SCRATCH/build.log"; then
  leg=1
fi
report "$leg" "scratch/build.log is bound to HEAD's app tree, prints the fork.sh ok line and build exit=0"

# 8. Two gate logs.
for n in 1 2; do
  leg=0
  log="$SCRATCH/gate$n.log"
  if bound "$log" && grep -q '^gate exit=0' "$log"; then
    line="$(grep -oE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" | tail -1)"
    count="$(sed -E 's/Test run with ([0-9]+) tests.*/\1/' <<< "$line")"
    if [[ "$count" =~ ^[0-9]+$ ]] && [ "$count" -ge "$MIN_TESTS" ] \
       && ! grep -qE 'Test run with [0-9]+ tests? in [0-9]+ suites? failed|issue[s]? recorded' "$log" \
       && grep -q 'Suite "Dictionary table" passed' "$log" && grep -q 'Suite "Skilled Transcriber inline table" passed' "$log"; then
      leg=1
    fi
  fi
  report "$leg" "scratch/gate$n.log is bound to HEAD's app tree, passes with ${count:-no} tests at or above $MIN_TESTS and runs both new suites"
done

# 9. Render pages: the Dictionary pictures at HEAD, indexed, on the contact sheet, nonblank,
# and drawn under a synthetic home with the index Head naming the code commit.
leg=1
shots="17-dictionary 17b-dictionary-editing 17c-dictionary-action-panel 17d-dictionary-bulk 17e-dictionary-search 17f-dictionary-200 17g-dictionary-min 18-dictionary-empty context-menu-dictionary"
for s in $shots; do
  git cat-file -e "HEAD:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null || leg=0
  has HEAD app/assets/screenshots/screens/index.md "| $s |" || leg=0
  has HEAD app/assets/screenshots/screens/contact-sheet.html "dark/$s.png" || leg=0
done
for g in dictionary-parts inline-table-parts; do
  git cat-file -e "HEAD:app/assets/screenshots/components/dark/$g.png" 2>/dev/null || leg=0
  has HEAD app/assets/screenshots/components/index.md "| $g |" || leg=0
done
[ -n "$CODE" ] && has HEAD app/assets/screenshots/screens/index.md "Head: $CODE" || leg=0
# The table pictures changed from the base.
[ "$(git rev-parse "$BASE_COMMIT:app/assets/screenshots/screens/dark/17-dictionary.png" 2>/dev/null)" \
  != "$(git rev-parse "HEAD:app/assets/screenshots/screens/dark/17-dictionary.png" 2>/dev/null)" ] || leg=0
if [ -s "$SCRATCH/render.log" ]; then
  grep -q 'SCREENSHOT-RENDER wrote 194 pictures' "$SCRATCH/render.log" || leg=0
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
report "$leg" "Dictionary renders are committed, indexed, on the contact sheet, nonblank, changed from the base and drawn in one 194-picture run at the code commit"

# 10. Packet docs.
leg=1
for f in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json \
         graph-metadata.json goal.md decision.md research/research.md; do
  [ -s "$PKT/$f" ] || leg=0
done
[ -d "$PKT/research/references" ] && leg=0
grep -Eq '\.(jpe?g|webp)$' <<< "$(git ls-files "$PKT")" && leg=0
report "$leg" "packet docs are present and no third-party reference image is tracked"

# 11. Manual checks in the running app, the operator's after an install.
manual="$SCRATCH/manual.md"
row() {
  if [ -s "$manual" ] && grep -Fq -- "- [x] $1" "$manual"; then
    say OK "$2"
  else
    say FAIL "$2 (operator: tick '$1' in scratch/manual.md after checking the installed app)"
  fi
}
row "manual: focus and hit testing" "manual: a click on any cell gives it the caret, and a click on a row's plain parts selects it and saves the cell left"
row "manual: IME and dictation" "manual: input methods, dictation into a cell, paste and undo work in Heard as and Write as"
row "manual: keyboard" "manual: Tab, Shift-Tab, Return, Escape and the Match arrows behave as the playbook says"
row "manual: zoom and narrow window" "manual: the page holds at 200 percent zoom and at the 520 point minimum window"
row "VoiceOver: table" "VoiceOver: each row reads its word, replacement, match, tags and date, headers read their sort, and the Match cell adjusts"

echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
