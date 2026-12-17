#!/usr/bin/env bash
# Item-specific outcome check for the flattened app layout. The generic landing
# check proves the packet committed, validated, mirrored and cited an alignment
# report; these legs prove the layout, references, generated project and recorded
# checks are true in the landed commit. Code and tests are read from that commit
# and scratch logs are tied to it by a full commit sha line. Read-only and
# fast: no builds, test suites, gate runs or network.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "FAIL not inside a git repository"
  exit 1
}
cd "$root" || {
  echo "FAIL cannot enter repository root"
  exit 1
}

WORK_TMP="$(mktemp -d "${TMPDIR:-/tmp}/flatten-layout-check.XXXXXX" 2>/dev/null)" || {
  echo "FAIL cannot create a temporary directory"
  exit 1
}
cleanup() {
  if [ -n "${WORK_TMP:-}" ] && [ -d "$WORK_TMP" ]; then
    rm -rf "$WORK_TMP"
  fi
}
trap cleanup EXIT

PACKET="specs/system/010-app-fork-improvements/074-flatten-app-layout"
SCRATCH="$PACKET/scratch"
BASE_COMMIT="f7f3560"
GATE_SCRIPT="specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh"
status=0

pass() { printf 'OK %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; status=1; }

# Resolve the newest commit on origin/main carrying this work's Spec trailer so
# every code, test and evidence leg reads landed content rather than the working
# tree.
LANDED="$(git log origin/main --format=%H --max-count=1 "$BASE_COMMIT..origin/main" \
  --grep='^Spec: system/010-app-fork-improvements/074-flatten-app-layout$' 2>/dev/null || true)"
if [ -n "$LANDED" ] && printf '%s\n' "$LANDED" | grep -Eq '^[0-9a-f]{40}$' \
  && git cat-file -e "$LANDED^{commit}" 2>/dev/null; then
  pass "landed commit ${LANDED:0:7} on origin/main carries this work's Spec trailer"
else
  fail "no commit after $BASE_COMMIT on origin/main carries this work's Spec trailer"
  exit 1
fi

# The previous loop item's landing commit bounds this item's own changes; before
# any prior landing the parent of the landed commit stands in. Every scratch
# file must be bound to the landed commit or an ancestor whose own-path diff is
# empty, so a log from an earlier tree cannot be reused.
PREV="$(git log origin/main --format=%H --max-count=1 "$BASE_COMMIT..origin/main" \
  --grep='^Spec: system/010-app-fork-improvements/076-retire-upstream-repin$' 2>/dev/null || true)"
if ! printf '%s\n' "$PREV" | grep -Eq '^[0-9a-f]{40}$' \
  || ! git cat-file -e "$PREV^{commit}" 2>/dev/null \
  || ! git merge-base --is-ancestor "$PREV" "$LANDED" 2>/dev/null; then
  PREV="$(git rev-parse --verify "${LANDED}^" 2>/dev/null || true)"
fi
OWN_PATHS=()
if [ -n "$PREV" ] && git cat-file -e "$PREV^{commit}" 2>/dev/null; then
  while IFS= read -r changed_path; do
    [ -n "$changed_path" ] || continue
    OWN_PATHS+=("$changed_path")
  done < <(git diff --name-only "$PREV" "$LANDED" 2>/dev/null || true)
fi
for path in \
  "scripts/fork.sh" \
  "$PACKET" \
  "specs/system/010-app-fork-improvements/spec.md" \
  "references" \
  "SKILL.md" \
  "ROUTER.md" \
  "USER-GUIDE.md" \
  "app/design-system" \
  "app/feature-catalog" \
  "app/manual-testing-playbook" \
  "app/changelog"; do
  OWN_PATHS+=("$path")
done

landed_exists() {
  git cat-file -e "$LANDED:$1" 2>/dev/null
}
landed_read() {
  landed_exists "$1" || return 1
  git show "$LANDED:$1" 2>/dev/null
}
landed_nonempty() {
  local size
  size="$(git cat-file -s "$LANDED:$1" 2>/dev/null || true)"
  grep -Eq '^[0-9]+$' <<< "$size" || return 1
  [ "$size" -gt 0 ]
}
landed_is_dir() {
  [ "$(git cat-file -t "$LANDED:$1" 2>/dev/null || true)" = "tree" ]
}

sha_matches_landed() {
  local sha="$1"
  [ -n "$sha" ] || return 1
  if [ "$sha" = "$LANDED" ]; then
    return 0
  fi
  git cat-file -e "$sha^{commit}" 2>/dev/null || return 1
  git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
  git diff --quiet "$sha" "$LANDED" -- "${OWN_PATHS[@]}" 2>/dev/null
}

# A scratch log counts only when it carries at least one head=<sha> line and
# every such line names the landed commit or an ancestor with no change in the
# item's own paths.
head_lines_valid() {
  local text="$1" lines line sha
  lines="$(grep -E '^head=' 2>/dev/null <<< "$text" || true)"
  [ -n "$lines" ] || return 1
  if grep -qvE '^head=[0-9a-f]{40}$' <<< "$lines"; then
    return 1
  fi
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    sha="${line#head=}"
    sha_matches_landed "$sha" || return 1
  done <<< "$lines"
  return 0
}

# A pre-move baseline names a commit before the move; that head cannot match
# the landed tree, so accept it when it is an ancestor of both the landed
# commit and the move commit.
pre_move_head_lines_valid() {
  local text="$1" lines line sha
  [ -n "$move_commit" ] || return 1
  lines="$(grep -E '^head=' 2>/dev/null <<< "$text" || true)"
  [ -n "$lines" ] || return 1
  if grep -qvE '^head=[0-9a-f]{40}$' <<< "$lines"; then
    return 1
  fi
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    sha="${line#head=}"
    [ "$sha" != "$move_commit" ] || return 1
    git cat-file -e "$sha^{commit}" 2>/dev/null || return 1
    git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
    git merge-base --is-ancestor "$sha" "$move_commit" 2>/dev/null || return 1
  done <<< "$lines"
  return 0
}

# A committed pre-move copy at the landed commit wins over the local copy.
resolve_pre_move_checkers_before() {
  local dest="$1" rel text
  [ -n "$LANDED" ] || return 2
  for rel in "$SCRATCH/pre-move/checkers-before.txt" "$SCRATCH/pre-move/checkers-before.log"; do
    if git cat-file -e "$LANDED:$rel" 2>/dev/null; then
      git show "$LANDED:$rel" > "$dest" 2>/dev/null || return 2
      [ -s "$dest" ] || return 2
      text="$(cat "$dest" 2>/dev/null)" || return 2
      pre_move_head_lines_valid "$text" || return 2
      return 0
    fi
  done
  for rel in "$SCRATCH/pre-move/checkers-before.txt" "$SCRATCH/pre-move/checkers-before.log"; do
    if [ -f "$rel" ]; then
      [ -s "$rel" ] || return 2
      text="$(cat "$rel" 2>/dev/null)" || return 2
      pre_move_head_lines_valid "$text" || return 2
      printf '%s\n' "$text" > "$dest" || return 2
      [ -s "$dest" ] || return 2
      return 0
    fi
  done
  return 1
}

# Returns 0 when evidence resolved, 1 when no candidate exists, and 2 when a
# local scratch candidate exists but is unbound or empty. A committed copy at
# the landed commit is preferred over the local scratch copy.
resolve_scratch_evidence() {
  local dest="$1" rel text
  shift
  [ -n "$LANDED" ] || return 2
  for rel in "$@"; do
    if git cat-file -e "$LANDED:$rel" 2>/dev/null; then
      git show "$LANDED:$rel" > "$dest" 2>/dev/null || return 2
      [ -s "$dest" ] || return 2
      # A committed log is still only evidence when it names the landed code.
      head_lines_valid "$(cat "$dest")" || return 2
      return 0
    fi
  done
  for rel in "$@"; do
    if [ -f "$rel" ]; then
      [ -s "$rel" ] || return 2
      text="$(cat "$rel" 2>/dev/null)" || return 2
      head_lines_valid "$text" || return 2
      printf '%s\n' "$text" > "$dest" || return 2
      [ -s "$dest" ] || return 2
      return 0
    fi
  done
  return 1
}

# The working tree must match origin/main on the packet code and test paths,
# with no untracked files there, so local edits cannot stand in for landed code.
PACKET_CODE_TEST_PATHS=(
  "scripts/fork.sh"
  "app/scripts"
  "app/fork/conversion"
  "app/muesli-native/Package.swift"
  "app/muesli-xcode/project.yml"
  "specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh"
  "specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/node-check.sh"
)
leg=1
if git diff --quiet origin/main -- "${PACKET_CODE_TEST_PATHS[@]}" 2>/dev/null; then
  if [ -n "$(git ls-files --others --exclude-standard -- "${PACKET_CODE_TEST_PATHS[@]}" 2>/dev/null || true)" ]; then
    leg=0
  fi
else
  leg=0
fi
if [ "$leg" -eq 1 ]; then
  pass "working tree matches origin/main on the packet code and test paths with no untracked files there"
else
  fail "working tree differs from origin/main on the packet code and test paths or has untracked files there"
fi

# Packages sit at the landed app root and the old folders are gone.
leg=1
for dir in ai-elements-swift cotypist-input-method muesli-native muesli-xcode design-system; do
  landed_is_dir "app/$dir" || leg=0
done
landed_exists "app/muesli-native/Package.swift" || leg=0
landed_exists "app/ai-elements-swift/Package.swift" || leg=0
landed_exists "app/muesli-xcode/project.yml" || leg=0
landed_exists "app/design-system/README.md" || leg=0
if landed_exists "muesli-app"; then leg=0; fi
if landed_exists "app/native"; then leg=0; fi
if [ "$leg" -eq 1 ]; then
  pass "landed app root holds the four packages and design-system; muesli-app and app/native are absent"
else
  fail "landed app root holds the four packages and design-system; muesli-app and app/native are absent"
fi

# The move commit is rename-only at 100 percent similarity, follows history to
# the old path, and moved the design reference without changing it.
leg=1
follow_log="$(git log --follow --format='commit %H' --name-status --find-renames=100% "$LANDED" -- app/muesli-native/Package.swift 2>/dev/null || true)"
move_commit="$(printf '%s\n' "$follow_log" | awk '
  $1 == "commit" { current = $2; next }
  $1 == "R100" && $2 == "muesli-app/native/muesli-native/Package.swift" && $3 == "app/muesli-native/Package.swift" { print current; exit }
')"
if [ -n "$move_commit" ]; then
  statuses="$(git -c core.quotePath=false diff-tree --no-commit-id -r --name-status --find-renames=100% "$move_commit" 2>/dev/null || true)"
  summary="$(git show --format= --summary --find-renames=100% "$move_commit" 2>/dev/null || true)"
  total_files="$(grep -c . <<< "$statuses" || true)"
  rename_lines="$(grep -c '^ rename ' <<< "$summary" || true)"
  summary_lines="$(grep -c . <<< "$summary" || true)"
  moved_files="$(printf '%s\n' "$statuses" | awk -F'\t' 'NF == 3 && $1 == "R100" && $2 ~ /^muesli-app\// && $3 ~ /^app\// { n++ } END { print n + 0 }')"
  design_moved="$(printf '%s\n' "$statuses" | awk -F'\t' 'NF == 3 && $1 == "R100" && $2 == "muesli-app/design-system/styles/raycast/DESIGN.md" && $3 == "app/design-system/styles/raycast/DESIGN.md" { n++ } END { print n + 0 }')"
  if [ "$total_files" -gt 0 ] \
    && [ "$total_files" -eq "$rename_lines" ] \
    && [ "$total_files" -eq "$summary_lines" ] \
    && [ "$total_files" -eq "$moved_files" ] \
    && [ "$design_moved" -eq 1 ] \
    && grep -q 'muesli-app/native/muesli-native/Package.swift' <<< "$follow_log"; then
    leg=1
  else
    leg=0
  fi
else
  leg=0
fi
if [ "$leg" -eq 1 ]; then
  pass "move commit is all R100 renames including DESIGN.md from muesli-app and follow history reaches the old path"
else
  fail "move commit is all R100 renames including DESIGN.md from muesli-app and follow history reaches the old path"
fi

# The script paths follow the move at the landed commit, the build log holds
# the build's exact ok line on a commit bound to the landed commit, and the
# generation log proves the generated project came from the landed xcodegen spec.
leg=1
if landed_exists "scripts/fork.sh"; then
  fork_text="$(landed_read "scripts/fork.sh" || true)"
  grep -q 'SKILL_ROOT}/app' <<< "$fork_text" || leg=0
  if grep -q 'SKILL_ROOT}/muesli-app' <<< "$fork_text"; then leg=0; fi
  if grep -q 'BUILD_SRC}/native/' <<< "$fork_text"; then leg=0; fi
else
  leg=0
fi
if landed_exists "app/scripts/build_native_app.sh"; then
  build_text="$(landed_read "app/scripts/build_native_app.sh" || true)"
  grep -q 'PACKAGE_DIR="\$ROOT/muesli-native"' <<< "$build_text" || leg=0
  grep -q 'XCODE_PROJECT_DIR="\$ROOT/muesli-xcode"' <<< "$build_text" || leg=0
  if grep -q 'ROOT/native/' <<< "$build_text"; then leg=0; fi
else
  leg=0
fi
if landed_exists "app/muesli-xcode/project.yml"; then
  project_text="$(landed_read "app/muesli-xcode/project.yml" || true)"
  grep -q 'path: ../muesli-native' <<< "$project_text" || leg=0
  grep -q '../muesli-native/sources/' <<< "$project_text" || leg=0
  if grep -Eq 'muesli-app/|native/muesli-native' <<< "$project_text"; then leg=0; fi
else
  leg=0
fi
GEN_TMP="$WORK_TMP/generate.log"
if ! resolve_scratch_evidence "$GEN_TMP" "$SCRATCH/generate.log"; then
  leg=0
fi
BUILD_TMP="$WORK_TMP/build.log"
if ! resolve_scratch_evidence "$BUILD_TMP" \
  "$SCRATCH/build-after.log" "$SCRATCH/build.log" "$SCRATCH/land-logs/build.log"; then
  leg=0
fi
if [ "$leg" -eq 1 ]; then
  if grep -Eqi 'error|fatal|failed' "$GEN_TMP"; then leg=0; fi
  grep -q 'MuesliXcode' "$GEN_TMP" || leg=0
  ok_lines="$(grep -Ec '^ok[[:space:]]+.*: signature, [^,]+, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$BUILD_TMP" || true)"
  [ "$ok_lines" -eq 1 ] || leg=0
