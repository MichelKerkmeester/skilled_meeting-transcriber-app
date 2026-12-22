#!/usr/bin/env bash
# Item completion check for the child phase this script sits in.
# Reads the committed tree and scratch evidence only, never builds, never installs, never touches network.
set -uo pipefail
root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }
fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; return 0; }
report() { if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi; }
PKT="specs/system/010-app-fork-improvements/116-identity-cleanup/006-rename-local-code-skill"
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

old_a="mu"
old_b="esli"
stage_old="${old_a}${old_b}"
stage_bundle="com.${stage_old}.app"
leg=1
if [ -s "$SCRATCH/build.log" ]; then
  grep -q '^build exit=0$' "$SCRATCH/build.log" || leg=0
  grep -Eq "^ok[[:space:]]+.*: signature, ${stage_bundle//./\\.}, no update feed, LocalVQE, .*Shortcuts metadata$" "$SCRATCH/build.log" || leg=0
else
  say FAIL "automated: scratch/build.log is missing"
  leg=0
fi
report "$leg" "build log holds the ok line with stage bundle identity before child 007 and build exit=0"

leg=1
for g in "$SCRATCH/gate1.log" "$SCRATCH/gate2.log"; do
  [ -s "$g" ] || { leg=0; continue; }
  tail -n 1 "$g" | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg=0
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" || leg=0
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed' "$g"; then leg=0; fi
  grep -q 'Suite "Agent terminal folder preparer" passed' "$g" || leg=0
done
[ -s "$SCRATCH/gate1.log" ] && [ -s "$SCRATCH/gate2.log" ] && [ "$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate1.log" | tail -1)" = "$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate2.log" | tail -1)" ] || leg=0
report "$leg" "two full gate runs passed with zero failures, equal test counts and the agent terminal folder preparer suite passed"

leg=1
if [ -d scripts/checks ]; then
  python3 -I -m unittest discover -s scripts/checks -p 'test_*.py' >/dev/null 2>&1 || leg=0
else
  leg=0
fi
report "$leg" "all checker tests pass from scripts/checks"

leg=1
if [ -d sk-cli--skilled-transcriber/tests ]; then
  python3 -I -m unittest discover -s sk-cli--skilled-transcriber/tests -p 'test_*.py' >/dev/null 2>&1 || leg=0
else
  leg=0
fi
bash -n sk-cli--skilled-transcriber/scripts/status.sh 2>/dev/null || leg=0
report "$leg" "skill library tests pass from sk-cli--skilled-transcriber/tests and status.sh parses"

leg=1
[ -d sk-cli--skilled-transcriber ] && [ -d sk-code--skilled-transcriber ] && [ ! -e local-skills ] || leg=0
[ -f sk-cli--skilled-transcriber/SKILL.md ] && [ -f sk-cli--skilled-transcriber/ROUTER.md ] && [ -f sk-cli--skilled-transcriber/local-settings.example.json ] || leg=0
[ -f sk-cli--skilled-transcriber/scripts/README.md ] && [ -f sk-cli--skilled-transcriber/scripts/status.sh ] || leg=0
[ -f sk-cli--skilled-transcriber/tests/test_collect_meetings.py ] && [ -f sk-code--skilled-transcriber/SKILL.md ] || leg=0
[ -f sk-code--skilled-transcriber/graph-metadata.json ] || leg=0
[ "$(git ls-files sk-cli--skilled-transcriber | wc -l | tr -d ' ')" -ge 111 ] || leg=0
[ "$(git ls-files sk-code--skilled-transcriber | wc -l | tr -d ' ')" -ge 35 ] || leg=0
grep -q '^name: sk-cli-skilled-transcriber$' sk-cli--skilled-transcriber/SKILL.md || leg=0
grep -q '^name: sk-code-skilled-transcriber$' sk-code--skilled-transcriber/SKILL.md || leg=0
grep -q '^version: 0.1.1.0$' sk-code--skilled-transcriber/SKILL.md || leg=0
[ -s sk-code--skilled-transcriber/changelog/v0.1.1.0.md ] || leg=0
rg -q 'v0.1.1.0' sk-code--skilled-transcriber/changelog/README.md || leg=0
python3 -I -c 'import json,sys; d=json.load(open("sk-code--skilled-transcriber/graph-metadata.json")); sys.exit(0 if d.get("skill_id")=="sk-code-skilled-transcriber" else 1)' || leg=0
grep -q 'sk-cli-skilled-transcriber' app/native/sources/native-app/agent-terminal-folder-preparer.swift || leg=0
for link in '.claude/skills/sk-cli-skilled-transcriber' '.opencode/skills/sk-cli-skilled-transcriber' '.pi/skills/sk-cli-skilled-transcriber'; do
  grep -qF "$link" app/native/tests/transcriber-tests/agent-terminal-folder-preparer-tests.swift || leg=0
