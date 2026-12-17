#!/usr/bin/env bash
# Item completion check for the Templates page, structured output skeletons,
# versioned template transfer and their recorded evidence. Code, test, doc and
# render legs read the landed commit rather than the working tree, and every
# build or gate log must carry a full commit sha bound to that commit, so a log
# cannot be invented or reused. Read-only and fast: no builds, no test suites,
# no gate runs and no network in this script.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }

fail=0
say() {
  echo "$1 $2"
  [ "$1" = "FAIL" ] && fail=1
}
report() {
  if [ "$1" -eq 1 ]; then
    say OK "$2"
  else
    say FAIL "$2"
  fi
}

# Resolve the flattened app layout; the move lands before this work.
APP="app"
PKG="app"
SRC="$PKG/muesli-native/sources"
TESTS="$PKG/muesli-native/tests/muesli-tests"
PKT="specs/system/010-app-fork-improvements/083-meeting-templates-page"
SCRATCH="$PKT/scratch"
BASE_COMMIT="f7f3560"
BASE_TESTS_OLD="muesli-app/native/muesli-native/tests/muesli-tests"

app_state="$SRC/muesli-native-app/app-state.swift"
sidebar_order="$SRC/muesli-native-app/sidebar-order.swift"
controller="$SRC/muesli-native-app/muesli-controller.swift"
chat_view="$SRC/muesli-native-app/meeting-chat-view.swift"
meetings_view="$SRC/muesli-native-app/meetings-view.swift"
settings_view="$SRC/muesli-native-app/settings-view.swift"
detail_view="$SRC/muesli-native-app/meeting-detail-view.swift"
page_view="$SRC/muesli-native-app/meeting-templates-view.swift"
import_controller="$SRC/muesli-native-app/audio-file-import-controller.swift"
summary_client="$SRC/muesli-native-app/meeting-summary-client.swift"
file_ops="$SRC/muesli-native-app/meeting-template-file-operations.swift"

templates_model="$SRC/muesli-core/meeting-templates.swift"
skeleton_engine="$SRC/muesli-core/meeting-template-skeleton.swift"
codec="$SRC/muesli-core/custom-meeting-template-codec.swift"
storage_models="$SRC/muesli-core/storage-models.swift"
dictation_store="$SRC/muesli-core/dictation-store.swift"

page_tests="$TESTS/meeting-templates-page-tests.swift"
placeholder_tests="$TESTS/meeting-template-placeholder-tests.swift"
summary_tests="$TESTS/meeting-summary-client-tests.swift"
codec_tests="$TESTS/custom-meeting-template-codec-tests.swift"
file_ops_tests="$TESTS/meeting-template-file-operations-tests.swift"
fallback_tests="$TESTS/meeting-templates-default-fallback-tests.swift"
store_tests="$TESTS/dictation-store-tests.swift"

# 0. Landed commit: every content leg below resolves blobs from this commit.
LANDED=""
if git rev-parse --verify --quiet origin/main >/dev/null 2>&1; then
  LANDED="$(git log origin/main --format=%H \
    --grep="^Spec: system/010-app-fork-improvements/083-meeting-templates-page\$" \
    -n 1 2>/dev/null | sed -n '1p')"
fi
if [ -n "$LANDED" ] && git cat-file -e "${LANDED}^{commit}" 2>/dev/null; then
  say OK "landed commit ${LANDED:0:7} on origin/main carries the packet Spec trailer"
else
  LANDED=""
  say FAIL "no commit on origin/main carries the packet Spec trailer"
fi

# The previous loop item's landing commit bounds this item's own changed paths
# on origin/main; when it is absent the landed commit's parent is the bound.
PREV=""
if [ -n "$LANDED" ]; then
  PREV="$(git log origin/main --format=%H -n 1 \
    --grep='^Spec: system/010-app-fork-improvements/082-today-finished-meetings-collapse$' \
    2>/dev/null | sed -n '1p')"
  if [ -z "$PREV" ] || [ "$PREV" = "$LANDED" ] \
    || ! git cat-file -e "${PREV}^{commit}" 2>/dev/null \
    || ! git merge-base --is-ancestor "$PREV" "$LANDED" 2>/dev/null; then
    PREV="$(git rev-parse --verify "${LANDED}^" 2>/dev/null || true)"
  fi
fi
OWN_PATHS=()
if [ -n "$PREV" ] && [ -n "$LANDED" ]; then
  while IFS= read -r own_path; do
    [ -n "$own_path" ] && OWN_PATHS+=("$own_path")
  done < <(git diff --name-only "$PREV" "$LANDED" 2>/dev/null || true)
fi
OWN_PATHS+=(
  "scripts/fork.sh"
  "$PKT"
  "$APP/feature-catalog"
  "$APP/manual-testing-playbook"
  "$APP/database-schema.md"
  "$APP/changelog"
  "$APP/assets/screenshots"
  "references/templates-and-vocabulary.md"
  "assets/config-snapshot/meeting-templates.json"
  "references"
  "assets/config-snapshot"
)

PACKET_FIRST=""
PACKET_BASE=""
if [ -n "$LANDED" ]; then
  PACKET_FIRST="$(git log origin/main --format=%H \
    --grep="^Spec: system/010-app-fork-improvements/083-meeting-templates-page\$" \
    -n 100 2>/dev/null | tail -n 1)"
  if [ -n "$PACKET_FIRST" ]; then
    PACKET_BASE="$(git rev-parse --verify "${PACKET_FIRST}^" 2>/dev/null || true)"
  fi
fi
BEHAVIOR_BASE="${PACKET_BASE:-$BASE_COMMIT}"
BEHAVIOR_TESTS_OLD="$TESTS"
if [ -z "$PACKET_BASE" ]; then
  BEHAVIOR_TESTS_OLD="$BASE_TESTS_OLD"
fi

tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/meeting-templates-check.XXXXXX" 2>/dev/null)" || tmp_dir=""
trap '[ -n "$tmp_dir" ] && rm -rf "$tmp_dir"' EXIT

# Every code, test and checker leg executes from an archive of the landed
# commit, never from the working tree.
extract_dir=""
extract_ok=0
if [ -n "$LANDED" ] && [ -n "$tmp_dir" ]; then
  extract_dir="$tmp_dir/landed"
  mkdir -p "$extract_dir" 2>/dev/null || true
  archive_paths=()
  for archive_path in "$APP" tests scripts assets references; do
    if git cat-file -e "$LANDED:$archive_path" 2>/dev/null; then
      archive_paths+=("$archive_path")
    fi
  done
  if [ -d "$extract_dir" ] && [ "${#archive_paths[@]}" -gt 0 ] \
    && git archive "$LANDED" -- "${archive_paths[@]}" 2>/dev/null \
      | tar -x -C "$extract_dir" 2>/dev/null; then
    extract_ok=1
  fi
fi

# 1. Layout: packages sit directly under app/ in the landed tree and the tree.
leg_layout=1
if [ -z "$LANDED" ] || ! git cat-file -e "$LANDED:$APP/muesli-native/Package.swift" 2>/dev/null; then
  leg_layout=0
fi
report "$leg_layout" "flattened app layout is present under app/ at the landed commit"

# 2. Working tree: no uncommitted code or test edit sits beside origin/main.
CLEAN_PATHS=(
  "$APP/muesli-native/sources"
  "$APP/muesli-native/tests"
  "$APP/muesli-native/Package.swift"
  "scripts/fork.sh"
)
leg_clean=1
if [ -z "$LANDED" ] || ! git rev-parse --verify -q origin/main >/dev/null 2>&1; then
  leg_clean=0
else
  git diff --quiet origin/main -- "${CLEAN_PATHS[@]}" 2>/dev/null || leg_clean=0
  untracked="$(git ls-files --others --exclude-standard -- "${CLEAN_PATHS[@]}" 2>/dev/null || true)"
  [ -z "$untracked" ] || leg_clean=0
fi
report "$leg_clean" "working tree matches origin/main on the packet code and test paths with no untracked files"

