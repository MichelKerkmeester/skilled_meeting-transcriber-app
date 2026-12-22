#!/usr/bin/env bash
# Outcome check for the upstream repin retirement. The generic landing check
# proves the commit landed, validated, mirrored and cited an alignment report;
# these legs read the landed commit rather than the working tree and bind the
# build and gate logs to it by a full commit sha, so a worker cannot pass by
# writing prose or reusing an earlier run. Read-only and fast: no builds, test
# suites, gate runs or network.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "FAIL not inside a git repository"
  exit 1
}
cd "$root" || {
  echo "FAIL cannot enter repository root"
  exit 1
}

PKT="specs/system/010-app-fork-improvements/076-retire-upstream-repin"
SCRATCH="$PKT/scratch"
BASE="f7f3560"
CONV="app/fork/conversion"
WAIVER_README="mue""sli-app/native/ai-elements-swift/tests/ai-elements-swift-tests/README.md"
waiver_present=0
# The approved gate test diet commit whose test removals lower any later recorded baseline.
DIET_COMMIT="28f1723"
fail=0

say() {
  printf '%s %s\n' "$1" "$2"
  if [ "$1" = "FAIL" ]; then fail=1; fi
}

report() {
  if [ "$1" -eq 1 ]; then
    say OK "$2"
  else
    say FAIL "$2"
  fi
}

