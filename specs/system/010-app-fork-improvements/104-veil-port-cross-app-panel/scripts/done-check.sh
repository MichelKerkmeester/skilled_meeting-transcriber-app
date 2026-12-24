#!/usr/bin/env bash
# Item completion check for this port phase. Planning legs read the packet docs,
# the parent registration and the 086 research. The phase was dropped, so the
# closure legs read the app source and the gate filters to confirm it stays
# unbuilt and that the drop is recorded. Read-only and fast: no builds, no test
# suites and no network.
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

PKT="specs/system/010-app-fork-improvements/104-veil-port-cross-app-panel"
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

# 4. Closure leg. The phase was dropped, so no cross-app panel source exists.
leg=0
[ ! -e app/native/sources/native-app/cross-app-panel ] && leg=1
report "$leg" "no cross-app panel source exists at app/native/sources/native-app/cross-app-panel (dropped phase)"

# 5. Closure leg. The dropped phase adds no suite to the gate filters.
leg=0
! grep -q 'CrossAppPanelTests' scripts/fork.sh && leg=1
report "$leg" "no cross-app panel suite sits in TEST_FILTERS in scripts/fork.sh (dropped phase)"

# 6. Closure leg. The spec records the drop and the summary records why.
leg=0
grep -q 'Superseded: dropped per the 086 research recommendation' "$PKT/spec.md" && [ -s "$PKT/implementation-summary.md" ] && leg=1
report "$leg" "the packet spec records the superseded status and the implementation summary records why"

echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
