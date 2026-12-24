#!/usr/bin/env bash
# Item completion check for this port phase. Planning legs read the packet docs,
# the parent registration and the 086 research, and pass now. Build legs read the
# app source and the gate filters, and stay FAIL until the build lane lands them,
# so the script exits 1 while the phase is planned and not built. Read-only and
# fast: no builds, no test suites and no network.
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

PKT="specs/system/010-app-fork-improvements/100-veil-port-overlay-artwork"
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

# 4. Build leg: the artwork sources exist.
leg=1
for f in animated-backgrounds.swift shader-background.swift compositions.swift urgency-motion.swift; do
  [ -s "app/native/sources/native-app/overlay-artwork/$f" ] || leg=0
done
[ -s app/native/tests/transcriber-tests/overlay-artwork-tests.swift ] || leg=0
report "$leg" "the artwork sources and test suite exist under overlay-artwork"

# 5. Build leg: the artwork suite is registered.
leg=0
grep -q 'OverlayArtworkTests' scripts/fork.sh && leg=1
report "$leg" "the artwork suite sits in TEST_FILTERS in scripts/fork.sh"

echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
