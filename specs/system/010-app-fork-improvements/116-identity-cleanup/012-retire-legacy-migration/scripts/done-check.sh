#!/usr/bin/env bash
# Completion check for the final identity cleanup child.
# Reads the committed tree and scratch evidence only, never builds, never installs, never touches network.
set -uo pipefail
root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }
fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; return 0; }
report() { if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi; }
PKT="specs/system/010-app-fork-improvements/116-identity-cleanup/012-retire-legacy-migration"
SCRATCH="$PKT/scratch"
# The loop packet belongs to the orchestrator and quotes the commands of this cleanup.
LOOP_EXCLUDED=":(exclude)specs/system/010-app-fork-improvements/113-loop-finish-all-open-and"
old_a="mu"
old_b="esli"
old="${old_a}${old_b}"
old_cap="Mu${old_b}"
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
  if grep -q 'Suite "Identity migration" passed' "$g"; then leg=0; fi
done
[ -s "$SCRATCH/gate1.log" ] && [ -s "$SCRATCH/gate2.log" ] && [ "$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate1.log" | tail -1)" = "$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate2.log" | tail -1)" ] || leg=0
report "$leg" "two full gate runs passed with zero failures, equal test counts and no migration suite line"

leg=1
if [ -d scripts/checks ]; then
  python3 -I -m unittest discover -s scripts/checks -p 'test_*.py' >/dev/null 2>&1 || leg=0
else
  leg=0
fi
report "$leg" "all checker tests pass from scripts/checks"

leg=1
grep -Eq '^Confirmed by the operator on [0-9]{4}-[0-9]{2}-[0-9]{2}: ".+"$' "$PKT/implementation-summary.md" 2>/dev/null || leg=0
[ -s "$SCRATCH/afteridentity-binding.md" ] || leg=0
grep -qi 'afteridentity' "$SCRATCH/afteridentity-binding.md" 2>/dev/null || leg=0
[ -s "$SCRATCH/retirement-delete-list.tsv" ] || leg=0
[ -s "$SCRATCH/encoded-name-scan.md" ] || leg=0
[ -s "$SCRATCH/final-zero-hit.md" ] || leg=0
for k in MedASR Cohere Gemma LFM Bodhan SenseVoice s1-mini; do
  grep -q "$k" "$PKT/spec.md" || leg=0
done
report "$leg" "operator confirmation, afteridentity binding, deletion list, encoded-name scan and final zero-hit evidence exist and the 7 blocked model group names MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini are listed"

leg=1
for g in "$SCRATCH/gate1.log" "$SCRATCH/gate2.log"; do
  grep -q 'Test "a footer an earlier version wrote comes off, and other endings stay" passed' "$g" 2>/dev/null || leg=0
done
report "$leg" "the footer of an export from an earlier version still comes off, covered outside the migration suite"

leg=1
[ ! -e app/native/sources/transcriber-core/legacy-identity-table.swift ] || leg=0
if find app/native -name 'identity-migration*.swift' -o -name 'identity-bootstrap.swift' 2>/dev/null | grep -q .; then leg=0; fi
[ ! -e app/native/tests/transcriber-tests/identity-migration-tests.swift ] || leg=0
if rg -n 'LegacyIdentityTable|IdentityMigrationTests|identity-migration' app/native/sources app/native/tests scripts 2>/dev/null >/dev/null; then leg=0; fi
if rg -n 'IdentityMigrationTests' scripts/gate-config.sh >/dev/null 2>&1; then leg=0; fi
[ -s app/native/sources/transcriber-core/model-source-table.swift ] || leg=0
rg -q 'com\.skilled\.transcriber' app/native/sources/native-app/app-identity.swift 2>/dev/null || leg=0
report "$leg" "migration code, encoded legacy table and migration tests are deleted, IdentityMigrationTests is out of TEST_FILTERS and the new-identity runtime and model source table remain"

leg=1
scan_out="$(rg -n -i "$old" app/native/sources app/native/tests app/scripts scripts app/xcode -g '*.swift' -g '*.sh' -g '*.py' -g '*.m' -g '*.h' -g '*.plist' -g '*.yml' -g '*.yaml' -g '*.entitlements' 2>/dev/null || true)"
if [ -n "$scan_out" ]; then
  left="$(printf '%s\n' "$scan_out" | grep -v '^app/native/sources/transcriber-core/model-source-table\.swift:' || true)"
  [ -z "$left" ] || leg=0
fi
cloud_re="iCloud\.com|${old_cap}SyncZone|${old_cap}TextRecord|${old_cap}BridgeDevice|${old}-text-records|${old}-cksyncengine"
if rg -n -i "$cloud_re" app/native/sources app/native/tests app/scripts scripts app/xcode -g '*.swift' -g '*.sh' -g '*.py' -g '*.m' -g '*.h' -g '*.plist' -g '*.yml' -g '*.yaml' -g '*.entitlements' >/dev/null 2>&1; then leg=0; fi
whole="$(git grep -n -i -e "$old" -- . "$LOOP_EXCLUDED" 2>/dev/null || true)"
if [ -n "$whole" ]; then
  whole_left="$(printf '%s\n' "$whole" | grep -v '^app/native/sources/transcriber-core/model-source-table\.swift:' || true)"
  [ -z "$whole_left" ] || leg=0
fi
paths="$(git ls-files -- . "$LOOP_EXCLUDED" | grep -i -- "$old" | head -3)"
[ -z "$paths" ] || leg=0
report "$leg" "no encoded old names remain and both whole-tree zero-hit commands return only the named A10 exception MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini in the one model source table"

leg=1
[ -s "$SCRATCH/manual.md" ] || leg=0
report "$leg" "scratch/manual.md records operator manual rows, unticked"

if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
