#!/usr/bin/env bash
# Item completion check for this port phase. The planning legs read the packet docs,
# the parent registration and the 086 research. The build legs check the board
# sources, all four test suites and the gate filters. Read-only and fast: no builds,
# no test suites and no network.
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

PKT="specs/system/010-app-fork-improvements/102-veil-port-notes-board"
PARENT="specs/system/010-app-fork-improvements"
folder="$(basename "$PKT")"

# 1. Packet docs present.
leg=1
for f in spec.md plan.md tasks.md checklist.md description.json graph-metadata.json scripts/done-check.sh; do
  [ -s "$PKT/$f" ] || leg=0
done
report "$leg" "packet docs are present"

# 2. Parent registration: the phase map row and the children_ids entry.
leg=1
grep -Fq "$folder" "$PARENT/spec.md" || leg=0
grep -Fq "system/010-app-fork-improvements/$folder" "$PARENT/graph-metadata.json" || leg=0
report "$leg" "the parent phase map and graph metadata register $folder"

# 3. The 086 research names this phase in its port plan.
leg=0
grep -Fq "$folder" "$PARENT/086-veil-feature-port/research/research.md" && leg=1
report "$leg" "the 086 research names $folder in the phased port plan"

# 4. Build leg: the board sources and test suites exist.
leg=1
for f in board-store.swift board-metrics.swift board-filter.swift masonry-layout.swift note-card.swift note-editor.swift rich-text.swift note-markdown.swift task-rail.swift task-parser.swift notes-area.swift board-view.swift; do
  [ -s "app/native/sources/native-app/board/$f" ] || leg=0
done
[ -s app/native/tests/transcriber-tests/board-store-tests.swift ] || leg=0
[ -s app/native/tests/transcriber-tests/task-parser-tests.swift ] || leg=0
[ -s app/native/tests/transcriber-tests/note-markdown-tests.swift ] || leg=0
[ -s app/native/tests/transcriber-tests/board-layout-tests.swift ] || leg=0
report "$leg" "the board sources and all four test suites exist under board"

# 5. Build leg: every board suite is registered in TEST_FILTERS.
leg=1
grep -q 'BoardStoreTests' scripts/fork.sh || leg=0
grep -q 'TaskParserTests' scripts/fork.sh || leg=0
grep -q 'NoteMarkdownTests' scripts/fork.sh || leg=0
grep -q 'BoardLayoutTests' scripts/fork.sh || leg=0
report "$leg" "the board suites sit in TEST_FILTERS in scripts/fork.sh"

echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
