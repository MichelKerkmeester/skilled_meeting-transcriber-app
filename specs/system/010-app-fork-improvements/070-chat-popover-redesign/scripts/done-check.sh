#!/usr/bin/env bash
# Outcome check for the chat popover redesign loop item. A generic landing check
# proves a packet committed and validated, so this proves the redesign itself
# was built, gated, rendered, checked by hand and recorded. Code and test reads
# come from the landed commit, and every build or gate log names the commit it
# ran on, so a log cannot be invented or reused from another tree.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not inside a git worktree"; exit 1; }
cd "$root" || exit 1

packet="specs/system/010-app-fork-improvements/070-chat-popover-redesign"
packet_name="070-chat-popover-redesign"
base_commit="f7f3560"

# The flattened layout puts each package directly under app/; refuse to check
# retired nested paths before the move has landed.
APP=app
PKG=app
layout_flattened=0
if [ -d "$PKG/muesli-native" ]; then
  layout_flattened=1
fi

src="$PKG/muesli-native/sources/muesli-native-app"
tests="$PKG/muesli-native/tests/muesli-tests"
landed_testfile="$tests/chat-popover-layout-tests.swift"
scratch="$packet/scratch"

CODE_TEST_PATHS=(
  "$APP/muesli-native/sources"
  "$APP/muesli-native/tests"
  "$APP/ai-elements-swift/sources"
  "$APP/ai-elements-swift/tests"
)
SYNC_PATHS=(
  "${CODE_TEST_PATHS[@]}"
  "scripts/fork.sh"
)

LANDED=""
if git rev-parse --verify -q origin/main >/dev/null 2>&1; then
  LANDED="$(git log origin/main --format=%H --grep="^Spec: system/010-app-fork-improvements/${packet_name}\$" 2>/dev/null | head -n 1)"
fi

OWN_PATHS=(
  "${CODE_TEST_PATHS[@]}"
  "scripts/fork.sh"
  "$packet"
  "$APP/feature-catalog"
  "$APP/manual-testing-playbook"
  "$APP/changelog"
  "$APP/design-system"
  "$APP/ARCHITECTURE.md"
)
PREV=""
if [ -n "$LANDED" ]; then
  prev_candidate="$(git log origin/main --format=%H --grep='^Spec: system/010-app-fork-improvements/069-item-context-menus$' -n 1 2>/dev/null | head -n 1)"
  if [ -n "$prev_candidate" ] && git cat-file -e "${prev_candidate}^{commit}" 2>/dev/null \
    && [ "$prev_candidate" != "$LANDED" ] \
    && git merge-base --is-ancestor "$prev_candidate" "$LANDED" 2>/dev/null; then
    PREV="$prev_candidate"
  else
    PREV="$(git rev-parse --verify "${LANDED}^" 2>/dev/null || true)"
  fi
  if [ -n "$PREV" ]; then
    while IFS= read -r changed_path; do
      [ -n "$changed_path" ] && OWN_PATHS+=("$changed_path")
    done < <(git diff --name-only "$PREV" "$LANDED" 2>/dev/null || true)
  fi
fi

evidence_tmp=""
extract_tmp=""
render_tmp=""
cleanup_tmp() {
  local d
  for d in "$evidence_tmp" "$extract_tmp" "$render_tmp"; do
    if [ -n "$d" ] && [ -d "$d" ]; then
      rm -rf "$d"
    fi
  done
}
trap cleanup_tmp EXIT
if [ -n "$LANDED" ]; then
  evidence_tmp="$(mktemp -d "${TMPDIR:-/tmp}/chat-popover-evidence.XXXXXX" 2>/dev/null || true)"
fi

landed_show() {
  local path="$1"
  [ -n "$LANDED" ] || return 1
  git show "$LANDED:$path" 2>/dev/null
}

landed_blob_nonempty() {
  local path="$1" size
  [ -n "$LANDED" ] || return 1
  git cat-file -e "$LANDED:$path" 2>/dev/null || return 1
  size="$(git cat-file -s "$LANDED:$path" 2>/dev/null)" || return 1
  [ "${size:-0}" -gt 0 ]
}

landed_has_type() {
  local path="$1" name="$2" content
  landed_blob_nonempty "$path" || return 1
  content="$(landed_show "$path")" || return 1
  grep -Eq "(struct|class|enum|actor) ${name}([^A-Za-z0-9_]|$)" <<< "$content"
}