landed_exists() {
  [ -n "$LANDED" ] && [ -n "${1:-}" ] || return 1
  git cat-file -e "$LANDED:$1" 2>/dev/null
}
landed_nonempty() {
  local size
  landed_exists "$1" || return 1
  size="$(git cat-file -s "$LANDED:$1" 2>/dev/null || true)"
  [[ "$size" =~ ^[0-9]+$ ]] && [ "$size" -gt 0 ]
}
landed_blob() {
  [ -n "$LANDED" ] && [ -n "${1:-}" ] || return 1
  git show "$LANDED:$1" 2>/dev/null
}
landed_grep_fixed() {
  local pat="$1"
  shift
  [ -n "$LANDED" ] || return 1
  git grep -qF -e "$pat" "$LANDED" -- "$@" 2>/dev/null
}
landed_grep_re() {
  local pat="$1"
  shift
  [ -n "$LANDED" ] || return 1
  git grep -qE -e "$pat" "$LANDED" -- "$@" 2>/dev/null
}
landed_grep_rei() {
  local pat="$1"
  shift
  [ -n "$LANDED" ] || return 1
  git grep -qEi -e "$pat" "$LANDED" -- "$@" 2>/dev/null
}

suite_names_at() {
  local rev="$1" path="$2" names
  [ -n "$rev" ] && [ -n "$path" ] || return 1
  names="$(git grep -h -E '@Suite' "$rev" -- "$path" 2>/dev/null \
    | perl -ne 'while (/\@Suite\s*\(\s*"([^"]+)"/g) { print "$1\n" }' \
    | sort -u)"
  if [ -z "$names" ]; then
    names="$(git grep -h -E '(struct|final class|class)[[:space:]]+[A-Za-z0-9_]*Tests' "$rev" -- "$path" 2>/dev/null \
      | grep -oE '(struct|final class|class)[[:space:]]+[A-Za-z0-9_]*Tests' \
      | awk '{print $NF}' | sort -u)"
  fi
  printf '%s\n' "$names"
}

# 3. Templates destination and Chat skill sheet.
leg1=1
[ -n "$LANDED" ] || leg1=0
if [ "$leg1" = 1 ]; then
  for f in "$app_state" "$sidebar_order" "$controller" "$chat_view" "$meetings_view" "$settings_view" "$detail_view"; do
    landed_nonempty "$f" || leg1=0
  done
  landed_grep_re '^[[:space:]]*case templates([[:space:]]*=|[[:space:]]*$)' "$app_state" || leg1=0
  sidebar_text="$(landed_blob "$sidebar_order" || true)"
  if [ -n "$sidebar_text" ]; then
    defaults_block="$(awk '/static let defaults/{f=1} f{print} f&&/^[[:space:]]*\][[:space:]]*$/{exit}' <<< "$sidebar_text")"
    grep -q '\.templates' <<< "$defaults_block" || leg1=0
    of_block="$(awk '/static func of\(_ tab: DashboardTab\)/{f=1} f{print} f&&/^    \}/{exit}' <<< "$sidebar_text")"
    of_ok="$(printf '%s\n' "$of_block" | awk '
      /\.templates/ { seen=1; if ($0 ~ /\.library/) ok=1 }
      seen && /return \.library/ { ok=1 }
      seen && /return \.(capture|app)/ { seen=0 }
      END { print ok+0 }')"
    [ "$of_ok" = "1" ] || leg1=0
    printf '%s\n' "$sidebar_text" | grep -q '"Templates"' || leg1=0
  else
    leg1=0
  fi
  controller_text="$(landed_blob "$controller" || true)"
  if [ -n "$controller_text" ]; then
    open_block="$(awk '/func showMeetingTemplatesManager\(\)/{f=1} f{print} f&&/^    \}/{exit}' <<< "$controller_text")"
    grep -q '\.templates' <<< "$open_block" || leg1=0
    if grep -Eq 'isMeetingTemplatesManagerPresented[[:space:]]*=[[:space:]]*true' <<< "$open_block"; then leg1=0; fi
  else
    leg1=0
  fi
  landed_grep_fixed 'showMeetingTemplatesManager()' "$settings_view" || leg1=0
  landed_grep_fixed 'showMeetingTemplatesManager()' "$meetings_view" || leg1=0
  landed_grep_fixed 'showMeetingTemplatesManager()' "$detail_view" || leg1=0
  if landed_grep_fixed 'MeetingTemplatesManagerView' "$meetings_view"; then leg1=0; fi
  landed_grep_fixed 'MeetingTemplatesManagerView' "$chat_view" || leg1=0
  landed_grep_fixed 'onSaved' "$chat_view" || leg1=0
  landed_nonempty "$page_view" || leg1=0
  landed_nonempty "$page_tests" || leg1=0
  landed_grep_fixed '@Suite' "$page_tests" || leg1=0
  checklist_text="$(landed_blob "$PKT/checklist.md" || true)"
  if [ -n "$checklist_text" ] && grep -qi 'manual pass' <<< "$checklist_text"; then :; else leg1=0; fi
  if [ -n "$checklist_text" ] && grep -q '^- \[x\]' <<< "$checklist_text"; then :; else leg1=0; fi
fi
report "$leg1" "Templates destination, page entry points, Chat sheet, page logic tests and manual pass recorded"

# 4. Templates page UI, actions, states and fixture renders.
leg2=1
[ -n "$LANDED" ] || leg2=0
if [ "$leg2" = 1 ]; then
  landed_nonempty "$page_view" || leg2=0
  landed_nonempty "$page_tests" || leg2=0
  for term in \
    'MuesliActionBar' 'MuesliListSectionHeader' 'MuesliEmptyState' 'MuesliBadge' \
    'Starters' 'Custom' 'Read-only starter' 'Set as default' \
    'No custom templates yet' 'Select a template or create one' \
    'This skeleton has no placeholders' 'No prompt instructions; the output skeleton is sent alone' \
    'Move up' 'Move down' 'New template' 'Duplicate' 'Delete' 'Save' 'Cancel' \
    'Import' 'Export' 'Preview' 'Back'; do
    landed_grep_fixed "$term" "$page_view" || leg2=0
  done
  for term in 'duplicate' 'reorder|move' 'default' 'import' 'preview|fixture' 'skeleton'; do
    landed_grep_rei "$term" "$page_tests" || leg2=0
  done
  landed_grep_re '520|minimumContentWidth|minimumWindow|minimumWidth' "$page_view" "$page_tests" || leg2=0
fi
render_count=0
if [ -n "$LANDED" ]; then
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    base="${p##*/}"
    if [ "$base" = "40-sheet-meeting-templates.png" ]; then continue; fi
    render_count=$((render_count + 1))
  done < <(git ls-tree -r --name-only "$LANDED" -- "$APP/assets/screenshots/screens/dark" 2>/dev/null | grep -iE '/[^/]*template[^/]*\.png$' || true)
fi
[ "$render_count" -ge 5 ] || leg2=0
report "$leg2" "Templates page list, detail, actions, states, page tests and five fixture renders present"

# 5. Placeholder engine and its test suite source.
leg3=1
if [ "$leg3" = 1 ] && [ -n "$LANDED" ]; then
  landed_nonempty "$skeleton_engine" || leg3=0
  landed_nonempty "$placeholder_tests" || leg3=0
  landed_grep_fixed 'MeetingTemplatePlaceholderTests' "$placeholder_tests" || leg3=0
  landed_grep_fixed '@Suite' "$placeholder_tests" || leg3=0
  for token in '{{title}}' '{{date}}' '{{attendees}}' '{{summary}}' '{{action_items}}' '{{decisions}}' '{{{{' '}}}}'; do
    landed_grep_fixed "$token" "$skeleton_engine" "$placeholder_tests" || leg3=0
  done
  for phrase in 'Untitled meeting' 'Date not recorded' 'None noted.'; do
    landed_grep_fixed "$phrase" "$skeleton_engine" "$placeholder_tests" || leg3=0
  done
  for word in unknown malformed unclosed; do
    landed_grep_rei "$word" "$skeleton_engine" "$placeholder_tests" || leg3=0
  done
  landed_grep_re '16[ _*]*1024|16384|16_384' "$skeleton_engine" "$placeholder_tests" || leg3=0
  landed_grep_rei 'model placeholders|legend' "$skeleton_engine" "$placeholder_tests" || leg3=0
  landed_grep_fixed 'Fixture Planning Session' "$skeleton_engine" "$placeholder_tests" || leg3=0
  landed_grep_fixed 'Fixture Customer Call' "$skeleton_engine" "$placeholder_tests" || leg3=0
fi
[ -n "$LANDED" ] || leg3=0
report "$leg3" "Placeholder engine, six tokens, escapes, validation, empty phrases, legend and fixtures present"

# 6. Optional skeleton model fields, snapshot column, instruction composition and docs.
leg4=1
if [ "$leg4" = 1 ] && [ -n "$LANDED" ]; then
  templates_text="$(landed_blob "$templates_model" || true)"
  if [ -n "$templates_text" ]; then
    for struct in CustomMeetingTemplate MeetingTemplateSnapshot MeetingTemplateDefinition; do
      block="$(awk -v name="$struct" '$0 ~ ("struct " name "([^A-Za-z0-9_]|$)") {f=1} f{print} f&&/^}/{exit}' <<< "$templates_text")"
      grep -q 'skeleton' <<< "$block" || leg4=0
    done
    printf '%s\n' "$templates_text" | grep -q 'forKey: \.skeleton' || leg4=0
  else
    leg4=0
  fi
  landed_grep_fixed 'selectedTemplateSkeleton' "$storage_models" || leg4=0
  landed_grep_fixed 'ALTER TABLE meetings ADD COLUMN selected_template_skeleton' "$dictation_store" || leg4=0
  ds_text="$(landed_blob "$dictation_store" || true)"
  ds_count=0
  if [ -n "$ds_text" ]; then
    ds_count="$(printf '%s\n' "$ds_text" | grep -c 'selected_template_skeleton' || true)"
    [ -n "$ds_count" ] || ds_count=0
  fi
  [ "$ds_count" -ge 3 ] || leg4=0
  landed_grep_fixed 'selectedTemplateSkeleton' "$controller" || leg4=0
  landed_grep_fixed 'selectedTemplateSkeleton' "$import_controller" || leg4=0
  landed_grep_fixed 'skeleton' "$summary_client" || leg4=0
  landed_grep_fixed 'Use this output skeleton exactly' "$skeleton_engine" || leg4=0
  landed_grep_fixed 'skeleton' "$summary_tests" || leg4=0
  landed_grep_rei 'byte|identical|baseline' "$summary_tests" || leg4=0
  landed_grep_re 'selected_template_skeleton|selectedTemplateSkeleton' "$store_tests" || leg4=0
  landed_grep_fixed 'selected_template_skeleton' "$APP/database-schema.md" || leg4=0
fi
[ -n "$LANDED" ] || leg4=0
report "$leg4" "Skeleton fields, snapshot column read and writes, instruction composition and schema doc present"

# 7. Versioned template codec and file operation wording with test coverage.
leg5=1
if [ "$leg5" = 1 ] && [ -n "$LANDED" ]; then
  landed_grep_fixed 'muesli-templates' "$codec" || leg5=0
  landed_grep_fixed 'skeleton' "$codec" || leg5=0
  landed_grep_re 'format' "$codec" || leg5=0
  landed_grep_re 'version' "$codec" || leg5=0
  landed_grep_rei 'newer version|unsupportedVersion' "$codec" || leg5=0
  landed_grep_fixed 'prompt, skeleton or icon' "$file_ops" || leg5=0
  landed_grep_fixed 'skeleton' "$file_ops" || leg5=0
  for f in "$codec_tests" "$file_ops_tests" "$fallback_tests"; do
    landed_grep_rei 'skeleton' "$f" || leg5=0
  done
  landed_grep_rei 'version|v2' "$codec_tests" || leg5=0
  landed_grep_rei 'v1|legacy|array' "$codec_tests" || leg5=0
  landed_grep_rei 'config' "$codec_tests" || leg5=0
  landed_grep_rei 'newer|refus|unsupported' "$codec_tests" || leg5=0
  landed_grep_rei 'single-import|single import|second import|secondImport|already running|while one runs|guard' "$file_ops_tests" || leg5=0
fi
[ -n "$LANDED" ] || leg5=0
report "$leg5" "Versioned codec, legacy reads, newer-version refusal, skeleton merge wording and test coverage present"

# Log helpers: a log is evidence only when its head= line names a full commit
# equal to the landed one or an ancestor with no change in between on this
# item's own changed paths, so a log from another tree or earlier code state
# cannot pass. A scratch file with no binding line fails.
log_head_sha() {
  local log="$1" bad lines shas
  [ -s "$log" ] || return 1
  bad="$(grep -E '^head=' "$log" 2>/dev/null | grep -Ev '^head=[0-9a-f]{40}$' || true)"
  [ -z "$bad" ] || return 1
  lines="$(grep -E '^head=[0-9a-f]{40}$' "$log" 2>/dev/null || true)"
  [ -n "$lines" ] || return 1
  shas="$(printf '%s\n' "$lines" | sed 's/^head=//' | sort -u)"
  [ "$(printf '%s\n' "$shas" | grep -c .)" -eq 1 ] || return 1
  printf '%s\n' "$shas"
}

sha_bound_to_landed() {
  local sha="$1"
  [ -n "$LANDED" ] && [ -n "$sha" ] || return 1
  [[ "$sha" =~ ^[0-9a-f]{40}$ ]] || return 1
  git cat-file -e "${sha}^{commit}" 2>/dev/null || return 1
  if [ "$sha" = "$LANDED" ]; then
    return 0
  fi
  git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
  [ "${#OWN_PATHS[@]}" -gt 0 ] || return 1
  git diff --quiet "$sha" "$LANDED" -- "${OWN_PATHS[@]}" 2>/dev/null
}

log_binds_landed() {
  local log="$1" sha
  [ -s "$log" ] || return 1
  sha="$(log_head_sha "$log" || true)"
  [ -n "$sha" ] || return 1
  sha_bound_to_landed "$sha"
}

# Scratch candidates include copies committed at the landed commit and
# gitignored local scratch files; each one is still read only through a
# binding line and the landed copy wins where both exist.
scratch_candidates() {
  {
    if [ -n "$LANDED" ]; then
      git ls-tree -r --name-only "$LANDED" -- "$SCRATCH" 2>/dev/null || true
    fi
    if [ -d "$SCRATCH" ]; then
      find "$SCRATCH" -type f -print 2>/dev/null || true
    fi
  } | LC_ALL=C sort -u
}

scratch_copy() {
  local rel="$1" dest="$2" stage
  [ -n "$LANDED" ] && [ -n "$tmp_dir" ] && [ -n "$rel" ] && [ -n "$dest" ] || return 1
  case "$rel" in
    "$SCRATCH/"*) ;;
    *) return 1 ;;
  esac
  stage="${dest}.part.$$"
  if git cat-file -e "$LANDED:$rel" 2>/dev/null; then
    git show "$LANDED:$rel" > "$stage" 2>/dev/null || { rm -f "$stage"; return 1; }
  else
    [ -s "$rel" ] || return 1
    [ -L "$rel" ] && return 1
    if git ls-files --error-unmatch -- "$rel" >/dev/null 2>&1; then
      return 1
    fi
    cat "$rel" > "$stage" 2>/dev/null || { rm -f "$stage"; return 1; }
  fi
  if [ ! -s "$stage" ] || ! log_binds_landed "$stage"; then
    rm -f "$stage"
    return 1
  fi
  mv -f "$stage" "$dest" 2>/dev/null || { rm -f "$stage"; return 1; }
  return 0
}

