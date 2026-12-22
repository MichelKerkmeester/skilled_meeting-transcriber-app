#!/usr/bin/env bash
# Done check for the models list row fields outcome. The generic landing check
# proves the packet committed, validated and mirrored; this script ties the row
# fields, resolver, pane fixes, tests, build, gates, renders, docs and closing
# records to the landed commit so copied logs or an uncommitted tree cannot
# pass it.
set -uo pipefail

self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || exit 1
pkt_rel="${self_dir#"$root"/}"
scratch="$pkt_rel/scratch"

if [ -d app/native ]; then
  app_root="app"
  native="app/native"
elif [ -d mue''sli-app/native/mue''sli-native ]; then
  app_root="mue""sli-app"
  native="mue""sli-app/native/mue""sli-native"
else
  app_root="__missing_app__"
  native="__missing_native__"
fi

app_src_dir="$native/sources/native-app"
tests_dir="$native/tests/transcriber-tests"
layout="$app_src_dir/models-list-layout.swift"
model_view="$app_src_dir/models-view.swift"
layout_tests="$tests_dir/models-list-layout-tests.swift"
render_tests="$tests_dir/screenshot-reference-render-tests.swift"
fork_sh="scripts/fork.sh"
checklist="$pkt_rel/checklist.md"
acceptance="$pkt_rel/acceptance-criteria.md"
summary="$pkt_rel/implementation-summary.md"

base_commit="f7f3560"
trailer="Spec: system/010-app-fork-improvements/071-models-list-row-fields"

fail=0
say() { printf '%s %s\n' "$1" "$2"; [ "$1" = "FAIL" ] && fail=1; }

LANDED="$(git log origin/main -1 --format=%H --grep="^${trailer}\$" 2>/dev/null || true)"
if [ -z "$LANDED" ]; then
  say FAIL "no commit on origin/main carries the packet Spec trailer"
  exit 1
fi
say OK "landed commit ${LANDED:0:7} on origin/main"

# The previous loop item's landing commit on origin/main, or the landing's
# parent when that item has not landed, bounds this item's own changed paths.
prev_landed="$(git log origin/main -1 --format=%H --grep='^Spec: system/010-app-fork-improvements/070-chat-popover-redesign$' 2>/dev/null || true)"
if [ -z "$prev_landed" ] || ! git cat-file -e "${prev_landed}^{commit}" 2>/dev/null \
   || [ "$prev_landed" = "$LANDED" ] \
   || ! git merge-base --is-ancestor "$prev_landed" "$LANDED" 2>/dev/null; then
  prev_landed="$(git rev-parse --verify "${LANDED}^" 2>/dev/null || true)"
fi
own_paths=(
  "scripts/fork.sh"
  "$pkt_rel"
  "$app_root/feature-catalog"
  "$app_root/manual-testing-playbook"
  "$app_root/changelog"
  "mue""sli-app/feature-catalog"
  "mue""sli-app/manual-testing-playbook"
  "mue""sli-app/changelog"
  "app/feature-catalog"
  "app/manual-testing-playbook"
  "app/changelog"
)
if [ -n "$prev_landed" ] && git cat-file -e "${prev_landed}^{commit}" 2>/dev/null; then
  while IFS= read -r own_path; do
    [ -n "$own_path" ] && own_paths+=("$own_path")
  done < <(git diff --name-only "$prev_landed" "$LANDED" 2>/dev/null || true)
fi

tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/models-row-check.XXXXXX" 2>/dev/null)" || { say FAIL "cannot create a temporary directory"; exit 1; }
trap 'rm -rf "$tmp_dir"' EXIT

gate1_src="$scratch/gate1.log"
gate2_src="$scratch/gate2.log"
build_src="$scratch/build.log"
base_record="$pkt_rel/baseline.txt"

# Working tree parity: an uncommitted edit to the packet code or tests cannot
# stand in for the landed outcome.
parity_ok=0
if git diff --quiet origin/main -- "$app_src_dir" "$tests_dir" 2>/dev/null; then
  untracked="$(git ls-files --others --exclude-standard -- "$app_src_dir" "$tests_dir" 2>/dev/null || true)"
  if [ -z "$untracked" ]; then
    parity_ok=1
  fi
fi
if [ "$parity_ok" = 1 ]; then
  say OK "working tree matches origin/main on the app source and test paths"
else
  say FAIL "working tree differs from origin/main on the app source and test paths"
fi

landed_show() { git show "$LANDED:$1" 2>/dev/null; }
landed_exists() { git cat-file -e "$LANDED:$1" 2>/dev/null; }

layout_content="$(landed_show "$layout")"
model_view_content="$(landed_show "$model_view")"
layout_tests_content="$(landed_show "$layout_tests")"
render_tests_content="$(landed_show "$render_tests")"
fork_content="$(landed_show "$fork_sh")"
checklist_content="$(landed_show "$checklist")"

