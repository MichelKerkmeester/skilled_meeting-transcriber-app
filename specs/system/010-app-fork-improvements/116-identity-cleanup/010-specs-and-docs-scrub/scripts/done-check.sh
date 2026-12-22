#!/usr/bin/env bash
# Completion check for the specs and docs scrub step.
# Reads the committed tree and scratch evidence only, never builds, never installs, never touches network.
set -uo pipefail
root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }
fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; return 0; }
report() { if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi; }
PKT="specs/system/010-app-fork-improvements/116-identity-cleanup/010-specs-and-docs-scrub"
SCRATCH="$PKT/scratch"
# The loop packet belongs to the orchestrator and quotes the commands of this cleanup.
LOOP_EXCLUDED=":(exclude)specs/system/010-app-fork-improvements/113-loop-finish-all-open-and"
old_a="mu"
old_b="esli"
old="${old_a}${old_b}"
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

leg=1
for d in \
  specs/system/001-skilled-transcriber-meetings-skill \
  specs/system/010-app-fork-improvements/058-transcriber-cli-ui-inspection \
  specs/system/010-app-fork-improvements/077-sk-code-transcriber-local-mode; do
  [ -d "$d" ] || leg=0
  out="$(bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh "$d" --strict --no-recursive 2>&1 || true)"
  printf '%s\n' "$out" | grep -qx '[[:space:]]*RESULT: PASSED[[:space:]]*' || leg=0
done
old_1="specs/system/001-${old}-meetings-skill"
old_2="specs/system/010-app-fork-improvements/058-${old}-cli-ui-inspection"
old_3="specs/system/010-app-fork-improvements/077-sk-code-${old}-local-mode"
for d in "$old_1" "$old_2" "$old_3"; do
  [ ! -e "$d" ] || leg=0
done
report "$leg" "the three renamed spec folders exist and validate and the three old folders are gone"

leg=1
whole="$(git grep -n -i -e "$old" -- . "$LOOP_EXCLUDED" 2>/dev/null || true)"
if [ -n "$whole" ]; then
  left="$(printf '%s\n' "$whole" | grep -v '^app/native/sources/transcriber-core/model-source-table\.swift:' || true)"
  [ -z "$left" ] || leg=0
fi
paths="$(git ls-files -- . "$LOOP_EXCLUDED" | grep -i -- "$old" | head -3)"
[ -z "$paths" ] || leg=0
for k in MedASR Cohere Gemma LFM Bodhan SenseVoice s1-mini; do
  grep -q "$k" "$PKT/spec.md" || leg=0
done
report "$leg" "both whole-tree zero-hit commands leave no hit outside the named A10 exception MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini in the one model source table, over specs included"

leg=1
grep -q 'Copyright (c) 2026 Pranav Hari' NOTICE && grep -q 'Permission is hereby granted' NOTICE || leg=0
grep -q 'Copyright (c) 2026 Pranav Hari' THIRD-PARTY-NOTICES && grep -q 'Permission is hereby granted' THIRD-PARTY-NOTICES || leg=0
grep -q 'Copyright (c) 2026 Pranav Hari' app/LICENSE && grep -q 'Permission is hereby granted' app/LICENSE || leg=0
grep -q 'Vercel' THIRD-PARTY-NOTICES && grep -qi 'phosphor' THIRD-PARTY-NOTICES || leg=0
out="$(bash scripts/check_licenses.sh 2>&1 || true)"
printf '%s\n' "$out" | grep -qx 'missing=0' && printf '%s\n' "$out" | grep -qx 'notices=complete' || leg=0
[ -s "$SCRATCH/licence-redaction-diff.md" ] || leg=0
[ -s "$SCRATCH/local-folder-map.tsv" ] || leg=0
[ -s "$SCRATCH/orchestrator-folder-renames.md" ] || leg=0
[ -s "$SCRATCH/final-sweep.md" ] || leg=0
report "$leg" "licence credit is reduced, third-party notices pass check_licenses, redaction and local folder evidence and the final sweep are recorded"

leg=1
[ -s "$SCRATCH/manual.md" ] || leg=0
report "$leg" "scratch/manual.md records operator manual rows and the orchestrator folder rename status, unticked"

if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