scratch_any_match() {
  local mode="$1" pattern="$2" rf copy n=0
  [ -n "$LANDED" ] && [ -n "$tmp_dir" ] && [ -n "$pattern" ] || return 1
  while IFS= read -r rf; do
    [ -n "$rf" ] || continue
    n=$((n + 1))
    copy="$tmp_dir/scratch-match-$n"
    rm -f "$copy"
    if scratch_copy "$rf" "$copy" 2>/dev/null; then
      if [ "$mode" = "fixed" ]; then
        if grep -qF -- "$pattern" "$copy" 2>/dev/null; then
          rm -f "$copy"
          return 0
        fi
      else
        if grep -Eqi -- "$pattern" "$copy" 2>/dev/null; then
          rm -f "$copy"
          return 0
        fi
      fi
    fi
    rm -f "$copy"
  done < <(scratch_candidates)
  return 1
}

find_baseline_pair() {
  local baseline="$1"
  [ -n "$baseline" ] && [ -s "$baseline" ] || return 1
  python3 - "$baseline" 2>/dev/null <<'PY'
import re
import sys

text = open(sys.argv[1], errors="replace").read()
m = re.search(r"Test run with (\d+) tests in (\d+) suites passed", text)
if m:
    print(m.group(1), m.group(2))
    sys.exit(0)
t = re.search(r"(?i)\b(\d+)\s+tests?\b", text) or re.search(r"(?i)\btests?\b[^0-9\n]{0,30}(\d+)", text)
s = re.search(r"(?i)\b(\d+)\s+suites?\b", text) or re.search(r"(?i)\bsuites?\b[^0-9\n]{0,30}(\d+)", text)
if not t or not s:
    sys.exit(1)
print(t.group(1), s.group(1))
PY
}