has() { [ -n "${1:-}" ] && grep -qF -- "$2" <<< "$1"; }
has_re() { [ -n "${1:-}" ] && grep -qE -- "$2" <<< "$1"; }
has_re_i() { [ -n "${1:-}" ] && grep -qiE -- "$2" <<< "$1"; }

line_of() {
  local content="$1" pattern="$2" n=""
  if [ -n "$content" ]; then
    n="$(grep -nE -m1 -- "$pattern" <<< "$content" 2>/dev/null | cut -d: -f1)"
  fi
  printf '%s' "${n:-0}"
}

row_block() {
  [ -n "$layout_content" ] || return 0
  awk '/^struct ModelsListRow:/{inrow=1} inrow{print} inrow && /^}[[:space:]]*$/{exit}' <<< "$layout_content"
}

shot_matching() {
  local pattern="$1" line
  [ -n "$render_tests_content" ] || return 1
  while IFS= read -r line; do
    if grep -qiE -- "$pattern" <<< "$line"; then
      printf '%s\n' "$line"
      return 0
    fi
  done < <(grep -E '(page|sheet|surface|gallery)\("' <<< "$render_tests_content" 2>/dev/null || true)
  return 1
}

shot_name() {
  sed -nE 's/.*(page|sheet|surface|gallery)\("([^"]+)".*/\2/p' <<< "$1"
}

# Pre-change Models screenshot blobs: a selected render must not be a reused
# old picture.
base_models_blobs=""
while IFS= read -r p; do
  [ -n "$p" ] || continue
  b="$(git rev-parse "$base_commit:$p" 2>/dev/null || true)"
  [ -n "$b" ] && base_models_blobs="${base_models_blobs}${b}"$'\n'
done < <(git ls-tree -r --name-only "$base_commit" -- "mue""sli-app/assets/screenshots" 2>/dev/null | grep -iE '/[^/]*models[^/]*\.png$' || true)

shot_evidence_ok() {
  local line="$1" name safe cur_file rel cur_blob
  name="$(shot_name "$line")"
  [ -n "$name" ] || return 1
  safe="$(printf '%s' "$name" | tr -cd 'A-Za-z0-9_.-')"
  [ -n "$safe" ] || return 1
  cur_file="$tmp_dir/shot-${safe}.png"
  rel="$(git ls-tree -r --name-only "$LANDED" 2>/dev/null | awk -F/ -v n="${name}.png" '$NF == n && !seen { print; seen = 1 }')"
  [ -n "$rel" ] || return 1
  git show "$LANDED:$rel" > "$cur_file" 2>/dev/null || return 1
  cur_blob="$(git rev-parse "$LANDED:$rel" 2>/dev/null || true)"
  [ -s "$cur_file" ] || return 1
  [ -n "$cur_blob" ] || return 1
  if [ -n "$base_models_blobs" ] && grep -qxF -- "$cur_blob" <<< "$base_models_blobs"; then
    return 1
  fi
  python3 - "$cur_file" <<'PY' || return 1
import sys
from PIL import Image, ImageStat

with Image.open(sys.argv[1]) as image:
    variance = ImageStat.Stat(image.convert("L")).var[0]
if variance < 20.0:
    sys.exit(1)
PY
  return 0
}

checklist_complete() {
  [ -n "$checklist_content" ] || return 1
  if grep -qE '^- \[ \]' <<< "$checklist_content"; then
    return 1
  fi
  local n
  n="$(grep -cE '^- \[[xX]\]' <<< "$checklist_content" 2>/dev/null || true)"
  [ "${n:-0}" -ge 15 ]
}

checked_text() {
  [ -n "$checklist_content" ] && grep -qiE "^- \[[xX]\].*$1" <<< "$checklist_content"
}

