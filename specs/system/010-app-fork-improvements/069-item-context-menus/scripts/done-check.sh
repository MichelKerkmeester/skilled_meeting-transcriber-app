#!/usr/bin/env bash
# Item-specific outcome check for the anchored item context menu: the outcome
# must be present in the landed code, convention coverage, non-blank renders,
# recorded checks, docs and build/gate evidence tied to the landed commit.
# Landing, strict validation, mirroring and the copied alignment report belong
# to the generic loop check and are not repeated here.
set -uo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
packet_dir="$(cd "${script_dir}/.." && pwd)"

root="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "FAIL not in a git repository"
  exit 1
}
cd "$root" || exit 1

fail=0

ok_leg() { echo "OK $1"; }
fail_leg() { echo "FAIL $1"; fail=1; }

# The flattened layout puts each package directly under app/; refuse to check
# retired nested paths before the move has landed.
if [ -d "app/native" ]; then
  APP="app"
  PKG="app"
else
  fail_leg "layout is not flattened yet"
  exit 1
fi

app_src="${PKG}/native/sources/native-app"
tests_dir="${PKG}/native/tests/transcriber-tests"
screens_dir="${APP}/assets/screenshots"
shots_dir="${screens_dir}/screens/dark"
render_index="${screens_dir}/screens/index.md"

build_log="${packet_dir}/scratch/build.log"
gate1_log="${packet_dir}/scratch/gate1.log"
gate2_log="${packet_dir}/scratch/gate2.log"

parent_name="$(basename "$(dirname "$packet_dir")")"
packet_name="$(basename "$packet_dir")"
packet_rel="specs/system/${parent_name}/${packet_name}"
spec_trailer="^Spec: system/${parent_name}/${packet_name}\$"

# The landed commit is the newest commit on origin/main carrying this packet's
# Spec trailer; every code, test and evidence check resolves against it.
LANDED="$(git log -n 1 --format=%H --grep="$spec_trailer" "f7f3560..origin/main" 2>/dev/null)"

# The previous loop item's landing commit on origin/main, or the landing's
# parent when that item has not landed, bounds this item's own changed paths.
PREV="$(git log -n 1 --format=%H --grep='^Spec: system/010-app-fork-improvements/068-today-card-click-actions$' origin/main 2>/dev/null)"
if [ -z "$PREV" ] || ! git rev-parse --verify "${PREV}^{commit}" >/dev/null 2>&1; then
  PREV=""
  if [ -n "$LANDED" ]; then
    PREV="$(git rev-parse "${LANDED}^" 2>/dev/null)"
  fi
fi

OWN_PATHS=()
if [ -n "$PREV" ] && [ -n "$LANDED" ]; then
  while IFS= read -r own_path; do
    [ -n "$own_path" ] && OWN_PATHS+=("$own_path")
  done < <(git diff --name-only "$PREV" "$LANDED" 2>/dev/null)
fi
OWN_PATHS+=(
  "${packet_rel}"
  "scripts/fork.sh"
  "${APP}/feature-catalog"
  "${APP}/manual-testing-playbook"
  "${APP}/changelog"
  "${APP}/fork"
  "${APP}/ARCHITECTURE.md"
  "references/system-map.md"
  "references/history-and-open-items.md"
  "references/user-guide.md"
)

landed_exists() {
  [ -n "$LANDED" ] && [ -n "$1" ] || return 1
  git cat-file -e "${LANDED}:$1" 2>/dev/null
}

landed_nonempty() {
  local bytes
  landed_exists "$1" || return 1
  bytes="$(git cat-file -s "${LANDED}:$1" 2>/dev/null)" || return 1
  [ -n "$bytes" ] && [ "$bytes" -gt 0 ]
}

landed_has_iE() {
  [ -n "$LANDED" ] && [ -n "$1" ] && [ -n "$2" ] || return 1
  git grep -q -i -E -e "$2" "$LANDED" -- "$1" 2>/dev/null
}

landed_has_F() {
  [ -n "$LANDED" ] && [ -n "$1" ] && [ -n "$2" ] || return 1
  git grep -q -F -e "$2" "$LANDED" -- "$1" 2>/dev/null
}