BASELINE_COPY=""
baseline_ok=0
if [ -n "$LANDED" ] && [ -n "$tmp_dir" ]; then
  BASELINE_COPY="$tmp_dir/baseline.txt"
  if scratch_copy "$SCRATCH/baseline.txt" "$BASELINE_COPY"; then
    baseline_ok=1
  else
    summary_for_baseline="$(landed_blob "$PKT/implementation-summary.md" || true)"
    summary_baseline="$(awk '/^## Baseline Before This Batch/{f=1} f{print} f&&/^<!-- \/ANCHOR:baseline -->/{exit}' <<< "$summary_for_baseline")"
    if grep -qE 'Test run with [0-9]+ tests in [0-9]+ suites passed' <<< "$summary_baseline"; then
      printf '%s\n' "$summary_baseline" > "$BASELINE_COPY" 2>/dev/null && baseline_ok=1
    fi
  fi
fi
base_pair=""
if [ "$baseline_ok" = "1" ]; then
  base_pair="$(find_baseline_pair "$BASELINE_COPY" || true)"
fi
btests=""
bsuites=""
if [ -n "$base_pair" ]; then
  read -r btests bsuites <<< "$base_pair"
fi

# 8. Build log: fork ok line and a full commit sha bound to the landed commit.
BUILD_LOG=""
if [ -n "$tmp_dir" ]; then
  BUILD_LOG="$tmp_dir/build.log"
fi
leg_build=1
if [ -z "$LANDED" ] || [ -z "$BUILD_LOG" ] || ! scratch_copy "$SCRATCH/build.log" "$BUILD_LOG"; then
  leg_build=0
elif ! grep -Eq '^ok[[:space:]]+[^:]+: signature, com\.muesli\.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$BUILD_LOG"; then
  leg_build=0
else
  build_sha="$(log_head_sha "$BUILD_LOG" || true)"
  sha_bound_to_landed "$build_sha" || leg_build=0
fi
report "$leg_build" "build log holds the fork ok line and its head=<sha> line binds to the landed commit"

# 9. Gate filters listing, two passing gate runs, counts at or above the
# baseline and every added or modified suite named as passed at the landed tree.
GATE1=""
GATE2=""
if [ -n "$tmp_dir" ]; then
  GATE1="$tmp_dir/gate1.log"
  GATE2="$tmp_dir/gate2.log"
  : > "$GATE1"
  : > "$GATE2"
  scratch_copy "$SCRATCH/gate1.log" "$GATE1" 2>/dev/null || true
  scratch_copy "$SCRATCH/gate2.log" "$GATE2" 2>/dev/null || true
fi
leg_gate=1
if [ -z "$LANDED" ]; then
  leg_gate=0
else
  filters="$(landed_blob "scripts/fork.sh" 2>/dev/null | awk '/readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' || true)"
  grep -qx 'MeetingTemplatePlaceholderTests' <<< "$filters" || leg_gate=0
  page_listed=0
  page_tests_text="$(landed_blob "$page_tests" || true)"
  while IFS= read -r stype; do
    [ -n "$stype" ] || continue
    if grep -qx "$stype" <<< "$filters"; then page_listed=1; fi
  done < <(printf '%s\n' "$page_tests_text" | grep -oE '(struct|final class|class)[[:space:]]+[A-Za-z0-9_]*Tests' 2>/dev/null | awk '{print $NF}')
  [ "$page_listed" = "1" ] || leg_gate=0

  for g in "$GATE1" "$GATE2"; do
    if [ ! -s "$g" ]; then leg_gate=0; continue; fi
    gsha="$(log_head_sha "$g" || true)"
    sha_bound_to_landed "$gsha" || leg_gate=0
    tail -n 1 "$g" 2>/dev/null | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg_gate=0
    grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null || leg_gate=0
    if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed|recorded an issue|with [1-9][0-9]* failures?|(^|[[:space:]])(✘|✗)' "$g" 2>/dev/null; then
      leg_gate=0
    fi
  done
  counts1="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$GATE1" 2>/dev/null | tail -n 1 || true)"
  counts2="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$GATE2" 2>/dev/null | tail -n 1 || true)"
  if [ -z "$counts1" ] || [ "$counts1" != "$counts2" ]; then leg_gate=0; fi
  if [[ "$btests" =~ ^[0-9]+$ && "$bsuites" =~ ^[0-9]+$ ]]; then
    t1="$(printf '%s\n' "$counts1" | awk '{print $4}')"
    s1="$(printf '%s\n' "$counts1" | awk '{print $7}')"
    if [[ "$t1" =~ ^[0-9]+$ && "$s1" =~ ^[0-9]+$ ]]; then
      [ "$t1" -ge "$btests" ] || leg_gate=0
      [ "$s1" -ge "$bsuites" ] || leg_gate=0
    else
      leg_gate=0
    fi
  else
    leg_gate=0
  fi
  for tf in "$placeholder_tests" "$page_tests" "$summary_tests" "$codec_tests" "$file_ops_tests" "$fallback_tests"; do
    landed_nonempty "$tf" || leg_gate=0
    while IFS= read -r display; do
      [ -n "$display" ] || continue
      grep -Fq "Suite \"$display\" passed" "$GATE1" 2>/dev/null || leg_gate=0
      grep -Fq "Suite \"$display\" passed" "$GATE2" 2>/dev/null || leg_gate=0
    done < <(suite_names_at "$LANDED" "$tf")
  done
  base_suites="$(suite_names_at "$BASE_COMMIT" "$BASE_TESTS_OLD" || true)"
  landed_suites="$(suite_names_at "$LANDED" "$TESTS" || true)"
  added_suites="$(comm -13 <(printf '%s\n' "$base_suites" | grep . || true) <(printf '%s\n' "$landed_suites" | grep . || true) 2>/dev/null | grep . || true)"
  while IFS= read -r suite_name; do
    [ -n "$suite_name" ] || continue
    git grep -qF -e "$suite_name" "$LANDED" -- "$TESTS" 2>/dev/null || leg_gate=0
    grep -Fq "Suite \"$suite_name\" passed" "$GATE1" 2>/dev/null || leg_gate=0
    grep -Fq "Suite \"$suite_name\" passed" "$GATE2" 2>/dev/null || leg_gate=0
  done <<< "$added_suites"
fi
report "$leg_gate" "gate filters and two passing logs bound to the landed commit share counts at or above baseline and pass every added and changed suite"

# 10. Behaviour tests: every added named test function exists at the landed
# commit and its suite passed both gates, and each behaviour the packet adds a
# test for has a named test function whose suite passed both gates.
leg_behavior=1
if [ -z "$LANDED" ]; then
  leg_behavior=0
