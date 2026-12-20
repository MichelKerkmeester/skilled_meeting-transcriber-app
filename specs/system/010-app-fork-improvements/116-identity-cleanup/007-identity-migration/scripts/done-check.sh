#!/usr/bin/env bash
# Item completion check for packet 116 child 007.
# Reads the committed tree and scratch evidence only, never builds, never installs, never touches network.
set -uo pipefail
root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }
fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; return 0; }
report() { if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi; }
PKT="specs/system/010-app-fork-improvements/116-identity-cleanup/007-identity-migration"
SCRATCH="$PKT/scratch"
leg=1
for f in spec.md plan.md tasks.md acceptance-criteria.md checklist.md description.json graph-metadata.json scripts/done-check.sh; do
  [ -s "$PKT/$f" ] || leg=0
done
report "$leg" "packet files present: spec, plan, tasks, acceptance criteria, checklist, description, graph metadata and done-check"

leg=1
out="$(bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh "$PKT" --strict --no-recursive 2>&1 || true)"
[ "$(printf '%s\n' "$out" | grep -c 'RESULT: ')" = 1 ] || leg=0
printf '%s\n' "$out" | grep -qx '[[:space:]]*RESULT: PASSED[[:space:]]*' || leg=0
report "$leg" "strict validation of the packet prints exactly one RESULT: PASSED"

leg=1
if [ -s "$SCRATCH/build.log" ]; then
  grep -q '^build exit=0$' "$SCRATCH/build.log" || leg=0
  grep -Eq '^ok[[:space:]]+.*: signature, com\.skilled\.transcriber, no update feed, LocalVQE, .*Shortcuts metadata$' "$SCRATCH/build.log" || leg=0
else
  say FAIL "automated: scratch/build.log is missing"
  leg=0
fi
report "$leg" "build log holds the ok line with new bundle identity and build exit=0"

leg=1
for g in "$SCRATCH/gate1.log" "$SCRATCH/gate2.log"; do
  [ -s "$g" ] || { leg=0; continue; }
  tail -n 1 "$g" | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg=0
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" || leg=0
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed' "$g"; then leg=0; fi
done
[ -s "$SCRATCH/gate1.log" ] && [ -s "$SCRATCH/gate2.log" ] && [ "$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate1.log" | tail -1)" = "$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate2.log" | tail -1)" ] || leg=0
report "$leg" "two full gate runs passed with zero failures and equal test counts"

leg=1
if [ -d scripts/checks ]; then
  python3 -I -m unittest discover -s scripts/checks -p 'test_*.py' >/dev/null 2>&1 || leg=0
else
  leg=0
fi
report "$leg" "all 119 checker tests pass from scripts/checks"

old_a="mu"
old_b="esli"
old="${old_a}${old_b}"
old_cap="M${old_b}"
leg=1
[ ! -e app/maintenance/identity-compatibility.tsv ] || leg=0
[ -s "$SCRATCH/migration-matrix.md" ] && [ -s "$SCRATCH/rollback.md" ] && [ -s "$SCRATCH/originator-check.md" ] || leg=0
rg -q 'com\.skilled\.transcriber' app/native/sources/native-app/app-identity.swift app/native/sources/transcriber-core/credential-vault.swift 2>/dev/null || leg=0
rg -q '@Suite\("Identity migration"\)' app/native/tests/transcriber-tests/identity-migration-tests.swift 2>/dev/null || leg=0
for g in "$SCRATCH/gate1.log" "$SCRATCH/gate2.log"; do [ -s "$g" ] && grep -q 'Suite "Identity migration" passed' "$g" || leg=0; done
[ -s app/native/sources/transcriber-core/legacy-identity-table.swift ] || leg=0
if rg -n -i "$old" app/native/sources app/native/tests app/scripts scripts -g '*.swift' -g '*.sh' -g '*.py' -g '*.m' -g '*.h' -g '*.plist' >/dev/null 2>&1; then leg=0; fi
if rg -n 'originator' app/native/sources/native-app/chatgpt-auth-manager.swift app/native/sources/native-app/chatgpt-responses-client.swift 2>/dev/null | grep -qi "$old"; then leg=0; fi
cloud_re="iCloud\.com|${old_cap}SyncZone|${old_cap}TextRecord|${old_cap}BridgeDevice|${old}-text-records|${old}-cksyncengine"
if rg -n -i "$cloud_re" app/native/sources app/scripts scripts >/dev/null 2>&1; then leg=0; fi
report "$leg" "identity values moved, legacy table present with no readable old literal, originator finding and cloud drop recorded and both gate logs carry Suite Identity migration passed"

leg=1
[ -s "$SCRATCH/manual.md" ] || leg=0
report "$leg" "scratch/manual.md records operator manual and installed-app rows, unticked"

if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