has_patterns() {
  local file="$1"
  shift
  local pattern
  for pattern in "$@"; do
    landed_has_iE "$file" "$pattern" || return 1
  done
  return 0
}

test_fn_pairs() {
  awk '
    /@Test/ { ann = $0 }
    /func[[:space:]]+[A-Za-z_][A-Za-z0-9_]*[[:space:]]*\(/ {
      if (ann != "") print ann " " $0
      ann = ""
    }
  ' <<< "$1"
}

suite_display_name() {
  local path="$1" type="$2" blob display
  blob="$(git show "${LANDED}:${path}" 2>/dev/null)" || { printf '%s\n' "$type"; return 0; }
  display="$(grep -m 1 -oE '@Suite\([[:space:]]*"[^"]+"' <<< "$blob" | sed -E 's/^@Suite\([[:space:]]*"//; s/"$//')"
  if [ -n "$display" ]; then
    printf '%s\n' "$display"
  else
    printf '%s\n' "$type"
  fi
}

suite_passed() {
  local log="$1" display="$2" type="$3"
  [ -s "$log" ] || return 1
  log_head_ok "$log" || return 1
  if grep -qF -e "Suite \"${display}\" passed" "$log" 2>/dev/null; then
    return 0
  fi
  grep -qF -e "Suite \"${type}\" passed" "$log" 2>/dev/null
}

# A log proves the landed tree only when its head line names the landed commit,
# or an ancestor with no change between them on this item's own paths.
log_head_ok() {
  local log="$1" line sha
  [ -n "$LANDED" ] || return 1
  [ -s "$log" ] || return 1
  [ "${#OWN_PATHS[@]}" -gt 0 ] || return 1
  line="$(grep -m 1 -E '^head=[0-9a-f]{40}$' "$log" 2>/dev/null)"
  [ -n "$line" ] || return 1
  sha="${line#head=}"
  git cat-file -e "${sha}^{commit}" 2>/dev/null || return 1
  if [ "$sha" = "$LANDED" ]; then
    return 0
  fi
  git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
  git diff --quiet "$sha" "$LANDED" -- "${OWN_PATHS[@]}" 2>/dev/null || return 1
  return 0
}

recorded_baseline() {
  local f blob line tests suites
  # A baseline committed in the packet docs at the landing is the primary
  # source; local scratch counts only when its head line binds it there.
  for f in \
    "${packet_rel}/implementation-summary.md" \
    "${packet_rel}/checklist.md" \
    "${packet_rel}/tasks.md"; do
    landed_exists "$f" || continue
    blob="$(git show "${LANDED}:${f}" 2>/dev/null)" || continue
    line="$(awk 'tolower($0) ~ /baseline/ && match($0, /[0-9]+ tests in [0-9]+ suites/) { print substr($0, RSTART, RLENGTH); exit }' <<< "$blob")"
    if [ -n "$line" ]; then
      tests="${line%% tests*}"
      suites="${line##* in }"
      suites="${suites%% suites*}"
      printf '%s %s\n' "$tests" "$suites"
      return 0
    fi
  done
  f="${packet_rel}/scratch/baseline.txt"
  if landed_exists "$f"; then
    blob="$(git show "${LANDED}:${f}" 2>/dev/null)" || blob=""
    line="$(awk 'match($0, /[0-9]+ tests in [0-9]+ suites/) { print substr($0, RSTART, RLENGTH); exit }' <<< "$blob")"
    if [ -n "$line" ]; then
      tests="${line%% tests*}"
      suites="${line##* in }"
      suites="${suites%% suites*}"
      printf '%s %s\n' "$tests" "$suites"
      return 0
    fi
  fi
  f="${packet_dir}/scratch/baseline.txt"
  [ -s "$f" ] || return 1
  log_head_ok "$f" || return 1
  line="$(awk 'match($0, /[0-9]+ tests in [0-9]+ suites/) { print substr($0, RSTART, RLENGTH); exit }' "$f")"
  [ -n "$line" ] || return 1
  tests="${line%% tests*}"
  suites="${line##* in }"
  suites="${suites%% suites*}"
  printf '%s %s\n' "$tests" "$suites"
  return 0
}

gate_counts() {
  local log="$1" last line tests suites
  [ -s "$log" ] || return 1
  last="$(tail -n 1 "$log" 2>/dev/null)"
  [[ "$last" =~ ^gate\ exit=0\ seconds=[0-9]+$ ]] || return 1
  if grep -Eq -e 'failed after [0-9]' -e 'Suite "[^"]+" failed' -e 'Test "[^"]+" failed' -e 'Test run with [0-9]+ tests in [0-9]+ suites failed' "$log" 2>/dev/null; then
    return 1
  fi
  line="$(grep -oE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" 2>/dev/null | tail -n 1)"
  [ -n "$line" ] || return 1
  tests="${line#Test run with }"
  tests="${tests%% tests*}"
  suites="${line##* in }"
  suites="${suites%% suites*}"
  printf '%s %s\n' "$tests" "$suites"
}

render_tmp=""
cleanup_render_tmp() {
  if [ -n "$render_tmp" ] && [ -d "$render_tmp" ]; then
    rm -rf "$render_tmp"
  fi
}
trap cleanup_render_tmp EXIT

UNIT_TEST=""
CONVENTION_TEST=""
UNIT_DISPLAY=""
CONVENTION_DISPLAY=""
if [ -n "$LANDED" ]; then
  UNIT_TEST="${tests_dir}/item-context-menu-tests.swift"
  if ! landed_exists "$UNIT_TEST"; then
    UNIT_TEST="$(git grep -l -e 'ItemContextMenuTests' "$LANDED" -- "$tests_dir" 2>/dev/null | sed -n '1p')"
    UNIT_TEST="${UNIT_TEST#${LANDED}:}"
  fi
  CONVENTION_TEST="${tests_dir}/item-context-menu-convention-tests.swift"
  if ! landed_exists "$CONVENTION_TEST"; then
    CONVENTION_TEST="$(git grep -l -e 'ItemContextMenuConventionTests' "$LANDED" -- "$tests_dir" 2>/dev/null | sed -n '1p')"
    CONVENTION_TEST="${CONVENTION_TEST#${LANDED}:}"
  fi
  if [ -n "$UNIT_TEST" ] && landed_exists "$UNIT_TEST"; then
    UNIT_DISPLAY="$(suite_display_name "$UNIT_TEST" ItemContextMenuTests)"
  fi
  if [ -n "$CONVENTION_TEST" ] && landed_exists "$CONVENTION_TEST"; then
    CONVENTION_DISPLAY="$(suite_display_name "$CONVENTION_TEST" ItemContextMenuConventionTests)"
  fi
fi

leg_landed() {
  [ -n "$LANDED" ] || return 1
  git rev-parse --verify "${LANDED}^{commit}" >/dev/null 2>&1 || return 1
  git merge-base --is-ancestor "$LANDED" origin/main 2>/dev/null
}

leg_worktree() {
  git diff --quiet origin/main -- "$app_src" "$tests_dir" scripts/fork.sh 2>/dev/null || return 1
  local untracked
  untracked="$(git ls-files --others --exclude-standard -- "$app_src" "$tests_dir" scripts/fork.sh 2>/dev/null | sed -n '1p')"
  [ -z "$untracked" ]
}

leg_unit() {
  [ -n "$LANDED" ] || return 1
  local menu_src="${app_src}/item-context-menu.swift"
  landed_exists "$menu_src" || return 1
  local symbol
  for symbol in \
    TranscriberContextMenuRequest \
    TranscriberContextMenuPlacement \
    TranscriberSecondaryClickRegistry \
    TranscriberContextMenuCoordinator \
    TranscriberItemContextMenuPresenter \
    transcriberItemContextMenu; do
    git grep -q -F -e "$symbol" "$LANDED" -- ":(glob)${app_src}/**/*.swift" ":(glob)${app_src}/*.swift" 2>/dev/null || return 1
  done
  local kb="${app_src}/list-keyboard.swift"
  landed_exists "$kb" || return 1
  landed_has_iE "$kb" 'contextMenu' || return 1
  landed_has_iE "$kb" 'f10' || return 1
  [ -n "$UNIT_TEST" ] && landed_exists "$UNIT_TEST" || return 1
  local blob
  blob="$(git show "${LANDED}:${UNIT_TEST}" 2>/dev/null)" || return 1
  grep -Eq "(struct|class|enum|actor)[[:space:]]+ItemContextMenuTests([^A-Za-z0-9_]|$)" <<< "$blob" || return 1
  has_patterns "$UNIT_TEST" \
    'ItemContextMenuTests' \
    'below' \
    'flip' \
    'clamp' \
    'short container|container smaller|smaller than the panel' \
    'topmost' \
    'no region' \
    'dismantl' \
    'drag' \
    'page action|keeps the menu open' \
    'leaf action|closes the menu once' \
    'shift[- ]?f10' \
    '\.contextMenu' || return 1
  local fns pattern
  fns="$(test_fn_pairs "$blob")"
  [ -n "$fns" ] || return 1
  for pattern in \
    'below' \
    'flip|above' \
    'left.*clamp|clamp.*left|leading' \
    'right.*clamp|clamp.*right|trailing' \
    'short.*container|container.*small|small.*container' \
    'topmost' \
    'no.*region|noregion|miss.*region' \
    'dismantl' \
    'drag' \
    'page.*action|keeps.*(open|menu)|menu.*open' \
    'leaf.*action|closes?.*once|leaf.*close' \
    'shift[-_ ]?f10|f10'; do
    grep -qiE -e "$pattern" <<< "$fns" || return 1
  done
  landed_exists "${tests_dir}/standard-menu-shortcut-tests.swift" || return 1
  [ -n "$UNIT_DISPLAY" ] || return 1
  suite_passed "$gate1_log" "$UNIT_DISPLAY" ItemContextMenuTests || return 1
  suite_passed "$gate2_log" "$UNIT_DISPLAY" ItemContextMenuTests || return 1
  return 0
}

leg_convention() {
  [ -n "$LANDED" ] || return 1
  [ -n "$CONVENTION_TEST" ] && landed_exists "$CONVENTION_TEST" || return 1
  local blob
  blob="$(git show "${LANDED}:${CONVENTION_TEST}" 2>/dev/null)" || return 1
  grep -Eq "(struct|class|enum|actor)[[:space:]]+ItemContextMenuConventionTests([^A-Za-z0-9_]|$)" <<< "$blob" || return 1
  has_patterns "$CONVENTION_TEST" \
    'ItemContextMenuConventionTests' \
    'transcriberItemContextMenu' \
    'contextMenu' \
    'probe' \
    'Insights' \
    'Time Turner' \
    'no item actions' || return 1
  local fns
  fns="$(test_fn_pairs "$blob")"
  [ -n "$fns" ] || return 1
  if git grep -q -E -e '\.contextMenu' "$LANDED" -- ":(glob)${app_src}/**/*.swift" ":(glob)${app_src}/*.swift" 2>/dev/null; then
    return 1
  fi
  local file path
  for file in \
    meetings-view.swift \
    activity-list-components.swift \
    people-view.swift \
    person-voice-detail-view.swift \
    dictionary-view.swift \
    models-view.swift \
    shortcuts-view.swift \
    meeting-chat-view.swift \
    sidebar-view.swift \
    sidebar-order.swift \
    meeting-detail-view.swift \
    live-transcript-view.swift \
    meeting-speaker-assignment-view.swift \
    global-search-panel.swift \
    meeting-templates-manager-view.swift; do
    path="${app_src}/${file}"
    landed_exists "$path" || return 1
    landed_has_F "$path" '.transcriberItemContextMenu' || return 1
  done
  [ -n "$CONVENTION_DISPLAY" ] || return 1
  suite_passed "$gate1_log" "$CONVENTION_DISPLAY" ItemContextMenuConventionTests || return 1
  suite_passed "$gate2_log" "$CONVENTION_DISPLAY" ItemContextMenuConventionTests || return 1
  return 0
}

leg_renders() {
  [ -n "$LANDED" ] || return 1
  local render_tests="${tests_dir}/screenshot-reference-render-tests.swift"
  landed_exists "$render_tests" || return 1
  landed_exists "$render_index" || return 1
  local index_blob
  index_blob="$(git show "${LANDED}:${render_index}" 2>/dev/null)" || return 1
  local shots=(
    context-menu-meetings
    context-menu-today
    context-menu-people
    context-menu-dictionary
    context-menu-chat
    context-menu-flipped
  )
  render_tmp="$(mktemp -d "${TMPDIR:-/tmp}/transcriber-render-check.XXXXXX")" || return 1
  local leg=1 shot rel src
  local png_paths=()
  for shot in "${shots[@]}"; do
    landed_has_F "$render_tests" "\"${shot}\"" || leg=0
    grep -qF -e "$shot" <<< "$index_blob" || leg=0
    rel="${shots_dir}/${shot}.png"
    src=""
    if landed_exists "$rel"; then
      git show "${LANDED}:${rel}" > "${render_tmp}/${shot}.png" 2>/dev/null || leg=0
      src="${render_tmp}/${shot}.png"
      if git cat-file -e "f7f3560:${rel}" 2>/dev/null; then
        git show "f7f3560:${rel}" > "${render_tmp}/${shot}.base.png" 2>/dev/null || leg=0
        if [ -f "${render_tmp}/${shot}.base.png" ] && cmp -s "${render_tmp}/${shot}.png" "${render_tmp}/${shot}.base.png"; then
          leg=0
        fi
      fi
    else
      leg=0
    fi
    if [ -n "$src" ] && [ -s "$src" ]; then
      png_paths+=("$src")
    else
      leg=0
    fi
  done
  grep -qiE -e 'context-menu-dictionary.*threshold|threshold.*context-menu-dictionary' <<< "$index_blob" || leg=0
  grep -qiE -e 'context-menu-flipped.*520|520.*context-menu-flipped' <<< "$index_blob" || leg=0
  if [ "${#png_paths[@]}" -ne 6 ]; then
    leg=0
  fi
  if [ "$leg" -eq 1 ]; then
    # Luminance variance below the floor reads as a blank picture; Pillow lives
    # in the user site so no -I flag.
    python3 - "${png_paths[@]}" <<'PY' || leg=0
import sys
from PIL import Image, ImageStat

FLOOR = 20.0
for path in sys.argv[1:]:
    try:
        with Image.open(path) as image:
            variance = ImageStat.Stat(image.convert("L")).var[0]
    except Exception:
        sys.exit(1)
    if variance < FLOOR:
        sys.exit(1)
PY
  fi
  [ "$leg" -eq 1 ]
}

leg_checklist() {
  [ -n "$LANDED" ] || return 1
  local checklist="${packet_rel}/checklist.md"
  landed_exists "$checklist" || return 1
  local blob
  blob="$(git show "${LANDED}:${checklist}" 2>/dev/null)" || return 1
  if grep -qE '^[-*] \[ \]' <<< "$blob"; then
    return 1
  fi
  grep -qE '^[-*] \[[xX]\]' <<< "$blob" || return 1
  local pattern
  for pattern in \
    'Meetings row 3' \
    'Control-click' \
    'Shift-F10' \
    'outside click' \
    'Escape' \
    'scroll' \
    'resize' \
    'resign' \
    'disabled' \
    'VoiceOver' \
    'search field' \
    'focus' \
    'arrow'; do
    grep -qiE -e "$pattern" <<< "$blob" || return 1
  done
  return 0
}

leg_docs() {
  [ -n "$LANDED" ] || return 1
  local catalog_entry="${APP}/feature-catalog/app-shell/item-context-menu.md"
  local playbook_entry="${APP}/manual-testing-playbook/app-shell/item-context-menu.md"
  landed_nonempty "$catalog_entry" || return 1
  landed_nonempty "$playbook_entry" || return 1
  landed_has_F "${APP}/feature-catalog/feature-catalog.md" 'app-shell/item-context-menu.md' || return 1
  landed_has_F "${APP}/manual-testing-playbook/manual-testing-playbook.md" 'app-shell/item-context-menu.md' || return 1
  landed_has_iE "${APP}/fork/features.tsv" 'context[- ]menu' || return 1
  landed_has_iE "${APP}/fork/markers.json" 'context[- ]menu' || return 1
  git grep -q -i -E -e 'context[- ]menu|shift[- ]f10' "$LANDED" -- ":(glob)${APP}/changelog/**/*.md" ":(glob)${APP}/changelog/*.md" 2>/dev/null || return 1
  landed_has_iE "${APP}/ARCHITECTURE.md" 'context[- ]menu|anchored' || return 1
  local guide="references/user-guide.md"
  landed_exists "$guide" || return 1
  landed_has_iE "$guide" 'context[- ]menu|shift[- ]f10|right[- ]click|right click' || return 1
  landed_has_iE "references/history-and-open-items.md" 'context[- ]menu|anchored' || return 1
  return 0
}

leg_evidence() {
  [ -n "$LANDED" ] || return 1
  [ -s "$build_log" ] || return 1
  log_head_ok "$build_log" || return 1
  grep -Eq '^ok[[:space:]]+[^:]+: signature, com\.(skilled\.transcriber|[a-z]+\.app), no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$build_log" || return 1
  log_head_ok "$gate1_log" || return 1
  log_head_ok "$gate2_log" || return 1
  local pair1 pair2 n1 m1 n2 m2 base_pair base_tests base_suites
  pair1="$(gate_counts "$gate1_log")" || return 1
  pair2="$(gate_counts "$gate2_log")" || return 1
  n1="${pair1%% *}"
  m1="${pair1##* }"
  n2="${pair2%% *}"
  m2="${pair2##* }"
  [ -n "$n1" ] && [ -n "$m1" ] && [ "$n1" = "$n2" ] && [ "$m1" = "$m2" ] || return 1
  base_pair="$(recorded_baseline)" || return 1
  base_tests="${base_pair%% *}"
  base_suites="${base_pair##* }"
  [ "$n1" -ge "$base_tests" ] && [ "$m1" -ge "$base_suites" ] || return 1
  [ -n "$UNIT_DISPLAY" ] && [ -n "$CONVENTION_DISPLAY" ] || return 1
  git grep -q -F -e 'ItemContextMenuTests' "$LANDED" -- "$tests_dir" 2>/dev/null || return 1
  git grep -q -F -e "$UNIT_DISPLAY" "$LANDED" -- "$tests_dir" 2>/dev/null || return 1
  git grep -q -F -e 'ItemContextMenuConventionTests' "$LANDED" -- "$tests_dir" 2>/dev/null || return 1
  git grep -q -F -e "$CONVENTION_DISPLAY" "$LANDED" -- "$tests_dir" 2>/dev/null || return 1
  suite_passed "$gate1_log" "$UNIT_DISPLAY" ItemContextMenuTests || return 1
  suite_passed "$gate2_log" "$UNIT_DISPLAY" ItemContextMenuTests || return 1
  suite_passed "$gate1_log" "$CONVENTION_DISPLAY" ItemContextMenuConventionTests || return 1
  suite_passed "$gate2_log" "$CONVENTION_DISPLAY" ItemContextMenuConventionTests || return 1
  local fork_blob
  fork_blob="$(git show "${LANDED}:scripts/fork.sh" 2>/dev/null)" || return 1
  [ "$(grep -c 'ItemContextMenuTests' <<< "$fork_blob")" = "1" ] || return 1
  [ "$(grep -c 'ItemContextMenuConventionTests' <<< "$fork_blob")" = "1" ] || return 1
  return 0
}

run_leg() {
  local label="$1" fn="$2"
  if "$fn"; then
    ok_leg "$label"
  else
    fail_leg "$label"
  fi
}

run_leg "landed Spec-trailer commit on origin/main" leg_landed
run_leg "working tree matches origin/main on packet code and test paths" leg_worktree
run_leg "item context menu unit cases, core symbols, keyboard mapping and named behaviour tests" leg_unit
run_leg "convention suite, zero native item menus and modifier adoption" leg_convention
run_leg "six context menu render PNGs, index rows, threshold page and 520 point flipped state" leg_renders
run_leg "manual and accessibility checks recorded as passed" leg_checklist
run_leg "catalog, playbook, fork records, changelog, architecture, guide and history updated" leg_docs
run_leg "build ok line, two passing gate logs bound to landed commit with matching counts and suites" leg_evidence

exit "$fail"