landed_has_fixed() {
  local path="$1" pattern="$2" content
  content="$(landed_show "$path")" || return 1
  grep -qF -- "$pattern" <<< "$content"
}

landed_has_ie() {
  local path="$1" pattern="$2" content
  content="$(landed_show "$path")" || return 1
  grep -qiE -- "$pattern" <<< "$content"
}

filter_has() {
  local name="$1" content
  [ -n "$LANDED" ] || return 1
  content="$(landed_show scripts/fork.sh)" || return 1
  awk -v name="$name" '
    /^readonly TEST_FILTERS=\(/ { inside=1; next }
    inside && /^\)/ { exit }
    inside {
      gsub(/[[:space:]]/, "")
      if ($0 == name) found=1
    }
    END { exit !found }
  ' <<< "$content"
}

gate_passed() {
  local log="$1"
  [ -s "$log" ] || return 1
  tail -n 1 "$log" | grep -Eq '^gate exit=0 seconds=[0-9]+$'
}

suite_passed() {
  local log="$1" display="$2"
  [ -s "$log" ] || return 1
  grep -qF "Suite \"${display}\" passed" "$log"
}

extract_violations() {
  local pattern="$1" file="$2" line
  line="$(grep -Ei "$pattern" "$file" | grep -Ei 'violations[=: ]+[0-9]+' | tail -n 1 || true)"
  [ -n "$line" ] || return 1
  printf '%s\n' "$line" | sed -E 's/.*violations[=: ]+([0-9]+).*/\1/'
}

log_head_sha() {
  local log="$1" line
  [ -s "$log" ] || return 1
  line="$(grep -E '^head=[0-9a-fA-F]{40}$' "$log" 2>/dev/null | head -n 1)" || true
  [ -n "$line" ] || return 1
  printf '%s\n' "${line#head=}" | tr 'A-F' 'a-f'
}

sha_bound_to_landed() {
  local sha="$1"
  [ -n "$LANDED" ] && [ -n "$sha" ] || return 1
  if [ "$sha" = "$LANDED" ]; then
    return 0
  fi
  git cat-file -e "${sha}^{commit}" 2>/dev/null || return 1
  git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
  git diff --quiet "$sha" "$LANDED" -- "${OWN_PATHS[@]}" 2>/dev/null
}

# Scratch evidence is trusted only when the packet committed that exact path
# at the landed commit, or when the working copy carries a head line bound to
# the landed tree through every path this item changed.
evidence_copy() {
  local path="$1" out sha
  [ -n "$LANDED" ] || return 1
  [ -n "$evidence_tmp" ] || return 1
  out="$(mktemp "$evidence_tmp/ev.XXXXXX" 2>/dev/null)" || return 1
  if git cat-file -e "$LANDED:$path" 2>/dev/null; then
    if ! git show "$LANDED:$path" > "$out" 2>/dev/null; then
      rm -f "$out"
      return 1
    fi
  else
    if [ ! -s "$path" ]; then
      rm -f "$out"
      return 1
    fi
    sha="$(log_head_sha "$path")" || { rm -f "$out"; return 1; }
    if ! sha_bound_to_landed "$sha"; then
      rm -f "$out"
      return 1
    fi
    if ! cat "$path" > "$out" 2>/dev/null; then
      rm -f "$out"
      return 1
    fi
  fi
  if [ ! -s "$out" ]; then
    rm -f "$out"
    return 1
  fi
  printf '%s\n' "$out"
}

baseline_count() {
  local label="$1" file="$2" n=""
  [ -s "$file" ] || return 1
  n="$(grep -Eoi "[0-9]+ ${label}s?" "$file" 2>/dev/null | head -n 1 | grep -Eo '[0-9]+' || true)"
  if [ -z "$n" ]; then
    n="$(grep -Eoi "${label}s?[[:space:]]*[:=][[:space:]]*[0-9]+" "$file" 2>/dev/null | head -n 1 | grep -Eo '[0-9]+' | tail -n 1 || true)"
  fi
  [ -n "$n" ] || return 1
  printf '%s\n' "$n"
}