else
  if ! python3 - "$LANDED" "$BEHAVIOR_BASE" "$TESTS" "$BEHAVIOR_TESTS_OLD" "$GATE1" "$GATE2" <<'PY'
import re
import subprocess
import sys

landed, base, tests_dir, base_tests_dir, gate1_path, gate2_path = sys.argv[1:7]


def git(*args):
    return subprocess.run(["git", *args], capture_output=True)


def show(rev, path):
    result = git("show", f"{rev}:{path}")
    if result.returncode != 0:
        return None
    return result.stdout.decode("utf-8", "replace")


def tree_blobs(rev, path):
    result = git("ls-tree", "-r", rev, "--", path)
    out = {}
    if result.returncode != 0:
        return out
    for line in result.stdout.decode("utf-8", "replace").splitlines():
        if "\t" not in line:
            continue
        meta, rel_path = line.split("\t", 1)
        parts = meta.split()
        if len(parts) < 3:
            continue
        out[rel_path] = parts[2]
    return out


def match_brace(text, index):
    depth = 0
    j = index
    n = len(text)
    while j < n:
        c = text[j]
        if c == '"':
            if text.startswith('"""', j):
                j += 3
                while j < n and not text.startswith('"""', j):
                    if text[j] == '\\':
                        j += 2
                    else:
                        j += 1
                j += 3
                continue
            j += 1
            while j < n:
                if text[j] == '\\':
                    j += 2
                    continue
                if text[j] == '"':
                    j += 1
                    break
                j += 1
            continue
        if c == '/' and text.startswith('//', j):
            nl = text.find('\n', j)
            j = n if nl < 0 else nl
            continue
        if c == '/' and text.startswith('/*', j):
            end = text.find('*/', j + 2)
            j = n if end < 0 else end + 2
            continue
        if c == '{':
            depth += 1
        elif c == '}':
            depth -= 1
            if depth == 0:
                return j
        j += 1
    return n


def parse_tests(text):
    if text is None:
        return []
    types = []
    type_re = re.compile(
        r'(?m)^[ \t]*(?:(?:public|internal|private|fileprivate|final|open)\s+)*'
        r'(struct|class|enum|actor)\s+([A-Za-z_][A-Za-z0-9_]*)'
    )
    for match in type_re.finditer(text):
        name = match.group(2)
        brace = text.find('{', match.end())
        if brace < 0:
            continue
        close = match_brace(text, brace)
        display = name
        before = text[:match.start()].rstrip().splitlines()
        for line in reversed(before[-10:]):
            stripped = line.strip()
            if stripped.startswith('@Suite'):
                dm = re.search(r'@Suite\s*\(\s*"([^"]+)"', stripped)
                if dm:
                    display = dm.group(1)
                break
            if stripped == '' or stripped.startswith('@') or stripped.startswith('//'):
                continue
            break
        types.append((brace, close, name, display))

    def enclosing(position):
        best = None
        for brace, close, name, display in types:
            if brace < position < close:
                if best is None or brace > best[0]:
                    best = (brace, name, display)
        if best is None:
            return ('', '')
        return (best[1], best[2])

    functions = []
    for match in re.finditer(r'@Test\b', text):
        fm = re.search(r'\bfunc\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(', text[match.end():])
        if not fm:
            continue
        name = fm.group(1)
        func_start = match.end() + fm.start()
        brace = text.find('{', func_start)
        if brace < 0:
            continue
        close = match_brace(text, brace)
        annotation = text[match.start():func_start]
        body = text[brace:close + 1]
        suite_type, suite_display = enclosing(match.start())
        functions.append({
            "name": name,
            "suite_type": suite_type,
            "suite": suite_display,
            "text": annotation + "\n" + body,
        })
    return functions


landed_blobs = tree_blobs(landed, tests_dir)
base_blobs = {}
for full_path, blob_id in tree_blobs(base, base_tests_dir).items():
    base_rel = full_path[len(base_tests_dir):].lstrip("/")
    base_blobs[base_rel] = blob_id
log1 = open(gate1_path, errors="replace").read() if gate1_path else ""
log2 = open(gate2_path, errors="replace").read() if gate2_path else ""

changed_rels = []
for full, blob in landed_blobs.items():
    if not full.endswith(".swift"):
        continue
    rel = full[len(tests_dir):].lstrip("/")
    if base_blobs.get(rel) != blob:
        changed_rels.append(rel)

new_functions = []
parsed_cache = {}
for rel in sorted(changed_rels):
    landed_text = show(landed, f"{tests_dir}/{rel}")
    if landed_text is None:
        sys.exit(1)
    parsed_cache[rel] = parse_tests(landed_text)
    if rel == "screenshot-reference-render-tests.swift":
        continue
    base_text = show(base, f"{base_tests_dir}/{rel}") if rel in base_blobs else None
    base_names = {item["name"] for item in parse_tests(base_text)}
    for item in parsed_cache[rel]:
        if item["name"] not in base_names:
            new_functions.append((rel, item))


def suite_passed_both(suite):
    if not suite:
        return False
    if f'Suite "{suite}" passed' not in log1:
        return False
    if f'Suite "{suite}" passed' not in log2:
        return False
    return git("grep", "-qF", "-e", suite, landed, "--", tests_dir).returncode == 0


errors = []
for rel, item in new_functions:
    suite = item["suite"]
    if not suite or not suite_passed_both(suite):
        errors.append(f"new test {rel}:{item['name']} suite not passed: {suite!r}")


def functions_for(rel):
    if rel not in parsed_cache:
        parsed_cache[rel] = parse_tests(show(landed, f"{tests_dir}/{rel}"))
    return parsed_cache[rel]