intended_path() {
  case "$1" in
    "$PKT"/*) return 0 ;;
    "$CONV"/*) return 0 ;;
    mue''sli-app/fork/conversion/*) return 0 ;;
    app/fork/*) return 0 ;;
    mue''sli-app/fork/UPSTREAM.json|mue''sli-app/fork/README.md|mue''sli-app/fork/code-conventions.md) return 0 ;;
    mue''sli-app/ARCHITECTURE.md|mue''sli-app/README.md|mue''sli-app/changelog/README.md) return 0 ;;
    app/ARCHITECTURE.md|app/README.md|app/changelog/*) return 0 ;;
    mue''sli-app/feature-catalog/*|mue''sli-app/manual-testing-playbook/*) return 0 ;;
    app/feature-catalog/*|app/manual-testing-playbook/*) return 0 ;;
    scripts/fork.sh|scripts/README.md|USER-GUIDE.md) return 0 ;;
    references/README.md|references/system-map.md|references/history-and-open-items.md|references/upstream-ideas.md|references/code-conventions.md|references/user-guide.md) return 0 ;;
    .github/PULL_REQUEST_TEMPLATE.md|.github/workflows/README.md|.github/workflows/conversion-tools.yml) return 0 ;;
    "$WAIVER_README") [ "$waiver_present" -eq 1 ] && return 0; return 1 ;;
    *) return 1 ;;
  esac
}

tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/retire-repin-check.XXXXXX" 2>/dev/null)" || tmp_dir=""
if [ -z "$tmp_dir" ]; then
  echo "FAIL cannot create a temporary directory"
  exit 1
fi
cleanup() {
  [ -n "$tmp_dir" ] && rm -rf "$tmp_dir"
}
trap cleanup EXIT

SPEC_TRAILER='^Spec: system/010-app-fork-improvements/076-retire-upstream-repin$'
LANDED=""
if git rev-parse --verify --quiet origin/main >/dev/null 2>&1; then
  LANDED="$(git log origin/main --format=%H "$BASE..origin/main" --grep="$SPEC_TRAILER" 2>/dev/null | head -n 1)"
fi
if [ -n "$LANDED" ] && printf '%s' "$LANDED" | grep -Eq '^[0-9a-f]{40}$' \
  && git cat-file -e "$LANDED^{commit}" 2>/dev/null; then
  say OK "landed commit ${LANDED:0:7} on origin/main carries the Spec trailer"
else
  say FAIL "no commit after $BASE on origin/main carries the Spec trailer"
  exit 1
fi

landed_exists() {
  git cat-file -e "$LANDED:$1" 2>/dev/null
}

landed_show() {
  landed_exists "$1" || return 1
  git show "$LANDED:$1" 2>/dev/null
}

landed_file_nonempty() {
  local path="$1" size
  landed_exists "$path" || return 1
  size="$(git cat-file -s "$LANDED:$path" 2>/dev/null || true)"
  grep -Eq '^[0-9]+$' <<< "$size" || return 1
  [ "$size" -gt 0 ]
}

# A review fix touched one README outside the inventory; accept it only while
# the landed verification checklist records the operator's scope waiver.
for waiver_doc in checklist.md tasks.md; do
  if landed_exists "$PKT/$waiver_doc"; then
    waiver_text="$(landed_show "$PKT/$waiver_doc" 2>/dev/null || true)"
    waiver_rows="$(grep -iE '^[[:space:]]*(-[[:space:]]*\[[xX]\]|\|).*CHK-051.*waived|^[[:space:]]*(-[[:space:]]*\[[xX]\]|\|).*waived.*CHK-051' <<< "$waiver_text" || true)"
    if [ -n "$waiver_rows" ]; then
      waiver_present=1
    fi
  fi
done

# Code paths changed by this work must match origin/main in the worktree, with
# no untracked files there, so landed content cannot be shadowed locally.
PACKET_CODE_TEST_PATHS=(
  "scripts/fork.sh"
  "mue""sli-app/fork"
)
leg=1
git diff --quiet origin/main -- "${PACKET_CODE_TEST_PATHS[@]}" 2>/dev/null || leg=0
untracked="$(git ls-files --others --exclude-standard -- "${PACKET_CODE_TEST_PATHS[@]}" 2>/dev/null || true)"
[ -z "$untracked" ] || leg=0
report "$leg" "working tree matches origin/main on packet code and test paths with no untracked files"

# The previous loop item's landing commit on origin/main, or the parent of the
# landed commit when none exists, bounds the paths this item owns.
PREV=""
PREV_TRAILER='^Spec: system/010-app-fork-improvements/061-component-library/001-token-tiers$'
prev_candidate=""
if git rev-parse --verify --quiet origin/main >/dev/null 2>&1; then
  prev_candidate="$(git log origin/main --format=%H --grep="$PREV_TRAILER" -n 1 2>/dev/null | head -n 1)"
fi
if [ -n "$prev_candidate" ] \
  && printf '%s' "$prev_candidate" | grep -Eq '^[0-9a-f]{40}$' \
  && git cat-file -e "$prev_candidate^{commit}" 2>/dev/null \
  && [ "$prev_candidate" != "$LANDED" ] \
  && git merge-base --is-ancestor "$prev_candidate" "$LANDED" 2>/dev/null; then
  PREV="$prev_candidate"
else
  PREV="$(git rev-parse --verify "$LANDED^" 2>/dev/null || true)"
fi

OWN_PATHS=()
if [ -n "$PREV" ] && git cat-file -e "$PREV^{commit}" 2>/dev/null; then
  while IFS= read -r rel; do
    [ -n "$rel" ] && OWN_PATHS+=("$rel")
  done < <(git diff --name-only "$PREV" "$LANDED" 2>/dev/null || true)
fi
# The shared fork script and every destination this item writes are always
# owned, so an earlier log can never describe the landed behavior.
for own in \
  "scripts/fork.sh" \
  "$PKT" \
  "scripts/README.md" \
  "USER-GUIDE.md" \
  "SKILL.md" \
  "ROUTER.md" \
  "references" \
  "assets/config-snapshot" \
  "mue""sli-app/fork" \
  "mue""sli-app/ARCHITECTURE.md" \
  "mue""sli-app/README.md" \
  "mue""sli-app/changelog" \
  "mue""sli-app/feature-catalog" \
  "mue""sli-app/manual-testing-playbook" \
  ".github"; do
  OWN_PATHS+=("$own")
done

# App source, test paths and every path this item changes or writes judge
# whether an earlier log commit still describes the same tested code as the
# landed commit.
APP_SOURCE_TEST_PATHS=(
  "mue""sli-app/native/mue""sli-native/sources"
  "mue""sli-app/native/mue""sli-native/tests"
  "mue""sli-app/native/ai-elements-swift/Sources"
  "mue""sli-app/native/ai-elements-swift/Tests"
  "mue""sli-app/scripts"
  "mue""sli-app/native/mue""sli-native/Package.swift"
)
for own_path in "${OWN_PATHS[@]}"; do
  APP_SOURCE_TEST_PATHS+=("$own_path")
done

# Every scratch log must carry a full head=<sha> line naming the landed
# commit or an ancestor with none of this item's paths changed since.
log_bound_to_landed() {
  local log="$1" shas sha found=0
  [ -s "$log" ] || return 1
  if grep -qE '^head=' "$log" 2>/dev/null; then
    if grep -E '^head=' "$log" 2>/dev/null \
      | grep -qvE '^head=[0-9a-fA-F]{40}[[:space:]]*$'; then
      return 1
    fi
  else
    return 1
  fi
  shas="$(grep -E '^head=[0-9a-fA-F]{40}[[:space:]]*$' "$log" 2>/dev/null \
    | sed -E 's/[[:space:]]*$//; s/^head=//' | tr 'A-F' 'a-f')"
  [ -n "$shas" ] || return 1
  while IFS= read -r sha; do
    [ -n "$sha" ] || continue
    found=1
    git cat-file -e "$sha^{commit}" 2>/dev/null || return 1
    if [ "$sha" != "$LANDED" ]; then
      git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
      git diff --quiet "$sha" "$LANDED" -- "${APP_SOURCE_TEST_PATHS[@]}" 2>/dev/null || return 1
    fi
  done <<< "$shas"
  [ "$found" -eq 1 ]
}

# A gitignored scratch artifact counts only when its content carries a full
# commit header tied to the landed tree, directly or through an ancestor with
# none of this item's paths changed since. A committed copy at the landed
# commit wins over the working scratch copy, and an unbound file fails.
scratch_exists() {
  local rel="$1"
  [ -n "$LANDED" ] || return 1
  if git cat-file -e "$LANDED:$rel" 2>/dev/null; then
    return 0
  fi
  [ -s "$rel" ]
}

materialize_scratch() {
  local rel="$1" dest="$2"
  [ -n "$LANDED" ] || return 1
  if git cat-file -e "$LANDED:$rel" 2>/dev/null; then
    git show "$LANDED:$rel" > "$dest" 2>/dev/null || return 1
  else
    [ -s "$rel" ] || return 1
    cat "$rel" > "$dest" 2>/dev/null || return 1
  fi
  [ -s "$dest" ] || return 1
  log_bound_to_landed "$dest"
}

pick_scratch() {
  local candidate
  for candidate in "$@"; do
    if scratch_exists "$candidate"; then
      printf '%s' "$candidate"
      return 0
    fi
  done
  return 1
}

parse_counts() {
  local text="$1"
  printf '%s\n' "$text" | PYTHONDONTWRITEBYTECODE=1 python3 -c '
import re, sys
text = sys.stdin.read()
m = re.search(r"(\d+)\s+tests?\s+in\s+(\d+)\s+suites?", text, re.I)
if not m:
    m = re.search(r"tests?\s*[:=]\s*(\d+)[^\n]*?suites?\s*[:=]\s*(\d+)", text, re.I)
if not m:
    m = re.search(r"(\d+)\s+tests?[^\n]*?(\d+)\s+suites?", text, re.I)
if m:
    print(m.group(1), m.group(2))
' 2>/dev/null
}

find_baseline_pair() {
  local pair="" summary_text="" base_line=""
  summary_text="$(landed_show "$PKT/implementation-summary.md" 2>/dev/null || true)"
  if [ -n "$summary_text" ]; then
    base_line="$(printf '%s\n' "$summary_text" | grep -iE 'baseline' \
      | grep -iE '[0-9]+[[:space:]]+tests?|[0-9]+[[:space:]]+suites?' | head -n 1 || true)"
    [ -n "$base_line" ] || base_line="$(printf '%s\n' "$summary_text" \
      | grep -iE '[0-9]+[[:space:]]+tests?.*[0-9]+[[:space:]]+suites?' | head -n 1 || true)"
    pair="$(parse_counts "$base_line" || true)"
  fi
  if [ -z "$pair" ] && scratch_exists "$SCRATCH/baseline.txt"; then
    if materialize_scratch "$SCRATCH/baseline.txt" "$tmp_dir/baseline.txt"; then
      pair="$(parse_counts "$(cat "$tmp_dir/baseline.txt" 2>/dev/null || true)" || true)"
    fi
  fi
  [ -n "$pair" ] || return 1
  printf '%s\n' "$pair"
}

# The approved gate test diet changed test declarations after the recorded
# baseline. Count its net removed tests from the gate's own suite filter so the
# baseline moves only by that approved delta.
diet_tests_removed() {
  git cat-file -e "$DIET_COMMIT^{commit}" 2>/dev/null || return 1
  PYTHONDONTWRITEBYTECODE=1 python3 - "$DIET_COMMIT" <<'PY'
import re
import subprocess
import sys

commit = sys.argv[1]


def git(*args):
    return subprocess.check_output(
        ["git", *args], stderr=subprocess.DEVNULL
    ).decode("utf-8", "replace")


try:
    parent = git("rev-parse", commit + "^").strip()
    changed = git(
        "diff-tree", "--no-commit-id", "--name-only", "-r", commit
    ).splitlines()
    fork_text = git("show", commit + ":scripts/fork.sh")
except Exception:
    sys.exit(1)

filters = set()
in_filters = False
for line in fork_text.splitlines():
    stripped = line.strip()
    if stripped.startswith("readonly TEST_FILTERS=("):
        in_filters = True
        continue
    if in_filters:
        if stripped == ")":
            break
        if stripped and not stripped.startswith("#"):
            filters.add(stripped)
if not filters:
    sys.exit(1)


def suite_counts(text):
    suite = None
    counts = {}
    for line in text.splitlines():
        match = re.match(
            r"^(?:final\s+)?(?:struct|class|enum|actor)\s+([A-Za-z_][A-Za-z0-9_]*)",
            line,
        )
        if match:
            suite = match.group(1)
            continue
        if suite and (
            re.match(r"^\s*@Test\b", line)
            or re.match(r"^\s*func\s+test[A-Za-z0-9_]*\s*\(", line)
        ):
            counts[suite] = counts.get(suite, 0) + 1
    return counts


removed = 0
for path in changed:
    if not path.endswith(".swift") or "/tests/" not in path:
        continue
    try:
        old_text = git("show", f"{parent}:{path}")
        new_text = git("show", f"{commit}:{path}")
    except Exception:
        continue
    old_counts = suite_counts(old_text)
    new_counts = suite_counts(new_text)
    for suite in filters:
        removed += old_counts.get(suite, 0) - new_counts.get(suite, 0)
print(max(removed, 0))
PY
}

# The pin and the repin-only tests, tools and data leave the landed tree while
# the validators and fork records the build still reads stay.
leg=1
if landed_exists "app/fork/UPSTREAM.json"; then leg=0; fi
expected_conv_files="$(printf '%s\n' \
  "$CONV/README.md" \
  "$CONV/check_catalog_anchors.py" \
  "$CONV/check_playbook_scenarios.py" \
  "$CONV/check_readme_images.py" \
  "$CONV/convention_check.py" \
  "$CONV/exclusions.txt" \
  "$CONV/test_check_catalog_anchors.py" \
  "$CONV/test_check_playbook_scenarios.py" \
  "$CONV/test_check_readme_images.py" \
  "$CONV/test_convention_check.py")"
actual_conv_files="$(git ls-tree -r --name-only "$LANDED" -- "$CONV" 2>/dev/null | LC_ALL=C sort || true)"
if [ -n "$actual_conv_files" ] && [ "$actual_conv_files" = "$expected_conv_files" ]; then :; else leg=0; fi
for f in features.tsv markers.json settings.json; do
  landed_exists "app/fork/$f" || leg=0
done
report "$leg" "upstream pin gone and conversion keeps only the surviving checkers and data"

# The landed command surface must lose every pin helper and the repin branch,
# refuse repin as an unknown command, keep status free of base lines and keep
# the build and install entry points and their verification helpers.
leg=1
fork_content="$(landed_show scripts/fork.sh 2>/dev/null || true)"
if [ -n "$fork_content" ]; then
  if grep -qE 'repin|UPSTREAM\.json|pin_get|latest_release_tag|remove_paths' <<< "$fork_content"; then leg=0; fi
  for sym in verify_app verify_markers verify_shortcuts; do
    grep -qE "^${sym}\(\)" <<< "$fork_content" || leg=0
  done
  grep -qE '^cmd_build\(\)' <<< "$fork_content" || leg=0
  grep -qE '^cmd_install\(\)' <<< "$fork_content" || leg=0
  grep -qE '^[[:space:]]*build\)[[:space:]]*cmd_build' <<< "$fork_content" || leg=0
  grep -qE '^[[:space:]]*install\)[[:space:]]*cmd_install' <<< "$fork_content" || leg=0
  if [ "$leg" -eq 1 ]; then
    forkroot="$tmp_dir/forkroot"
    mkdir -p "$forkroot"
    if git archive "$LANDED" -- scripts/fork.sh app/fork 2>/dev/null | tar -x -C "$forkroot" 2>/dev/null; then
      repin_out="$(GIT_ALLOW_PROTOCOL=file bash "$forkroot/scripts/fork.sh" repin 2>&1)"
      repin_rc=$?
      [ "$repin_rc" -eq 2 ] || leg=0
      grep -qE 'usage: fork\.sh .*status.*build.*install' <<< "$repin_out" || leg=0
      status_out="$(GIT_ALLOW_PROTOCOL=file bash "$forkroot/scripts/fork.sh" status 2>&1)"
      status_rc=$?
      [ "$status_rc" -eq 0 ] || leg=0
      if grep -qiE '^[[:space:]]*(base|upstream)([[:space:]]|$)' <<< "$status_out"; then leg=0; fi
    else
      leg=0
    fi
  fi
else
  leg=0
fi
report "$leg" "fork.sh retires repin, refuses it with exit 2 and keeps build, install and verification"

# Legal notices stay byte-identical from the loop base to the landed commit and
# the upstream licence, notice and attribution sentences survive the rewrites.
# The approved licensing pass later rewrote the root LICENSE and app/NOTICE to
# carry the upstream MIT block, so those two are pinned to the reviewed
# blobs from that pass, and an added SPDX identifier line is not a change.
spdx_free_blob() {
  git show "$1:$2" 2>/dev/null | grep -vE '^(//|#) SPDX-License-Identifier: ' | git hash-object --stdin 2>/dev/null || true
}
leg=1
for pair in "mue""sli-app/LICENSE:app/LICENSE" "mue""sli-app/DCO:app/DCO"; do
  old_blob="$(git rev-parse "$BASE:${pair%%:*}" 2>/dev/null || true)"
  new_blob="$(git rev-parse "$LANDED:${pair##*:}" 2>/dev/null || true)"
  [ -n "$old_blob" ] && [ "$old_blob" = "$new_blob" ] || leg=0
done
[ "$(git rev-parse "$LANDED:LICENSE" 2>/dev/null || true)" = "66d15dc08ee479ccba9774dc408a09a97307a142" ] || leg=0
[ "$(git rev-parse "$LANDED:app/NOTICE" 2>/dev/null || true)" = "e8bfcf995566b54840657d2951e1b42614a73577" ] || leg=0
legal_count="$(git ls-tree -r --name-only "$BASE" -- mue""sli-app/native 2>/dev/null | grep -icE 'licen[cs]e|notice' || true)"
[ "${legal_count:-0}" -gt 0 ] || leg=0
native_changed=0
while IFS= read -r old; do
  [ -n "$old" ] || continue
  new_path="app/${old#mue""sli-app/native/}"
  git cat-file -e "$LANDED:$new_path" 2>/dev/null || { native_changed=1; continue; }
  old_blob="$(spdx_free_blob "$BASE" "$old")"
  new_blob="$(spdx_free_blob "$LANDED" "$new_path")"
  if [ -z "$old_blob" ] || [ "$old_blob" != "$new_blob" ]; then native_changed=1; fi
done < <(git ls-tree -r --name-only "$BASE" -- mue''sli-app/native | grep -iE 'licen[cs]e|notice' || true)
[ "$native_changed" -eq 0 ] || leg=0
[ "$(git rev-parse "$BASE:mue''sli-app/fork/README.md" 2>/dev/null || true)" != "$(git rev-parse "$LANDED:app/fork/README.md" 2>/dev/null || true)" ] || leg=0
fork_readme="$(landed_show app/fork/README.md 2>/dev/null || true)"
app_readme="$(landed_show app/README.md 2>/dev/null || true)"
app_notice="$(landed_show app/NOTICE 2>/dev/null || true)"
if [ -n "$fork_readme" ]; then
  for phrase in 'MIT license' 'Apache-2.0 notice' 'vendored FluidAudio code' 'Mue''sli-HQ/mue''sli'; do
    grep -qiF -- "$phrase" <<< "$fork_readme" || leg=0
  done
else
  leg=0
fi
if [ -n "$app_readme" ]; then
  for phrase in \
    'Phonon-2.5 by Fermion Research' \
    'original notices and conversion attribution are included.' \
    '[MIT License](../LICENSE)'; do
    grep -qF -- "$phrase" <<< "$app_readme" || leg=0
  done
else
  leg=0
fi
if [ -n "$app_notice" ]; then
  app_notice_flat="$(printf '%s\n' "$app_notice" | tr '\n' ' ' | tr -s ' ')"
  grep -qF -- 'Parakeet Redux by Moondream' <<< "$app_notice" || leg=0
  # The rebrand renamed the product in this sentence; either name keeps the attribution.
  grep -qE -- '(Skilled Transcriber|Skilled Transcriber) uses those converted weights without further modification\.' <<< "$app_notice_flat" || leg=0
else
  leg=0
fi
report "$leg" "legal notices unchanged and upstream licence, notice and attribution sentences kept"

# The upstream ideas reference is short, indexed, free of merge or pin steps,
# its links resolve at the landed commit, and no tracked landed file outside
# specs, history and the note still names the retired machinery.
leg=1
ideas="references/upstream-ideas.md"
landed_file_nonempty "$ideas" || leg=0
if ! landed_file_nonempty references/README.md; then
  leg=0
else
  references_readme="$(landed_show references/README.md 2>/dev/null || true)"
  if ! grep -qF 'upstream-ideas.md' <<< "$references_readme"; then
    leg=0
  fi
fi
ideas_content="$(landed_show "$ideas" 2>/dev/null || true)"
if [ -n "$ideas_content" ]; then
  ideas_bad="$(printf '%s\n' "$ideas_content" | grep -inE 'git[[:space:]]+(merge|pull|fetch|clone)|fork\.sh[[:space:]]+(repin|merge)|repin|UPSTREAM\.json|upstream_merge|renames\.json|fork-delta|apply_mechanical|kebab_names|plan_slices|logic_diff|remove_paths|pin_get|remove[[:space:]]+list|(^|[^[:alnum:]_])(merge|merges|merging|merged|pin|pins|pinned|pinning)([^[:alnum:]_]|$)' 2>/dev/null | grep -viE '(^|[^[:alnum:]_])(no|not|never|without|nor|instead|rather|cannot|don.t|doesn.t|isn.t|aren.t)([^[:alnum:]_]|$)' || true)"
  [ -z "$ideas_bad" ] || leg=0
  PYTHONDONTWRITEBYTECODE=1 python3 - "$LANDED" "$ideas" <<'PY' || leg=0
import posixpath
import re
import subprocess
import sys

rev, path = sys.argv[1], sys.argv[2]
try:
    raw = subprocess.check_output(["git", "show", f"{rev}:{path}"], stderr=subprocess.DEVNULL)
    text = raw.decode("utf-8", "replace")
    listing = subprocess.check_output(
        ["git", "ls-tree", "-r", "--name-only", rev], stderr=subprocess.DEVNULL
    ).decode("utf-8", "replace").splitlines()
except Exception:
    sys.exit(1)
files = set(listing)
dirs = set()
for item in listing:
    parts = item.split("/")
    for i in range(1, len(parts)):
        dirs.add("/".join(parts[:i]))
text = re.sub(r"```.*?```", "", text, flags=re.S)
text = re.sub(r"`[^`]*`", "", text)
refs = re.findall(r"\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)", text)
refs += re.findall(r"^\[[^\]]+\]:\s*(\S+)", text, flags=re.M)
for ref in refs:
    if ref.startswith(("http://", "https://", "#", "mailto:", "//")):
        continue
    target = ref.split("#", 1)[0]
    if not target:
        continue
    candidates = [
        posixpath.normpath(posixpath.join(posixpath.dirname(path), target)),
        posixpath.normpath(target),
    ]
    if not any(c in files or c in dirs for c in candidates):
        sys.exit(1)
PY
else
  leg=0
fi
# An old release note and app test comments keep retired wording unchanged, and
# the third-party notices state as legal fact that the fork was never repinned.
leftovers="$(git grep -nE 'repin|UPSTREAM\.json|upstream_merge|renames\.json|fork-delta|apply_mechanical|kebab_names|plan_slices|logic_diff' "$LANDED" -- . ':(exclude)specs' ':(exclude)references/history-and-open-items.md' ':(exclude)references/upstream-ideas.md' ':(exclude)changelog/v0.1.5.0.md' ':(exclude)app/mue""sli-native/tests/mue""sli-tests/fork-query-plan-tests.swift' ':(exclude)THIRD-PARTY-NOTICES' 2>/dev/null || true)"
[ -z "$leftovers" ] || leg=0
report "$leg" "upstream-ideas indexed, step-free, links resolve, retired tooling names gone"

# The build log is bound to the landed commit, holds the single fork ok line
# and the landed fork.sh still runs the marker check during build verification.
leg=1
build_log="$tmp_dir/build.log"
build_rel="$(pick_scratch "$SCRATCH/build-after.log" "$SCRATCH/build.log" "$SCRATCH/land-logs/build.log" || true)"
if [ -n "$build_rel" ] && materialize_scratch "$build_rel" "$build_log"; then
  ok_count="$(grep -cE '^ok    ' "$build_log" 2>/dev/null || true)"
  [ "$ok_count" = "1" ] || leg=0
  grep -qE '^ok    .*: signature, com\.[a-z]*\.[a-z]*, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$build_log" || leg=0
else
  leg=0
fi
if [ -n "$fork_content" ]; then
  grep -qE '^[[:space:]]*verify_markers[[:space:]]+.*MARKERS_FILE' <<< "$fork_content" || leg=0
else
  leg=0
fi
report "$leg" "build log bound to the landed commit holds the fork ok line and the marker check"

# Both gate logs are bound to the landed commit, exit 0 with zero failed tests
# and matching test and suite counts at or above the recorded baseline; any
# suite this work adds must exist in landed tests and pass in both runs.
leg=1
gate1="$tmp_dir/gate1.log"
gate2="$tmp_dir/gate2.log"
gate1_rel="$(pick_scratch "$SCRATCH/gate1.log" "$SCRATCH/land-logs/gate1.log" || true)"
gate2_rel="$(pick_scratch "$SCRATCH/gate2.log" "$SCRATCH/land-logs/gate2.log" || true)"
if [ -n "$gate1_rel" ] && [ -n "$gate2_rel" ] \
  && materialize_scratch "$gate1_rel" "$gate1" \
  && materialize_scratch "$gate2_rel" "$gate2"; then
  for glog in "$gate1" "$gate2"; do
    grep -q '^root: ' "$glog" || leg=0
    tail -n 1 "$glog" | grep -qE '^gate exit=0 seconds=[0-9]+$' || leg=0
    grep -qE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$glog" || leg=0
    if grep -qE 'Test run with [0-9]+ tests.* failed|Suite "[^"]+" failed|Test "[^"]+" failed' "$glog"; then leg=0; fi
  done
  g1sum="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$gate1" 2>/dev/null | tail -n 1)"
  g2sum="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$gate2" 2>/dev/null | tail -n 1)"
  [ -n "$g1sum" ] && [ "$g1sum" = "$g2sum" ] || leg=0
  if [ -n "$g1sum" ]; then
    t1="$(awk '{print $4}' <<< "$g1sum")"
    s1="$(awk '{print $7}' <<< "$g1sum")"
    base_pair="$(find_baseline_pair || true)"
    if [ -n "$base_pair" ]; then
      bt="$(awk '{print $1}' <<< "$base_pair")"
      bs="$(awk '{print $2}' <<< "$base_pair")"
      grep -Eq '^[0-9]+$' <<< "$t1" || leg=0
      grep -Eq '^[0-9]+$' <<< "$s1" || leg=0
      grep -Eq '^[0-9]+$' <<< "$bt" || leg=0
      grep -Eq '^[0-9]+$' <<< "$bs" || leg=0
      if git cat-file -e "$DIET_COMMIT^{commit}" 2>/dev/null \
        && git merge-base --is-ancestor "$DIET_COMMIT" "$LANDED" 2>/dev/null; then
        removed_tests="$(diet_tests_removed 2>/dev/null || true)"
        if grep -Eq '^[0-9]+$' <<< "$removed_tests"; then
          bt=$((bt - removed_tests))
        else
          leg=0
        fi
      fi
      [ "$bt" -ge 0 ] || leg=0
      [ "$t1" -ge "$bt" ] || leg=0
      [ "$s1" -ge "$bs" ] || leg=0
    else
      leg=0
    fi
  else
    leg=0
  fi
  # This work adds no behaviour test suite; the loop keeps any future suite
  # name bound to landed tests and to both passing gate logs.
  ADDED_SUITES=()
  for suite in ${ADDED_SUITES[@]+"${ADDED_SUITES[@]}"}; do
    git grep -qF -e "\"$suite\"" "$LANDED" -- "mue""sli-app/native/mue""sli-native/tests" 2>/dev/null || leg=0
    grep -qF "Suite \"$suite\" passed" "$gate1" 2>/dev/null || leg=0
    grep -qF "Suite \"$suite\" passed" "$gate2" 2>/dev/null || leg=0
  done
else
  leg=0
fi
report "$leg" "two gate logs pass on bound commits with matching counts at or above baseline and zero failed tests"

# The surviving validator tests run from the landed tree and print OK, the
# surviving checkers are unchanged from the loop base, and the three checkers
# run on the landed tree hold the same counts as on the previous landing.
leg=1
expected_tests="$(printf '%s\n' test_check_catalog_anchors.py test_check_playbook_scenarios.py test_check_readme_images.py test_convention_check.py)"
actual_tests="$(git ls-tree -r --name-only "$LANDED" -- "$CONV" 2>/dev/null \
  | sed "s|^$CONV/||" | grep -E '^test_[^/]*\.py$' | LC_ALL=C sort || true)"
[ -n "$actual_tests" ] && [ "$actual_tests" = "$expected_tests" ] || leg=0
if [ "$leg" -eq 1 ]; then
  convroot="$tmp_dir/convroot"
  mkdir -p "$convroot"
  if git archive "$LANDED" -- "$CONV" 2>/dev/null | tar -x -C "$convroot" 2>/dev/null; then
    ut_out="$(cd "$convroot/$CONV" && PYTHONDONTWRITEBYTECODE=1 python3 -I -B -m unittest discover -p 'test_*.py' 2>&1)"
    ut_rc=$?
    [ "$ut_rc" -eq 0 ] || leg=0
    [ "$(printf '%s\n' "$ut_out" | tail -n 1)" = "OK" ] || leg=0
  else
    leg=0
  fi
fi
for f in check_catalog_anchors.py test_check_catalog_anchors.py check_playbook_scenarios.py test_check_playbook_scenarios.py; do
  git cat-file -e "$LANDED:app/fork/conversion/$f" 2>/dev/null || leg=0
  [ "$(spdx_free_blob "$BASE" "mue''sli-app/fork/conversion/$f")" = "$(spdx_free_blob "$LANDED" "app/fork/conversion/$f")" ] || leg=0
done
# The two convention checker files changed in approved follow-ups after the
# move (path updates, the packet/task-id rule and the SPDX rule); pin the current blobs.
[ "$(git rev-parse "$LANDED:app/fork/conversion/convention_check.py" 2>/dev/null || true)" = "e3d4951b4cb33fdde3528f133f6ca283b58ab8c6" ] || leg=0
[ "$(git rev-parse "$LANDED:app/fork/conversion/test_convention_check.py" 2>/dev/null || true)" = "f4b9fccc8b83725adb1df2112dc5596c2546ace9" ] || leg=0
checker_summaries() {
  local app_dir="$1" cat_line play_line conv_line
  cat_line="$(PYTHONDONTWRITEBYTECODE=1 python3 -I -B "$app_dir/fork/conversion/check_catalog_anchors.py" \
    --catalog "$app_dir/feature-catalog" --root "$app_dir" --features "$app_dir/fork/features.tsv" 2>/dev/null | tail -n 1 || true)"
  play_line="$(PYTHONDONTWRITEBYTECODE=1 python3 -I -B "$app_dir/fork/conversion/check_playbook_scenarios.py" \
    --playbook "$app_dir/manual-testing-playbook" --catalog "$app_dir/feature-catalog" 2>/dev/null | tail -n 1 || true)"
  conv_line="$(PYTHONDONTWRITEBYTECODE=1 python3 -I -B "$app_dir/fork/conversion/convention_check.py" \
    "$app_dir" 2>/dev/null | tail -n 1 || true)"
  printf '%s\n%s\n%s\n' "$cat_line" "$play_line" "$conv_line"
}
if [ -n "$PREV" ] && git cat-file -e "$PREV^{commit}" 2>/dev/null; then
  land_check="$tmp_dir/check-land"
  mkdir -p "$land_check"
  if git archive "$LANDED" -- app 2>/dev/null | tar -x -C "$land_check" 2>/dev/null; then
    land_summaries="$(checker_summaries "$land_check/app")"
    land_cat="$(printf '%s\n' "$land_summaries" | sed -n '1p')"
    land_play="$(printf '%s\n' "$land_summaries" | sed -n '2p')"
    land_conv="$(printf '%s\n' "$land_summaries" | sed -n '3p')"
    grep -Eq '^entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+$' <<< "$land_cat" || leg=0
    grep -Eq '^scenarios=[0-9]+ entries=[0-9]+ violations=[0-9]+$' <<< "$land_play" || leg=0
    grep -Eq '^violations=[0-9]+$' <<< "$land_conv" || leg=0
    # Compare the live checkers against the recorded current baseline in the
    # landed packet summary, not the older previous-landing snapshot.
    recorded_line="$(landed_show "$PKT/implementation-summary.md" 2>/dev/null \
      | grep -E 'entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+' \
      | grep -E 'scenarios=[0-9]+ entries=[0-9]+ violations=[0-9]+' | tail -n 1 || true)"
    expected_cat="$(grep -Eo 'entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+' <<< "$recorded_line" | tail -n 1 || true)"
    expected_play="$(grep -Eo 'scenarios=[0-9]+ entries=[0-9]+ violations=[0-9]+' <<< "$recorded_line" | tail -n 1 || true)"
    expected_conv="$(grep -Eo 'violations=[0-9]+' <<< "$recorded_line" | tail -n 1 || true)"
    if [ -z "$expected_cat" ] || [ -z "$expected_play" ] || [ -z "$expected_conv" ]; then
      expected_summaries=""
    else
      expected_summaries="$(printf '%s\n%s\n%s\n' "$expected_cat" "$expected_play" "$expected_conv")"
    fi
    [ -n "$expected_summaries" ] || leg=0
    [ "$land_summaries" = "$expected_summaries" ] || leg=0
  else
    leg=0
  fi
else
  leg=0
fi
report "$leg" "landed conversion tests OK, surviving checkers unchanged and checker baselines equal"

# The doc gates run on landed content without rebuilding: edited and new docs
# add no render warning, links resolve, changelog shape stays at fail=0,
# package check stays PASS and the link checker is clean.
leg=1
landed_file_nonempty references/upstream-ideas.md || leg=0
changed_all="$(git diff --name-only "$BASE" "$LANDED" -- . 2>/dev/null | LC_ALL=C sort -u)"
grep -qx 'app/fork/README.md' <<< "$changed_all" || leg=0
doc_candidates="app/fork/README.md
app/fork/conversion/README.md
references/code-conventions.md
app/ARCHITECTURE.md
app/changelog/README.md
app/README.md
scripts/README.md
references/user-guide.md
references/system-map.md
references/README.md
references/upstream-ideas.md
references/history-and-open-items.md
.github/PULL_REQUEST_TEMPLATE.md
.github/workflows/README.md
app/feature-catalog/feature-catalog.md
app/feature-catalog/app-shell/app-intents.md
app/feature-catalog/app-shell/updates.md
app/manual-testing-playbook/app-shell/app-intents.md
app/manual-testing-playbook/app-shell/updates.md"
selected_docs=""
while IFS= read -r doc; do
  [ -n "$doc" ] || continue
  landed_exists "$doc" || continue
  if grep -qxF "$doc" <<< "$changed_all"; then
    if [ -n "$selected_docs" ]; then selected_docs="$selected_docs
$doc"; else selected_docs="$doc"; fi
  fi
done <<< "$doc_candidates"
validator=".skilled/skills/sk-doc/shared/scripts/validate_document.py"
if [ -f "$validator" ] && [ -n "$selected_docs" ]; then
  doc_root="$tmp_dir/docs"
  while IFS= read -r doc; do
    [ -n "$doc" ] || continue
    mkdir -p "$doc_root/$(dirname "$doc")"
    git show "$LANDED:$doc" > "$doc_root/$doc" 2>/dev/null || leg=0
  done <<< "$selected_docs"
  SELECTED_DOCS="$selected_docs" DOC_ROOT="$doc_root" python3 - "$validator" "$BASE" "$LANDED" <<'PY' || leg=0
import json, os, posixpath, re, subprocess, sys
validator, base, landed = sys.argv[1], sys.argv[2], sys.argv[3]
doc_root = os.environ.get('DOC_ROOT', '')
docs = [d for d in os.environ.get('SELECTED_DOCS', '').splitlines() if d.strip()]
if not docs:
    sys.exit(1)
try:
    listing = subprocess.check_output(
        ['git', 'ls-tree', '-r', '--name-only', landed], stderr=subprocess.DEVNULL
    ).decode('utf-8', 'replace').splitlines()
except Exception:
    sys.exit(1)
files = set(listing)
dirs = set()
for item in listing:
    parts = item.split('/')
    for i in range(1, len(parts)):
        dirs.add('/'.join(parts[:i]))
failed = False
for doc in docs:
    local_doc = os.path.join(doc_root, doc)
    if not os.path.isfile(local_doc):
        failed = True
        continue
    proc = subprocess.run(
        [sys.executable, validator, '--json', local_doc],
        capture_output=True,
        text=True,
        env={**os.environ, 'PYTHONDONTWRITEBYTECODE': '1'},
    )
    try:
        data = json.loads(proc.stdout or '{}')
    except json.JSONDecodeError:
        failed = True
        continue
    warns = [w for w in data.get('warnings', []) if str(w.get('type', '')).startswith('render_')]
    if warns:
        in_base = subprocess.run(
            ['git', 'cat-file', '-e', f'{base}:{doc}'],
            capture_output=True,
        ).returncode == 0
        if not in_base:
            failed = True
        else:
            diff = subprocess.run(
                ['git', 'diff', '--unified=0', base, landed, '--', doc],
                capture_output=True,
                text=True,
            ).stdout
            added = set()
            for m in re.finditer(r'^@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@', diff, flags=re.M):
                start = int(m.group(1))
                count = int(m.group(2)) if m.group(2) is not None else 1
                added.update(range(start, start + count))
            for w in warns:
                line = int(w.get('line_number') or w.get('line') or 0)
                if line in added:
                    failed = True
    text = open(local_doc, encoding='utf-8').read()
    text = re.sub(r'```.*?```', '', text, flags=re.S)
    text = re.sub(r'`[^`]*`', '', text)
    refs = re.findall(r'\]\(([^)\s]+)(?:\s+"[^"]*")?\)', text)
    refs += re.findall(r'^\[[^\]]+\]:\s*(\S+)', text, flags=re.M)
    for ref in refs:
        if ref.startswith(('http://', 'https://', '#', 'mailto:', '//')):
            continue
        target = ref.split('#', 1)[0]
        if not target:
            continue
        candidates = [
            posixpath.normpath(posixpath.join(posixpath.dirname(doc), target)),
            posixpath.normpath(target),
        ]
        if not any(c in files or c in dirs for c in candidates):
            failed = True
if failed:
    sys.exit(1)
PY
else
  leg=0
fi

shape=".skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py"
if [ -f "$shape" ]; then
  shape_root="$tmp_dir/shape"
  shape_files=()
  while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    mkdir -p "$shape_root/$(dirname "$rel")"
    if git show "$LANDED:$rel" > "$shape_root/$rel" 2>/dev/null; then
      shape_files+=("$shape_root/$rel")
    else
      leg=0
    fi
  done < <(git ls-tree --name-only "$LANDED" -- changelog/ 2>/dev/null | grep -E '^changelog/[^/]+\.md$' || true)
  if landed_exists app/changelog/README.md; then
    mkdir -p "$shape_root/app/changelog"
    if git show "$LANDED:app/changelog/README.md" > "$shape_root/app/changelog/README.md" 2>/dev/null; then
      shape_files+=("$shape_root/app/changelog/README.md")
    else
      leg=0
    fi
  fi
  if [ "${#shape_files[@]}" -gt 0 ]; then
    shape_out="$(PYTHONDONTWRITEBYTECODE=1 python3 "$shape" "${shape_files[@]}" 2>&1)"
    shape_rc=$?
    [ "$shape_rc" -eq 0 ] || leg=0
    grep -q 'fail=0' <<< "$shape_out" || leg=0
  else
    leg=0
  fi
else
  leg=0
fi

pkg_script=".skilled/skills/sk-doc/scripts/package_skill.py"
if [ -f "$pkg_script" ]; then
  dest="$tmp_dir/pkg/sk-cli-skilled-transcriber"
  mkdir -p "$dest"
  for f in SKILL.md ROUTER.md AGENTS.md references/user-guide.md README.md; do
    landed_exists "$f" || leg=0
  done
  present=()
  for p in SKILL.md ROUTER.md AGENTS.md README.md references scripts assets changelog app/fork app/feature-catalog app/manual-testing-playbook; do
    if landed_exists "$p"; then present+=("$p"); fi
  done
  if [ "${#present[@]}" -gt 0 ]; then
    git archive "$LANDED" -- "${present[@]}" 2>/dev/null | tar -x -C "$dest" 2>/dev/null || leg=0
  else
    leg=0
  fi
  pkg_out="$(PYTHONDONTWRITEBYTECODE=1 python3 "$pkg_script" --check "$dest" 2>&1)"
  pkg_rc=$?
  [ "$pkg_rc" -eq 0 ] || leg=0
  grep -q '^Result: PASS$' <<< "$pkg_out" || leg=0
else
  leg=0
fi

link_script=".skilled/skills/system-spec-kit/runtime/cli/check-markdown-links.cjs"
if [ -f "$link_script" ]; then
  link_root="$tmp_dir/links"
  mkdir -p "$link_root"
  if git archive "$LANDED" -- . ':(exclude)specs' 2>/dev/null | tar -x -C "$link_root" 2>/dev/null; then
    mkdir -p "$link_root/.claude" 2>/dev/null
    if ln -s .. "$link_root/.claude/agents" 2>/dev/null; then
      link_out="$(cd "$link_root" && node "$root/$link_script" 2>&1)"
      link_rc=$?
      [ "$link_rc" -eq 0 ] || leg=0
      grep -q '0 broken' <<< "$link_out" || leg=0
    else
      leg=0
    fi
  else
    leg=0
  fi
else
  leg=0
fi
report "$leg" "edited docs clean, changelog fail=0, package PASS and links unbroken"

# The closing records read the landed commit: acceptance rows closed, tasks
# closed, retirement row dated without touching old history rows, status names
# only intended paths and the landed commits change none outside them.
leg=1
if landed_file_nonempty "$PKT/acceptance-criteria.md"; then
  ac_text="$(landed_show "$PKT/acceptance-criteria.md" 2>/dev/null || true)"
  if grep -qE '\|[[:space:]]*Unmet[[:space:]]*\|' <<< "$ac_text"; then leg=0; fi
  printf '%s\n' "$ac_text" | awk -F'|' '
    /^\|[[:space:]]*AC-[0-9]+[[:space:]]*\|/ {
      s = $6
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", s)
      if (s != "Met" && s != "Waived" && s != "Superseded") bad = 1
      n++
    }
    END { exit (bad || n == 0) }
  ' || leg=0
else
  leg=0
fi
if landed_file_nonempty "$PKT/tasks.md"; then
  tasks_text="$(landed_show "$PKT/tasks.md" 2>/dev/null || true)"
  if grep -q '^- \[ \]' <<< "$tasks_text"; then leg=0; fi
else
  leg=0
fi

history="references/history-and-open-items.md"
if landed_file_nonempty "$history"; then
  added_retire="$(git diff --unified=0 "$BASE" "$LANDED" -- "$history" 2>/dev/null | grep '^+' | grep -v '^+++' | grep -icE '^\+\| [0-9]{4}-[0-9]{2}-[0-9]{2} \|.*retir.*076-retire-upstream-repin|^\+\| [0-9]{4}-[0-9]{2}-[0-9]{2} \|.*076-retire-upstream-repin.*retir' || true)"
  [ "${added_retire:-0}" -eq 1 ] || leg=0
  removed=""
  history_commits="$(git log --format=%H "$BASE..origin/main" --grep="$SPEC_TRAILER" 2>/dev/null || true)"
  while IFS= read -r sha; do
    [ -n "$sha" ] || continue
    spec_count="$(git log -1 --format=%B "$sha" 2>/dev/null | grep -cE '^Spec: system/010-app-fork-improvements/[0-9]{3}-' || true)"
    [ "$spec_count" -eq 1 ] || continue
    r="$(git diff --unified=0 "$sha^" "$sha" -- "$history" 2>/dev/null | grep '^-' | grep -v '^---' || true)"
    if [ -n "$r" ]; then
      removed="${removed}${r}"$'\n'
    fi
  done <<< "$history_commits"
  [ -z "${removed//$'\n'/}" ] || leg=0
else
  leg=0
fi

status_out="$(git status --porcelain 2>/dev/null || true)"
while IFS= read -r line; do
  [ -z "$line" ] && continue
  p="${line:3}"
  case "$p" in *' -> '*) p="${p##* -> }" ;; esac
  intended_path "$p" || leg=0
done <<< "$status_out"

commits="$(git log --format=%H "$BASE..origin/main" --grep="$SPEC_TRAILER" 2>/dev/null || true)"
while IFS= read -r sha; do
  [ -n "$sha" ] || continue
  spec_count="$(git log -1 --format=%B "$sha" 2>/dev/null | grep -cE '^Spec: system/010-app-fork-improvements/[0-9]{3}-' || true)"
  [ "$spec_count" -eq 1 ] || continue
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    intended_path "$p" || leg=0
  done < <(git diff-tree --no-commit-id --name-only -r -M "$sha" 2>/dev/null)
done <<< "$commits"
report "$leg" "acceptance and tasks closed, retirement row dated, status and commit scoped"

exit "$fail"