recorded_baseline_pair() {
  local f blob line tests suites
  for f in \
    "$packet/implementation-summary.md" \
    "$packet/checklist.md" \
    "$packet/tasks.md" \
    "$packet/acceptance-criteria.md"; do
    git cat-file -e "$LANDED:$f" 2>/dev/null || continue
    blob="$(git show "$LANDED:$f" 2>/dev/null)" || continue
    line="$(awk 'tolower($0) ~ /baseline/ && match($0, /[0-9]+ tests in [0-9]+ suites/) { print substr($0, RSTART, RLENGTH); exit }' <<< "$blob")"
    if [ -n "$line" ]; then
      tests="${line%% tests*}"
      suites="${line##* in }"
      suites="${suites%% suites*}"
      printf '%s %s\n' "$tests" "$suites"
      return 0
    fi
  done
  return 1
}

recorded_violations() {
  local pattern="$1" text file out
  [ -n "$LANDED" ] || return 1
  [ -n "$evidence_tmp" ] || return 1
  text="$(landed_show "$packet/implementation-summary.md")" || return 1
  [ -n "$text" ] || return 1
  file="$(mktemp "$evidence_tmp/viol.XXXXXX" 2>/dev/null)" || return 1
  printf '%s\n' "$text" > "$file"
  out="$(extract_violations "$pattern" "$file")" || { rm -f "$file"; return 1; }
  rm -f "$file"
  printf '%s\n' "$out"
}

gate_totals() {
  local log="$1" line
  [ -s "$log" ] || return 1
  line="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" 2>/dev/null | tail -n 1)" || true
  [ -n "$line" ] || return 1
  printf '%s\n' "$line" | awk '{ print $4, $7 }'
}

gate_zero_failed() {
  local log="$1"
  [ -s "$log" ] || return 1
  if grep -Eq 'Suite "[^"]+" failed|Test run with [0-9]+ tests.* failed|Test "[^"]+" failed' "$log" 2>/dev/null; then
    return 1
  fi
  if grep -Eq '✘|✗' "$log" 2>/dev/null; then
    return 1
  fi
  return 0
}

gate_log_ok() {
  local log="$1" sha
  [ -n "$LANDED" ] || return 1
  [ -s "$log" ] || return 1
  gate_passed "$log" || return 1
  gate_zero_failed "$log" || return 1
  gate_totals "$log" >/dev/null || return 1
  sha="$(log_head_sha "$log")" || return 1
  sha_bound_to_landed "$sha" || return 1
}

