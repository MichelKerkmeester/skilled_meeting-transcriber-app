#!/usr/bin/env bash
# Item completion check for this port phase. The planning legs read the packet docs,
# the parent registration and the 086 research. The build legs check the connector
# sources, the preview renderer, both test suites and the gate filters. Read-only and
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

PKT="specs/system/010-app-fork-improvements/105-veil-port-connector-and-cloud"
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

# 4. Build leg: the connector sources, the preview renderer and both test suites exist.
leg=1
for f in server.swift tools.swift theme-store.swift; do
  [ -s "app/native/sources/transcriber-cli/connector/$f" ] || leg=0
done
[ -s app/native/sources/native-app/overlay-theme-preview.swift ] || leg=0
[ -s app/native/tests/transcriber-tests/connector-protocol-tests.swift ] || leg=0
[ -s app/native/tests/transcriber-tests/connector-tool-tests.swift ] || leg=0
report "$leg" "the connector sources, the preview renderer and both test suites exist"

# 5. Build leg: both connector suites are registered in TEST_FILTERS.
leg=1
grep -q 'ConnectorProtocolTests' scripts/fork.sh || leg=0
grep -q 'ConnectorToolTests' scripts/fork.sh || leg=0
report "$leg" "the connector suites sit in TEST_FILTERS in scripts/fork.sh"

echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
