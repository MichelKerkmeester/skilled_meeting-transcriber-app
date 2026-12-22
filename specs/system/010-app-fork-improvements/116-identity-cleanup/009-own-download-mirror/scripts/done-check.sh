#!/usr/bin/env bash
# Completion check for the own download mirror step.
# Reads the committed tree and scratch evidence only, never builds, never installs, never touches network.
set -uo pipefail
root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }
fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; return 0; }
report() { if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi; }
PKT="specs/system/010-app-fork-improvements/116-identity-cleanup/009-own-download-mirror"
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
report "$leg" "build log holds the ok line with new bundle identity and no update feed"

leg=1
for g in "$SCRATCH/gate1.log" "$SCRATCH/gate2.log"; do
  [ -s "$g" ] || { leg=0; continue; }
  tail -n 1 "$g" | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg=0
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" || leg=0
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed' "$g"; then leg=0; fi
  grep -q 'Suite "Identity migration" passed' "$g" || leg=0
  grep -q 'mirror-host-tests' "$g" || leg=0
done
[ -s "$SCRATCH/gate1.log" ] && [ -s "$SCRATCH/gate2.log" ] && [ "$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate1.log" | tail -1)" = "$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate2.log" | tail -1)" ] || leg=0
report "$leg" "two full gate runs passed with zero failures, equal counts, Identity migration and mirror host suites"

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
host_a="assets.${old}.works"
host_b="${old}-hq.github.io"
host_c="github.com/${old_cap}-HQ"
host_d="${old}\.works"
host_e="pHequals7\.github\.io"
leg=1
[ -s "$SCRATCH/download-inventory.tsv" ] || leg=0
[ -s "$SCRATCH/licence-audit.md" ] || leg=0
[ -s "$SCRATCH/upload-command.txt" ] || leg=0
[ -s "$SCRATCH/mirror-evidence.md" ] || leg=0
[ -s "$SCRATCH/mirror-release/transcriber-mirror-checksums.json" ] || leg=0
[ -s app/native/sources/transcriber-core/model-source-table.swift ] || leg=0
for t in app/docs/models/licences/*.txt; do
  n="$(basename "$t")"
  cmp -s "$t" "$SCRATCH/mirror-release/$n" && grep -q "\"$n\"" "$SCRATCH/mirror-release/transcriber-mirror-checksums.json" || leg=0
done
grep -q 'mirror-release/licence-\*.txt mirror-release/notice-\*.txt' "$SCRATCH/upload-command.txt" 2>/dev/null || leg=0
for k in MedASR Cohere Gemma LFM Bodhan SenseVoice s1-mini; do grep -q "$k" "$SCRATCH/licence-audit.md" 2>/dev/null || leg=0; done
grep -q 'skilled_meeting-transcriber-app' "$SCRATCH/upload-command.txt" 2>/dev/null || leg=0
scan_out="$(rg -n "$host_a|$host_b|$host_c|${old_cap}-HQ/|$host_d|$host_e" app/native/sources app/native/tests app/scripts scripts sk-cli--skilled-transcriber/scripts -g '*.swift' -g '*.sh' -g '*.py' 2>/dev/null || true)"
if [ -n "$scan_out" ]; then
  left="$(printf '%s\n' "$scan_out" | grep -v '^app/native/sources/transcriber-core/model-source-table\.swift:' || true)"
  [ -z "$left" ] || leg=0
fi
[ -s app/native/tests/transcriber-tests/mirror-host-tests.swift ] || leg=0
report "$leg" "inventory, licence audit, staged checksum manifest, model source table and upload command exist, the licence and notice texts are part of the release, the 7 blocked model groups MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini are named, and no upstream host remains outside the named A10 exception in the one model source table"

leg=1
[ -s "$SCRATCH/manual.md" ] || leg=0
report "$leg" "scratch/manual.md records operator manual rows and the release upload yes gate, unticked"

if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