behaviours = [
    ("placeholder parsing and six names", "meeting-template-placeholder-tests.swift",
     r"placeholder|token|registry|six|parse"),
    ("brace escapes", "meeting-template-placeholder-tests.swift",
     r"\{\{\{\{|\}\}\}\}|escape|literal brace"),
    ("lone braces stay literal", "meeting-template-placeholder-tests.swift",
     r"lone|single brace|literal"),
    ("app placeholder fill", "meeting-template-placeholder-tests.swift",
     r"app|fill|substitut|title|date|attendees"),
    ("empty phrases", "meeting-template-placeholder-tests.swift",
     r"Untitled meeting|Date not recorded|None noted|empty phrase|missing date|no attendees"),
    ("model placeholders and legend", "meeting-template-placeholder-tests.swift",
     r"legend|model placeholder|\{\{summary\}\}|\{\{action_items\}\}|\{\{decisions\}\}"),
    ("placeholder validation", "meeting-template-placeholder-tests.swift",
     r"unknown|malformed|unclosed|invalid|validat"),
    ("placeholder size limit", "meeting-template-placeholder-tests.swift",
     r"16[ _*]?KB|16[ _*]?1024|16384|16_384|size|limit"),
    ("preview fixtures deterministic", "meeting-template-placeholder-tests.swift",
     r"preview|fixture|determin"),
    ("prompt-only path", "meeting-template-placeholder-tests.swift",
     r"prompt.?only|byte|unchanged|nil contribution|empty contribution"),
    ("prompt-only byte equality", "meeting-summary-client-tests.swift",
     r"(?=.*(byte|identical|baseline|prompt.?only))(?=.*(summaryInstructions|instruction))"),
    ("structured instruction block", "meeting-summary-client-tests.swift",
     r"(?=.*skeleton)(?=.*(Use this output skeleton|order))"),
    ("app placeholders substituted", "meeting-summary-client-tests.swift",
     r"(?=.*skeleton)(?=.*(\{\{title\}\}|\{\{date\}\}|\{\{attendees\}\}|title|date|attendees))"),
    ("skeleton-only omits prompt block", "meeting-summary-client-tests.swift",
     r"skeleton.?only|skeleton only|omits|without prompt|empty prompt|prompt:\s*\"\""),
    ("snapshot preserves skeleton", "meeting-summary-client-tests.swift",
     r"(?=.*(templateSnapshot|template snapshot))(?=.*skeleton)"),
    ("codec v2 round trip", "custom-meeting-template-codec-tests.swift",
     r"(?=.*(v2|version.?2|muesli-templates))(?=.*(round.?trip|encode|decode))"),
    ("codec v1 array import", "custom-meeting-template-codec-tests.swift",
     r"v1|legacy|bare array"),
    ("codec config shape import", "custom-meeting-template-codec-tests.swift",
     r"config"),
    ("codec newer version refusal", "custom-meeting-template-codec-tests.swift",
     r"newer|unsupported|refus|higher version|future version"),
    ("codec merge compares skeleton", "custom-meeting-template-codec-tests.swift",
     r"(?=.*skeleton)(?=.*(merge|update|replace|compare))"),
    ("codec no-change re-import", "custom-meeting-template-codec-tests.swift",
     r"no.?change|re.?import|all skipped|own export|nothing.*change"),
    ("codec invalid skeleton skip", "custom-meeting-template-codec-tests.swift",
     r"(?=.*(invalid|malformed|unknown))(?=.*skeleton)(?=.*(skip|count))"),
    ("file ops single-import guard", "meeting-template-file-operations-tests.swift",
     r"single.?import|second import|already running|guard|while one runs"),
    ("file ops skeleton wording", "meeting-template-file-operations-tests.swift",
     r"(?=.*skeleton)(?=.*(prompt|icon|wording|names))"),
    ("built-in starter skeleton", "meeting-templates-default-fallback-tests.swift",
     r"(?=.*skeleton)(?=.*(built.?in|starter|auto))"),
    ("snapshot carries skeleton", "meeting-templates-default-fallback-tests.swift",
     r"(?=.*skeleton)(?=.*(snapshot|stored|old|legacy|nil|missing))"),
    ("duplicate naming", "meeting-templates-default-fallback-tests.swift",
     r"duplicate"),
    ("reorder moves", "meeting-templates-default-fallback-tests.swift",
     r"reorder|move.?up|move.?down|move.*(template|direction)"),
    ("store skeleton round trip", "dictation-store-tests.swift",
     r"selected_template_skeleton|selectedTemplateSkeleton|skeleton"),
    ("store old rows read nil", "dictation-store-tests.swift",
     r"(?=.*skeleton)(?=.*(nil|old|legacy|missing))"),
    ("page duplicate naming", "meeting-templates-page-tests.swift",
     r"duplicate"),
    ("page reorder boundaries", "meeting-templates-page-tests.swift",
     r"reorder|move.?up|move.?down|move\("),
    ("page dirty guard", "meeting-templates-page-tests.swift",
     r"dirty|unsaved|discard|guard|cancel"),
    ("page default badge reset", "meeting-templates-page-tests.swift",
     r"default"),
    ("page import banner mapping", "meeting-templates-page-tests.swift",
     r"import|banner|skipped|updated|added"),
    ("page preview fixture selection", "meeting-templates-page-tests.swift",
     r"preview|fixture"),
]

for label, rel, pattern in behaviours:
    funcs = functions_for(rel)
    rx = re.compile(pattern, re.I | re.S)
    matched = [item for item in funcs if rx.search(item["name"] + "\n" + item["text"])]
    if not matched:
        errors.append(f"missing behaviour test: {label} in {rel}")
        continue
    if not any(suite_passed_both(item["suite"]) for item in matched):
        errors.append(f"behaviour test suite not passed in both gates: {label}")

if errors:
    for line in errors[:10]:
        print(line, file=sys.stderr)
    sys.exit(1)
sys.exit(0)
PY
  then
    leg_behavior=0
  fi
fi
report "$leg_behavior" "named behaviour tests exist at the landed commit and every added test suite passed both gates"

# 11. Render evidence: committed PNGs are the evidence, non-blank, changed from
# the base where the screen changed, indexed, and rendered under a synthetic home.
leg_render=1
if [ "$leg_render" = 1 ] && [ -n "$LANDED" ]; then
  if [ -z "$tmp_dir" ] || ! python3 - "$LANDED" "$BASE_COMMIT" "$APP" "$tmp_dir" <<'PY'
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageStat

landed, base, app, scratch_tmp = sys.argv[1:5]
landed_dir = f"{app}/assets/screenshots/screens/dark"
base_dir = "muesli-app/assets/screenshots/screens/dark"
png_dir = tempfile.mkdtemp(prefix="render-pngs-", dir=scratch_tmp)
counter = [0]


def git(*args):
    return subprocess.run(["git", *args], capture_output=True)


def ls_names(rev, path):
    result = git("ls-tree", "-r", "--name-only", rev, "--", path)
    if result.returncode != 0:
        return []
    return [line for line in result.stdout.decode("utf-8", "replace").splitlines() if line]


def blob(rev, path):
    result = git("show", f"{rev}:{path}")
    if result.returncode != 0:
        return None
    return result.stdout


def nonblank_file(path):
    try:
        with Image.open(path) as image:
            if image.format != "PNG":
                return False
            return ImageStat.Stat(image.convert("L")).var[0] >= 20.0
    except Exception:
        return False


def landed_png(path):
    data = blob(landed, path)
    if not data:
        return None, False
    counter[0] += 1
    dest = os.path.join(png_dir, f"landed-{counter[0]}.png")
    try:
        with open(dest, "wb") as handle:
            handle.write(data)
    except OSError:
        return None, False
    return data, nonblank_file(dest)


landed_pngs = [p for p in ls_names(landed, landed_dir) if p.endswith(".png")]
base_pngs = set(ls_names(base, base_dir))
template_pngs = [
    p for p in landed_pngs
    if "template" in p.rsplit("/", 1)[-1].lower()
    and p.rsplit("/", 1)[-1] != "40-sheet-meeting-templates.png"
]
if len(template_pngs) < 5:
    sys.exit(1)
for path in template_pngs:
    data, ok = landed_png(path)
    if data is None or not ok:
        sys.exit(1)
    name = path.rsplit("/", 1)[-1]
    base_path = f"{base_dir}/{name}"
    if base_path in base_pngs:
        base_data = blob(base, base_path)
        if base_data is None or base_data == data:
            sys.exit(1)

old_sheet = f"{landed_dir}/40-sheet-meeting-templates.png"
if old_sheet not in landed_pngs:
    sys.exit(1)
old_data, old_ok = landed_png(old_sheet)
if old_data is None or not old_ok:
    sys.exit(1)
sys.exit(0)
PY
  then
    leg_render=0
  fi
  index_file="$APP/assets/screenshots/screens/index.md"
  contact_file="$APP/assets/screenshots/screens/contact-sheet.html"
  landed_index="$(landed_blob "$index_file" || true)"
  landed_contact="$(landed_blob "$contact_file" || true)"
  if [ -z "$landed_index" ] || [ -z "$landed_contact" ]; then leg_render=0; fi
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    base="${p##*/}"
    grep -Fq "$base" <<< "$landed_index" || leg_render=0
    grep -Fq "$base" <<< "$landed_contact" || leg_render=0
  done < <(git ls-tree -r --name-only "$LANDED" -- "$APP/assets/screenshots/screens/dark" 2>/dev/null | grep -iE '/[^/]*template[^/]*\.png$' || true)
  if git ls-tree -r --name-only "$LANDED" -- "$APP/assets/screenshots" 2>/dev/null | grep -q '/manifest\.tsv$'; then
    leg_render=0
  fi
  render_evidence=0
  if [ -n "$tmp_dir" ]; then
    scan_idx=0
    while IFS= read -r rf; do
      [ -n "$rf" ] || continue
      scan_idx=$((scan_idx + 1))
      scan_copy="$tmp_dir/scratch-scan-$scan_idx"
      rm -f "$scan_copy"
      if scratch_copy "$rf" "$scan_copy" 2>/dev/null; then
        if grep -q 'MUESLI_SCREENSHOT_RENDER=1' "$scan_copy" 2>/dev/null \
          && grep -q 'CFFIXED_USER_HOME' "$scan_copy" 2>/dev/null \
          && grep -Eq 'SCREENSHOT-RENDER wrote [0-9]+ pictures|Suite "Screenshot reference renders" passed' "$scan_copy" 2>/dev/null; then
          render_evidence=1
        fi
      fi
      rm -f "$scan_copy"
    done < <(scratch_candidates)
  fi
  if [ "$render_evidence" != "1" ]; then
    render_harness="$(landed_blob "$TESTS/screenshot-reference-render-tests.swift" || true)"
    if grep -q 'MUESLI_SCREENSHOT_RENDER=1' <<< "$render_harness" \
      && grep -q 'CFFIXED_USER_HOME' <<< "$render_harness" \
      && grep -q 'SCREENSHOT-RENDER wrote' <<< "$render_harness"; then
      render_evidence=1
    fi
  fi
  [ "$render_evidence" = "1" ] || leg_render=0
