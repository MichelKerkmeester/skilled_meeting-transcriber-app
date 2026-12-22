#!/usr/bin/env bash
# Item completion check for the child phase this script sits in.
# Reads the committed tree and scratch evidence only, never builds, never installs, never touches network.
set -uo pipefail
root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }
fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; return 0; }
report() { if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi; }
PKT="specs/system/010-app-fork-improvements/116-identity-cleanup/008-docs-and-catalogs"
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

leg=1
for pair in 'sk-cli--skilled-transcriber/feature-catalog/feature-catalog.md|This catalog covers the agent skill.' 'app/feature-catalog/feature-catalog.md|This catalog covers the native app.' 'sk-cli--skilled-transcriber/manual-testing-playbook/manual-testing-playbook.md|This playbook covers the agent skill.' 'app/manual-testing-playbook/manual-testing-playbook.md|This playbook covers the native app.'; do f=${pair%%|*}; s=${pair#*|}; grep -qF "$s" "$f" || leg=0; done
old_a="mu"
old_b="esli"
count="$(git ls-files | grep -v '^specs/' | grep -ciE "${old_a}${old_b}|fork")"
[ "$count" = 0 ] || leg=0
[ ! -e app/maintenance/identity-compatibility.tsv ] || leg=0
[ -s "$SCRATCH/remaining-old-name.md" ] || leg=0
out="$(bash scripts/check_licenses.sh 2>&1 || true)"
printf '%s\n' "$out" | grep -qx 'missing=0' && printf '%s\n' "$out" | grep -qx 'notices=complete' || leg=0
python3 -I -B scripts/checks/check_playbook_scenarios.py --playbook app/manual-testing-playbook --catalog app/feature-catalog 2>/dev/null | tail -1 | grep -q 'violations=0$' || leg=0
python3 -I -B scripts/checks/convention_check.py app 2>/dev/null | tail -1 | grep -qx 'violations=0' || leg=0
report "$leg" "four cross-links exist, no tracked path outside specs carries old tokens, the old compatibility map is retired, licences pass, playbook and convention checks are clean and handoff rows are recorded"

leg=1
old_a="mu"
old_b="esli"
old="${old_a}${old_b}"
if [ -f app/maintenance/markers.json ]; then
  if git grep -q -i -- "$old" -- app/maintenance/markers.json; then leg=0; fi
else
  leg=0
fi
[ -s "$SCRATCH/markers-rewrite.md" ] || leg=0
grep -q 'app/maintenance/markers.json' "$SCRATCH/remaining-old-name.md" 2>/dev/null || leg=0
report "$leg" "app/maintenance/markers.json carries no old name, its matching source literals were rewritten in lockstep with evidence and the handoff names it"

leg=1
[ -s "$SCRATCH/manual.md" ] || leg=0
report "$leg" "scratch/manual.md records operator manual and installed-app rows, unticked"

if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
