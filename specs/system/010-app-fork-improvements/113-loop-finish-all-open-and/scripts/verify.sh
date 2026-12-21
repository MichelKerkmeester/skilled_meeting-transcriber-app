#!/bin/bash
# Loop verify for the finish-all-open-work loop. Run from the integration checkout root.
# Each mode exits nonzero when its evidence bar is unmet, so a loop row is verified only by
# state on disk: landed commits, closed spec records, a strict validator pass and a gate log
# bound to a head that contains the landed work. Where a check can be re-run cheaply from the
# committed tree it is re-run here instead of trusted from a worker's log.
set -u
ROOT=$(git rev-parse --show-toplevel) || exit 2
cd "$ROOT" || exit 2
S=specs/system/010-app-fork-improvements
LOOP=$S/113-loop-finish-all-open-and
LOGS="$HOME/muesli-recovery/land/integ/logs"
LANES="$HOME/muesli-recovery/lanes"
LANDED_LOG="$HOME/muesli-recovery/land/landed.log"
VALIDATE=.skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh
BASE=2a15bfa9
CLOSED_RE='^(done|closed|complete|superseded|implemented|researched|landed)'
# The source checkers move out of the fork layer in the identity cleanup, so resolve them where they live.
CHK=app/fork/conversion; [ -d "$CHK" ] || CHK=scripts/checks
FEAT=app/fork/features.tsv; [ -f "$FEAT" ] || FEAT=$(ls app/maintenance/features.tsv 2>/dev/null)

fail() { echo "FAIL $*"; exit 1; }

# The inherited project name, split so this file does not match its own scan once the loop record is
# scrubbed. The blocked IDs are the seven model groups that keep their upstream hosts.
OLD_NAME="mues""li"
BLOCKED_IDS="Muesli-HQ/medasr-coreml Muesli-HQ/cohere-transcribe-coreml-mixed-precision Muesli-HQ/gemma4-e2b-muesli-cleanup-v12-litert Muesli-HQ/gemma4-e2b-muesli-cleanup-v12-mlx-4bit Muesli-HQ/lfm25-1.2b-muesli-cleanup-v12-gguf Muesli-HQ/lfm25-1.2b-muesli-cleanup-v12-mlx-8bit Muesli-HQ/indic-transcribe-core-coreml-int8 Muesli-HQ/indic-transcribe-core-coreml Muesli-HQ/indic-transcribe-flex-coreml-int8 Muesli-HQ/indic-transcribe-flex-coreml"
strip_blocked_ids() { local sedargs=() id; for id in $BLOCKED_IDS; do sedargs+=(-e "s#${id//./\\.}##g"); done; sed "${sedargs[@]}"; }
PUB="$HOME/MEGA/Development/AI Systems/AI Systems/Skilled - Meeting Transcriber"
REWRITE_BUNDLE="$HOME/muesli-recovery/backups/public-pre-rewrite.bundle"

# A packet id is "NNN" for a top-level packet or "NNN/MMM" for a child phase.
folder() {
  case "$1" in
    */*) ls -d "$S/${1%%/*}"-*/"${1##*/}"-* 2>/dev/null | head -1 ;;
    *) ls -d "$S/$1"-* 2>/dev/null | head -1 ;;
  esac
}
status_of() { grep -m1 -E '^\| \*\*Status\*\*' "$1/spec.md" 2>/dev/null | sed 's/^| \*\*Status\*\* | //'; }

# A packet counts as closed when its Status line starts with a closed word and strict validation passes.
closed() {
  local d; d=$(folder "$1"); [ -n "$d" ] || fail "packet $1 missing"
  local st; st=$(status_of "$d")
  echo "$st" | grep -qiE "$CLOSED_RE" || fail "packet $1 status not closed: ${st:0:80}"
  strict_ok "$d" || fail "packet $1 strict validation"
}

# Strict validation of one folder alone. Recursion is switched off so a parent cannot pass on a
# child's PASSED line, and the run must exit 0 and print exactly one RESULT line, PASSED, because
# exit status and the absence of FAILED have each been wrong on their own.
strict_ok() {
  local out rc
  out=$(bash "$VALIDATE" "$1" --strict --no-recursive 2>&1); rc=$?
  [ "$rc" = 0 ] || return 1
  [ "$(printf '%s\n' "$out" | grep -c 'RESULT: ')" = 1 ] || return 1
  printf '%s\n' "$out" | grep -qx '[[:space:]]*RESULT: PASSED[[:space:]]*'
}