done
report "$leg" "both root skill folders hold their files with new names, code skill version, metadata id, changelog and runtime skill links"

old_local_a="local-sk"
old_local_b="ills"
old_local_dir="${old_local_a}${old_local_b}"
old_code_a="local-skilled-"
old_code_b="transcriber"
old_code_skill="${old_code_a}${old_code_b}"
old_root_a="sk-mue"
old_root_b="sli-meetings"
old_root_skill="${old_root_a}${old_root_b}"
leg=1
if [ -e SKILL.md ] || [ -e ROUTER.md ] || [ -e references ] || [ -e assets ] || [ -e benchmark ] || [ -e changelog ] || [ -e feature-catalog ] || [ -e manual-testing-playbook ] || [ -e local-settings.example.json ] || [ -e tests ]; then leg=0; fi
if [ -e local-skills ] || [ -e scripts/README.md ] || [ -e scripts/collect_meetings.py ] || [ -e scripts/export_notes.py ] || [ -e scripts/file_new_meeting.py ] || [ -e scripts/move_meetings.py ] || [ -e scripts/render_summary.py ] || [ -e scripts/resummarize_meetings.py ] || [ -e scripts/status.sh ] || [ -e scripts/vocabulary.py ]; then leg=0; fi
[ -f scripts/app.sh ] && [ -f scripts/gate-config.sh ] && [ -f scripts/check_licenses.sh ] && [ -d scripts/checks ] || leg=0
if git grep -q "$old_root_skill" -- ':!specs' ':!*/changelog/*'; then leg=0; fi
if git grep -q "$old_code_skill" -- ':!specs' ':!*/changelog/*'; then leg=0; fi
if git grep -q "$old_local_dir" -- ':!specs' ':!*/changelog/*'; then leg=0; fi
report "$leg" "root layout holds repository files, both root skill folders and the repository check scripts with no active old skill name or local-skills path"

leg=1
[ -s "$SCRATCH/check-links.py" ] || leg=0
if [ -s "$SCRATCH/check-links.py" ]; then
  python3 -I "$SCRATCH/check-links.py" 2>/dev/null | grep -q 'broken=0' || leg=0
fi
[ -s "$SCRATCH/marker-check.md" ] && grep -q 'fresh=matched' "$SCRATCH/marker-check.md" && grep -q 'unrelated=rejected' "$SCRATCH/marker-check.md" || leg=0
[ -s "$SCRATCH/workflow-paths.md" ] || leg=0
if rg -n "${old_root_skill}|${old_code_skill}|${old_local_dir}|(^|[^a-z-])tests/" .github >/dev/null 2>&1; then leg=0; fi
if [ -s "$SCRATCH/parent-repo-renames.md" ]; then
  for item in '.claude/skills/sk-cli-skilled-transcriber' '.opencode/skills/sk-cli-skilled-transcriber' '.pi/skills/sk-cli-skilled-transcriber' 'sk-cli--skilled-transcriber folder' 'instead of the repo root' 'sk-code-skilled-transcriber'; do
    grep -qF "$item" "$SCRATCH/parent-repo-renames.md" || leg=0
  done
else
  leg=0
fi
rg -q '2026-12-20.*sk-code-skilled-transcriber' sk-cli--skilled-transcriber/references/history-and-open-items.md 2>/dev/null || leg=0
grep -q 'sk-code-skilled-transcriber' sk-code--skilled-transcriber/manual-testing-playbook/routing/MU-002-advisor-route.md || leg=0
report "$leg" "link check, marker check, workflow paths, parent-repo list and dated history entry are recorded"

leg=1
grep -q '^- Scratch verdict: PASS$' "$SCRATCH/advisor-route-rerun.md" 2>/dev/null || leg=0
report "$leg" "a scratch copy of the Skilled checkout with the approved link and trusted root names the renamed code skill"

if grep -q '^- Verdict: PASS$' "$SCRATCH/advisor-route-rerun.md" 2>/dev/null; then
  say OK "the advisor of the real Skilled checkout names the renamed code skill"
else
  say FAIL "operator: row M6, link the renamed code skill in the Skilled checkout and rerun scenario MU-002"
fi

leg=1
[ -s "$SCRATCH/manual.md" ] || leg=0
report "$leg" "scratch/manual.md records operator manual and installed-app rows, unticked"

if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