added_suite_displays() {
  [ -n "$LANDED" ] || return 1
  landed_blob_nonempty "$landed_testfile" || return 1
  local content out
  content="$(landed_show "$landed_testfile")" || return 1
  out="$(awk '
    /^[[:space:]]*@Suite([^A-Za-z0-9_]|$)/ {
      pending=1
      named=""
      if (match($0, /@Suite\("[^"]*"/)) named=substr($0,RSTART+8,RLENGTH-9)
      next
    }
    /^[[:space:]]*(struct|class|enum|actor)[[:space:]]+[A-Za-z0-9_]+/ {
      if (pending) {
        t=$0
        sub(/^[[:space:]]*(struct|class|enum|actor)[[:space:]]+/, "", t)
        sub(/[^A-Za-z0-9_].*$/, "", t)
        print (named != "" ? named : t)
        pending=0
        named=""
      }
      next
    }
  ' <<< "$content")"
  [ -n "$out" ] || return 1
  printf '%s\n' "$out" | sort -u
}

require_added_suites() {
  local g1="$1" g2="$2" displays display
  displays="$(added_suite_displays)" || return 1
  [ -n "$displays" ] || return 1
  while IFS= read -r display; do
    [ -n "$display" ] || continue
    git grep -qF -e "$display" "$LANDED" -- "$tests" 2>/dev/null || return 1
    suite_passed "$g1" "$display" || return 1
    suite_passed "$g2" "$display" || return 1
  done <<< "$displays"
}

landed_behaviour_files() {
  printf '%s\n' "$landed_testfile"
  local line
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    printf '%s\n' "${line#"$LANDED":}"
  done < <(git grep -lE -e 'ChatPopoverMetrics|ChatHeaderBar|ChatComposerBar|ChatMessageView|ChatWindowController|ChatPopoverLayoutTests' "$LANDED" -- "$tests" 2>/dev/null || true)
}

landed_test_functions() {
  [ -n "$LANDED" ] || return 1
  local files file content
  files="$(landed_behaviour_files | sort -u)" || return 1
  [ -n "$files" ] || return 1
  while IFS= read -r file; do
    [ -n "$file" ] || continue
    landed_blob_nonempty "$file" || continue
    content="$(landed_show "$file")" || continue
    awk '
      /^[[:space:]]*@Suite([^A-Za-z0-9_]|$)/ {
        pending_suite=1
        suite_name=""
        if (match($0, /@Suite\("[^"]*"/)) suite_name=substr($0,RSTART+8,RLENGTH-9)
        next
      }
      /^[[:space:]]*(struct|class|enum|actor)[[:space:]]+[A-Za-z0-9_]+/ {
        if (pending_suite) {
          t=$0
          sub(/^[[:space:]]*(struct|class|enum|actor)[[:space:]]+/, "", t)
          sub(/[^A-Za-z0-9_].*$/, "", t)
          suite=(suite_name != "" ? suite_name : t)
          pending_suite=0
          suite_name=""
        }
        next
      }
      /^[[:space:]]*@Test([^A-Za-z0-9_]|$)/ { pending_test=1; next }
      /^[[:space:]]*(private[[:space:]]+|fileprivate[[:space:]]+|internal[[:space:]]+)?func[[:space:]]+[A-Za-z0-9_]+/ {
        if (pending_test && suite != "") {
          fn=$0
          sub(/^[[:space:]]*(private[[:space:]]+|fileprivate[[:space:]]+|internal[[:space:]]+)?func[[:space:]]+/, "", fn)
          sub(/[^A-Za-z0-9_].*$/, "", fn)
          print suite "\t" fn
        }
        pending_test=0
        next
      }
      {
        if ($0 ~ /^[[:space:]]*@/ || $0 ~ /^[[:space:]]*\/\// || $0 ~ /^[[:space:]]*$/ || $0 ~ /^[[:space:]]*#[A-Za-z]/) next
        if ($0 ~ /^[[:space:]]*(private[[:space:]]+)?(static[[:space:]]+)?(let|var)[[:space:]]/) pending_test=0
      }
    ' <<< "$content"
  done <<< "$files"
}

behaviour_test_ok() {
  local pattern="$1" functions="$2" g1="$3" g2="$4" suite fn
  while IFS=$'\t' read -r suite fn; do
    [ -n "$suite" ] && [ -n "$fn" ] || continue
    if grep -qiE -- "$pattern" <<< "$fn"; then
      if suite_passed "$g1" "$suite" && suite_passed "$g2" "$suite"; then
        return 0
      fi
    fi
  done <<< "$functions"
  return 1
}

png_candidate_ok() {
  local name="$1" path="$2" rel="$3"
  local base_rel=""
  if [ -n "$rel" ] && git cat-file -e "${base_commit}:${rel}" 2>/dev/null; then
    base_rel="$rel"
  else
    base_rel="$(awk -F'\t' -v n="$name" '$1 == n { print $2; exit }' "$render_tmp/base_pngs.tsv" 2>/dev/null)"
  fi
  if [ -n "$base_rel" ]; then
    if git show "${base_commit}:${base_rel}" 2>/dev/null | cmp -s - "$path"; then
      return 1
    fi
  fi
  png_nonblank "$path"
}

png_nonblank() {
  local png="$1"
  python3 - "$png" 2>/dev/null <<'PY'
import sys
try:
    from PIL import Image, ImageStat
    with Image.open(sys.argv[1]) as image:
        variance = ImageStat.Stat(image.convert("L")).var[0]
except Exception:
    sys.exit(1)
sys.exit(0 if variance >= 20 else 1)
PY
}

leg_layout_flattened() {
  [ "$layout_flattened" -eq 1 ] && [ -d "$PKG/muesli-native" ]
}

leg_landed_commit() {
  [ -n "$LANDED" ] || return 1
  local message
  message="$(git show -s --format=%B "$LANDED" 2>/dev/null)" || return 1
  grep -qxF "Spec: system/010-app-fork-improvements/${packet_name}" <<< "$message"
}

leg_working_tree_synced() {
  [ -n "$LANDED" ] || return 1
  git rev-parse --verify -q origin/main >/dev/null 2>&1 || return 1
  git diff --quiet origin/main -- "${SYNC_PATHS[@]}" 2>/dev/null || return 1
  local untracked
  untracked="$(git ls-files --others --exclude-standard -- "${SYNC_PATHS[@]}" 2>/dev/null)" || return 1
  [ -z "$untracked" ]
}

leg_build_and_gates() {
  [ -n "$LANDED" ] || return 1
  local build
  build="$(evidence_copy "$scratch/build.log")" || return 1
  [ -s "$build" ] || return 1
  grep -Eq '^ok    .*: signature, com\.muesli\.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$build" || return 1
  local build_sha
  build_sha="$(log_head_sha "$build")" || return 1
  sha_bound_to_landed "$build_sha" || return 1

  local gate1 gate2
  gate1="$(evidence_copy "$scratch/gate1.log")" || return 1
  gate2="$(evidence_copy "$scratch/gate2.log")" || return 1
  gate_log_ok "$gate1" || return 1
  gate_log_ok "$gate2" || return 1

  local totals1 totals2 t1 s1 t2 s2 base_tests base_suites baseline
  totals1="$(gate_totals "$gate1")" || return 1
  totals2="$(gate_totals "$gate2")" || return 1
  [ "$totals1" = "$totals2" ] || return 1
  t1="${totals1%% *}"
  s1="${totals1##* }"
  t2="${totals2%% *}"
  s2="${totals2##* }"
  [ "$t1" = "$t2" ] && [ "$s1" = "$s2" ] || return 1
  local base_pair
  baseline="$(evidence_copy "$scratch/baseline.txt" 2>/dev/null || true)"
  if [ -s "${baseline:-}" ]; then
    base_tests="$(baseline_count tests "$baseline")" || return 1
    base_suites="$(baseline_count suites "$baseline")" || return 1
  else
    base_pair="$(recorded_baseline_pair)" || return 1
    base_tests="${base_pair%% *}"
    base_suites="${base_pair##* }"
  fi
  [ "$t1" -ge "$base_tests" ] || return 1
  [ "$s1" -ge "$base_suites" ] || return 1
  require_added_suites "$gate1" "$gate2" || return 1
}

leg_tests_and_style() {
  [ -n "$LANDED" ] || return 1
  filter_has ChatPopoverLayoutTests || return 1
  filter_has UIPolishConventionTests || return 1
  landed_blob_nonempty "$landed_testfile" || return 1
  landed_has_fixed "$landed_testfile" '@Suite' || return 1
  landed_has_type "$landed_testfile" ChatPopoverLayoutTests || return 1
  local gate1 gate2
  gate1="$(evidence_copy "$scratch/gate1.log")" || return 1
  gate2="$(evidence_copy "$scratch/gate2.log")" || return 1
  gate_log_ok "$gate1" || return 1
  gate_log_ok "$gate2" || return 1
  suite_passed "$gate1" 'UI polish conventions' || return 1
  suite_passed "$gate2" 'UI polish conventions' || return 1
  require_added_suites "$gate1" "$gate2" || return 1

  local metrics="$src/chat-popover-metrics.swift"
  local chrome="$src/chat-popover-chrome.swift"
  local window="$src/chat-window-controller.swift"
  landed_blob_nonempty "$metrics" || return 1
  landed_blob_nonempty "$chrome" || return 1
  landed_blob_nonempty "$window" || return 1
  landed_has_type "$metrics" ChatPopoverMetrics || return 1
  landed_has_type "$chrome" ChatHeaderBar || return 1
  landed_has_type "$chrome" ChatMessageView || return 1
  landed_has_type "$chrome" ChatComposerBar || return 1

  local metrics_text chrome_text window_text
  metrics_text="$(landed_show "$metrics")" || return 1
  chrome_text="$(landed_show "$chrome")" || return 1
  window_text="$(landed_show "$window")" || return 1
  if printf '%s\n%s\n%s\n' "$metrics_text" "$chrome_text" "$window_text" | grep -nE 'NSColor\(|#colorLiteral|Color\((red|hue|white|rgb)|Color\.(white|black|red|orange|yellow|green|blue|purple|pink|gray|primary|secondary)|\.(foregroundStyle|foregroundColor|background|fill|stroke|tint)\(\.(white|black|red|orange|yellow|green|blue|purple|pink|gray|primary|secondary)|\.shadow\(|cornerRadius:[[:space:]]*[1-9]|\.frame\([^)]*(width|height):[[:space:]]*[1-9]|\.font\(\.system\(size:[[:space:]]*[1-9]|\.padding\(([^,)]*,[[:space:]]*)?[1-9]' >/dev/null; then
    return 1
  fi
}

leg_navigation_and_window() {
  [ -n "$LANDED" ] || return 1
  landed_blob_nonempty "$landed_testfile" || return 1
  landed_has_type "$landed_testfile" ChatPopoverLayoutTests || return 1
  landed_has_fixed "$landed_testfile" '@Test' || return 1
  filter_has ChatPopoverLayoutTests || return 1
  local gate1 gate2
  gate1="$(evidence_copy "$scratch/gate1.log")" || return 1
  gate2="$(evidence_copy "$scratch/gate2.log")" || return 1
  gate_log_ok "$gate1" || return 1
  gate_log_ok "$gate2" || return 1

  local page_hits page_status=0
  page_hits="$(git grep -nE -e 'ChatTerminalPage|ChatPageModeSwitch' "$LANDED" -- "$src" 2>/dev/null)" || page_status=$?
  [ "$page_status" -eq 1 ] || return 1
  [ -z "$page_hits" ] || return 1

  local view="$src/meeting-chat-view.swift"
  landed_blob_nonempty "$view" || return 1
  landed_has_fixed "$view" 'ChatHeaderBar' || return 1
  landed_has_fixed "$view" 'ChatComposerBar' || return 1

  local window="$src/chat-window-controller.swift"
  local chrome="$src/chat-popover-chrome.swift"
  local index="$src/chat-index-layout.swift"
  landed_blob_nonempty "$window" || return 1
  landed_blob_nonempty "$chrome" || return 1
  landed_blob_nonempty "$index" || return 1
  local window_text chrome_text index_text
  window_text="$(landed_show "$window")" || return 1
  chrome_text="$(landed_show "$chrome")" || return 1
  index_text="$(landed_show "$index")" || return 1
  grep -Eq 'NSWindow|NSPanel' <<< "$window_text" || return 1
  grep -q 'ChatIndexLogic' <<< "$chrome_text" || return 1
  grep -q 'ChatIndexShortcuts' <<< "$chrome_text" || return 1
  grep -q 'enum ChatIndexLogic' <<< "$index_text" || return 1
  grep -q 'enum ChatIndexShortcuts' <<< "$index_text" || return 1
}

leg_behaviour_tests() {
  [ -n "$LANDED" ] || return 1
  local gate1 gate2
  gate1="$(evidence_copy "$scratch/gate1.log")" || return 1
  gate2="$(evidence_copy "$scratch/gate2.log")" || return 1
  gate_log_ok "$gate1" || return 1
  gate_log_ok "$gate2" || return 1
  local functions pattern
  functions="$(landed_test_functions)" || return 1
  [ -n "$functions" ] || return 1
  while IFS= read -r pattern; do
    [ -n "$pattern" ] || continue
    behaviour_test_ok "$pattern" "$functions" "$gate1" "$gate2" || return 1
  done <<'SPECS'
metric|scale|zoom|rem|layout value|header.*44|composer.*44
six|grow|growth|line cap|cap|scroll|composer.*(line|height|grow)
subtitle|title|model|scope
plus|menu
stream|fade|pending|preparing|waiting|reduce|motion
key|shortcut|command|return|tab|keyboard|escape
collision|find.*(free|key|menu)|menu.*find
identifier|accessibility|voiceover|label
window|remember|reopen|draft|frame
navigation|retire|retired|page|destination|sidebar
frame|card|inner|ring|double
SPECS
}

leg_renders() {
  [ -n "$LANDED" ] || return 1
  local render_tests="$tests/screenshot-reference-render-tests.swift"
  local index="$APP/assets/screenshots/screens/index.md"
  landed_blob_nonempty "$render_tests" || return 1
  landed_blob_nonempty "$index" || return 1
  local tests_text index_text
  tests_text="$(landed_show "$render_tests")" || return 1
  index_text="$(landed_show "$index")" || return 1

  render_tmp="$(mktemp -d "${TMPDIR:-/tmp}/chat-popover-renders.XXXXXX" 2>/dev/null)" || return 1

  local rel base_name
  while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    base_name="${rel##*/}"
    printf '%s\t%s\n' "$base_name" "$rel"
  done < <(git ls-tree -r --name-only "$base_commit" 2>/dev/null | grep -i '\.png$') > "$render_tmp/base_pngs.tsv"

  local shots=(
    01c-meetings-chat-panel
    01c-meetings-chat-panel-200
    01c-meetings-chat-panel-min
    04c-meeting-chat-panel
    19c-chat-window-sidebar
  )
  local shot blob_path
  for shot in "${shots[@]}"; do
    grep -qF -- "\"$shot\"" <<< "$tests_text" || return 1
    grep -qF -- "$shot" <<< "$index_text" || return 1
    rel="$APP/assets/screenshots/screens/dark/${shot}.png"
    landed_blob_nonempty "$rel" || return 1
    blob_path="$render_tmp/${shot}.png"
    git show "$LANDED:$rel" > "$blob_path" 2>/dev/null || return 1
    png_candidate_ok "${shot}.png" "$blob_path" "$rel" || return 1
  done

  return 0
}

leg_manual() {
  [ -n "$LANDED" ] || return 1
  local manual
  if git cat-file -e "$LANDED:$packet/manual.md" 2>/dev/null; then
    manual="$(evidence_copy "$packet/manual.md")" || return 1
  else
    [ -s "$scratch/manual.md" ] || return 1
    manual="$scratch/manual.md"
  fi
  [ -s "$manual" ] || return 1

  awk '
    {
      low = tolower($0)
      if (low ~ /not[[:space:]]+verified|unverified|deferred|pending|untested|not[[:space:]]+run|not[[:space:]]+checked/) next
      if (low !~ /(^|[^a-z])(pass|fail|skip|ok|met|verified)([^a-z]|$)/) next
      rest = $0
      while (match(rest, /[0-9]+/)) {
        num = substr(rest, RSTART, RLENGTH) + 0
        if (num >= 1 && num <= 46) seen[num] = 1
        rest = substr(rest, RSTART + RLENGTH)
      }
    }
    END {
      for (i = 1; i <= 46; i++) if (!seen[i]) exit 1
    }
  ' "$manual" || return 1

  awk '
    {
      low = tolower($0)
      if (low ~ /not[[:space:]]+verified|unverified|deferred|pending|untested|not[[:space:]]+run|not[[:space:]]+checked/) next
      result = low ~ /(^|[^a-z])(pass|fail|skip|ok|met|verified)([^a-z]|$)/
      if (!result) next
      if (low ~ /voiceover/) vo = 1
      if (low ~ /reduce[[:space:]]+motion/) rm = 1
    }
    END { exit !(vo && rm) }
  ' "$manual" || return 1
}

leg_docs_and_baseline() {
  [ -n "$LANDED" ] || return 1
  local change='chat window|non-modal|nonmodal|window.s sidebar|ask anything, @ tools|chat page.*retir|retir.*chat page|chat-window-controller|chat-popover-chrome|chat-popover-metrics|ChatPopoverMetrics|ChatWindowController|ChatHeaderBar|ChatComposerBar|44 point'
  local path
  for path in "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/design-system"; do
    git cat-file -e "$LANDED:$path" 2>/dev/null || return 1
    git grep -qiE -e "$change" "$LANDED" -- "$path" 2>/dev/null || return 1
  done
  landed_blob_nonempty "$APP/ARCHITECTURE.md" || return 1
  landed_has_ie "$APP/ARCHITECTURE.md" "$change" || return 1

  local baseline base_pair
  baseline="$(evidence_copy "$scratch/baseline.txt" 2>/dev/null || true)"
  if [ -s "${baseline:-}" ]; then
    grep -Eqi '[0-9]+ tests' "$baseline" || return 1
    grep -Eqi 'wrote [0-9]+ pictures' "$baseline" || return 1
  else
    base_pair="$(recorded_baseline_pair)" || return 1
    [ -n "$base_pair" ] || return 1
  fi

  extract_tmp="$(mktemp -d "${TMPDIR:-/tmp}/chat-popover-extract.XXXXXX" 2>/dev/null)" || return 1
  git archive "$LANDED" "$APP" 2>/dev/null | tar -x -C "$extract_tmp" 2>/dev/null || return 1

  local expected actual out
  if [ -s "${baseline:-}" ]; then
    expected="$(extract_violations '(^|[^a-z])(catalog )?anchors?([^a-z]|$)|entries=[0-9]+[[:space:]]+anchors=' "$baseline")" || return 1
  else
    expected="$(recorded_violations '(^|[^a-z])(catalog )?anchors?([^a-z]|$)|entries=[0-9]+[[:space:]]+anchors=')" || return 1
  fi
  out="$(cd "$extract_tmp" && python3 -I "$APP/fork/conversion/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/fork/features.tsv" 2>/dev/null | tail -n 1 || true)"
  actual="$(printf '%s\n' "$out" | grep -Eo 'violations=[0-9]+' | tail -n 1 | cut -d= -f2 || true)"
  [ -n "$actual" ] && [ "$actual" = "$expected" ] || return 1

  if [ -s "${baseline:-}" ]; then
    expected="$(extract_violations 'playbook|scenarios=' "$baseline")" || return 1
  else
    expected="$(recorded_violations 'playbook|scenarios=')" || return 1
  fi
  out="$(cd "$extract_tmp" && python3 -I "$APP/fork/conversion/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>/dev/null | tail -n 1 || true)"
  actual="$(printf '%s\n' "$out" | grep -Eo 'violations=[0-9]+' | tail -n 1 | cut -d= -f2 || true)"
  [ -n "$actual" ] && [ "$actual" = "$expected" ] || return 1
  rm -rf "$extract_tmp"
  extract_tmp=""

  local gate1 gate2
  gate1="$(evidence_copy "$scratch/gate1.log")" || return 1
  gate2="$(evidence_copy "$scratch/gate2.log")" || return 1
  suite_passed "$gate1" 'MuesliModeStyle' || return 1
  suite_passed "$gate1" 'MuesliColorRoles' || return 1
  suite_passed "$gate1" 'UI polish conventions' || return 1
  suite_passed "$gate2" 'MuesliModeStyle' || return 1
  suite_passed "$gate2" 'MuesliColorRoles' || return 1
  suite_passed "$gate2" 'UI polish conventions' || return 1
}

leg_acceptance_and_alignment() {
  [ -n "$LANDED" ] || return 1
  local criteria="$packet/acceptance-criteria.md"
  local summary="$packet/implementation-summary.md"
  landed_blob_nonempty "$criteria" || return 1
  landed_blob_nonempty "$summary" || return 1

  local criteria_text summary_text
  criteria_text="$(landed_show "$criteria")" || return 1
  summary_text="$(landed_show "$summary")" || return 1

  awk -F'|' '
    /^\| AC-[0-9][0-9][0-9] / {
      status = $6
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", status)
      seen++
      if (status != "Met" && status != "Waived" && status != "Superseded") bad = 1
    }
    END { exit (bad || seen < 11) }
  ' <<< "$criteria_text" || return 1

  grep -qiE '(^|[^a-z])P0([^a-z0-9]|$)' <<< "$summary_text" || return 1
  grep -qiE '(^|[^a-z])P1([^a-z0-9]|$)' <<< "$summary_text" || return 1
  grep -qiE 'fixed|recorded|no P0|no P1|0 P0|0 P1|none|zero' <<< "$summary_text" || return 1
}

fail=0
run_leg() {
  local label="$1" fn="$2"
  if "$fn"; then
    echo "OK $label"
  else
    echo "FAIL $label"
    fail=1
  fi
}

layout_leg="layout is flattened under app/"
[ "$layout_flattened" -eq 1 ] || layout_leg="layout is flattened under app/: not flattened yet"
run_leg "$layout_leg" leg_layout_flattened
run_leg "landed commit with packet Spec trailer on origin/main" leg_landed_commit
run_leg "working tree matches origin/main on packet code and test paths" leg_working_tree_synced
run_leg "build ok line and both gate logs pass" leg_build_and_gates
run_leg "layout and polish suites pass in gate with token-only chrome" leg_tests_and_style
run_leg "navigation test passes and retired page is gone from the window sidebar" leg_navigation_and_window
run_leg "behaviour test functions exist at landed commit and their suites pass both gates" leg_behaviour_tests
run_leg "five render PNGs, named by render log and notes, non-blank and changed" leg_renders
run_leg "manual inventory rows and accessibility results recorded" leg_manual
run_leg "docs name the change and checker counts match baseline" leg_docs_and_baseline
run_leg "acceptance rows closed and alignment P0/P1 outcomes recorded" leg_acceptance_and_alignment

exit "$fail"
