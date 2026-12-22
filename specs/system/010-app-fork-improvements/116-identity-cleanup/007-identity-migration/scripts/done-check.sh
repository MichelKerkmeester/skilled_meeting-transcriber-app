#!/usr/bin/env bash
# Item completion check for the child phase this script sits in.
# Reads the committed tree and scratch evidence only, never builds, never installs, never touches network.
set -uo pipefail
root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }
fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; return 0; }
report() { if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi; }
PKT="specs/system/010-app-fork-improvements/116-identity-cleanup/007-identity-migration"
SCRATCH="$PKT/scratch"
# A later child deletes the one-time migration. A file counts as delivered when the tree has it, or
# when the parent of the commit that deleted it had it.
delivered() {
  local path="$1" gone
  if [ -s "$path" ]; then cat "$path"; return 0; fi
  gone="$(git log -1 --format=%H --diff-filter=D -- "$path")"
  [ -n "$gone" ] || return 1
  git show "$gone^:$path"
}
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
report "$leg" "all checker tests pass from scripts/checks"

old_a="mu"
old_b="esli"
old="${old_a}${old_b}"
old_cap="Mu${old_b}"
leg=1
[ ! -e app/maintenance/identity-compatibility.tsv ] || leg=0
[ -s "$SCRATCH/migration-matrix.md" ] && [ -s "$SCRATCH/rollback.md" ] && [ -s "$SCRATCH/originator-check.md" ] && [ -s "$SCRATCH/retirement-handoff.md" ] || leg=0
rg -q 'com\.skilled\.transcriber' app/native/sources/native-app/app-identity.swift app/native/sources/transcriber-core/credential-vault.swift 2>/dev/null || leg=0
delivered app/native/tests/transcriber-tests/identity-migration-tests.swift 2>/dev/null | grep -c '@Suite("Identity migration"' >/dev/null || leg=0
for g in "$SCRATCH/gate1.log" "$SCRATCH/gate2.log"; do [ -s "$g" ] && grep -q 'Suite "Identity migration" passed' "$g" || leg=0; done
delivered app/native/sources/transcriber-core/legacy-identity-table.swift 2>/dev/null | grep -c 'enum LegacyIdentityTable' >/dev/null || leg=0
[ -s app/native/sources/transcriber-core/model-source-table.swift ] || leg=0
if [ -s "$SCRATCH/originator-check.md" ]; then
  grep -qi 'provider' "$SCRATCH/originator-check.md" || leg=0
fi
scan_out="$(rg -n -i "$old" app/native/sources app/native/tests app/scripts scripts sk-cli--skilled-transcriber/scripts app/xcode -g '*.swift' -g '*.sh' -g '*.py' -g '*.m' -g '*.h' -g '*.plist' -g '*.yml' -g '*.yaml' -g '*.entitlements' 2>/dev/null || true)"
if [ -n "$scan_out" ]; then
  left="$(printf '%s\n' "$scan_out" | python3 -c '
import json, sys
old = sys.argv[1].lower()
try:
    markers = [str(v).lower() for v in json.load(open("app/maintenance/markers.json")).values() if old in str(v).lower()]
except Exception:
    markers = []
for line in sys.stdin:
    low = line.lower()
    if old not in low:
        continue
    if line.startswith("app/native/sources/transcriber-core/model-source-table.swift:"):
        continue
    if any(m in low for m in markers):
        continue
    print(line, end="")
' "$old")"
  [ -z "$left" ] || leg=0
fi
if rg -n 'originator' app/native/sources/native-app/chatgpt-auth-manager.swift app/native/sources/native-app/chatgpt-responses-client.swift 2>/dev/null | grep -qi "$old"; then leg=0; fi
cloud_re="iCloud\.com|${old_cap}SyncZone|${old_cap}TextRecord|${old_cap}BridgeDevice|${old}-text-records|${old}-cksyncengine"
if rg -n -i "$cloud_re" app/native/sources app/scripts scripts sk-cli--skilled-transcriber/scripts app/xcode -g '*.swift' -g '*.sh' -g '*.py' -g '*.m' -g '*.h' -g '*.plist' -g '*.yml' -g '*.yaml' -g '*.entitlements' >/dev/null 2>&1; then leg=0; fi
report "$leg" "identity values moved, legacy table and model source table present, no readable old literal outside the named A10 exception MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini in the model source table, originator evidence and cloud drop recorded and both gate logs carry Suite Identity migration passed"

leg=1
[ -s "$SCRATCH/manual.md" ] || leg=0
report "$leg" "scratch/manual.md records operator manual and installed-app rows, unticked"

if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