fi
if [ "$leg" -eq 1 ]; then
  pass "flattened script paths, build log ok line bound to the landed commit and generated Xcode project present"
else
  fail "flattened script paths, build log ok line bound to the landed commit and generated Xcode project present"
fi

# Baseline counts are read from the packet's recorded pre-move evidence, never
# from a number guessed in the check. Scratch copies must be bound to the landed
# commit; landed packet documents are the fallback when no scratch copy exists.
parse_pair() {
  local text="$1" pair tests suites
  pair="$(printf '%s\n' "$text" | grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' | tail -n 1 || true)"
  if [ -n "$pair" ]; then
    printf '%s\n' "$pair" | awk '{ print $4, $7 }'
    return 0
  fi
  pair="$(printf '%s\n' "$text" | grep -Eo '[0-9]+ tests? in [0-9]+ suites?' | tail -n 1 || true)"
  if [ -n "$pair" ]; then
    printf '%s\n' "$pair" | awk '{ print $1, $4 }'
    return 0
  fi
  tests="$(printf '%s\n' "$text" | grep -Eio '[0-9]+ tests?' | head -n 1 | grep -Eo '[0-9]+' || true)"
  suites="$(printf '%s\n' "$text" | grep -Eio '[0-9]+ suites?' | head -n 1 | grep -Eo '[0-9]+' || true)"
  if [ -n "$tests" ] && [ -n "$suites" ]; then
    printf '%s %s\n' "$tests" "$suites"
    return 0
  fi
  return 1
}
find_baseline_pair() {
  local rel text pair doc
  for rel in "$SCRATCH/baseline.txt" "$SCRATCH/gate-before.log" "$SCRATCH/gate-baseline.log"; do
    if git cat-file -e "$LANDED:$rel" 2>/dev/null; then
      text="$(git show "$LANDED:$rel" 2>/dev/null || true)"
      if pair="$(parse_pair "$text" 2>/dev/null)"; then
        printf '%s\n' "$pair"
        return 0
      fi
      continue
    fi
    if [ -f "$rel" ]; then
      text="$(cat "$rel" 2>/dev/null || true)"
      head_lines_valid "$text" || return 2
      if pair="$(parse_pair "$text" 2>/dev/null)"; then
        printf '%s\n' "$pair"
        return 0
      fi
    fi
  done
  for doc in implementation-summary.md plan.md spec.md tasks.md acceptance-criteria.md checklist.md; do
    landed_exists "$PACKET/$doc" || continue
    text="$(landed_read "$PACKET/$doc" 2>/dev/null | grep -iE 'baseline' || true)"
    [ -n "$text" ] || continue
    if pair="$(parse_pair "$text" 2>/dev/null)"; then
      printf '%s\n' "$pair"
      return 0
    fi
  done
  return 1
}
gate_ok() {
  local log="$1"
  [ -s "$log" ] || return 1
  grep -qxF "root: $root" "$log" || return 1
  tail -1 "$log" | grep -Eq '^gate exit=0 seconds=[0-9]+$' || return 1
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" || return 1
  if grep -Eq 'Test run with [0-9]+ tests.* failed|Suite "[^"]+" failed|Test "[^"]+" failed' "$log"; then
    return 1
  fi
  return 0
}
gate_counts() {
  grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$1" 2>/dev/null \
    | tail -n 1 | awk '{ print $4, $7 }'
}
leg=1
if landed_exists "$GATE_SCRIPT"; then
  gate_text="$(landed_read "$GATE_SCRIPT" || true)"
  grep -q 'src/muesli-native' <<< "$gate_text" || leg=0
  grep -q 'app/muesli-native' <<< "$gate_text" || leg=0
  if grep -Eq 'muesli-app/|src/native/|native/muesli-native' <<< "$gate_text"; then leg=0; fi