suite_decls() {
  awk '
    /^[[:space:]]*@Suite\("/ {
      if (match($0, /@Suite\("[^"]*"/)) {
        pending_disp = substr($0, RSTART + 8, RLENGTH - 9)
        pending = 1
      }
      next
    }
    /^[[:space:]]*(struct|class|enum|actor)[[:space:]]+[A-Za-z_][A-Za-z0-9_]*/ {
      if (pending) {
        s = $0
        sub(/^[[:space:]]*(struct|class|enum|actor)[[:space:]]+/, "", s)
        sub(/[^A-Za-z0-9_].*/, "", s)
        if (pending_disp == "") pending_disp = s
        printf "%s|%s\n", pending_disp, s
        pending = 0
        pending_disp = ""
      }
    }
  ' <<< "$1"
}

test_entries() {
  awk '
    /^[[:space:]]*@Suite\("/ {
      if (match($0, /@Suite\("[^"]*"/)) {
        pending_disp = substr($0, RSTART + 8, RLENGTH - 9)
        pending_suite = 1
      }
      next
    }
    /^[[:space:]]*(struct|class|enum|actor)[[:space:]]+[A-Za-z_][A-Za-z0-9_]*/ {
      if (pending_suite) {
        s = $0
        sub(/^[[:space:]]*(struct|class|enum|actor)[[:space:]]+/, "", s)
        sub(/[^A-Za-z0-9_].*/, "", s)
        cur_type = s
        cur_disp = (pending_disp == "" ? s : pending_disp)
        pending_suite = 0
        pending_disp = ""
      }
      next
    }
    /^[[:space:]]*@Test/ {
      tdisp = "-"
      if (match($0, /@Test\("[^"]*"/)) tdisp = substr($0, RSTART + 7, RLENGTH - 8)
      pending_tdisp = tdisp
      pending_test = 1
      next
    }
    /^[[:space:]]*@/ { next }
    /^[[:space:]]*(private[[:space:]]+|fileprivate[[:space:]]+|internal[[:space:]]+|public[[:space:]]+|static[[:space:]]+|final[[:space:]]+)*func[[:space:]]+[A-Za-z_][A-Za-z0-9_]*/ {
      if (pending_test) {
        f = $0
        sub(/.*func[[:space:]]+/, "", f)
        sub(/[^A-Za-z0-9_].*/, "", f)
        disp = (cur_disp == "" ? (cur_type == "" ? "-" : cur_type) : cur_disp)
        type = (cur_type == "" ? "-" : cur_type)
        printf "%s\t%s\t%s\t%s\n", disp, type, pending_tdisp, f
        pending_test = 0
        pending_tdisp = "-"
      }
      next
    }
  ' <<< "$1"
}

layout_entries="$(test_entries "$layout_tests_content")"
landed_suites=""
for tf in "$layout_tests" "$render_tests"; do
  c="$(landed_show "$tf")"
  [ -n "$c" ] || continue
  sd="$(suite_decls "$c")"
  [ -n "$sd" ] && landed_suites="${landed_suites}${sd}"$'\n'
done

to_base_path() {
  case "$1" in
    app/mue''sli-native/*) printf 'mue''sli-app/native/mue''sli-native/%s' "${1#app/mue""sli-native/}" ;;
    *) printf '%s' "$1" ;;
  esac
}

base_suite_types=""
for tf in "$layout_tests" "$render_tests"; do
  old="$(to_base_path "$tf")"
  c="$(git show "$base_commit:$old" 2>/dev/null || true)"
  [ -n "$c" ] || continue
  sd="$(suite_decls "$c")"
  while IFS='|' read -r d t; do
    [ -n "${t:-}" ] || continue
    base_suite_types="${base_suite_types}${t}"$'\n'
  done <<< "$sd"
done

row_order_re='row order|rowOrder|layoutOrder|rowLayout|row.*(order|layout|column|field|width)|(order|layout|column|field).*row|status.*(column|width|first|before|left|glyph)|column'
resolver_re='resolver|setting|widest|variant|no chip|one[ -]?value|single[ -]?value|disabled|reason'
hit_routing_re='hit|routing|(chip|button).*(click|tap|select|open|row)|(click|tap).*(select|open|row)|never (select|open)'
access_label_re='accessib|voiceover|spoken|label.*(status|chip|size|order)'

behavior_match_lines() {
  local entries="$1" regex="$2" disp type tdisp fname ident
  while IFS=$'\t' read -r disp type tdisp fname; do
    [ -n "${fname:-}" ] || continue
    ident="$tdisp $fname"
    if grep -qiE -- "$regex" <<< "$ident"; then
      printf '%s|%s|%s\n' "$disp" "$type" "$fname"
    fi
  done <<< "$entries"
}

suite_passed_both() {
  local disp="$1"
  [ -n "$disp" ] || return 1
  [ -s "$gate1" ] && [ -s "$gate2" ] || return 1
  log_binds_landed "$gate1" || return 1
  log_binds_landed "$gate2" || return 1
  grep -qF -- "Suite \"$disp\" passed" "$gate1" || return 1
  grep -qF -- "Suite \"$disp\" passed" "$gate2" || return 1
  return 0
}

behavior_ok() {
  local entries="$1" regex="$2" lines disp type fname
  lines="$(behavior_match_lines "$entries" "$regex")"
  [ -n "$lines" ] || return 1
  while IFS='|' read -r disp type fname; do
    [ -n "${fname:-}" ] || continue
    suite_passed_both "$disp" || return 1
  done <<< "$lines"
  return 0
}

sha_binds_landed() {
  local sha="$1"
  [ -n "$sha" ] || return 1
  [ -n "$LANDED" ] || return 1
  if [ "$sha" = "$LANDED" ]; then
    return 0
  fi
  git cat-file -e "${sha}^{commit}" 2>/dev/null || return 1
  git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
  [ "${#own_paths[@]}" -gt 0 ] || return 1
  git diff --quiet "$sha" "$LANDED" -- "${own_paths[@]}" 2>/dev/null || return 1
  return 0
}

log_binds_landed() {
  local log="$1" line sha count=0
  while IFS= read -r line; do
    sha="${line#head=}"
    count=$((count + 1))
    sha_binds_landed "$sha" || return 1
  done < <(grep -E '^head=[0-9a-f]{40}$' "$log" 2>/dev/null || true)
  [ "$count" -ge 1 ]
}

# Scratch evidence counts only when the packet committed that path at the
# landed commit or its copy carries a head line bound to the landed tree
# through every path this item changed. A missing binding line fails.
scratch_copy() {
  local rel="$1" dest="$2"
  [ -n "$LANDED" ] || return 1
  if git cat-file -e "$LANDED:$rel" 2>/dev/null; then
    git show "$LANDED:$rel" > "$dest" 2>/dev/null || return 1
  else
    [ -s "$rel" ] || return 1
    log_binds_landed "$rel" || return 1
    cat "$rel" > "$dest" 2>/dev/null || return 1
  fi
  [ -s "$dest" ] || return 1
  log_binds_landed "$dest" || return 1
}

gate1="$tmp_dir/gate1.log"
gate2="$tmp_dir/gate2.log"
build_log="$tmp_dir/build.log"
base="$tmp_dir/baseline.txt"
if ! scratch_copy "$gate1_src" "$gate1"; then : > "$gate1"; fi
if ! scratch_copy "$gate2_src" "$gate2"; then : > "$gate2"; fi
if ! scratch_copy "$build_src" "$build_log"; then : > "$build_log"; fi
# The packet records its baseline at the landed commit because the phase 1
# scratch baseline was waived. A local scratch baseline still works as a
# fallback when it carries a head line bound to the landed commit.
base_content="$(landed_show "$base_record")"
if [ -n "$base_content" ]; then
  printf '%s\n' "$base_content" > "$base"
elif ! scratch_copy "$scratch/baseline.txt" "$base"; then
  : > "$base"
fi

suite_in_landed_tests() {
  local disp="$1" type="$2"
  [ -n "$disp" ] || return 1
  git grep -q -F -e "$disp" "$LANDED" -- "$tests_dir" 2>/dev/null || return 1
  if [ -n "$type" ]; then
    git grep -q -F -e "$type" "$LANDED" -- "$tests_dir" 2>/dev/null || return 1
  fi
  return 0
}

baseline_counts() {
  local file="$1" line t s
  [ -s "$file" ] || return 1
  line="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$file" 2>/dev/null | sed -n '1p' || true)"
  if [ -n "$line" ]; then
    t="$(awk '{ print $4 }' <<< "$line")"
    s="$(awk '{ print $7 }' <<< "$line")"
  else
    line="$(grep -Eo '[0-9]+ tests in [0-9]+ suites' "$file" 2>/dev/null | sed -n '1p' || true)"
    if [ -n "$line" ]; then
      t="${line%% tests*}"
      s="${line#* in }"
      s="${s%% *}"
    else
      t="$(grep -Eo '[0-9]+ tests' "$file" 2>/dev/null | sed -n '1p' | awk '{ print $1 }' || true)"
      s="$(grep -Eo '[0-9]+ suites' "$file" 2>/dev/null | sed -n '1p' | awk '{ print $1 }' || true)"
    fi
  fi
  [ -n "${t:-}" ] && [ -n "${s:-}" ] || return 1
  case "${t}${s}" in *[!0-9]*) return 1 ;; esac
  printf '%s %s\n' "$t" "$s"
}

gate_log_ok() {
  local log="$1" last
  [ -s "$log" ] || return 1
  last="$(tail -n 1 "$log" 2>/dev/null || true)"
  [ -n "$last" ] || return 1
  grep -qE '^gate exit=0 seconds=[0-9]+$' <<< "$last" || return 1
  if grep -Eq 'Suite "[^"]+" failed|Test run with [0-9]+ tests.* failed' "$log"; then
    return 1
  fi
  log_binds_landed "$log" || return 1
  return 0
}

gate_counts() {
  local line
  line="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$1" 2>/dev/null | sed -n '$p' || true)"
  [ -n "$line" ] || return 0
  awk '{ print $4, $7 }' <<< "$line"
}

row_ok=0
if [ "$(line_of "$layout_content" 'struct ModelsListRow')" != 0 ]; then
  l_status="$(line_of "$layout_content" 'ModelsStatusChip\(status:')"
  l_glyph="$(line_of "$layout_content" 'ModelsGlyph\(logo: entry\.logo, title: entry\.title')"
  l_name="$(line_of "$layout_content" 'Text\(entry\.title\)')"
  l_chip="$(line_of "$layout_content" 'chipGroup\(|Models(ListChip|RowChip|SettingChip|FieldChip|ChoiceChip|SettingMenuChip|Chip)\(')"
  l_size="$(line_of "$layout_content" 'Text\(entry\.size\)')"
  order_ok=0
  if [ "$l_status" -gt 0 ] && [ "$l_glyph" -gt "$l_status" ] && [ "$l_name" -gt "$l_glyph" ] \
     && [ "$l_chip" -gt "$l_name" ] && [ "$l_size" -gt "$l_chip" ]; then
    order_ok=1
  fi
  status_fixed=0
  if has_re "$layout_content" 'statusColumn|statusCell|statusWidth|statusPillWidth|statusColumnWidth'; then
    status_fixed=1
  elif awk '/ModelsStatusChip\(status:/{n=NR} n && NR>=n && NR<=n+5 && /\.frame\(width: rem\(/{ok=1; exit} END{exit !ok}' <<< "$layout_content"; then
    status_fixed=1
  fi
  row_test_ok=0
  if has "$layout_tests_content" 'ModelsListRow' \
     && behavior_ok "$layout_entries" "$row_order_re"; then
    row_test_ok=1
  fi
  list_render_ok=0
  list_line="$(shot_matching '(models|Models).*(status (column|pill)|row order|row fields|fixed.width|status.*(first|left|leading|before)|(before|ahead of) the (glyph|logo|name))' || true)"
  if [ -n "${list_line:-}" ] && shot_evidence_ok "$list_line"; then
    list_render_ok=1
  fi
  if [ "$order_ok" = 1 ] && [ "$status_fixed" = 1 ] && [ "$row_test_ok" = 1 ] && [ "$list_render_ok" = 1 ]; then
    row_ok=1
  fi
fi
if [ "$row_ok" = 1 ]; then
  say OK "row order, fixed status column, row order test and list render"
else
  say FAIL "row order, fixed status column, row order test or list render"
fi

resolver_ok=0
if has_re "$layout_content" '(struct|enum|class|actor)[[:space:]]+ModelsRowChipResolver' \
   && has_re "$layout_content" 'disabledReason|reason' \
   && has "$layout_tests_content" 'ModelsRowChipResolver' \
   && has_re_i "$layout_tests_content" 'disabled' \
   && has_re_i "$layout_tests_content" 'reason' \
   && has "$layout_tests_content" 'Precision' \
   && has "$layout_tests_content" 'Language' \
   && behavior_ok "$layout_entries" "$resolver_re"; then
  resolver_ok=1
fi
if [ "$resolver_ok" = 1 ]; then
  say OK "ModelsRowChipResolver and resolver tests"
else
  say FAIL "ModelsRowChipResolver and resolver tests"
fi

chips_ok=0
layout_language=0
if has "$layout_content" 'setSettingFromUI' \
   && has_re "$layout_content" 'bodhan_language|cohere_language|qwen_language|parakeet_language|whisper_language|nemotron_language|apple_speech_language'; then
  layout_language=1
fi
layout_precision=0
if has "$layout_content" 'bodhanFamily' && has_re_i "$layout_content" 'precision'; then
  layout_precision=1
fi
tests_chip_ok=0
if has_re_i "$layout_tests_content" 'hit|routing' \
   && has "$layout_tests_content" 'Language' && has "$layout_tests_content" 'Precision' \
   && behavior_ok "$layout_entries" "$hit_routing_re"; then
  tests_chip_ok=1
fi
manual_chip_ok=0
if checklist_complete && checked_text 'language' && checked_text 'precision'; then
  manual_chip_ok=1
fi
if [ "$layout_language" = 1 ] && [ "$layout_precision" = 1 ] && [ "$tests_chip_ok" = 1 ] && [ "$manual_chip_ok" = 1 ]; then
  chips_ok=1
fi
if [ "$chips_ok" = 1 ]; then
  say OK "chip wiring, hit-routing test and manual pass"
else
  say FAIL "chip wiring, hit-routing test or manual pass"
fi

pane_ok=0
precision_fixed=0
if [ -n "$model_view_content" ] && awk '
  /Text\("Precision"\)/ {n=NR}
  n && NR>=n && NR<=n+6 && /\.frame\(width: rem\(64\), alignment: \.leading\)/ {ok=1; exit}
  END {exit !ok}
' <<< "$model_view_content"; then
  precision_fixed=1
fi
download_ok=0
if has "$model_view_content" 'modelCardButton("Download")' && has "$model_view_content" '.frame(minHeight: rem(28))'; then
  download_ok=1
fi
pane_render_ok=0
pane_line="$(shot_matching '(models|Models).*(Precision.*(Download|one line|detail pane|pane)|(Download|one line|detail pane|pane).*Precision)' || true)"
if [ -n "${pane_line:-}" ] && shot_evidence_ok "$pane_line"; then
  pane_render_ok=1
fi
if [ "$precision_fixed" = 1 ] && [ "$download_ok" = 1 ] && [ "$pane_render_ok" = 1 ]; then
  pane_ok=1
fi
if [ "$pane_ok" = 1 ]; then
  say OK "pane Precision column, rem(28) Download button and pane render"
else
  say FAIL "pane Precision column, rem(28) Download button or pane render"
fi

access_ok=0
rb="$(row_block)"
access_code=0
if [ -n "$layout_content" ] && [ -n "$rb" ] \
   && has "$rb" '.accessibilityElement(children: .ignore)' \
   && has "$rb" '.accessibilityLabel(' \
   && ! has "$layout_content" '\(entry.title), \(entry.size), \(entry.status.spokenLabel)' \
   && grep -qE '\bButton\b' <<< "$layout_content" \
   && grep -qE 'Menu \{|\.menuStyle\(' <<< "$layout_content"; then
  access_code=1
fi
access_test_ok=0
if has_re_i "$layout_tests_content" 'hit|routing' \
   && behavior_ok "$layout_entries" "$hit_routing_re" \
   && behavior_ok "$layout_entries" "$access_label_re"; then
  access_test_ok=1
fi
manual_access_ok=0
if checklist_complete && checked_text 'one element' && checked_text 'reachable' && checked_text 'focus'; then
  manual_access_ok=1
fi
if [ "$access_code" = 1 ] && [ "$access_test_ok" = 1 ] && [ "$manual_access_ok" = 1 ]; then
  access_ok=1
fi
if [ "$access_ok" = 1 ]; then
  say OK "row accessibility, chip buttons, focus return, hit-routing test and VoiceOver pass"
else
  say FAIL "row accessibility, chip buttons, focus return, hit-routing test or VoiceOver pass"
fi

build_ok=0
if [ -s "$build_log" ] \
   && grep -qE '^ok    .*: signature, com\.[a-z]*\.[a-z]*, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$build_log" \
   && log_binds_landed "$build_log"; then
  build_ok=1
fi
if [ "$build_ok" = 1 ]; then
  say OK "build ok line in scratch/build.log bound to the landed commit"
else
  say FAIL "build ok line missing from scratch/build.log or not bound to the landed commit"
fi

gate_ok=0
if gate_log_ok "$gate1" && gate_log_ok "$gate2"; then
  gate_ok=1
fi
if [ "$gate_ok" = 1 ]; then
  c1="$(gate_counts "$gate1")"
  c2="$(gate_counts "$gate2")"
  b_counts="$(baseline_counts "$base" || true)"
  if [ -z "$c1" ] || [ -z "$c2" ] || [ "$c1" != "$c2" ] || [ -z "$b_counts" ]; then
    gate_ok=0
  else
    t="${c1%% *}"
    s="${c1##* }"
    bt="${b_counts%% *}"
    bs="${b_counts##* }"
    if [ "$t" -lt "$bt" ] || [ "$s" -lt "$bs" ]; then
      gate_ok=0
    fi
  fi
fi

required_suites=""
for re in "$row_order_re" "$resolver_re" "$hit_routing_re" "$access_label_re"; do
  lines="$(behavior_match_lines "$layout_entries" "$re")"
  if [ -z "$lines" ]; then
    gate_ok=0
  else
    required_suites="${required_suites}${lines}"$'\n'
  fi
done
while IFS='|' read -r disp type; do
  [ -n "${type:-}" ] || continue
  if ! grep -qxF -- "$type" <<< "$base_suite_types"; then
    required_suites="${required_suites}${disp}|${type}|added"$'\n'
  fi
done <<< "$landed_suites"
seen=""
while IFS='|' read -r disp type fname; do
  [ -n "${type:-}" ] || continue
  key="${disp}|${type}"
  if grep -qxF -- "$key" <<< "$seen"; then
    continue
  fi
  seen="${seen}${key}"$'\n'
  suite_passed_both "$disp" || gate_ok=0
  suite_in_landed_tests "$disp" "$type" || gate_ok=0
  if [ -n "$fork_content" ] && grep -qE "^[[:space:]]*${type}[[:space:]]*$" <<< "$fork_content"; then
    :
  else
    gate_ok=0
  fi
done <<< "$required_suites"
if [ "$gate_ok" = 1 ]; then
  say OK "two passing gate logs with matching counts, baseline floor, required suites and landed commit head"
else
  say FAIL "gate logs, counts, baseline floor, required suites or landed commit head mismatch"
fi

render_pages_ok=0
r1="$(shot_matching '(models|Models).*(status (column|pill)|row order|row fields|fixed.width|status.*(first|left|leading|before)|(before|ahead of) the (glyph|logo|name))' || true)"
r2="$(shot_matching '(models|Models).*((Language|Precision).*(chip|menu|popover)|(chip|menu|popover).*(Language|Precision)|chip menu|open.*chip|chip.*open)' || true)"
r3="$(shot_matching '(models|Models).*(Precision.*(Download|one line|detail pane|pane)|(Download|one line|detail pane|pane).*Precision)' || true)"
if [ -n "${r1:-}" ] && [ -n "${r2:-}" ] && [ -n "${r3:-}" ]; then
  n1="$(shot_name "$r1")"
  n2="$(shot_name "$r2")"
  n3="$(shot_name "$r3")"
  if [ -n "$n1" ] && [ -n "$n2" ] && [ -n "$n3" ] \
     && [ "$n1" != "$n2" ] && [ "$n1" != "$n3" ] && [ "$n2" != "$n3" ] \
     && shot_evidence_ok "$r1" && shot_evidence_ok "$r2" && shot_evidence_ok "$r3"; then
    render_pages_ok=1
  fi
fi
if [ "$render_pages_ok" = 1 ]; then
  say OK "three distinct render pages with non-blank PNGs changed from the old Models screenshots"
else
  say FAIL "three distinct render pages with non-blank changed PNGs or render suite entries missing"
fi

# The checkers run over a landed extract and their counts must match the
# bound baseline, so copied logs cannot stand in for a landed outcome.
checkers_ok=0
if [ -s "$base" ] && grep -qE 'wrote [0-9]+ pictures' "$base"; then
  check_tmp="$tmp_dir/landed"
  catalog_out=""
  playbook_out=""
  conv_src_out=""
  conv_tests_out=""
  if mkdir -p "$check_tmp" 2>/dev/null \
     && git archive "$LANDED" -- "$app_root" 2>/dev/null | tar -x -C "$check_tmp" 2>/dev/null; then
    land_app="$check_tmp/$app_root"
    catalog_out="$(python3 -I "$land_app/fork/conversion/check_catalog_anchors.py" --catalog "$land_app/feature-catalog" --root "$land_app" --features "$land_app/fork/features.tsv" 2>/dev/null | tail -n 1 || true)"
    playbook_out="$(python3 -I "$land_app/fork/conversion/check_playbook_scenarios.py" --playbook "$land_app/manual-testing-playbook" --catalog "$land_app/feature-catalog" 2>/dev/null | tail -n 1 || true)"
    conv_src_out="$(python3 -I "$land_app/fork/conversion/convention_check.py" "$check_tmp/$native/sources" 2>/dev/null | tail -n 1 || true)"
    conv_tests_out="$(python3 -I "$land_app/fork/conversion/convention_check.py" "$check_tmp/$native/tests" 2>/dev/null | tail -n 1 || true)"
    rm -rf "$check_tmp"
    if python3 - "$base" "$catalog_out" "$playbook_out" "$conv_src_out" "$conv_tests_out" <<'PY'
import re
import sys

baseline_path, catalog_out, playbook_out, conv_src_out, conv_tests_out = sys.argv[1:6]


def keypairs(line):
    pairs = {}
    for match in re.finditer(r"\b(entries|anchors|scenarios|violations)\s*(?:[:=]\s*|\s+)(\d+)\b", line, re.I):
        pairs[match.group(1).lower()] = int(match.group(2))
    for match in re.finditer(r"\b(\d+)\s+violations?\b", line, re.I):
        pairs.setdefault("violations", int(match.group(1)))
    return pairs


def violation_nums(line):
    nums = [int(match.group(1)) for match in re.finditer(r"\bviolations?\s*(?:[:=]\s*|\s+)(\d+)\b", line, re.I)]
    if not nums:
        nums = [int(match.group(1)) for match in re.finditer(r"\b(\d+)\s+violations?\b", line, re.I)]
    return nums


try:
    lines = open(baseline_path, encoding="utf-8", errors="replace").read().splitlines()
except OSError:
    sys.exit(1)

catalog_actual = keypairs(catalog_out)
if not all(key in catalog_actual for key in ("entries", "anchors", "violations")):
    sys.exit(1)
playbook_actual = keypairs(playbook_out)
if not all(key in playbook_actual for key in ("scenarios", "entries", "violations")):
    sys.exit(1)
conv_src = keypairs(conv_src_out).get("violations")
conv_tests = keypairs(conv_tests_out).get("violations")
if conv_src is None or conv_tests is None:
    sys.exit(1)

used = set()


def find_full(required, prefer):
    found = []
    for index, line in enumerate(lines):
        if index in used:
            continue
        pairs = keypairs(line)
        if all(key in pairs for key in required):
            found.append((index, pairs, line))
    if not found:
        return None
    for item in found:
        if re.search(prefer, item[2], re.I):
            return item
    return found[0]


def find_labeled(label_re):
    for index, line in enumerate(lines):
        if index in used or not re.search(label_re, line, re.I):
            continue
        pairs = keypairs(line)
        if "violations" in pairs:
            return index, pairs["violations"]
        nums = violation_nums(line)
        if nums:
            return index, nums[0]
    return None


item = find_full(("entries", "anchors", "violations"), r"catalog|anchor")
if item is not None:
    used.add(item[0])
    if catalog_actual["violations"] != item[1]["violations"]:
        sys.exit(1)
    if catalog_actual["entries"] < item[1]["entries"]:
        sys.exit(1)
    if catalog_actual["anchors"] < item[1]["anchors"]:
        sys.exit(1)
else:
    labeled = find_labeled(r"catalog|anchor")
    if labeled is None or catalog_actual["violations"] != labeled[1]:
        sys.exit(1)
    used.add(labeled[0])

item = find_full(("scenarios", "entries", "violations"), r"playbook|scenario")
if item is not None:
    used.add(item[0])
    if playbook_actual["violations"] != item[1]["violations"]:
        sys.exit(1)
    if playbook_actual["scenarios"] < item[1]["scenarios"]:
        sys.exit(1)
    if playbook_actual["entries"] < item[1]["entries"]:
        sys.exit(1)
else:
    labeled = find_labeled(r"playbook|scenario")
    if labeled is None or playbook_actual["violations"] != labeled[1]:
        sys.exit(1)
    used.add(labeled[0])

conv_nums = []
for index, line in enumerate(lines):
    if index in used:
        continue
    if re.search(r"convention|sk[-_ ]?code", line, re.I):
        conv_nums.extend(violation_nums(line))
if not conv_nums:
    for index, line in enumerate(lines):
        if index in used:
            continue
        pairs = keypairs(line)
        if "anchors" in pairs or "scenarios" in pairs:
            continue
        if re.search(r"tests?|suites?|wrote\s+\d+\s+pictures|head=", line, re.I):
            continue
        conv_nums.extend(violation_nums(line))
if len(conv_nums) == 1:
    if conv_src != conv_nums[0] or conv_tests != 0:
        sys.exit(1)
elif len(conv_nums) >= 2:
    if conv_src != conv_nums[0] or conv_tests != conv_nums[1]:
        sys.exit(1)
else:
    sys.exit(1)
sys.exit(0)
PY
    then
      checkers_ok=1
    fi
  fi
fi
if [ "$checkers_ok" = 1 ]; then
  say OK "checker outputs equal the baseline"
else
  say FAIL "checker outputs differ from the baseline"
fi

new_row_re='status column|row order|status pill|status (chip|pill).{0,40}(before|first|left)|(before|ahead of) the (glyph|logo|name)|Language.{0,80}(chip|Precision)|Precision.{0,80}(chip|Language)|chips?.{0,30}(after|on the row)|from the row'
catalog=""
for c in "$app_root/feature-catalog/models/models-list.md" "$app_root/feature-catalog/transcription-models/models-page.md"; do
  if landed_exists "$c"; then catalog="$c"; break; fi
done
if [ -z "$catalog" ]; then
  catalog="$(git ls-tree -r --name-only "$LANDED" -- "$app_root/feature-catalog" 2>/dev/null | grep -E '(^|/)(models-page|models-list)\.md$' | sed -n '1p' || true)"
fi
playbook=""
for c in "$app_root/manual-testing-playbook/models/models-list.md" "$app_root/manual-testing-playbook/transcription-models/models-page.md"; do
  if landed_exists "$c"; then playbook="$c"; break; fi
done
if [ -z "$playbook" ]; then
  playbook="$(git ls-tree -r --name-only "$LANDED" -- "$app_root/manual-testing-playbook" 2>/dev/null | grep -E '(^|/)(models-page|models-list)\.md$' | sed -n '1p' || true)"
fi
changelog_ok=0
while IFS= read -r f; do
  [ -n "$f" ] || continue
  [ "$(basename "$f")" = 'README.md' ] && continue
  if has_re_i "$(landed_show "$f")" "$new_row_re"; then
    changelog_ok=1
    break
  fi
done < <(git ls-tree -r --name-only "$LANDED" -- "$app_root/changelog" 2>/dev/null | grep -E '\.md$' || true)
docs_ok=0
if [ -n "$catalog" ] && [ -n "$playbook" ] \
   && has_re_i "$(landed_show "$catalog")" "$new_row_re" \
   && has_re_i "$(landed_show "$playbook")" "$new_row_re" \
   && [ "$changelog_ok" = 1 ]; then
  docs_ok=1
fi
if [ "$docs_ok" = 1 ]; then
  say OK "catalog, playbook and changelog name the new row order"
else
  say FAIL "catalog, playbook or changelog does not name the new row order"
fi

accept_ok=0
accept_content="$(landed_show "$acceptance")"
if [ -n "$accept_content" ]; then
  if awk -F'|' '
    /^\| AC-[0-9]/ {n++; s=$6; gsub(/^[ \t]+|[ \t]+$/, "", s); if (s != "Met") bad=1}
    END {exit !(n >= 9 && !bad)}
  ' <<< "$accept_content"; then
    accept_ok=1
  fi
fi
install_ok=0
summary_content="$(landed_show "$summary")"
if [ -n "$summary_content" ] && grep -qiE 'hidden.*(record|no-recording)|open -g -j.*(no-recording|nothing recording|no recording)|no-recording' <<< "$summary_content"; then
  install_ok=1
fi
if [ "$accept_ok" = 1 ] && [ "$install_ok" = 1 ]; then
  say OK "acceptance rows Met and hidden install after no-recording check recorded"
else
  say FAIL "acceptance rows Met or hidden install after no-recording check"
fi

exit "$fail"
