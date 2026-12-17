#!/usr/bin/env bash
# Item completion check for the People editable table on the shared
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

PKT="specs/system/010-app-fork-improvements/089-people-inline-fields"
SCRATCH="$PKT/scratch"
BASE_COMMIT="f207cbc5"
MIN_TESTS=2928
SRC="app/muesli-native/sources"
TESTS="app/muesli-native/tests/muesli-tests"
VIEW="$SRC/muesli-native-app/people-view.swift"
RULES="$SRC/muesli-native-app/people-table-layout.swift"
ROWS="$SRC/muesli-native-app/people-table.swift"
MODEL="$SRC/muesli-native-app/people-view-model.swift"
PIECES="$SRC/muesli-native-app/person-voice-detail-view.swift"
STORE="$SRC/muesli-core/speaker-identity-store.swift"
TABLE_RULES="$SRC/muesli-native-app/muesli-inline-table-layout.swift"
TABLE_VIEWS="$SRC/muesli-native-app/muesli-inline-table.swift"
KEYS="$SRC/muesli-native-app/muesli-list-keyboard.swift"
TABLE_TESTS="$TESTS/people-table-tests.swift"
SHARED_TESTS="$TESTS/muesli-inline-table-tests.swift"
ROUTING_TESTS="$TESTS/meetings-list-layout-tests.swift"
RENDER_TESTS="$TESTS/screenshot-reference-render-tests.swift"

# Reads a file from a commit, or nothing.
blob() { git show "$1:$2" 2>/dev/null; }
# A here-string, not a pipe: grep -q exits early and pipefail would read the
# writer's SIGPIPE as a miss.
has() { grep -Fq -- "$3" <<< "$(blob "$1" "$2")"; }

# 0. Code commit: the feature commit with the packet Spec trailer on this branch.
CODE="$(git log HEAD --format=%H --grep='^Spec: system/010-app-fork-improvements/089-people-inline-fields$' \
  --grep='^feat(app): ' --all-match -n 1 2>/dev/null | sed -n '1p')"
if [ -n "$CODE" ] && git merge-base --is-ancestor "$BASE_COMMIT" "$CODE" 2>/dev/null; then
  say OK "code commit ${CODE:0:8} carries the packet Spec trailer and builds on $BASE_COMMIT"
else
  CODE=""
  say FAIL "no feat(app) commit on this branch carries the packet Spec trailer"
fi

# 1. Shared component additions in code.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in "struct MuesliTableSortMemory" "enum MuesliTablePinnedGroup"; do
    has "$CODE" "$TABLE_RULES" "$want" || leg=0
  done
  for want in "struct MuesliTableGroupHeader" "struct MuesliTableDisclosure" "struct MuesliTableChildRow"; do
    has "$CODE" "$TABLE_VIEWS" "$want" || leg=0
  done
  has "$CODE" "$KEYS" "takesSideArrows: Bool = false" || leg=0
fi
report "$leg" "shared group line, disclosure, child row, sort memory and opt-in side arrows are in the code commit"

