#!/usr/bin/env bash
# Done check for one Wednesday-queue loop item. Exits 0 only when the packet
# has landed in full: a commit after the loop's base commit names the packet
# in its Spec trailer and is on origin/main, strict validation passes, the
# implementation summary is mirrored byte for byte in the AI Systems repo's
# origin/main, and the closing alignment report is copied into the packet's
# scratch folder and cited there. The alignment command prunes its own runs,
# so the copy keeps the evidence readable after later runs.
# The commit, validation and mirror legs read git or the validator, so a worker
# cannot pass them by writing a line. The alignment leg checks a copied file,
# which the orchestrator compares against the alignment run's own output.
#
# Usage: loop-done.sh <packet folder name under the parent packet>
set -uo pipefail

BASE_COMMIT="f7f3560"
PARENT_REL="specs/system/010-app-fork-improvements"
VALIDATE="/Users/michelkerkmeester/MEGA/Development/AI Systems/.skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh"

pkt="${1:-}"
if [ -z "$pkt" ]; then
  echo "usage: loop-done.sh <packet>" >&2
  exit 2
fi

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repo"; exit 1; }
cd "$root" || exit 1
folder="$PARENT_REL/$pkt"
mirror_root="$(cd "$root/../.." && pwd)"
mirror_rel="$(basename "$(dirname "$root")")/$(basename "$root")/$folder/implementation-summary.md"

fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; }

[ -d "$folder" ] || { echo "FAIL packet folder $folder missing"; exit 1; }

commit="$(git log origin/main --format=%H "$BASE_COMMIT..origin/main" --grep="^Spec: system/010-app-fork-improvements/$pkt\$" | head -1)"
if [ -n "$commit" ]; then say OK "landed commit ${commit:0:7} on origin/main"; else say FAIL "no commit after $BASE_COMMIT on origin/main with Spec trailer for $pkt"; fi

if bash "$VALIDATE" "$folder" --strict 2>&1 | grep -q "RESULT: PASSED"; then say OK "strict validation passed"; else say FAIL "strict validation did not print RESULT: PASSED"; fi

summary="$folder/implementation-summary.md"
if [ -f "$summary" ]; then
  if git -C "$mirror_root" show "origin/main:$mirror_rel" 2>/dev/null | cmp -s - "$summary"; then
    say OK "summary mirrored in AI Systems origin/main"
  else
    say FAIL "summary not mirrored byte for byte in AI Systems origin/main"
  fi
  report="$folder/scratch/alignment-report.md"
  if [ -s "$report" ] && grep -q "alignment-report.md" "$summary"; then
    say OK "alignment report copied to scratch and cited in the summary"
  else
    say FAIL "scratch/alignment-report.md missing or empty, or not cited in the summary"
  fi
else
  say FAIL "implementation-summary.md missing"
fi

exit "$fail"