else
  leg=0
fi
baseline_pair="$(find_baseline_pair 2>/dev/null)"
baseline_rc=$?
if [ "$baseline_rc" -ne 0 ]; then
  baseline_pair=""
  leg=0
fi
GATE1_TMP="$WORK_TMP/gate1.log"
GATE2_TMP="$WORK_TMP/gate2.log"
if ! resolve_scratch_evidence "$GATE1_TMP" "$SCRATCH/gate1.log" "$SCRATCH/land-logs/gate1.log"; then
  leg=0
fi
if ! resolve_scratch_evidence "$GATE2_TMP" "$SCRATCH/gate2.log" "$SCRATCH/land-logs/gate2.log"; then
  leg=0
fi
if [ "$leg" -eq 1 ]; then
  gate_ok "$GATE1_TMP" || leg=0
  gate_ok "$GATE2_TMP" || leg=0
fi
if [ "$leg" -eq 1 ]; then
  counts1="$(gate_counts "$GATE1_TMP")"
  counts2="$(gate_counts "$GATE2_TMP")"
  if [ -z "$counts1" ] || [ "$counts1" != "$counts2" ]; then
    leg=0
  else
    tests="${counts1%% *}"
    suites="${counts1##* }"
    btests="$(printf '%s\n' "$baseline_pair" | awk '{ print $1 }')"
    bsuites="$(printf '%s\n' "$baseline_pair" | awk '{ print $2 }')"
    if ! printf '%s\n' "$tests" | grep -Eq '^[0-9]+$' \
      || ! printf '%s\n' "$suites" | grep -Eq '^[0-9]+$' \
      || ! printf '%s\n' "$btests" | grep -Eq '^[0-9]+$' \
      || ! printf '%s\n' "$bsuites" | grep -Eq '^[0-9]+$' \
      || [ "$tests" -lt "$btests" ] || [ "$suites" -lt "$bsuites" ]; then
      leg=0
    fi
  fi