# 2. People table in code, with the pane and the hero gone.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in "enum PeopleSortKey" "struct PeopleSort: Equatable" "typealias PeopleCell" "static func sorted(" \
              "static func outcome(" "static func takesBareKeys(" "static let renameNote"; do
    has "$CODE" "$RULES" "$want" || leg=0
  done
  for want in "struct PeopleTableRow" "struct PeopleVoiceCell" "struct PeopleVoiceTableRow" "MuesliInlineTextCell("; do
    has "$CODE" "$ROWS" "$want" || leg=0
  done
  for want in "MuesliTableHeader(" "MuesliTableSortChip(" "MuesliTableGroupHeader(" "private func escapeCell()" \
              "private func moveFocus(" "private func play(" "private func toggleFold("; do
    has "$CODE" "$VIEW" "$want" || leg=0
  done
  for want in "func loadFoldedMeetings(" "func firstSample(" "store.meetingPersonFacts()"; do
    has "$CODE" "$MODEL" "$want" || leg=0
  done
  has "$CODE" "$STORE" "public func meetingPersonFacts()" || leg=0
  # The pane and the hero are gone, and the rename alert with them.
  grep -Eq "struct PersonVoiceDetailView|struct UnnamedVoiceDetailView" <<< "$(blob "$CODE" "$PIECES")" && leg=0
  grep -Eq "struct PeopleSectionHero|renameTarget" <<< "$(blob "$CODE" "$VIEW")" && leg=0
  # Emails stay read-only: the store gains no email write.
  [ "$(blob "$BASE_COMMIT" "$STORE" | grep -c 'INSERT.*meeting_person_emails\|UPDATE meeting_person_emails')" \
    = "$(blob "$CODE" "$STORE" | grep -c 'INSERT.*meeting_person_emails\|UPDATE meeting_person_emails')" ] || leg=0
  git diff --quiet "$BASE_COMMIT" "$CODE" -- app/database-schema.md 2>/dev/null || leg=0
fi
report "$leg" "People table, rows, inline name, playback, folds and the facts read are in the code commit, with the pane gone and no email write"

# 3. Named tests, registered in the gate filters.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in '@Suite("People table")' "func everyColumnSorts" "func emailsAndTies" "func unnamedStayPinned" \
              "func headerClicks" "func sortMemory" "func commitAndRevert" "func keys" "func bareKeys" \
              "func tabWalksNames" "func narrowWindowKeepsNameAndVoice" "func searchFindsEmail" "func words" \
              '@Suite("People facts read", .serialized)' "func factsPerPerson"; do
    has "$CODE" "$TABLE_TESTS" "$want" || leg=0
  done
  has "$CODE" "$SHARED_TESTS" "func pinnedGroupAndSortMemory" || leg=0
  has "$CODE" "$ROUTING_TESTS" "func sideArrowsAreOptIn" || leg=0
  filters="$(blob "$CODE" scripts/fork.sh | awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/ /,"");print}')"
  for suite in PeopleTableTests PeopleFactsReadTests PeopleListLayoutTests MuesliInlineTableTests MuesliKeyRoutingTests; do
    grep -qx "$suite" <<< "$filters" || leg=0
  done
fi
report "$leg" "PeopleTableTests and PeopleFactsReadTests hold the named sorting, commit, revert and keyboard tests and sit in TEST_FILTERS"

# 4. Design system.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/design-system/README.md "- **Pinned group.** \`MuesliTableGroupHeader\`" || leg=0
  has "$CODE" app/design-system/README.md "- **Disclosure and child rows.**" || leg=0
  has "$CODE" app/design-system/README.md "- **Sort memory.**" || leg=0
  has "$CODE" app/design-system/muesli-design-system.html "People: pinned group, disclosure, read-only cells and the voice cell" || leg=0
  has "$CODE" app/design-system/styles/mapping.md "Section header, as a pinned table group" || leg=0
  # The additions add no color: the role map is unchanged from the base.
  [ "$(blob "$BASE_COMMIT" app/design-system/styles/mapping.md | sed -n '/role-map:start/,/role-map:end/p')" \
    = "$(blob "$CODE" app/design-system/styles/mapping.md | sed -n '/role-map:start/,/role-map:end/p')" ] || leg=0
  # No raw color in the new or changed table code.
  for f in "$TABLE_RULES" "$TABLE_VIEWS" "$RULES" "$ROWS"; do
    grep -Eq 'Color\(red:|#[0-9A-Fa-f]{6}|NSColor\(' <<< "$(blob "$CODE" "$f")" && leg=0
  done
fi
report "$leg" "design system documents the People parts in README, HTML and mapping, with no new color role and no raw color"