fi
[ -n "$LANDED" ] || leg_render=0
report "$leg_render" "Templates page fixture renders are committed, non-blank, changed from base where the screen changed, indexed and rendered under a synthetic home"

# 12. Baseline and live checkers: the bound baseline supplies the counts and
# the three checkers run on an extract of the landed commit, so an invented
# log cannot stand in for the landed result.
leg_checkers=1
baseline="$BASELINE_COPY"
if [ "$baseline_ok" != "1" ] || [ -z "$baseline" ] || [ ! -s "$baseline" ]; then
  leg_checkers=0
fi
if [ "$leg_checkers" = "1" ]; then
  grep -Eqi 'catalog|anchor' "$baseline" 2>/dev/null || leg_checkers=0
  grep -Eqi 'playbook|scenario' "$baseline" 2>/dev/null || leg_checkers=0
  grep -Eqi 'convention' "$baseline" 2>/dev/null || leg_checkers=0
  grep -Eq 'violations=0|violations[[:space:]]*[:=][[:space:]]*0|0[[:space:]]*violations' "$baseline" 2>/dev/null || leg_checkers=0
  [[ "$btests" =~ ^[0-9]+$ && "$bsuites" =~ ^[0-9]+$ ]] || leg_checkers=0
  base_sha="$(grep -Eo '[0-9a-f]{40}' "$baseline" 2>/dev/null | head -n 1 || true)"
  if [ -z "$base_sha" ] || [ -z "$LANDED" ]; then
    leg_checkers=0
  else
    git cat-file -e "${base_sha}^{commit}" 2>/dev/null || leg_checkers=0
    if [ "$base_sha" != "$LANDED" ]; then
      git merge-base --is-ancestor "$base_sha" "$LANDED" 2>/dev/null || leg_checkers=0
    fi
  fi
fi
if [ "$leg_checkers" = "1" ]; then
  land_app="$extract_dir/$APP"
  cat_script="$land_app/fork/conversion/check_catalog_anchors.py"
  play_script="$land_app/fork/conversion/check_playbook_scenarios.py"
  conv_script="$land_app/fork/conversion/convention_check.py"
  catalog_out="$tmp_dir/catalog-check.out"
  playbook_out="$tmp_dir/playbook-check.out"
  convention_out="$tmp_dir/convention-check.out"
  if [ "$extract_ok" != "1" ] || [ ! -f "$cat_script" ] || [ ! -f "$play_script" ] || [ ! -f "$conv_script" ] \
    || [ ! -d "$land_app/feature-catalog" ] || [ ! -d "$land_app/manual-testing-playbook" ]; then
    leg_checkers=0
  else
    if [ -f "$land_app/fork/features.tsv" ]; then
      PYTHONDONTWRITEBYTECODE=1 python3 -I -B "$cat_script" --catalog "$land_app/feature-catalog" --root "$land_app" --features "$land_app/fork/features.tsv" > "$catalog_out" 2>/dev/null || true
    else
      PYTHONDONTWRITEBYTECODE=1 python3 -I -B "$cat_script" --catalog "$land_app/feature-catalog" --root "$land_app" > "$catalog_out" 2>/dev/null || true
    fi
    PYTHONDONTWRITEBYTECODE=1 python3 -I -B "$play_script" --playbook "$land_app/manual-testing-playbook" --catalog "$land_app/feature-catalog" > "$playbook_out" 2>/dev/null || true
    PYTHONDONTWRITEBYTECODE=1 python3 -I -B "$conv_script" "$land_app" > "$convention_out" 2>/dev/null || true
    if ! python3 - "$baseline" "$catalog_out" "$playbook_out" "$convention_out" >/dev/null 2>&1 <<'PY'
import re
import sys

baseline_path, catalog_path, playbook_path, convention_path = sys.argv[1:5]


def keypairs(line):
    pairs = {}
    for match in re.finditer(r"(?i)\b(entries|anchors|scenarios|violations)\b\s*(?:[:=]\s*|\s+)(\d+)\b", line):
        pairs.setdefault(match.group(1).lower(), int(match.group(2)))
    for match in re.finditer(r"(?i)\b(\d+)\s+(entries|anchors|scenarios|violations)\b", line):
        pairs.setdefault(match.group(2).lower(), int(match.group(1)))
    return pairs


def summary_pairs(text, required):
    for line in reversed(text.splitlines()):
        pairs = keypairs(line)
        if all(key in pairs for key in required):
            return pairs
    return None


def labeled_line(lines, label_re, keys):
    found = []
    for line in lines:
        if not re.search(label_re, line, re.I):
            continue
        pairs = keypairs(line)
        if any(key in pairs for key in keys):
            found.append(pairs)
    if not found:
        return None
    for pairs in found:
        if all(key in pairs for key in keys):
            return pairs
    return found[0]


try:
    baseline_lines = open(baseline_path, encoding="utf-8", errors="replace").read().splitlines()
    catalog_text = open(catalog_path, encoding="utf-8", errors="replace").read()
    playbook_text = open(playbook_path, encoding="utf-8", errors="replace").read()
    convention_text = open(convention_path, encoding="utf-8", errors="replace").read()
except OSError:
    sys.exit(1)

catalog_live = summary_pairs(catalog_text, ("entries", "anchors", "violations"))
if catalog_live is None:
    sys.exit(1)
playbook_live = summary_pairs(playbook_text, ("scenarios", "entries", "violations"))
if playbook_live is None:
    sys.exit(1)
convention_live = None
for line in reversed(convention_text.splitlines()):
    match = re.fullmatch(r"\s*violations=(\d+)\s*", line)
    if match:
        convention_live = int(match.group(1))
        break
if convention_live is None:
    sys.exit(1)

catalog_base = labeled_line(baseline_lines, r"catalog|anchor", ("entries", "anchors", "violations"))
if catalog_base is None:
    for line in baseline_lines:
        pairs = keypairs(line)
        if all(key in pairs for key in ("entries", "anchors", "violations")):
            catalog_base = pairs
            break
if catalog_base is None:
    for line in baseline_lines:
        pairs = keypairs(line)
        if "violations" in pairs:
            catalog_base = pairs
            break
if catalog_base is None or "violations" not in catalog_base:
    sys.exit(1)
if catalog_live["violations"] > catalog_base["violations"]:
    sys.exit(1)
for key in ("entries", "anchors"):
    if key in catalog_base and catalog_live[key] < catalog_base[key]:
        sys.exit(1)

playbook_base = labeled_line(baseline_lines, r"playbook|scenario", ("scenarios", "entries", "violations"))
if playbook_base is None:
    for line in baseline_lines:
        pairs = keypairs(line)
        if all(key in pairs for key in ("scenarios", "entries", "violations")):
            playbook_base = pairs
            break
if playbook_base is None:
    for line in baseline_lines:
        pairs = keypairs(line)
        if "violations" in pairs:
            playbook_base = pairs
            break
if playbook_base is None or "violations" not in playbook_base:
    sys.exit(1)
if playbook_live["violations"] > playbook_base["violations"]:
    sys.exit(1)
for key in ("scenarios", "entries"):
    if key in playbook_base and playbook_live[key] < playbook_base[key]:
        sys.exit(1)