fi
if [ "$leg" -eq 1 ]; then
  names1="$(grep -Eo 'Suite "[^"]+" passed' "$GATE1_TMP" | sort -u || true)"
  names2="$(grep -Eo 'Suite "[^"]+" passed' "$GATE2_TMP" | sort -u || true)"
  if [ -z "$names1" ] || [ "$names1" != "$names2" ]; then
    leg=0
  fi
fi
# The layout move renames no test and adds no Swift suite or behavior test; the
# loops keep any declared entry bound to landed tests and both passing gate logs.
ADDED_SUITES=()
ADDED_BEHAVIOUR_TESTS=()
if [ "${#ADDED_SUITES[@]}" -gt 0 ]; then
  for suite in "${ADDED_SUITES[@]}"; do
    if ! git grep -nF -- "$suite" "$LANDED" -- app/muesli-native/tests >/dev/null 2>&1; then leg=0; fi
    if ! grep -qF "Suite \"$suite\" passed" "$GATE1_TMP"; then leg=0; fi
    if ! grep -qF "Suite \"$suite\" passed" "$GATE2_TMP"; then leg=0; fi
  done
fi
if [ "${#ADDED_BEHAVIOUR_TESTS[@]}" -gt 0 ]; then
  for entry in "${ADDED_BEHAVIOUR_TESTS[@]}"; do
    suite="${entry%%:*}"
    test_name="${entry##*:}"
    if ! git grep -nF -- "func $test_name" "$LANDED" -- app/muesli-native/tests >/dev/null 2>&1; then leg=0; fi
    if ! grep -qF "Suite \"$suite\" passed" "$GATE1_TMP"; then leg=0; fi
    if ! grep -qF "Suite \"$suite\" passed" "$GATE2_TMP"; then leg=0; fi
  done
fi
if [ "$leg" -eq 1 ]; then
  pass "gate script paths follow the move and both gate logs pass on bound commits with baseline counts and matching suite names"
else
  fail "gate script paths follow the move and both gate logs pass on bound commits with baseline counts and matching suite names"
fi

# The catalog checker keeps known findings from before the move, so its summary
# must match the baseline, never zero. The playbook and convention checkers stay
# at zero.
catalog_violations_from_git() {
  local tree script catalog root features summary
  tree="$(mktemp -d "${TMPDIR:-/tmp}/catalog-baseline.XXXXXX" 2>/dev/null)" || return 1
  if ! git archive "$BASE_COMMIT" muesli-app 2>/dev/null | tar -x -C "$tree" 2>/dev/null; then
    rm -rf "$tree"
    return 1
  fi
  script="$tree/muesli-app/fork/conversion/check_catalog_anchors.py"
  catalog="$tree/muesli-app/feature-catalog"
  root="$tree/muesli-app"
  features="$tree/muesli-app/fork/features.tsv"
  summary="$(python3 -I "$script" --catalog "$catalog" --root "$root" 2>/dev/null \
    | grep -Eo 'violations=[0-9]+' | tail -1 || true)"
  [ -n "$summary" ] && printf '%s\n' "$summary"
  summary="$(python3 -I "$script" --catalog "$catalog" --root "$root" --features "$features" 2>/dev/null \
    | grep -Eo 'violations=[0-9]+' | tail -1 || true)"
  [ -n "$summary" ] && printf '%s\n' "$summary"
  rm -rf "$tree"
  return 0
}
# Run the three checkers over the landed archive so the recorded after output
# cannot be invented apart from the landed files. Both catalog invocations are
# accepted because either produces its summary line.
run_live_checkers() {
  local tmp land nofeat feat playbook conv
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/checkers-live.XXXXXX" 2>/dev/null)" || return 1
  if ! git archive "$LANDED" -- app 2>/dev/null | tar -x -C "$tmp" 2>/dev/null; then
    rm -rf "$tmp"
    return 1
  fi
  land="$tmp/app"
  nofeat="$(python3 -I "$land/fork/conversion/check_catalog_anchors.py" --catalog "$land/feature-catalog" --root "$land" 2>/dev/null \
    | grep -Eo 'entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+' | tail -n 1 || true)"
  feat=""
  if [ -f "$land/fork/features.tsv" ]; then
    feat="$(python3 -I "$land/fork/conversion/check_catalog_anchors.py" --catalog "$land/feature-catalog" --root "$land" --features "$land/fork/features.tsv" 2>/dev/null \
      | grep -Eo 'entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+' | tail -n 1 || true)"
  fi
  playbook="$(python3 -I "$land/fork/conversion/check_playbook_scenarios.py" --playbook "$land/manual-testing-playbook" --catalog "$land/feature-catalog" 2>/dev/null \
    | grep -Eo 'scenarios=[0-9]+ entries=[0-9]+ violations=[0-9]+' | tail -n 1 || true)"
  conv="$(python3 -I "$land/fork/conversion/convention_check.py" "$land" 2>/dev/null \
    | grep -E 'violations=[0-9]+' | grep -Ev 'entries=|scenarios=' | tail -n 1 | grep -Eo 'violations=[0-9]+' || true)"
  rm -rf "$tmp"
  LIVE_CATALOG_NF="$nofeat"
  LIVE_CATALOG_F="$feat"
  LIVE_PLAYBOOK="$playbook"
  LIVE_CONV="$conv"
  if [ -n "$nofeat" ] || [ -n "$feat" ]; then
    [ -n "$playbook" ] && [ -n "$conv" ]
  else
    return 1
  fi
}
leg=1
if landed_exists "app/fork/conversion/exclusions.txt"; then
  excl_text="$(landed_read "app/fork/conversion/exclusions.txt" || true)"
  if grep -Eq '(^|/)native/' <<< "$excl_text"; then leg=0; fi
else
  leg=0
fi
if landed_exists "app/fork/conversion/convention_check.py"; then
  conv_check_text="$(landed_read "app/fork/conversion/convention_check.py" || true)"
  for pkg_name in muesli-native ai-elements-swift cotypist-input-method muesli-xcode; do
    grep -q "$pkg_name" <<< "$conv_check_text" || leg=0
  done
  if grep -q '"native"' <<< "$conv_check_text"; then leg=0; fi
else
  leg=0
fi
if landed_exists "app/fork/conversion/test_convention_check.py"; then
  tmp_conv="$(mktemp -d "${TMPDIR:-/tmp}/conv-landed.XXXXXX" 2>/dev/null)" || tmp_conv=""
  if [ -n "$tmp_conv" ] \
    && git archive "$LANDED" -- app/fork/conversion 2>/dev/null | tar -x -C "$tmp_conv" 2>/dev/null \
    && [ -s "$tmp_conv/app/fork/conversion/test_convention_check.py" ]; then
    unittest_out="$(PYTHONDONTWRITEBYTECODE=1 python3 -I -B -m unittest discover -s "$tmp_conv/app/fork/conversion" -p 'test_convention_check.py' 2>&1 || true)"
    if ! grep -qx 'OK' <<< "$unittest_out"; then leg=0; fi
    if ! grep -Eq 'Ran [1-9][0-9]* tests?' <<< "$unittest_out"; then leg=0; fi
  else
    leg=0
  fi
  [ -n "$tmp_conv" ] && rm -rf "$tmp_conv"
else
  leg=0
fi
CHECKERS_AFTER_TMP="$WORK_TMP/checkers-after.txt"
after_rc=0
resolve_scratch_evidence "$CHECKERS_AFTER_TMP" \
  "$SCRATCH/checkers-after.txt" "$SCRATCH/checkers-after.log" || after_rc=$?
if [ "$after_rc" -eq 2 ]; then
  leg=0
elif [ "$after_rc" -eq 1 ]; then
  # No scratch copy exists; fall back to the recorded current baseline in the
  # landed packet summary so the live run must still match the record.
  after_doc_line="$(landed_read "$PACKET/implementation-summary.md" 2>/dev/null \
    | grep -E 'entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+' \
    | grep -E 'scenarios=[0-9]+ entries=[0-9]+ violations=[0-9]+' | tail -n 1 || true)"
  after_doc_catalog="$(grep -Eo 'entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+' <<< "$after_doc_line" | tail -n 1 || true)"
  after_doc_playbook="$(grep -Eo 'scenarios=[0-9]+ entries=[0-9]+ violations=[0-9]+' <<< "$after_doc_line" | tail -n 1 || true)"
  after_doc_conv="$(grep -Eo 'violations=[0-9]+' <<< "$after_doc_line" | tail -n 1 || true)"
  if [ -n "$after_doc_catalog" ] && [ -n "$after_doc_playbook" ] && [ -n "$after_doc_conv" ]; then
    printf '%s\n%s\n%s\n' "$after_doc_catalog" "$after_doc_playbook" "$after_doc_conv" > "$CHECKERS_AFTER_TMP"
  else
    leg=0
  fi
fi
after_catalog=""
after_playbook=""
after_conv=""
if [ "$leg" -eq 1 ]; then
  grep -Eq 'entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+' "$CHECKERS_AFTER_TMP" || leg=0
  grep -Eq 'scenarios=[0-9]+ entries=[0-9]+ violations=0' "$CHECKERS_AFTER_TMP" || leg=0
  after_catalog="$(grep -Eo 'entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+' "$CHECKERS_AFTER_TMP" | tail -1 || true)"
  after_playbook="$(grep -Eo 'scenarios=[0-9]+ entries=[0-9]+ violations=[0-9]+' "$CHECKERS_AFTER_TMP" | tail -1 || true)"
  after_conv="$(grep -E 'violations=[0-9]+' "$CHECKERS_AFTER_TMP" | grep -Ev 'entries=|scenarios=' | tail -1 | grep -Eo 'violations=[0-9]+' || true)"
  [ -n "$after_catalog" ] || leg=0
  [ -n "$after_playbook" ] || leg=0
  if [ "$after_conv" != "violations=0" ]; then leg=0; fi
fi
# The recorded baseline must itself be bound to the landed commit, the recorded
# pre-move base, or landed documents; a local unbound baseline fails instead of
# falling back.
CHECKERS_BEFORE_TMP="$WORK_TMP/checkers-before.txt"
base_catalog=""
base_playbook=""
base_conv=""
if [ "$leg" -eq 1 ]; then
  before_rc=1
  if [ -f "$SCRATCH/checkers-before.txt" ] || [ -f "$SCRATCH/checkers-before.log" ] \
    || git cat-file -e "$LANDED:$SCRATCH/checkers-before.txt" 2>/dev/null \
    || git cat-file -e "$LANDED:$SCRATCH/checkers-before.log" 2>/dev/null; then
    resolve_scratch_evidence "$CHECKERS_BEFORE_TMP" \
      "$SCRATCH/checkers-before.txt" "$SCRATCH/checkers-before.log"
    before_rc=$?
  fi
  if [ "$before_rc" -eq 2 ]; then
    leg=0
  fi
  if [ "$before_rc" -eq 1 ] && [ "$leg" -eq 1 ]; then
    pre_rc=1
    if [ -f "$SCRATCH/pre-move/checkers-before.txt" ] || [ -f "$SCRATCH/pre-move/checkers-before.log" ] \
      || git cat-file -e "$LANDED:$SCRATCH/pre-move/checkers-before.txt" 2>/dev/null \
      || git cat-file -e "$LANDED:$SCRATCH/pre-move/checkers-before.log" 2>/dev/null; then
      resolve_pre_move_checkers_before "$CHECKERS_BEFORE_TMP"
      pre_rc=$?
    fi
    if [ "$pre_rc" -eq 2 ]; then
      leg=0
    elif [ "$pre_rc" -eq 0 ]; then
      before_rc=0
    fi
  fi
  if [ "$before_rc" -eq 0 ] && [ "$leg" -eq 1 ]; then
    base_catalog="$(grep -Eo 'entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+' "$CHECKERS_BEFORE_TMP" | tail -1 || true)"
    base_playbook="$(grep -Eo 'scenarios=[0-9]+ entries=[0-9]+ violations=[0-9]+' "$CHECKERS_BEFORE_TMP" | tail -1 || true)"
    base_conv="$(grep -E 'violations=[0-9]+' "$CHECKERS_BEFORE_TMP" | grep -Ev 'entries=|scenarios=' | tail -1 | grep -Eo 'violations=[0-9]+' || true)"
    if [ -z "$base_catalog" ]; then
      before_rc=1
    fi
  fi
  if [ "$before_rc" -eq 1 ] && [ "$leg" -eq 1 ]; then
    BASE_SCRATCH_TMP="$WORK_TMP/checkers-baseline.txt"
    fallback_rc=1
    if [ -f "$SCRATCH/baseline.txt" ] || [ -f "$SCRATCH/gate-before.log" ] \
      || git cat-file -e "$LANDED:$SCRATCH/baseline.txt" 2>/dev/null \
      || git cat-file -e "$LANDED:$SCRATCH/gate-before.log" 2>/dev/null; then
      resolve_scratch_evidence "$BASE_SCRATCH_TMP" "$SCRATCH/baseline.txt" "$SCRATCH/gate-before.log"
      fallback_rc=$?
    fi
    if [ "$fallback_rc" -eq 2 ]; then
      leg=0
    elif [ "$fallback_rc" -eq 0 ] && [ "$leg" -eq 1 ]; then
      before_rc=0
      base_catalog="$(grep -Eo 'entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+' "$BASE_SCRATCH_TMP" | tail -1 || true)"
      base_playbook="$(grep -Eo 'scenarios=[0-9]+ entries=[0-9]+ violations=[0-9]+' "$BASE_SCRATCH_TMP" | tail -1 || true)"
      base_conv="$(grep -E 'violations=[0-9]+' "$BASE_SCRATCH_TMP" | grep -Ev 'entries=|scenarios=' | tail -1 | grep -Eo 'violations=[0-9]+' || true)"
    fi
  fi
  if [ "$before_rc" -eq 1 ] && [ "$leg" -eq 1 ]; then
    # No scratch baseline exists; read the recorded current baseline from the
    # landed packet summary and still require the live checkers to equal it.
    base_doc_line="$(landed_read "$PACKET/implementation-summary.md" 2>/dev/null \
      | grep -E 'entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+' \
      | grep -E 'scenarios=[0-9]+ entries=[0-9]+ violations=[0-9]+' | tail -n 1 || true)"
    base_catalog="$(grep -Eo 'entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+' <<< "$base_doc_line" | tail -n 1 || true)"
    base_playbook="$(grep -Eo 'scenarios=[0-9]+ entries=[0-9]+ violations=[0-9]+' <<< "$base_doc_line" | tail -n 1 || true)"
    base_conv="$(grep -Eo 'violations=[0-9]+' <<< "$base_doc_line" | tail -n 1 || true)"
    if [ -n "$base_catalog" ] && [ -n "$base_playbook" ] && [ -n "$base_conv" ]; then
      before_rc=0
    else
      base_catalog=""
      base_playbook=""
      base_conv=""
    fi
  fi
fi
LIVE_CATALOG_NF=""
LIVE_CATALOG_F=""
LIVE_PLAYBOOK=""
LIVE_CONV=""
if [ "$leg" -eq 1 ]; then
  if ! run_live_checkers; then leg=0; fi
fi
if [ "$leg" -eq 1 ]; then
  if [ -z "$LIVE_CATALOG_NF" ] && [ -z "$LIVE_CATALOG_F" ]; then leg=0; fi
  grep -q 'violations=0$' <<< "$LIVE_PLAYBOOK" || leg=0
  [ "$LIVE_CONV" = "violations=0" ] || leg=0
  if [ -n "$after_catalog" ]; then
    if [ "${LIVE_CATALOG_NF:-}" != "$after_catalog" ] \
      && { [ -z "$LIVE_CATALOG_F" ] || [ "$LIVE_CATALOG_F" != "$after_catalog" ]; }; then
      leg=0
    fi
  fi
  [ "$LIVE_PLAYBOOK" = "$after_playbook" ] || leg=0
  [ "$LIVE_CONV" = "$after_conv" ] || leg=0
  if [ -n "$base_catalog" ]; then
    if [ "${LIVE_CATALOG_NF:-}" != "$base_catalog" ] \
      && { [ -z "$LIVE_CATALOG_F" ] || [ "$LIVE_CATALOG_F" != "$base_catalog" ]; }; then
      leg=0
    fi
  else
    git_baseline="$(catalog_violations_from_git || true)"
    git_match=0
    for live_line in "$LIVE_CATALOG_NF" "$LIVE_CATALOG_F"; do
      [ -n "$live_line" ] || continue
      live_v="$(printf '%s\n' "$live_line" | grep -Eo 'violations=[0-9]+' | tail -n 1 || true)"
      if [ -n "$live_v" ] && grep -Fxq "$live_v" <<< "$git_baseline"; then
        git_match=1
      fi
    done
    [ "$git_match" -eq 1 ] || leg=0
  fi
  if [ -n "$base_playbook" ] && [ "$LIVE_PLAYBOOK" != "$base_playbook" ]; then leg=0; fi
  if [ -n "$base_conv" ] && [ "$LIVE_CONV" != "$base_conv" ]; then leg=0; fi
fi
repin_re='(^|/)(UPSTREAM\.json|renames\.json|fork-delta\.txt|upstream_merge\.py|test_upstream_merge\.py|apply_mechanical\.py|test_apply_mechanical\.py|plan_slices\.py|test_plan_slices\.py|kebab_names\.py|test_kebab_names\.py|logic_diff\.py|test_logic_diff\.py)$|/testdata/'
item_changed="$(git diff --name-only "$PREV" "$LANDED" 2>/dev/null || true)"
if grep -Eq "$repin_re" <<< "$item_changed"; then
  leg=0
fi
landed_commits="$(git log origin/main --format=%H --grep='^Spec: system/010-app-fork-improvements/074-flatten-app-layout$' 2>/dev/null || true)"
while IFS= read -r sha; do
  [ -n "$sha" ] || continue
  changed_by_commit="$(git diff-tree --no-commit-id --name-only -r "$sha" 2>/dev/null || true)"
  if grep -Eq "$repin_re" <<< "$changed_by_commit"; then
    leg=0
  fi
done <<< "$landed_commits"
if [ "$leg" -eq 1 ]; then
  pass "convention checker paths and tests follow the move, live and recorded checkers hold baseline, and no repin-only path changed"
else
  fail "convention checker paths and tests follow the move, live and recorded checkers hold baseline, and no repin-only path changed"
fi

# Live references are flattened at the landed commit, the screenshot set passes
# when checked from landed blobs against the pre-move count, and the design
# system keeps its single docs home beside the packages.
leg=1
leftovers="$(git grep -n -E 'muesli-app/|src/native/' "$LANDED" -- \
  ':(exclude)specs/**' \
  ':(exclude)references/history-and-open-items.md' \
  ':(exclude)app/fork/README.md' \
  ':(exclude)changelog/**' \
  ':(exclude)meeting-notes/**' \
  ':(exclude)local-settings.json' \
  ':(exclude)config.json' 2>/dev/null || true)"
[ -z "$leftovers" ] || leg=0
if landed_exists "app/scripts"; then
  if git grep -q -E 'muesli-app/|src/native/|native/(muesli-native|ai-elements-swift|cotypist-input-method|muesli-xcode)' "$LANDED" -- app/scripts 2>/dev/null; then
    leg=0
  fi
else
  leg=0
fi
if landed_exists "scripts/fork.sh"; then
  if git grep -q -E 'muesli-app/|src/native/|native/(muesli-native|ai-elements-swift|cotypist-input-method|muesli-xcode)' "$LANDED" -- scripts/fork.sh 2>/dev/null; then
    leg=0
  fi
else
  leg=0
fi
if landed_exists "app/.gitignore"; then
  gitignore_text="$(landed_read "app/.gitignore" || true)"
  if grep -Eq 'native/(muesli-native|muesli-xcode)' <<< "$gitignore_text"; then leg=0; fi
else
  leg=0
fi
screens_index="app/assets/screenshots/screens/index.md"
components_index="app/assets/screenshots/components/index.md"
if landed_exists "$screens_index" && landed_exists "$components_index"; then
  screens_text="$(landed_read "$screens_index" || true)"
  components_text="$(landed_read "$components_index" || true)"
  grep -q 'app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift' <<< "$screens_text" || leg=0
  grep -q '\$C/src/muesli-native' <<< "$screens_text" || leg=0
  grep -q 'P muesli-native/local-vqe/lib/' <<< "$screens_text" || leg=0
  if grep -Eq 'muesli-app/|src/native/|native/muesli-' <<< "$screens_text"; then leg=0; fi
  grep -q 'app/muesli-native/sources/muesli-native-app/' <<< "$components_text" || leg=0
  if grep -Eq 'muesli-app/|src/native/|native/muesli-' <<< "$components_text"; then leg=0; fi
else
  leg=0
fi
if [ "$leg" -eq 1 ]; then
  CHECK_SET_TMP="$WORK_TMP/check-set.log"
  check_set_ok=1
  check_set_bound_log=0
  check_set_rc=0
  resolve_scratch_evidence "$CHECK_SET_TMP" "$SCRATCH/check-set.log" "$SCRATCH/check_set.log" || check_set_rc=$?
  if [ "$check_set_rc" -eq 2 ]; then
    check_set_ok=0
  elif [ "$check_set_rc" -eq 0 ]; then
    check_set_bound_log=1
  else
    # No scratch copy exists; fall back to the recorded screenshot baseline in
    # the landed packet summary so the live check must still match the record.
    check_set_doc_line="$(landed_read "$PACKET/implementation-summary.md" 2>/dev/null \
      | grep -E 'pngs=[0-9]+ linked=[0-9]+ missing_links=[0-9]+ unlinked=[0-9]+' | tail -n 1 || true)"
    if [ -n "$check_set_doc_line" ]; then
      printf '%s\n' "$check_set_doc_line" > "$CHECK_SET_TMP"
    else
      check_set_ok=0
    fi
  fi
  if [ "$check_set_ok" -eq 1 ]; then
    if [ "$check_set_bound_log" -eq 1 ]; then
      grep -qx 'RESULT: PASS' "$CHECK_SET_TMP" || check_set_ok=0
    else
      grep -q 'RESULT: PASS' "$CHECK_SET_TMP" || check_set_ok=0
    fi
  fi
  shots_tmp="$WORK_TMP/screenshots"
  shots_list="$WORK_TMP/shot-paths.txt"
  mkdir -p "$shots_tmp" || check_set_ok=0
  git ls-tree -r --name-only "$LANDED" -- app/assets/screenshots > "$shots_list" 2>/dev/null || check_set_ok=0
  if [ "$check_set_ok" -eq 1 ]; then
    while IFS= read -r shot_rel; do
      [ -n "$shot_rel" ] || continue
      case "$shot_rel" in
        *.png|*.md|*.html)
          rel_inside="${shot_rel#app/assets/screenshots/}"
          mkdir -p "$shots_tmp/$(dirname "$rel_inside")" || { check_set_ok=0; break; }
          if ! git show "$LANDED:$shot_rel" > "$shots_tmp/$rel_inside" 2>/dev/null; then
            check_set_ok=0
            break
          fi
          if ! [ -s "$shots_tmp/$rel_inside" ]; then
            check_set_ok=0
            break
          fi
          ;;
      esac
    done < "$shots_list"
  fi
  checker_out="$WORK_TMP/check-set-live.txt"
  if [ "$check_set_ok" -eq 1 ]; then
    if ! PYTHONDONTWRITEBYTECODE=1 python3 - "$shots_tmp" > "$checker_out" 2>/dev/null <<'PY'
import re
import sys
from pathlib import Path

try:
    from PIL import Image, ImageStat
except Exception:
    sys.exit(1)

VARIANCE_FLOOR = 20.0


def png_luma_variance(path: Path) -> float:
    with Image.open(path) as image:
        image.load()
        return ImageStat.Stat(image.convert("L")).var[0]


def main() -> int:
    root = Path(sys.argv[1])
    if not root.is_dir():
        return 1
    pngs = {p.relative_to(root).as_posix() for p in root.rglob("*.png")}
    linked = set()
    missing = []
    for index in sorted(root.rglob("index.md")):
        for target in re.findall(r"\]\(\./([^)]+\.png)\)", index.read_text()):
            rel = (index.parent.relative_to(root) / target).as_posix()
            linked.add(rel)
            if rel not in pngs:
                missing.append(f"{index.relative_to(root)} -> {target}")
    unlinked = sorted(pngs - linked)
    sheet_count = 0
    sheet_missing = []
    for sheet in sorted(root.rglob("contact-sheet.html")):
        for src in re.findall(r'<img src="([^"]+)"', sheet.read_text()):
            sheet_count += 1
            rel = (sheet.parent / src).resolve().relative_to(root.resolve()).as_posix()
            if rel not in pngs:
                sheet_missing.append(src)
    blank = []
    lowest = None
    for rel in sorted(pngs):
        try:
            variance = png_luma_variance(root / rel)
        except Exception:
            return 1
        if lowest is None or variance < lowest[0]:
            lowest = (variance, rel)
        if variance < VARIANCE_FLOOR:
            blank.append(f"{rel} variance={variance:.1f}")
    print(f"pngs={len(pngs)} linked={len(linked)} missing_links={len(missing)} unlinked={len(unlinked)}")
    print(f"contact_sheet_images={sheet_count} contact_sheet_missing={len(sheet_missing)}")
    print(f"blank={len(blank)} floor={VARIANCE_FLOOR} lowest={lowest[0]:.1f} ({lowest[1]})" if lowest else "blank=0")
    ok = bool(pngs) and not missing and not unlinked and not sheet_missing and not blank and sheet_count == len(pngs)
    print("RESULT: " + ("PASS" if ok else "FAIL"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
PY
    then
      check_set_ok=0
    fi
    grep -qx 'RESULT: PASS' "$checker_out" || check_set_ok=0
    live_pngs="$(grep -Eo '^pngs=[0-9]+' "$checker_out" | head -n 1 | cut -d= -f2 || true)"
    live_linked="$(grep -Eo 'linked=[0-9]+' "$checker_out" | head -n 1 | cut -d= -f2 || true)"
    live_missing="$(grep -Eo 'missing_links=[0-9]+' "$checker_out" | head -n 1 | cut -d= -f2 || true)"
    live_unlinked="$(grep -Eo 'unlinked=[0-9]+' "$checker_out" | head -n 1 | cut -d= -f2 || true)"
    live_sheet="$(grep -Eo 'contact_sheet_images=[0-9]+' "$checker_out" | head -n 1 | cut -d= -f2 || true)"
    live_sheet_missing="$(grep -Eo 'contact_sheet_missing=[0-9]+' "$checker_out" | head -n 1 | cut -d= -f2 || true)"
    live_blank="$(grep -Eo '^blank=[0-9]+' "$checker_out" | head -n 1 | cut -d= -f2 || true)"
    baseline_shots="$(git ls-tree -r --name-only "$PREV" -- muesli-app/assets/screenshots app/assets/screenshots 2>/dev/null | grep -c '\.png$' || true)"
    for value in "$live_pngs" "$live_linked" "$live_missing" "$live_unlinked" "$live_sheet" "$live_sheet_missing" "$live_blank" "$baseline_shots"; do
      grep -Eq '^[0-9]+$' <<< "$value" || check_set_ok=0
    done
    if [ "$check_set_ok" -eq 1 ]; then
      [ "$live_pngs" -gt 0 ] || check_set_ok=0
      [ "$baseline_shots" -gt 0 ] || check_set_ok=0
      [ "$live_pngs" -eq "$baseline_shots" ] || check_set_ok=0
      [ "$live_linked" -eq "$live_pngs" ] || check_set_ok=0
      [ "$live_missing" -eq 0 ] || check_set_ok=0
      [ "$live_unlinked" -eq 0 ] || check_set_ok=0
      [ "$live_sheet" -eq "$live_pngs" ] || check_set_ok=0
      [ "$live_sheet_missing" -eq 0 ] || check_set_ok=0
      [ "$live_blank" -eq 0 ] || check_set_ok=0
      log_pngs="$(grep -Eo 'pngs=[0-9]+' "$CHECK_SET_TMP" | tail -n 1 | cut -d= -f2 || true)"
      if [ -n "$log_pngs" ] && [ "$log_pngs" != "$live_pngs" ]; then check_set_ok=0; fi
    fi
  fi
  [ "$check_set_ok" -eq 1 ] || leg=0
fi
if landed_exists "app/design-system/README.md" \
  && landed_exists "app/design-system/styles/mapping.md" \
  && landed_exists "app/design-system/styles/raycast/DESIGN.md"; then
  :
else
  leg=0
fi
code_design="app/muesli-native/sources/muesli-native-app/design-system"
if [ -n "$(git ls-tree -r --name-only "$LANDED" -- "$code_design" 2>/dev/null | grep -E '(^|/)(DESIGN\.md|mapping\.md)$' || true)" ]; then
  leg=0
fi
if [ "$leg" -eq 1 ]; then
  pass "landed live paths are flattened, screenshot set passes, and design docs stay in app/design-system at the landed commit"
else
  fail "landed live paths are flattened, screenshot set passes, and design docs stay in app/design-system at the landed commit"
fi

# The history and parent rows exist at the landed commit, the packet documents
# agree on closure, and the no-install decision is recorded. Strict validation
# and mirror/alignment checks stay with the generic landing check.
leg=1
if landed_exists "specs/system/010-app-fork-improvements/spec.md"; then
  parent_spec_text="$(landed_read "specs/system/010-app-fork-improvements/spec.md" 2>/dev/null || true)"
  if ! grep -Eq '074-flatten-app-layout|[Pp]hase 074|\|[[:space:]]*074[[:space:]]*\|' <<< "$parent_spec_text"; then
    leg=0
  fi
else
  leg=0
fi
if landed_exists "references/history-and-open-items.md"; then
  history_text="$(landed_read "references/history-and-open-items.md" 2>/dev/null || true)"
  if ! grep -Eq '^\| 2026-[0-9]{2}-[0-9]{2} \|.*(074|flatten)' <<< "$history_text"; then
    leg=0
  fi
else
  leg=0
fi
for doc in goal.md spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md; do
  landed_nonempty "$PACKET/$doc" || leg=0
done
if landed_exists "$PACKET/acceptance-criteria.md"; then
  ac_text="$(landed_read "$PACKET/acceptance-criteria.md" || true)"
  if grep -q '| Unmet |' <<< "$ac_text"; then leg=0; fi
  grep -q '\*\*Closeable:\*\* Yes' <<< "$ac_text" || leg=0
else
  leg=0
fi
if landed_exists "$PACKET/tasks.md"; then
  tasks_text="$(landed_read "$PACKET/tasks.md" 2>/dev/null || true)"
  if grep -q '^- \[ \]' <<< "$tasks_text"; then leg=0; fi
else
  leg=0
fi
if landed_exists "$PACKET/checklist.md"; then
  checklist_text="$(landed_read "$PACKET/checklist.md" 2>/dev/null || true)"
  if grep -q '^- \[ \]' <<< "$checklist_text"; then leg=0; fi
else
  leg=0
fi
STATUS_TMP="$WORK_TMP/status-after.log"
status_rc=1
if [ -f "$SCRATCH/status-after.log" ] || git cat-file -e "$LANDED:$SCRATCH/status-after.log" 2>/dev/null; then
  resolve_scratch_evidence "$STATUS_TMP" "$SCRATCH/status-after.log"
  status_rc=$?
fi
if [ "$status_rc" -eq 2 ]; then
  leg=0
elif [ "$status_rc" -eq 0 ]; then
  if grep -q '^FAIL' "$STATUS_TMP"; then leg=0; fi
else
  closing_summary_text="$(landed_read "$PACKET/implementation-summary.md" 2>/dev/null || true)"
  if ! grep -Eqi 'no install|not installed|did not install|nothing was installed' <<< "$closing_summary_text"; then
    leg=0
  fi
fi
if [ "$leg" -eq 1 ]; then
  pass "history and parent rows exist, packet documents agree on closure, and the no-install state is recorded"
else
  fail "history and parent rows exist, packet documents agree on closure, and the no-install state is recorded"
fi

exit "$status"