# 5. Docs aligned.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/feature-catalog/meetings-library/people-page.md "The page is a Finder list view" || leg=0
  has "$CODE" app/feature-catalog/meetings-library/people-page.md "### Editing a name" || leg=0
  has "$CODE" app/feature-catalog/meetings-library/voice-samples.md "The Voice cell of a person's row counts the stored samples" || leg=0
  has "$CODE" app/manual-testing-playbook/meetings-library/people-page.md "Press Space, listen, then press Space again." || leg=0
  has "$CODE" app/changelog/v0.1.1.0.md "## People Table" || leg=0
  has "$CODE" README.md "People is a sortable table of everyone with a stored voice" || leg=0
  # No playbook step still reads the retired pane.
  git grep -q -F "in the pane on the right" "$CODE" -- app/manual-testing-playbook/meetings-library && leg=0
  git grep -q -F "**Last heard**" "$CODE" -- app/manual-testing-playbook/meetings-library && leg=0
fi
report "$leg" "catalog, playbook, changelog and README describe the table and no playbook step reads the retired pane"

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
  git diff --quiet "$sha" HEAD -- app/muesli-native scripts/fork.sh 2>/dev/null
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
       && grep -q 'Suite "People table" passed' "$log" && grep -q 'Suite "People facts read" passed' "$log" \
       && grep -q 'Suite "Muesli inline table" passed' "$log"; then
      leg=1
    fi
  fi
  report "$leg" "scratch/gate$n.log is bound to HEAD's app tree, passes with ${count:-no} tests at or above $MIN_TESTS and runs both new suites and the shared one"
done

# 9. Render pages: the People pictures at HEAD, indexed, on the contact sheet, nonblank,
# and drawn under a synthetic home with the index Head naming the code commit.
leg=1
shots="12-people 12b-people-action-panel 12c-people-editing 12d-people-200 12e-people-min 13-people-empty context-menu-people"
for s in $shots; do
  git cat-file -e "HEAD:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null || leg=0
  has HEAD app/assets/screenshots/screens/index.md "| $s |" || leg=0
  has HEAD app/assets/screenshots/screens/contact-sheet.html "dark/$s.png" || leg=0
done
for g in people-parts inline-table-parts; do
  git cat-file -e "HEAD:app/assets/screenshots/components/dark/$g.png" 2>/dev/null || leg=0
  has HEAD app/assets/screenshots/components/index.md "| $g |" || leg=0
done
[ -n "$CODE" ] && has HEAD app/assets/screenshots/screens/index.md "Head: $CODE" || leg=0
# The table pictures changed from the base.
[ "$(git rev-parse "$BASE_COMMIT:app/assets/screenshots/screens/dark/12-people.png" 2>/dev/null)" \
  != "$(git rev-parse "HEAD:app/assets/screenshots/screens/dark/12-people.png" 2>/dev/null)" ] || leg=0
if [ -s "$SCRATCH/render.log" ]; then
  grep -q 'SCREENSHOT-RENDER wrote 197 pictures' "$SCRATCH/render.log" || leg=0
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
report "$leg" "People renders are committed, indexed, on the contact sheet, nonblank, changed from the base and drawn in one 197-picture run at the code commit"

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
row "manual: focus and hit testing" "manual: a click on a name gives it the caret, a click on a row's plain parts selects it and saves the name left, and a click on a Contacts name shows its note"
row "manual: IME and dictation" "manual: input methods, dictation into a name, paste and undo work in the name field"
row "manual: keyboard" "manual: Return, Escape, Tab, Space and the Right and Left Arrow keys behave as the playbook says, and Space still types in a non-empty search"
row "manual: playback" "manual: the play button and Space play the newest sample of a person and an unnamed voice's own sample, and stop it"
row "manual: zoom and narrow window" "manual: the page holds at 200 percent zoom and at the 520 point minimum window"
row "VoiceOver: table" "VoiceOver: each row reads its name and fields, headers read their sort, the pinned group reads its count, and the play and fold actions work"
echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
