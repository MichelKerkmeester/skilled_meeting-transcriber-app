#!/usr/bin/env bash
# Completion check for the history rewrite plan step.
# Reads the committed tree and scratch evidence only, never builds, never installs, never touches network.
set -uo pipefail
root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }
fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; return 0; }
report() { if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi; }
PKT="specs/system/010-app-fork-improvements/116-identity-cleanup/011-history-rewrite-plan"
SCRATCH="$PKT/scratch"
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
grep -q 'git filter-repo' "$PKT/spec.md" && grep -q 'git filter-repo' "$PKT/plan.md" || leg=0
grep -qi 'backup bundle' "$PKT/spec.md" && grep -qi 'rollback tag' "$PKT/spec.md" || leg=0
grep -qi 'remap' "$PKT/spec.md" && grep -qi 'pinned commit hash' "$PKT/spec.md" || leg=0
grep -q 'Commit-Id' "$PKT/spec.md" && grep -qi 're-mint' "$PKT/spec.md" || leg=0
grep -qi 'force-push' "$PKT/spec.md" && grep -qi 'fresh yes' "$PKT/spec.md" || leg=0
grep -qi 'separate operator question' "$PKT/spec.md" || leg=0
grep -qi 'backup/pre-history-rewrite' "$PKT/spec.md" || leg=0
grep -qi 'pin-resolution' "$PKT/spec.md" || leg=0
grep -qi 'one new commit on top of the rewritten head' "$PKT/spec.md" || leg=0
grep -qi 'trailer-less initial commit' "$PKT/spec.md" || leg=0
grep -q '7a448893' "$PKT/spec.md" || leg=0
report "$leg" "plan names git filter-repo, backup bundle, rollback tag, pinned hash remap landed as one new commit with pin-resolution check, Commit-Id re-minting with the trailer-less initial commit rule, force-push fresh yes and the separate AI Systems question"

leg=1
[ -s "$SCRATCH/history-rewrite-plan.md" ] || leg=0
[ -s "$SCRATCH/history-replacement-rules.tsv" ] || leg=0
[ -s "$SCRATCH/commit-hash-remap.tsv" ] || leg=0
[ -s "$SCRATCH/commit-id-remap.tsv" ] || leg=0
[ -s "$SCRATCH/history-rewrite-command-sequence.md" ] || leg=0
[ -s "$SCRATCH/operator-push-yes.md" ] || leg=0
[ -s "$SCRATCH/manual.md" ] || leg=0
report "$leg" "scratch templates for plan, replacement rules, commit hash remap, Commit-Id remap, command sequence, operator yes gate and manual rows exist"

leg=1
if git grep -q -i -- "$old" -- "$PKT"; then leg=0; fi
if git ls-files "$PKT" | grep -qi -- "$old"; then leg=0; fi
report "$leg" "this folder carries no readable inherited name in its content or paths"

leg=1
[ ! -e "$SCRATCH/rewrite-executed.md" ] || leg=0
[ ! -e "$SCRATCH/operator-push-yes.md" ] || [ -s "$SCRATCH/manual.md" ] || leg=0
grep -q 'no execution' "$SCRATCH/history-rewrite-plan.md" 2>/dev/null || leg=0
if git remote -v | grep -q 'skilled_meeting-transcriber-app'; then leg=0; fi
report "$leg" "no rewrite, tag or push executed and the remote is not the public push target"

if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