convention_base = labeled_line(baseline_lines, r"convention|sk[-_ ]?code", ("violations",))
if convention_base is None or "violations" not in convention_base:
    for line in baseline_lines:
        if re.search(r"catalog|anchor|playbook|scenario", line, re.I):
            continue
        pairs = keypairs(line)
        if "violations" in pairs:
            convention_base = pairs
            break
if convention_base is None or "violations" not in convention_base:
    sys.exit(1)
if convention_live > convention_base["violations"]:
    sys.exit(1)
if convention_live != 0:
    sys.exit(1)
if playbook_live["violations"] != 0:
    sys.exit(1)
sys.exit(0)
PY
    then
      leg_checkers=0
    fi
  fi
fi
report "$leg_checkers" "baseline counts and commit recorded, and three checkers hold their baselines"

# 13. Feature catalog, playbook, schema, changelog, skill reference, config
# snapshot and skill tests.
leg_docs=1
if [ -z "$LANDED" ]; then
  leg_docs=0
else
  landed_grep_rei 'Templates page' "$APP/feature-catalog" || leg_docs=0
  landed_grep_rei 'skeleton' "$APP/feature-catalog" || leg_docs=0
  landed_grep_rei 'placeholder' "$APP/feature-catalog" || leg_docs=0
  landed_grep_rei 'version 2|v2' "$APP/feature-catalog" || leg_docs=0
  landed_grep_rei 'Templates page' "$APP/manual-testing-playbook" || leg_docs=0
  landed_grep_rei 'skeleton' "$APP/manual-testing-playbook" || leg_docs=0
  landed_grep_rei 'placeholder' "$APP/manual-testing-playbook" || leg_docs=0
  landed_grep_rei 'skeleton' "$APP/database-schema.md" || leg_docs=0
  landed_grep_fixed 'selected_template_skeleton' "$APP/database-schema.md" || leg_docs=0

  changelog_ok=0
  while IFS= read -r cf; do
    [ -n "$cf" ] || continue
    base="${cf##*/}"
    if [ "$base" = "README.md" ]; then continue; fi
    blob="$(landed_blob "$cf" || true)"
    if awk '{all = all " " tolower($0)} END{exit !(all ~ /templates/ && all ~ /page/ && all ~ /skeleton/ && all ~ /placeholder/ && (all ~ /v2/ || all ~ /version 2/) && (all ~ /snapshot/ || all ~ /selected_template_skeleton/))}' <<< "$blob"; then
      changelog_ok=1
    fi
  done < <(git ls-tree -r --name-only "$LANDED" -- "$APP/changelog" 2>/dev/null | grep '\.md$' || true)
  [ "$changelog_ok" = "1" ] || leg_docs=0

  skill_ref="references/templates-and-vocabulary.md"
  landed_grep_rei 'skeleton' "$skill_ref" || leg_docs=0
  for token in '{{title}}' '{{date}}' '{{attendees}}' '{{summary}}' '{{action_items}}' '{{decisions}}' '{{{{' '}}}}'; do
    landed_grep_fixed "$token" "$skill_ref" || leg_docs=0
  done
  landed_grep_fixed 'muesli-templates' "$skill_ref" || leg_docs=0
  landed_grep_rei 'version[^0-9]*2|\bv2\b' "$skill_ref" || leg_docs=0

  snapshot="assets/config-snapshot/meeting-templates.json"
  snap_text="$(landed_blob "$snapshot" || true)"
  render_text="$(landed_blob "scripts/render_summary.py" || true)"
  if [ -n "$snap_text" ] && [ -n "$render_text" ]; then
    if ! SNAP_TEXT="$snap_text" RENDER_TEXT="$render_text" python3 - <<'PY'
import json
import os
import re
import sys

snap = json.loads(os.environ["SNAP_TEXT"])
renderer = os.environ["RENDER_TEXT"]
aliases = dict(re.findall(r'"([a-z][a-z0-9 &]*)"\s*:\s*"([a-z_]+)"', renderer))
found = {}
for t in snap.get("custom_meeting_templates", []):
    if t.get("name") in ("Meeting", "Daily"):
        found[t["name"]] = t
if set(found) != {"Meeting", "Daily"}:
    sys.exit(1)
for name, t in found.items():
    sk = t.get("skeleton")
    if not isinstance(sk, str) or not sk.strip():
        sys.exit(1)
    headings = [m.group(1).strip().lower() for m in re.finditer(r'^#{2,3}\s+(.+?)\s*$', sk, re.M)]
    if not headings:
        sys.exit(1)
    for h in headings:
        h = h.replace("*", "").strip()
        if h not in aliases:
            sys.exit(1)
PY
    then
      leg_docs=0
    fi
  else
    leg_docs=0
  fi

  if [ "$extract_ok" != "1" ] || [ ! -d "$extract_dir/tests" ]; then
    leg_docs=0
  elif ! (cd "$extract_dir" && PYTHONDONTWRITEBYTECODE=1 python3 -B -m unittest discover -s tests >/dev/null 2>&1); then
    leg_docs=0
  fi
fi
report "$leg_docs" "docs, changelog, skill reference, config snapshot and skill tests verify"

# 14. Acceptance rows, recorded question answers, alignment findings and hidden install.
leg7=1
ac_file="$PKT/acceptance-criteria.md"
spec_file="$PKT/spec.md"
summary_file="$PKT/implementation-summary.md"

ac_text="$(landed_blob "$ac_file" || true)"
spec_text="$(landed_blob "$spec_file" || true)"
summary_text="$(landed_blob "$summary_file" || true)"

ac_rows=0
ac_ok=1
if [ -n "$ac_text" ]; then
  while IFS= read -r line; do
    case "$line" in
      '| AC-'*)
        ac_rows=$((ac_rows + 1))
        status="$(printf '%s\n' "$line" | awk -F'|' '{gsub(/^[ \t]+|[ \t]+$/,"",$6); print $6}')"
        evidence="$(printf '%s\n' "$line" | awk -F'|' '{gsub(/^[ \t]+|[ \t]+$/,"",$5); print $5}')"
        if [ -z "$status" ] || [ "$status" = "Unmet" ] || [ -z "$evidence" ]; then ac_ok=0; fi
        ;;
    esac
  done <<< "$ac_text"
else
  ac_ok=0
fi
[ "$ac_rows" -ge 11 ] || leg7=0
[ "$ac_ok" = "1" ] || leg7=0

section13=""
if [ -n "$spec_text" ]; then
  section13="$(printf '%s\n' "$spec_text" | awk '/^## 13\. OPEN QUESTIONS/{f=1} /^## 14\./{f=0} f' 2>/dev/null || true)"
fi
q_count=0
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
  if printf '%s\n' "$section13" | grep -Eq "^\| Q$i \|"; then q_count=$((q_count + 1)); fi
done
[ "$q_count" -eq 12 ] || leg7=0
if printf '%s\n' "$section13" | grep -qi 'answer'; then :; else leg7=0; fi

if [ -n "$summary_text" ]; then
  printf '%s\n' "$summary_text" | grep -Eqi 'P0|P1' || leg7=0
  printf '%s\n' "$summary_text" | grep -qi 'finding' || leg7=0
  no_rec=0
  if printf '%s\n' "$summary_text" | grep -Eqi 'no-recording|no recording|nothing recording|0 recording|no active recording'; then no_rec=1; fi
  if [ "$no_rec" = "0" ] && scratch_any_match regex 'no-recording|no recording|nothing recording|0 recording|no active recording'; then no_rec=1; fi
  [ "$no_rec" = "1" ] || leg7=0
  installed=0
  if printf '%s\n' "$summary_text" | grep -Eqi 'hidden install|installed hidden|open -g -j|Installed\. Backups:'; then installed=1; fi
  if [ "$installed" = "0" ] && scratch_any_match fixed 'Installed. Backups:'; then installed=1; fi
  [ "$installed" = "1" ] || leg7=0
else
  leg7=0
fi
report "$leg7" "Acceptance rows, recorded answers, alignment findings and hidden install evidence present"

exit "$fail"