# Newest commit on HEAD that carries the packet's Spec trailer. A child phase also accepts a
# commit with the parent's trailer when that commit changes files inside the child folder.
spec_commit() {
  local d rel c; d=$(folder "$1"); [ -n "$d" ] || return 1; rel=${d#specs/}
  c=$(git log -1 --format=%H --grep="^Spec: $rel\$" HEAD)
  if [ -z "$c" ] && [ "${1#*/}" != "$1" ]; then
    local p; p=$(folder "${1%%/*}"); p=${p#specs/}
    c=$(git log -1 --format=%H --grep="^Spec: $p\$" HEAD -- "$d")
  fi
  [ -n "$c" ] && echo "$c"
}

landed() { [ -n "$(spec_commit "$1")" ] || fail "no commit with Spec trailer for $1"; }

# Newest commit for the packet that changes files outside specs/. Records-only packets have
# none, and their gate then binds no packet commit because the gate tests no record.
code_commit() {
  local d rel c; d=$(folder "$1"); [ -n "$d" ] || return 1; rel=${d#specs/}
  # A child phase binds to its own trailer first and falls back to the parent's trailer only
  # when no commit names the child.
  # The fallback returns the newest parent-trailer commit that changes code, and history is
  # linear, so a gate head containing it contains every older parent-trailer code commit too:
  # each child's code is covered even when the commits do not say which child they serve.
  local pats=("^Spec: $rel\$")
  [ "${1#*/}" != "$1" ] && { local p; p=$(folder "${1%%/*}"); pats+=("^Spec: ${p#specs/}\$"); }
  for pat in "${pats[@]}"; do
    local cs; cs=$(git log --format=%H --grep="$pat" HEAD)
    [ -n "$cs" ] || continue
    # A child whose own commits are records only can still have code under the parent trailer, so try the next pattern.
    for c in $cs; do git show --name-only --format= "$c" | grep -qv '^specs/' && { echo "$c"; return 0; }; done
  done
  return 0
}

# The integ gate log for the tag passed at a head that contains every named packet commit.
# Arguments are packet ids or commit:<sha>. With exact=1 the gate head must be HEAD itself.
gated() {
  local tag="$1"; shift
  local g="$LOGS/gate-$tag.log" b="$LOGS/build-$tag.log"
  [ -s "$g" ] && [ -s "$b" ] || fail "no integ build and gate log for $tag"
  grep -q 'build exit=0' "$b" || fail "build $tag did not pass"
  grep -q 'gate exit=0' "$g" || fail "gate $tag did not pass"
  local h; h=$(head -1 "$b" | sed -E 's/^head=([0-9a-f]+).*/\1/')
  local gh; gh=$(grep -m1 -E '^head: [0-9a-f]+' "$g" | sed -E 's/^head: ([0-9a-f]+).*/\1/')
  [ -n "$h" ] && [ -n "$gh" ] || fail "build or gate log for $tag carries no head line"
  [ "$(git rev-parse "$h" 2>/dev/null)" = "$(git rev-parse "$gh" 2>/dev/null)" ] || fail "gate $tag ran at $gh, build at $h"
  git merge-base --is-ancestor "$h" HEAD || fail "gate head $h is not on HEAD"
  if [ "${exact:-0}" = 1 ]; then
    [ "$(git rev-parse "$h")" = "$(git rev-parse HEAD)" ] || fail "gate $tag ran at $h, not at HEAD"
  fi
  for n in "$@"; do
    local c
    case "$n" in
      commit:*) c=${n#commit:} ;;
      # A records-only packet has no code commit, so the gate must at least contain its newest record commit.
      *) c=$(code_commit "$n"); [ -n "$c" ] || c=$(spec_commit "$n"); [ -n "$c" ] || continue ;;
    esac
    git merge-base --is-ancestor "$c" "$h" || fail "gate $tag head $h does not contain $n"
  done
}

land() { local tag="$1"; shift; for n in "$@"; do landed "$n"; closed "$n"; done; gated "$tag" "$@"; echo "OK $tag"; }

# The Veil port plan in 086's spec names ten ordered packets, 097 to 106.
VEIL="097 098 099 100 101 102 103 104 105 106"

# The design review wave (2026-12-19) is phase parent 115 with one child per reviewed surface group.
DESIGN="001 002 003 004 005 006 007 008 009 010 011 012"

# Review summaries carry one REVIEWED-HEAD line, one COUNTS line and one FINDING line per P0 and P1.
review_ok() {
  local f="$1"
  [ -s "$f" ] || fail "review summary $f missing"
  local rh; rh=$(grep -m1 -E '^REVIEWED-HEAD [0-9a-f]{40}$' "$f" | cut -d' ' -f2)
  [ -n "$rh" ] || fail "review summary lacks REVIEWED-HEAD"
  git merge-base --is-ancestor "$rh" HEAD || fail "reviewed head $rh is not on HEAD"
  local cl; cl=$(grep -m1 -E '^COUNTS P0=[0-9]+ P1=[0-9]+ P2=[0-9]+$' "$f") || fail "review summary lacks COUNTS line"
  local p0 p1; p0=$(echo "$cl" | sed -E 's/.*P0=([0-9]+).*/\1/'); p1=$(echo "$cl" | sed -E 's/.*P1=([0-9]+).*/\1/')
  local nf; nf=$(grep -cE '^FINDING [^ ]+ P[01] (confirmed|unconfirmed) [^ ]+:[0-9]+$' "$f")
  [ "$nf" -eq $((p0 + p1)) ] || fail "review summary has $nf FINDING lines for P0=$p0 P1=$p1"
  echo "$rh"
}

# Every P0 and P1 the review summary lists is in the ledger and is either fixed by a commit made
# after the reviewed head that names the finding and changes files, or rejected with a path:line
# that exists on HEAD. The gate for the pass must contain every fix commit.
fix_pass() {
  local n="$1" summary="$2"
  local rh; rh=$(review_ok "$summary") || { echo "$rh"; exit 1; }
  local f="$LOOP/scratch/review-$n-findings.json"
  [ -s "$f" ] || fail "findings ledger $f missing"
  local commits
  commits=$(python3 - "$f" "$summary" "$rh" <<'PY'
import json, re, subprocess, sys, os
ledger, summary, rh = sys.argv[1:4]
d = json.load(open(ledger))
items = {i.get("id"): i for i in (d["findings"] if isinstance(d, dict) else d)}
want = [m.group(1) for m in re.finditer(r"^FINDING (\S+) P[01] ", open(summary).read(), re.M)]
bad, fix = [], []
def git(*a): return subprocess.run(["git", *a], capture_output=True, text=True)
for fid in want:
    i = items.get(fid)
    if not i: bad.append(f"{fid}:missing"); continue
    st, c = i.get("status"), i.get("commit") or ""
    if st == "fixed":
        if not c or git("merge-base", "--is-ancestor", c, "HEAD").returncode: bad.append(f"{fid}:commit-not-on-HEAD"); continue
        if git("merge-base", "--is-ancestor", c, rh).returncode == 0: bad.append(f"{fid}:commit-predates-review"); continue
        if fid not in git("log", "-1", "--format=%B", c).stdout: bad.append(f"{fid}:commit-does-not-name-finding"); continue
        if not git("show", "--name-only", "--format=", c).stdout.strip(): bad.append(f"{fid}:empty-commit"); continue
        fix.append(c)
    elif st == "rejected":
        m = re.search(r"([\w./-]+):(\d+)", i.get("evidence") or "")
        if not m: bad.append(f"{fid}:rejection-without-path-line"); continue
        blob = git("show", f"HEAD:{m.group(1)}")
        if blob.returncode or int(m.group(2)) > len(blob.stdout.splitlines()): bad.append(f"{fid}:rejection-cites-missing-line"); continue
    else:
        bad.append(f"{fid}:status-{st}")
if bad: print("FAIL ledger:", " ".join(bad)); sys.exit(1)
print(" ".join(sorted(set(fix))))
PY
) || { echo "$commits"; exit 1; }
  local args=(); for c in $commits; do args+=("commit:$c"); done
  gated "afterfix$n" "${args[@]+"${args[@]}"}"
  echo "OK fix-review-$n"
}

case "${1:-}" in
  land-112)  land after112 112 ;;
  land-recA) land afterrecA 004 008 010 012 016 017 018 019 020 ;;
  land-recB) land afterrecB 023 024 025 026 029 036 047 049 050 051 055 ;;
  land-recC) land afterrecC 005 006 007 009 057 058 062 063 076 084 085 ;;
  land-recD)
    # The operator's 2026-12-18 decisions: 052 superseded by 089, 059 superseded, 080 closed
    # without a history rewrite.
    dl=$(grep -m1 'operator: 052 close superseded by 089' "$LANDED_LOG") || fail "operator decision record missing from landed.log"
    echo "$dl" | grep -q '059 close superseded' || fail "059 decision missing from the operator record"
    echo "$dl" | grep -q '080 close, rewrite not needed' || fail "080 decision missing from the operator record"
    echo "$(status_of "$(folder 052)")" | grep -qiE '^superseded.*089' || fail "052 not recorded as superseded by 089"
    echo "$(status_of "$(folder 059)")" | grep -qiE '^superseded' || fail "059 not recorded as superseded"
    s80=$(status_of "$(folder 080)")
    echo "$s80" | grep -qiE '^(closed|done|complete)' || fail "080 not closed"
    echo "$s80" | grep -qiE 'no (history )?rewrite|rewrite (is )?not needed|without (a )?(history )?rewrite' || fail "080 status does not record that no history rewrite is needed"
    echo "$s80" | grep -qiE 'after (the|a) (history )?rewrite|rewrite (waits|pending|planned|done)' && fail "080 status records a rewrite"
    land afterrecD 052 059 080 ;;
  land-fixA) land afterfixA 001 002 003 011 031 032 ;;
  land-fixB) land afterfixB 053 056 ;;
  land-t030) closed 030/001; land aftert030 030/002 030/003; closed 030 ;;
  land-p096) land afterp096 096 ;;
  land-records)
    # Packets built and landed before this loop whose Status lines still name their build branch.
    for n in 087 088 089 090 091 092 093 094 095 107 108 109; do
      st=$(status_of "$(folder "$n")")
      echo "$st" | grep -qiE '`(q|r|o|rb|pub)[0-9a-z]*`|(^|[^a-z])(on branch|in the clone|refined on|built on)' && fail "packet $n status still names a build branch: ${st:0:80}"
      # A records-only packet has no code to place before the base, so only a code commit is checked.
      c=$(code_commit "$n")
      if [ -n "$c" ]; then git merge-base --is-ancestor "$c" "$BASE" || fail "packet $n code did not land before the loop base $BASE"; fi
    done
    land after112 087 088 089 090 091 092 093 094 095 107 108 109 ;;
  land-110)  land after110 110 ;;
  land-111)  land after111 111 ;;
  land-117)
    d112=$(folder 112); [ -n "$d112" ] || fail "packet 112 missing"
    # Keyword checks on free prose kept admitting hedged or contradicting notes, so the note is
    # pinned verbatim and the rest of 112's spec must match the pre-reversal commit line for line
    # (blank lines aside): adding this one sentence is the only change the reversal may make.
    note='> **Note 2026-12-20:** R6 was reversed by operator decision in packet 117-operator-navigation-and-pages. The operator chose "Restore full tree (Recommended)" after testing the installed app, so the sidebar lists the nested, collapsible meeting folder tree under the Meetings row again while the browser'"'"'s column 1 keeps its folders.'
    git cat-file -e "4f407c7c:$d112/spec.md" 2>/dev/null || fail "cannot read 112's spec at the pre-reversal commit 4f407c7c"
    [ "$(grep -cxF -- "$note" "$d112/spec.md")" = 1 ] || fail "112 spec does not carry the pinned R6 reversal note exactly once"
    diff -q <(git show "4f407c7c:$d112/spec.md" | grep -v '^[[:space:]]*$') \
            <(grep -vxF -- "$note" "$d112/spec.md" | grep -v '^[[:space:]]*$') >/dev/null \
      || fail "112 spec changed beyond the pinned R6 reversal note"
    land after117 117 ;;
  land-118)  land after118 118 ;;
  land-119)
    landed 119; closed 119; gated after119 119
    # The removed features may survive only in spec records, changelogs and at most two test files that
    # hold legacy config keys or saved sidebar tokens as fixtures. Product code drops those entries as
    # unknown, so no source, doc, script or render may spell a feature name or one of its code names.
    # Every scan reads the committed tree, so an uncommitted deletion cannot hide a committed name.
    rx='time[ _-]?turner|vidshot|feedback[ _-]?capture|visual[ _-]?memory|screen[ _-]?history'
    src=$(git grep -l -i -E "$rx" HEAD -- ':!specs' ':(glob,exclude)**/changelog/**' | sed 's/^HEAD://' | grep -v -E '^app/[^/]+/tests/' | head -3)
    [ -z "$src" ] || fail "removed features still named outside tests: $src"
    nt=$(git grep -l -i -E "$rx" HEAD -- 'app/*/tests/*' | wc -l | tr -d ' ')
    [ "$nt" -le 2 ] || fail "removed features named in $nt test files, at most two legacy fixture files allowed"
    tp=$(git ls-tree -r --name-only HEAD | grep -v '^specs/' | grep -i -E "$rx|feedback-pill|22c-shortcuts-conflict" | head -3)
    [ -z "$tp" ] || fail "tracked paths still carry the removed features: $tp"
    pend=app/changelog/v0.1.1.0.md
    git show "HEAD:$pend" | grep -q 'visual-memory' && git show "HEAD:$pend" | grep -q 'feedback-captures' || fail "pending changelog does not name both data folders"
    echo "OK land-119" ;;
  land-c061) closed 061/001; land afterc061 061/002 061/003 061/004 061/005 061/006; closed 061 ;;
  land-s075)
    land afters075 075
    K="$LANES/s075/skilled"
    [ -z "$(git -C "$K" status --porcelain)" ] || fail "Skilled scratch clone has uncommitted changes"
    [ "$(git -C "$K" rev-list --count origin/main..s075)" -ge 1 ] || fail "no Track A commit on s075 beyond origin/main"
    git -C "$K" diff --name-only origin/main...s075 | grep -qE '(^|/)verify_swift_conventions\.py$' \
      || fail "Track A checker verify_swift_conventions.py not committed on s075"
    # Anchor the scratch clone to the real Skilled repository and run the checker's own tests,
    # so a moved origin ref, a stub checker or empty commits cannot pass.
    SKR=/Users/michelkerkmeester/MEGA/Development/Skilled
    [ "$(git -C "$K" remote get-url origin)" = "$SKR" ] || fail "s075 clone does not come from the Skilled repository"
    git -C "$SKR" cat-file -e "$(git -C "$K" rev-parse origin/main)^{commit}" 2>/dev/null || fail "s075 base is not a Skilled commit"
    [ "$(git -C "$K" diff --shortstat origin/main...s075 | grep -oE '[0-9]+ insertion' | grep -oE '[0-9]+')" -ge 50 ] 2>/dev/null || fail "Track A commits carry no substantial change"
    t=$(git -C "$K" diff --name-only origin/main...s075 | grep -m1 'test_verify_swift_conventions\.py$')
    [ -n "$t" ] && python3 -B "$K/$t" >/dev/null 2>&1 || fail "Track A checker tests do not pass"
    echo "OK land-s075" ;;
  land-l077) land afterl077 077 ;;
  land-r086)
    landed 086; closed 086
    [ -s "$(folder 086)/research/research.md" ] || fail "086 research.md missing"
    # research/ is ignored in this public repo by design, so 086 is bound through landed and closed
    # above, and the scaffolds below count only when committed and clean, not as working files.
    for n in $VEIL; do d=$(folder "$n"); [ -n "$d" ] || fail "Veil port packet $n missing"
      for f in spec.md plan.md tasks.md checklist.md description.json graph-metadata.json scripts/done-check.sh; do
        [ -s "$d/$f" ] && git ls-files --error-unmatch "$d/$f" >/dev/null 2>&1 || fail "Veil port packet $n lacks a committed $f"; done
      [ -z "$(git status --porcelain --untracked-files=all -- "$d")" ] || fail "Veil port packet $n has untracked or modified files"
      grep -q "$(basename "$d")" "$S/spec.md" || fail "Veil port packet $n not registered in the parent map"
      [ -n "$(git ls-files "$d/spec.md")" ] && git diff --quiet HEAD -- "$d" || fail "Veil port packet $n is not committed clean"
      [ -n "$(spec_commit "$n")" ] || fail "Veil port packet $n has no commit with its Spec trailer"
    done
    echo "OK land-r086" ;;
  build-110) [ -s "$LANES/b110-summary.md" ] && [ -n "$(git -C "$LANES/b110/src" log --format=%H --grep='^Spec: system/010-app-fork-improvements/110-' 2>/dev/null)" ] || fail "110 lane has no summary or commits" ;;
  build-111) [ -s "$LANES/b111-summary.md" ] && [ -n "$(git -C "$LANES/b111/src" log --format=%H --grep='^Spec: system/010-app-fork-improvements/111-' 2>/dev/null)" ] || fail "111 lane has no summary or commits" ;;
  build-veil)
    [ -s "$LANES/veil-summary.md" ] || fail "Veil port lane summary missing"
    for n in $VEIL; do grep -q "$n-" "$LANES/veil-summary.md" || fail "Veil summary does not report packet $n"; done ;;
  land-veil)
    # The plan marks only the cross-app panel droppable, so only 104 may close as superseded without code.
    built=""
    for n in $VEIL; do
      closed "$n"
      if echo "$(status_of "$(folder "$n")")" | grep -qiE '^superseded'; then
        [ "$n" = 104 ] && continue
        fail "Veil port packet $n closed as superseded, only 104 is droppable in the plan"
      fi
      landed "$n"; built="$built $n"
    done
    gated afterveil $built; echo "OK land-veil" ;;
  plan-115)
    # The design wave is planned in its own lane clone, so its records are checked there.
    D="$LANES/design/src"; [ -d "$D/.git" ] || fail "design lane clone missing"
    ( cd "$D" && S=$S
      d=$(ls -d "$S"/115-* 2>/dev/null | head -1); [ -n "$d" ] || { echo "FAIL design wave parent 115 missing"; exit 1; }
      strict_ok "$d" || { echo "FAIL parent 115 strict validation"; exit 1; }
      for n in $DESIGN; do c=$(ls -d "$d/$n"-* 2>/dev/null | head -1)
        [ -n "$c" ] && [ -s "$c/spec.md" ] && [ -s "$c/plan.md" ] && [ -s "$c/tasks.md" ] || { echo "FAIL design child $n not planned"; exit 1; }
        strict_ok "$c" || { echo "FAIL design child $n strict validation"; exit 1; }
      done ) || exit 1
    echo "OK plan-115" ;;
  build-115)
    [ -s "$LANES/design-summary.md" ] || fail "design lane summary missing"
    for n in $DESIGN; do grep -qE "^## PHASE 115/$n-" "$LANES/design-summary.md" || fail "design summary does not report child $n"
      # Each child carries a Mistral review that read its component architecture and code style.
      line=$(grep -E "^REVIEW 115/$n sk-code=pass architecture=pass design-system=pass head=[0-9a-f]{40}$" "$LANES/design-summary.md" | tail -1)
      [ -n "$line" ] || fail "child $n lacks a passing architecture and code style review line bound to a head"
      # The reviewed head must exist in the design lane and change production code for this child.
      sha=${line##*head=}; D="$LANES/design/src"
      git -C "$D" cat-file -e "$sha^{commit}" 2>/dev/null || fail "child $n review head $sha is not in the design lane"
      git -C "$D" log --format=%H --grep="^Spec: system/010-app-fork-improvements/115-design-review-wave/$n-" "$sha" -- app/muesli-native/sources | grep -q . || fail "child $n has no production code commit at its reviewed head"
      # A child that changed UI must also have re-taken its renders in the same wave.
      git -C "$D" log --format=%H --grep="^Spec: system/010-app-fork-improvements/115-design-review-wave/$n-" "$sha" -- app/assets/screenshots | grep -q . || fail "child $n changed the app without re-taking its renders"
    done ;;
  land-115)
    for n in $DESIGN; do landed "115/$n"; closed "115/$n"; done; landed 115; closed 115
    gated afterdesign 115 $(for n in $DESIGN; do printf '115/%s ' "$n"; done)
    # The design system is used and kept current: its docs change with the wave, the app has its own
    # DESIGN.md, no raw layout or colour literal remains and the convention checker is clean.
    [ -s app/design-system/DESIGN.md ] || fail "app/design-system/DESIGN.md missing"
    for f in README.md components.json muesli-design-system.html DESIGN.md; do
      [ -n "$(git log --format=%H --grep='^Spec: system/010-app-fork-improvements/115-' -- "app/design-system/$f")" ] || fail "design wave never updated app/design-system/$f"
    done
    [ -z "$(git status --porcelain --untracked-files=no)" ] || fail "integration tree has uncommitted changes"
    # Count raw literals straight from the sources with the test's own rules, independent of the baseline.
    scan=$(python3 -I -B "$(dirname "$0")/raw-literal-scan.py" . 2>&1 | tail -1)
    [ "$scan" = "raw=0" ] || fail "independent raw-literal scan: $scan"
    [ -s app/muesli-native/tests/muesli-tests/design-system-baseline.tsv ] || fail "design-system baseline missing"
    raw=$(awk -F'\t' '$1~/^(font|radius|padding|spacing|color)$/ {s+=$3} END{print s+0}' app/muesli-native/tests/muesli-tests/design-system-baseline.tsv)
    [ "$raw" = 0 ] || fail "design-system baseline still holds $raw raw literals"
    # The baseline is hand-maintained, so the zero only counts with the convention suite, which scans
    # the sources and fails above any baseline row, passing in the same afterdesign gate run.
    for suite in "Design system conventions" "Design system catalog" "Design system manifest"; do
      grep -q "Suite \"$suite\" passed" "$LOGS/gate-afterdesign.log" || fail "afterdesign gate did not pass the $suite suite"
    done
    conv=$(python3 -I -B "$CHK"/convention_check.py app 2>&1 | tail -1)
    [ "$conv" = "violations=0" ] || fail "convention check: $conv"
    # Each component is one folder: its page, a resolving link to its Swift code and to its gallery render.
    for d in app/design-system/components/*/; do
      [ -s "$d/README.md" ] || fail "component folder $d has no README.md"
      sw=0; im=0
      for l in "$d"*; do [ -L "$l" ] || continue; [ -e "$l" ] || fail "broken link $l"
        case "$l" in *.swift) sw=1 ;; *.png) im=1 ;; esac; done
      [ $sw = 1 ] && [ $im = 1 ] || fail "component folder $d lacks a code or screenshot link"
      grep -q '\.png' "$d/README.md" || fail "component page $d does not embed its render"
    done
    echo "OK land-115" ;;
  plan-116)
    D="$LANES/identity/src"; [ -d "$D/.git" ] || fail "identity lane clone missing"
    ( cd "$D" && d=$(ls -d "$S"/116-* 2>/dev/null | head -1); [ -n "$d" ] && [ -s "$d/plan.md" ] && [ -s "$d/tasks.md" ] || { echo "FAIL 116 not planned"; exit 1; }
      strict_ok "$d" || { echo "FAIL 116 strict validation"; exit 1; } ) || exit 1
    echo "OK plan-116" ;;
  build-116)
    line=$(grep -E '^PHASE 116-[a-z0-9-]+ closed head=[0-9a-f]{40}$' "$LANES/identity-summary.md" 2>/dev/null | tail -1)
    [ -n "$line" ] || fail "identity lane summary missing or not closed with a bound head"
    sha=${line##*head=}; D="$LANES/identity/src"
    git -C "$D" cat-file -e "$sha^{commit}" 2>/dev/null || fail "identity head $sha is not in the identity lane"
    # The closing head must already have the fork layer, the old skill name and the package gone.
    for gone in app/fork app/ai-elements-swift app/cotypist-input-method local-skills/local-skilled-transcriber; do
      git -C "$D" cat-file -e "$sha:$gone" 2>/dev/null && fail "identity head still has $gone"
    done
    echo "OK build-116" ;;
  land-116)
    landed 116; closed 116; gated afteridentity 116
    # The fork layer and the inherited name are gone from every tracked path outside the spec records,
    # and the data migration suite passed in the same gate run.
    [ ! -e app/fork ] || fail "app/fork still exists"
    [ ! -e app/cotypist-input-method ] && ls app/*/sources/cotypist-input-method/CotypistController.m >/dev/null 2>&1 || fail "input method not moved into the native sources"
    [ ! -e app/ai-elements-swift ] || fail "app/ai-elements-swift still exists"
    # The operator chose two skill folders in the repository root: the agent skill that runs the CLI and
    # the app, and the code skill. Neither may sit in the root itself or under a local-skills folder.
    # The folders carry two hyphens after the prefix while the SKILL.md names keep one, because the
    # Agent Skills name rule forbids consecutive hyphens in the name field but not in a folder name.
    [ "$(git ls-files sk-cli--skilled-transcriber/SKILL.md)" = sk-cli--skilled-transcriber/SKILL.md ] || fail "agent skill folder not tracked in the root"
    [ "$(git ls-files sk-code--skilled-transcriber/SKILL.md)" = sk-code--skilled-transcriber/SKILL.md ] || fail "code skill folder not tracked in the root"
    git show HEAD:sk-cli--skilled-transcriber/SKILL.md 2>/dev/null | grep -q '^name: sk-cli-skilled-transcriber$' || fail "agent skill not named sk-cli-skilled-transcriber"
    git show HEAD:sk-code--skilled-transcriber/SKILL.md 2>/dev/null | grep -q '^name: sk-code-skilled-transcriber$' || fail "code skill not named sk-code-skilled-transcriber"
    [ -z "$(git ls-files sk-skilled-transcriber sk-cli-skilled-transcriber sk-code-skilled-transcriber)" ] || fail "a skill folder still uses an earlier single-hyphen name"
    [ -z "$(git ls-files SKILL.md ROUTER.md references assets local-skills)" ] || fail "skill files still sit in the root or under local-skills"
    ! git grep -q 'local-skilled-transcriber' -- ':!specs' ':!*/changelog/*' || fail "old local skill name still referenced"
    ! git grep -q 'ai-elements-swift\|import AIElementsSwift' -- 'app/*.swift' 'app/*/Package.swift' || fail "code still depends on ai-elements-swift"
    grep -q 'Vercel' THIRD-PARTY-NOTICES && grep -qi 'phosphor' THIRD-PARTY-NOTICES || fail "AI Elements or Phosphor notice dropped"
    # Any path naming muesli or fork anywhere fails. Today every such path is old naming (licence files
    # only carry the name through their folders), so there are no exceptions. A needed exception is a
    # change to this reviewed contract, never a list the identity lane writes for itself.
    left=$(git ls-files | grep -v '^specs/' | grep -i -E 'muesli|fork' | head -3)
    [ -n "$(git log --format=%H --grep='^Spec: system/010-app-fork-improvements/116-' -- app/assets/screenshots)" ] || fail "identity cleanup did not re-take the renders"
    [ -z "$left" ] || fail "tracked paths still carry the old names: $left"
    grep -q 'Suite "Identity migration" passed' "$LOGS/gate-afteridentity.log" || fail "afteridentity gate did not pass the Identity migration suite"
    # The inherited name is gone from every tracked path and line, specs and notices included. The one
    # exception is the blocked model groups' upstream repository IDs, which must sit in a single source
    # table. The live loop record is skipped until the working folders it names are renamed.
    pleft=$(git ls-files | grep -v "^$LOOP/" | grep -i "$OLD_NAME" | head -3)
    [ -z "$pleft" ] || fail "tracked paths still carry the inherited name: $pleft"
    cleft=$(git grep -i -n "$OLD_NAME" -- ":!$LOOP" | strip_blocked_ids | grep -i "$OLD_NAME" | head -3)
    [ -z "$cleft" ] || fail "tracked lines still carry the inherited name: $cleft"
    nf=$(git grep -l -F -f <(printf '%s\n' $BLOCKED_IDS) -- ":!$LOOP" | wc -l | tr -d ' ')
    [ "$nf" -le 1 ] || fail "blocked model repository IDs appear in $nf files, not one source table"
    echo "OK land-116" ;;
  history-rewrite)
    # Run against the public checkout. The rollback tag keeps the old history locally, so every scan
    # walks main only, which is what was force-pushed.
    [ -d "$PUB/.git" ] || fail "public checkout missing"
    [ -s "$REWRITE_BUNDLE" ] && git bundle verify "$REWRITE_BUNDLE" >/dev/null 2>&1 || fail "pre-rewrite backup bundle missing or invalid"
    [ -n "$(git -C "$PUB" tag -l 'pre-rewrite-*')" ] || fail "no pre-rewrite rollback tag in the public checkout"
    remote=$(git -C "$PUB" ls-remote origin refs/heads/main | cut -f1)
    [ -n "$remote" ] && [ "$remote" = "$(git -C "$PUB" rev-parse main)" ] || fail "public main does not match the remote main"
    p=$(git -C "$PUB" log main --name-only --format= | grep -i "$OLD_NAME" | head -3)
    [ -z "$p" ] || fail "rewritten history still has paths with the inherited name: $p"
    m=$(git -C "$PUB" log main --format=%B | grep -i "$OLD_NAME" | head -3)
    [ -z "$m" ] || fail "rewritten history still has messages with the inherited name: $m"
    c=$(git -C "$PUB" log main -p --format= | grep -a -i "$OLD_NAME" | strip_blocked_ids | grep -a -i "$OLD_NAME" | head -3)
    [ -z "$c" ] || fail "rewritten history still has content with the inherited name: $c"
    echo "OK history-rewrite $(git -C "$PUB" rev-parse --short main)" ;;
  review-1) out=$(review_ok "$HOME/muesli-recovery/builds/dr1-summary.md") || { echo "$out"; exit 1; }; echo "OK review-1" ;;
  review-2)
    rh=$(review_ok "$LOOP/scratch/review-2-summary.md") || { echo "$rh"; exit 1; }
    h1=$(head -1 "$LOGS/build-afterfix1.log" 2>/dev/null | sed -E 's/^head=([0-9a-f]+).*/\1/')
    [ -n "$h1" ] && git merge-base --is-ancestor "$h1" "$rh" || fail "review 2 did not review a head containing the fix-review-1 gate head"
    echo "OK review-2" ;;
  fix-review-1) fix_pass 1 "$HOME/muesli-recovery/builds/dr1-summary.md" ;;
  fix-review-2) fix_pass 2 "$LOOP/scratch/review-2-summary.md" ;;
  final-head)
    [ -z "$(git status --porcelain --untracked-files=no)" ] || fail "integration tree has uncommitted changes"
    # 022 landed during the records lanes but its Status line was left at Draft, so the final head closes it.
    closed 022
    full=$(git rev-parse HEAD); h=$(git rev-parse --short HEAD)
    # Re-run the cheap checks from the committed tree.
    conv=$(python3 -I -B "$CHK"/convention_check.py app 2>&1 | tail -1)
    [ "$conv" = "violations=0" ] || fail "convention check: $conv"
    cat_out=$(python3 -I -B "$CHK"/check_catalog_anchors.py --catalog app/feature-catalog --root app --features "$FEAT" 2>&1 | tail -1)
    echo "$cat_out" | grep -qE 'violations=0$' || fail "catalog anchors: $cat_out"
    play=$(python3 -I -B "$CHK"/check_playbook_scenarios.py --playbook app/manual-testing-playbook --catalog app/feature-catalog 2>&1 | tail -1)
    echo "$play" | grep -qE 'violations=0$' || fail "playbook scenarios: $play"
    readme=$(python3 -I -B "$CHK"/check_readme_images.py --root . 2>&1 | tail -1)
    [ "$readme" = "RESULT: PASS" ] || fail "README images: $readme"
    lic=$(bash scripts/check_licenses.sh 2>&1)
    echo "$lic" | grep -qx 'missing=0' && echo "$lic" | grep -qx 'notices=complete' || fail "check_licenses: $(echo "$lic" | tail -2 | tr '\n' ' ')"
    mit=$(git grep -l 'SPDX-License-Identifier: MIT' HEAD -- ':!specs' | sed 's/^HEAD://' | sort | tr '\n' ' ')
    # Compare by file name so the allowlist survives the identity cleanup's folder renames.
    mitn=$(for f in $mit; do basename "$f"; done | grep -v '^test_convention_check.py$' | sort | tr '\n' ' ')
    [ "$mitn" = "llm.swift whisper-preview-segment-seeker.swift " ] || fail "first-party files still carry MIT headers: $mit"
    T="$HOME/muesli-recovery/private-terms/terms.txt"; [ -s "$T" ] || fail "private term list missing"
    strong=$(mktemp); grep -v -E '^(Data|Alex|George|Side|Follow up|Quest|Mich[e]l)$' "$T" > "$strong"
    hits=$(git grep -I -F -w -l -f "$strong" HEAD 2>/dev/null | wc -l | tr -d ' '); rm -f "$strong"
    [ "$hits" = 0 ] || fail "private term scan: $hits files"
    company=$(printf '%s%s' bar ter)
    [ "$(git grep -I -i -F -l "$company" HEAD 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || fail "private term scan: company name present"
    # Strict validation of the track root, every packet and every nested phase, each on its own,
    # so no failure hides behind a later folder's PASSED line. It runs past the default verify
    # timeout, so this item is recorded with LOOP_VERIFY_TIMEOUT_MS raised.
    strict_ok "$S" || fail "strict validation of the track root $S"
    bad=$(for d in "$S"/[0-9][0-9][0-9]-*/ "$S"/[0-9][0-9][0-9]-*/[0-9][0-9][0-9]-*/; do
      [ -f "$d/spec.md" ] || continue
      strict_ok "${d%/}" || echo "${d#$S/}"
    done)
    [ -z "$bad" ] || fail "strict validation failed: $(echo $bad)"
    # Done-checks and re-rendered screenshots need build logs this script cannot rebuild in
    # time, so their sweep log must be bound to the exact head and carry both markers.
    f="$LOGS/final-$h.log"; [ -s "$f" ] || fail "no final-head log for $h"
    head -1 "$f" | grep -qx "head=$full" || fail "final-head log is not bound to $full"
    for k in 'done-checks only-manual-fails' 'renders check_set RESULT: PASS'; do
      grep -qF "$k" "$f" || fail "final-head log lacks: $k"
    done
    # The markers alone are the sweep's own claim, so check its content and re-run what can run here.
    # Every FAIL line the done-check sweep recorded must be an operator-only manual check, and the
    # log must carry one result line per packet that ships a done-check.
    auto=$(grep -E '^FAIL ' "$f" | grep -vc 'operator:' || true)
    [ "$auto" = 0 ] || fail "final-head log holds $auto automated done-check failures"
    # Re-run every done-check here rather than trusting the sweep's lines. The sweep's job is to put
    # each packet's local evidence (scratch logs, manual ticks) in place, and every FAIL that remains
    # must be an operator-only manual check.
    for dc in "$S"/[0-9][0-9][0-9]-*/scripts/done-check.sh "$S"/[0-9][0-9][0-9]-*/[0-9][0-9][0-9]-*/scripts/done-check.sh; do
      [ -f "$dc" ] || continue; pk=$(basename "$(dirname "$(dirname "$dc")")")
      out=$(bash "$dc" 2>&1); rc=$?
      [ $rc = 0 ] && continue
      echo "$out" | grep -q '^RESULT: FAIL' || fail "done-check for $pk did not finish (rc=$rc)"
      left=$(echo "$out" | grep -E '^FAIL ' | grep -vc 'operator:' || true)
      [ "$left" = 0 ] || fail "done-check for $pk has $left automated failures"
    done
    cs=$(ls -t "$S"/*/scripts/check_set.py "$S"/*/*/scripts/check_set.py 2>/dev/null | head -1)
    for set in screens components; do
      python3 -B "$cs" "app/assets/screenshots/$set" >/dev/null 2>&1 || fail "render set $set fails check_set"
    done
    exact=1 gated "final$h"
    open=$(for d in "$S"/[0-9][0-9][0-9]-*/ "$S"/[0-9][0-9][0-9]-*/[0-9][0-9][0-9]-*/; do
      [[ "$d" == "$LOOP"/* ]] && continue
      [ -f "$d/spec.md" ] || continue
      status_of "$d" | grep -qiE "$CLOSED_RE" || echo "${d#$S/}"
    done)
    [ -z "$open" ] || fail "packets still open: $(echo $open)"
    echo "OK final-head $h" ;;
  install)
    h=$(git rev-parse --short HEAD); grep -q "installed head=$h ok" "$HOME/muesli-recovery/land/install-final.log" 2>/dev/null || fail "installed app is not head $h" ;;
  *) echo "usage: verify.sh <item>"; exit 64 ;;
esac
