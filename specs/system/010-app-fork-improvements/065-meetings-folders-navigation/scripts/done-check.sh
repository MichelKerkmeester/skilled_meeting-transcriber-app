#!/usr/bin/env bash
# Item-specific done check for the meetings folder grouping outcome. The code
# and record legs read the landed commit rather than the working tree, the
# scratch logs and baseline must carry a head=<sha> line bound to that commit,
# and the checkers run over an extract of the landed tree, so a worker cannot
# pass by writing prose, inventing a log or reusing an earlier run.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || exit 1

fail=0
say_ok() { printf 'OK %s\n' "$1"; }
say_fail() { printf 'FAIL %s\n' "$1"; fail=1; }

tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/meetings-folders-check.XXXXXX" 2>/dev/null || true)"
cleanup() {
  if [ -n "$tmp_dir" ] && [ -d "$tmp_dir" ]; then
    rm -rf "$tmp_dir"
  fi
}
trap cleanup EXIT

# The layout is flattened by an earlier item, so resolve paths from the
# flattened tree rather than the old package nesting.
if [ -d "app/native" ]; then
  APP="app"
  PKG="app"
else
  say_fail "layout is not flattened yet: app/native is missing"
  exit 1
fi

base_commit="f7f3560"
pkt="specs/system/010-app-fork-improvements/065-meetings-folders-navigation"
app_src="$PKG/native/sources/native-app"
app_tests="$PKG/native/tests/transcriber-tests"
scratch="$pkt/scratch"
summary_rel="$pkt/implementation-summary.md"
layout_rel="$app_src/meetings-list-layout.swift"
view_rel="$app_src/meetings-view.swift"
layout_tests_rel="$app_tests/meetings-list-layout-tests.swift"
nav_tests_rel="$app_tests/meetings-navigation-tests.swift"
render_tests_rel="$app_tests/screenshot-reference-render-tests.swift"

LANDED="$(git log origin/main --format=%H "$base_commit..origin/main" \
  --grep="^Spec: system/010-app-fork-improvements/065-meetings-folders-navigation\$" 2>/dev/null | head -n 1)"

# Scratch evidence is bound to the landed tree by its own changed paths, plus
# the shared build script and the packet's destinations, so a log from an
# earlier tree or a different item cannot satisfy this check.
prev_landed=""
own_paths=()
if [ -n "$LANDED" ]; then
  prev_landed="$(git log origin/main --format=%H "$base_commit..origin/main" \
    --grep="^Spec: system/010-app-fork-improvements/064-meeting-now-overlay\$" 2>/dev/null | head -n 1 || true)"
  if [ -z "$prev_landed" ] || ! git merge-base --is-ancestor "$prev_landed" "$LANDED" 2>/dev/null; then
    prev_landed="$(git rev-parse --verify "${LANDED}^" 2>/dev/null || true)"
  fi
  if [ -n "$prev_landed" ] && git cat-file -e "${prev_landed}^{commit}" 2>/dev/null; then
    while IFS= read -r path; do
      [ -n "$path" ] || continue
      own_paths+=("$path")
    done < <(git diff --name-only "$prev_landed" "$LANDED" 2>/dev/null)
  fi
  for path in \
    "scripts/fork.sh" \
    "$pkt" \
    "$APP/feature-catalog/meetings-library/meeting-folders.md" \
    "$APP/feature-catalog/meetings-library/meetings-screen.md" \
    "$APP/manual-testing-playbook/meetings-library" \
    "$APP/changelog" \
    "specs/system/context/screenshots/decision-pages/meetings-folders"; do
    case " ${own_paths[*]-} " in
      *" $path "*) ;;
      *) own_paths+=("$path") ;;
    esac
  done
fi

landed_show() {
  [ -n "$LANDED" ] || return 1
  git show "$LANDED:$1" 2>/dev/null
}

suite_names_blob() {
  printf '%s' "$1" | perl -0777 -ne 'while (/\@Suite\s*\(\s*"([^"]+)"/g) { print "$1\n" }'
}

added_suites() {
  local prev="${LANDED}^" file parent_blob landed_blob parent_names landed_names name
  [ -n "$LANDED" ] || return 1
  git rev-parse --verify "$prev" >/dev/null 2>&1 || return 1
  while IFS= read -r file; do
    [ -n "$file" ] || continue
    case "$file" in
      *.swift) ;;
      *) continue ;;
    esac
    landed_blob="$(landed_show "$file")" || continue
    landed_names="$(suite_names_blob "$landed_blob")"
    [ -n "$landed_names" ] || continue
    if git cat-file -e "$prev:$file" 2>/dev/null; then
      parent_blob="$(git show "$prev:$file" 2>/dev/null || true)"
      parent_names="$(suite_names_blob "$parent_blob")"
    else
      parent_names=""
    fi
    while IFS= read -r name; do
      [ -n "$name" ] || continue
      if [ -z "$parent_names" ] || ! grep -Fqx -- "$name" <<< "$parent_names"; then
        printf '%s\n' "$name"
      fi
    done <<< "$landed_names"
  done < <(git diff --name-only "$prev" "$LANDED" -- "$app_tests" 2>/dev/null)
}

head_shas_from_text() {
  local text="$1"
  printf '%s\n' "$text" \
    | grep -E '^[[:space:]]*head=[0-9a-fA-F]{40}[[:space:]]*$' 2>/dev/null \
    | sed -E 's/^[[:space:]]*head=//; s/[[:space:]]*$//' \
    | tr 'A-F' 'a-f' | sort -u
}

content_head_valid() {
  local text="$1" shas sha
  [ -n "$LANDED" ] || return 1
  shas="$(head_shas_from_text "$text")"
  [ -n "$shas" ] || return 1
  while IFS= read -r sha; do
    [ -n "$sha" ] || continue
    git cat-file -e "$sha^{commit}" 2>/dev/null || return 1
    if [ "$sha" != "$LANDED" ]; then
      git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
      if [ "${#own_paths[@]}" -gt 0 ]; then
        git diff --quiet "$sha" "$LANDED" -- "${own_paths[@]}" 2>/dev/null || return 1
      fi
    fi
  done <<< "$shas"
  return 0
}

log_head_valid() {
  local log="$1" text
  [ -n "$LANDED" ] || return 1
  [ -s "$log" ] || return 1
  text="$(cat "$log" 2>/dev/null)" || return 1
  content_head_valid "$text"
}

scratch_present() {
  local rel="$1"
  [ -n "$LANDED" ] || return 1
  git cat-file -e "$LANDED:$rel" 2>/dev/null && return 0
  [ -f "$rel" ]
}

# A committed scratch copy at the landed commit wins over the working copy.
# An uncommitted scratch file counts only after its head line binds it to the
# landed tree; a missing binding line fails instead of falling back.
scratch_content() {
  local rel="$1" blob
  [ -n "$LANDED" ] || return 1
  if git cat-file -e "$LANDED:$rel" 2>/dev/null; then
    blob="$(git show "$LANDED:$rel" 2>/dev/null)" || return 1
    [ -n "$blob" ] || return 1
    content_head_valid "$blob" || return 1
    printf '%s\n' "$blob"
    return 0
  fi
  [ -f "$rel" ] && [ -s "$rel" ] || return 1
  log_head_valid "$rel" || return 1
  cat "$rel"
}

materialize_scratch() {
  local rel="$1" dest="$2" content
  [ -n "$dest" ] || return 1
  content="$(scratch_content "$rel")" || return 1
  printf '%s\n' "$content" > "$dest" || return 1
  return 0
}

gate_counts() {
  local line
  line="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$1" 2>/dev/null | tail -n 1)"
  [ -n "$line" ] || return 1
  awk '{print $4, $7}' <<< "$line"
}

parse_baseline_counts() {
  local text="$1" line bt bs
  [ -n "$text" ] || return 1
  line="$(printf '%s\n' "$text" | grep -iE 'baseline|before' \
    | grep -iE '[0-9]+[[:space:]]+tests|tests[[:space:]]*[:=]' | head -n 1)"
  [ -n "$line" ] || line="$(printf '%s\n' "$text" \
    | grep -iE '[0-9]+[[:space:]]+tests|tests[[:space:]]*[:=]' | head -n 1)"
  bt="$(printf '%s\n' "$line" | grep -oiE 'tests[[:space:]]*[:=][[:space:]]*[0-9]+' \
    | grep -oE '[0-9]+' | head -n 1)"
  if [ -z "$bt" ]; then
    bt="$(printf '%s\n' "$line" | grep -oE '[0-9]+[[:space:]]+tests' \
      | head -n 1 | grep -oE '[0-9]+')"
  fi
  bs="$(printf '%s\n' "$line" | grep -oiE 'suites[[:space:]]*[:=][[:space:]]*[0-9]+' \
    | grep -oE '[0-9]+' | head -n 1)"
  if [ -z "$bs" ]; then
    bs="$(printf '%s\n' "$line" | grep -oE '[0-9]+[[:space:]]+suites' \
      | head -n 1 | grep -oE '[0-9]+')"
  fi
  if [ -z "$bs" ]; then
    bs="$(printf '%s\n' "$text" | grep -oiE 'suites[[:space:]]*[:=][[:space:]]*[0-9]+' \
      | grep -oE '[0-9]+' | head -n 1)"
  fi
  if [ -z "$bs" ]; then
    bs="$(printf '%s\n' "$text" | grep -oE '[0-9]+[[:space:]]+suites' \
      | head -n 1 | grep -oE '[0-9]+')"
  fi
  [ -n "$bt" ] && [ -n "$bs" ] || return 1
  printf '%s %s\n' "$bt" "$bs"
}

behavior_tests_ok() {
  local blob="$1" g1="$2" g2="$3"
  shift 3
  printf '%s' "$blob" | python3 -c '
import re, sys
blob = sys.stdin.read()
try:
    g1 = open(sys.argv[1], errors="replace").read()
    g2 = open(sys.argv[2], errors="replace").read()
except OSError:
    sys.exit(1)
patterns = sys.argv[3:]
starts = []
for m in re.finditer(r"@Suite\s*\(\s*\"([^\"]+)\"", blob):
    starts.append((m.group(1), m.start(), m.end()))
if not starts:
    sys.exit(1)
tests = []
for i, (suite, start, end) in enumerate(starts):
    stop = starts[i + 1][1] if i + 1 < len(starts) else len(blob)
    seg = blob[end:stop]
    marks = list(re.finditer(r"@Test\b", seg))
    for j, tm in enumerate(marks):
        tend = marks[j + 1].start() if j + 1 < len(marks) else len(seg)
        block = seg[tm.start():tend]
        fm = re.search(r"\bfunc\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(", block)
        if not fm:
            continue
        brace = block.find("{", fm.end())
        if brace == -1:
            continue
        depth = 0
        in_str = False
        esc = False
        end_idx = len(block)
        for pos in range(brace, len(block)):
            c = block[pos]
            if in_str:
                if esc:
                    esc = False
                elif c == "\\":
                    esc = True
                elif c == "\"":
                    in_str = False
            else:
                if c == "\"":
                    in_str = True
                elif c == "{":
                    depth += 1
                elif c == "}":
                    depth -= 1
                    if depth == 0:
                        end_idx = pos + 1
                        break
        tests.append((suite, fm.group(1), block[:end_idx]))
if not tests:
    sys.exit(1)
for pat in patterns:
    rx = re.compile(pat, re.I | re.S)
    ok = False
    for suite, fn, text in tests:
        if rx.search(fn) or rx.search(text):
            if ("Suite \"" + suite + "\" passed") in g1 and ("Suite \"" + suite + "\" passed") in g2:
                ok = True
                break
    if not ok:
        sys.exit(1)
sys.exit(0)
' "$g1" "$g2" "$@"
}

nav_suite_passed() {
  local log="$1"
  [ -s "$log" ] || return 1
  grep -Eq 'Suite "(Meetings navigation|Meeting browser logic|MeetingsNavigationTests|MeetingBrowserLogicTests)" passed' "$log"
}

leg_tree() {
  local untracked
  git rev-parse --verify origin/main^{commit} >/dev/null 2>&1 || return 1
  git diff --quiet origin/main -- "$layout_rel" "$view_rel" "$layout_tests_rel" "$nav_tests_rel" "$render_tests_rel" 2>/dev/null || return 1
  untracked="$(git ls-files --others --exclude-standard -- "$layout_rel" "$view_rel" "$layout_tests_rel" "$nav_tests_rel" "$render_tests_rel" 2>/dev/null)" || return 1
  [ -z "$untracked" ] || return 1
  untracked="$(git ls-files --others --exclude-standard -- "$app_src" "$app_tests" 2>/dev/null)" || return 1
  [ -z "$untracked" ] || return 1
  return 0
}

leg1() {
  local layout_blob tests_blob body g1="$tmp_dir/gate1.log" g2="$tmp_dir/gate2.log"
  materialize_scratch "$scratch/gate1.log" "$g1" || return 1
  materialize_scratch "$scratch/gate2.log" "$g2" || return 1
  layout_blob="$(landed_show "$layout_rel")" || return 1
  tests_blob="$(landed_show "$layout_tests_rel")" || return 1
  [ -n "$layout_blob" ] && [ -n "$tests_blob" ] || return 1
  body="$(printf '%s' "$layout_blob" | perl -0777 -ne 'if (/enum\s+MeetingsGrouping\b[^{]*\{(.*?)\}/s) { print $1 }')"
  [ -n "$body" ] || return 1
  grep -Eq '(^|[[:space:],])date([[:space:],]|$)' <<< "$body" || return 1
  grep -Eq '(^|[[:space:],])folder([[:space:],]|$)' <<< "$body" || return 1
  grep -Eq '(struct|enum|class)[[:space:]]+MeetingsListSection' <<< "$layout_blob" || return 1
  printf '%s' "$layout_blob" | perl -0777 -ne 'exit(0) if /func\s+sections\s*\([^)]*meetings\s*:[^)]*grouping\s*:[^)]*folders\s*:[^)]*now\s*:[^)]*calendar\s*:/s; exit(1)' || return 1
  printf '%s' "$layout_blob" | perl -0777 -ne 'exit(0) if /func\s+order\s*\([^)]*today\s*:[^)]*sections\s*:/s; exit(1)' || return 1
  grep -Eq 'folderAccessoryHidden[[:space:]]*\(' <<< "$layout_blob" || return 1
  grep -Eq 'groupingUnavailable[[:space:]]*\(' <<< "$layout_blob" || return 1
  grep -q 'MeetingsListLayoutTests' <<< "$tests_blob" || return 1
  grep -q 'MeetingsGrouping' <<< "$tests_blob" || return 1
  grep -Eq 'sections\(' <<< "$tests_blob" || return 1
  grep -Eqi 'dayGroups|passthrough|pass.through|identical|same as' <<< "$tests_blob" || return 1
  grep -Eqi 'unfiled' <<< "$tests_blob" || return 1
  grep -Eqi 'duplicate|same name|share.*name' <<< "$tests_blob" || return 1
  grep -Eqi 'unknown|missing folder|absent folder' <<< "$tests_blob" || return 1
  grep -Eqi 'fallback|falls back|rawValue|defaults? to date|invalid' <<< "$tests_blob" || return 1
  grep -Eqi 'full.?path|folderPath|path header|nested' <<< "$tests_blob" || return 1
  grep -Eqi 'folder filter|filter' <<< "$tests_blob" || return 1
  behavior_tests_ok "$tests_blob" "$g1" "$g2" \
    'dayGroups|passthrough|pass[\s_.-]*through|identical|same as' \
    'folder.*order|order.*folder|folderOrder|foldersInOrder|folderSections|folder sections|folders.*last|folder.*last' \
    'unfiled' \
    'full.?path|folderPath|path header|nested' \
    'duplicate|same name|share.*name' \
    'folder filter|filter' \
    'unknown|missing folder|absent folder' \
    'fallback|falls back|rawValue|defaults? to date|invalid' || return 1
  return 0
}

leg2() {
  local view_blob nav_blob layout_blob today_line="" header_line="" g1="$tmp_dir/gate1.log" g2="$tmp_dir/gate2.log"
  materialize_scratch "$scratch/gate1.log" "$g1" || return 1
  materialize_scratch "$scratch/gate2.log" "$g2" || return 1
  view_blob="$(landed_show "$view_rel")" || return 1
  nav_blob="$(landed_show "$nav_tests_rel")" || return 1
  [ -n "$view_blob" ] && [ -n "$nav_blob" ] || return 1
  grep -Eq '@AppStorage\([^)]*[Gg]roup' <<< "$view_blob" || return 1
  grep -Eq 'MeetingsGrouping\.date|grouping[[:space:]]*(:[^=]+)?=[[:space:]]*\.date' <<< "$view_blob" || return 1
  grep -Eq 'MeetingsListLogic\.sections\(' <<< "$view_blob" || return 1
  printf '%s' "$view_blob" | perl -0777 -ne 'exit(0) if /TranscriberListSectionHeader\s*\(\s*title\s*:\s*[A-Za-z_][A-Za-z0-9_]*\.header\s*[,)]/s; exit(1)' || return 1
  grep -q 'Group by' <<< "$view_blob" || return 1
  grep -q 'MeetingsGrouping' <<< "$view_blob" || return 1
  grep -q 'groupingUnavailable' <<< "$view_blob" || return 1
  grep -Eq 'folderAccessoryHidden|section\.folderID|sectionFolderID' <<< "$view_blob" || return 1
  today_line="$(printf '%s\n' "$view_blob" | grep -n 'todayBand(' | head -n 1 | cut -d: -f1)"
  header_line="$(printf '%s\n' "$view_blob" | grep -n 'TranscriberListSectionHeader' | head -n 1 | cut -d: -f1)"
  [ -n "$today_line" ] && [ -n "$header_line" ] || return 1
  [ "$today_line" -lt "$header_line" ] || return 1
  if ! grep -q 'TranscriberListSelection\.reconciled' <<< "$view_blob"; then
    grep -q 'MeetingsListLogic\.selectionAfterFinishedCollapse(' <<< "$view_blob" || return 1
    layout_blob="$(landed_show "$layout_rel")" || return 1
    local collapse_body=""
    collapse_body="$(printf '%s' "$layout_blob" | perl -0777 -ne 'if (/static func selectionAfterFinishedCollapse\b[^{]*\{(.*?)\n    \}/s) { print $1 }')"
    [ -n "$collapse_body" ] || return 1
    grep -q 'TranscriberListSelection\.reconciled(' <<< "$collapse_body" || return 1
  fi
  grep -Eq 'onChange\(of:[[:space:]]*(order|grouping|groupingPreference)' <<< "$view_blob" || return 1
  nav_suite_passed "$g1" || return 1
  nav_suite_passed "$g2" || return 1
  behavior_tests_ok "$nav_blob" "$g1" "$g2" \
    'reconcil|grouping.*change|group.*change|selection.*group|group.*selection' \
    || behavior_tests_ok "$(landed_show "$layout_tests_rel" 2>/dev/null)" "$g1" "$g2" \
      'reconcil|grouping.*change|group.*change|selection.*group|group.*selection' || return 1
  return 0
}

leg3() {
  local decision_dir="specs/system/context/screenshots/decision-pages/meetings-folders"
  local render_blob
  [ -n "$LANDED" ] || return 1
  render_blob="$(landed_show "$render_tests_rel")" || return 1
  [ -n "$render_blob" ] || return 1
  grep -Eqi 'grouped by folder|group by folder|folder sections|folder grouping' <<< "$render_blob" || return 1
  grep -Eqi 'unfiled' <<< "$render_blob" || return 1
  grep -Eqi 'group[^"]*narrow|narrow[^"]*group|folder[^"]*narrow|narrow[^"]*folder' <<< "$render_blob" || return 1
  grep -Eqi 'action panel[^"]*group by|group by[^"]*action panel|group by rows' <<< "$render_blob" || return 1
  python3 - "$LANDED" "$base_commit" "$decision_dir" "$APP" "$render_tests_rel" "$pkt" <<'PY' || return 1
import io
import re
import subprocess
import sys

try:
    from PIL import Image, ImageStat
except Exception:
    sys.exit(1)

landed, base, decision_dir, app, render_rel, packet_rel = sys.argv[1:7]


def git_bytes(*args):
    return subprocess.run(["git", *args], capture_output=True)


def show(rev, rel):
    result = git_bytes("show", rev + ":" + rel)
    if result.returncode != 0:
        return None
    return result.stdout


def variance(data):
    try:
        with Image.open(io.BytesIO(data)) as image:
            image.load()
            return ImageStat.Stat(image.convert("L")).var[0]
    except Exception:
        return None


render_blob = show(landed, render_rel)
if render_blob is None:
    sys.exit(1)
text = render_blob.decode("utf-8", "replace")
tree = git_bytes("ls-tree", "-r", "--name-only", landed)
if tree.returncode != 0:
    sys.exit(1)
landed_paths = tree.stdout.decode("utf-8", "replace").splitlines()

declarations = []
pattern = re.compile(r"\b(?:page|sheet)\s*\(\s*\"([^\"]+)\"\s*,\s*\"((?:[^\"\\]|\\.)*)\"", re.S)
for match in pattern.finditer(text):
    declarations.append((match.group(1), match.group(2)))

categories = [
    re.compile(r"grouped by folder|group by folder|folder sections|folder grouping", re.I | re.S),
    re.compile(r"unfiled", re.I | re.S),
    re.compile(r"(?=[\s\S]*\bnarrow\b)(?=[\s\S]*(?:group|folder|section))", re.I),
    re.compile(r"action panel.*group by|group by.*action panel|group by rows|group by.{0,120}toggle|toggle.{0,120}group by", re.I | re.S),
]
candidate_sets = []
for rx in categories:
    names = []
    for name, state in declarations:
        if rx.search(name + " " + state) and name not in names:
            names.append(name)
    candidate_sets.append(names)

chosen = []
used = set()


def pick(index):
    if index == len(candidate_sets):
        return True
    for name in candidate_sets[index]:
        if name in used:
            continue
        used.add(name)
        chosen.append(name)
        if pick(index + 1):
            return True
        chosen.pop()
        used.remove(name)
    return False


if not pick(0):
    sys.exit(1)


def find_render_data(name):
    filename = name + ".png"
    preferred = [
        p for p in landed_paths
        if p.rsplit("/", 1)[-1] == filename
        and (p.startswith(app + "/assets/screenshots/") or p.startswith(decision_dir + "/"))
    ]
    for rel in preferred:
        data = show(landed, rel)
        if data is not None:
            return rel, data
    return None, None


for name in chosen:
    rel, data = find_render_data(name)
    if data is None:
        sys.exit(1)
    value = variance(data)
    if value is None or value < 20.0:
        sys.exit(1)
    old = show(base, rel) if rel else None
    if old is not None and old == data:
        sys.exit(1)

prefix = decision_dir.rstrip("/") + "/"
png_names = {
    path[len(prefix):]
    for path in landed_paths
    if path.startswith(prefix) and path.endswith(".png")
}
if png_names or (prefix + "index.html") in landed_paths:
    if len(png_names) != 6:
        sys.exit(1)
    if (prefix + "index.html") not in landed_paths:
        sys.exit(1)

    sizes = []
    for name in sorted(png_names):
        rel = prefix + name
        data = show(landed, rel)
        if data is None:
            sys.exit(1)
        value = variance(data)
        if value is None or value < 20.0:
            sys.exit(1)
        try:
            with Image.open(io.BytesIO(data)) as image:
                image.load()
                sizes.append(image.size)
        except Exception:
            sys.exit(1)
        old = show(base, rel)
        if old is not None and old == data:
            sys.exit(1)

    if len(sizes) != 6 or sizes.count((1120, 790)) != 3 or sizes.count((520, 600)) != 3:
        sys.exit(1)
else:
    # The decision page lives under the git-ignored context tree, so the landed
    # tree carries the recorded plan and the explicit waiver for its frames.
    def read_packet(rel):
        data = show(landed, packet_rel + "/" + rel)
        return data.decode("utf-8", "replace") if data is not None else ""

    plan = read_packet("plan.md")
    records = " ".join(read_packet(name) for name in ("tasks.md", "checklist.md", "acceptance-criteria.md"))
    if not re.search(r"decision-pages/meetings-folders/index\.html", plan):
        sys.exit(1)
    if not re.search(r"\bsix\b[\s\S]{0,80}\bframes?\b", plan, re.I):
        sys.exit(1)
    if not re.search(r"1120\s*x\s*790", plan, re.I) or not re.search(r"520\s*x\s*600", plan, re.I):
        sys.exit(1)
    if not re.search(r"\bA\b[\s\S]{0,40}\bB\b[\s\S]{0,40}\bC\b", plan):
        sys.exit(1)
    if not re.search(r"six\b[\s\S]{0,80}\bframes?\b", records, re.I):
        sys.exit(1)
    if not re.search(r"waiv", records, re.I) or not re.search(r"orchestrator", records, re.I):
        sys.exit(1)
sys.exit(0)
PY
  return 0
}

leg4() {
  local acceptance_blob spec_blob plan_blob line="" status="" verification="" waiver="" rows=0 sec4="" sym=""
  acceptance_blob="$(landed_show "$pkt/acceptance-criteria.md")" || return 1
  spec_blob="$(landed_show "$pkt/spec.md")" || return 1
  plan_blob="$(landed_show "$pkt/plan.md")" || return 1
  [ -n "$acceptance_blob" ] && [ -n "$spec_blob" ] && [ -n "$plan_blob" ] || return 1
  while IFS= read -r line; do
    rows=$((rows + 1))
    status="$(printf '%s\n' "$line" | awk -F'|' '{gsub(/^[[:space:]]+|[[:space:]]+$/, "", $6); print $6}')"
    verification="$(printf '%s\n' "$line" | awk -F'|' '{gsub(/^[[:space:]]+|[[:space:]]+$/, "", $5); print $5}')"
    waiver="$(printf '%s\n' "$line" | awk -F'|' '{gsub(/^[[:space:]]+|[[:space:]]+$/, "", $7); print $7}')"
    case "$status" in
      Met)
        [ -n "$verification" ] && [ "$verification" != "-" ] || return 1
        ;;
      Waived|Superseded)
        [ -n "$waiver" ] && [ "$waiver" != "-" ] || return 1
        ;;
      *)
        return 1
        ;;
    esac
  done < <(printf '%s\n' "$acceptance_blob" | grep -E '^\| AC-[0-9]+ \|')
  [ "$rows" -gt 0 ] || return 1
  sec4="$(printf '%s' "$spec_blob" | perl -0777 -ne 'if (/## 4\. OPTIONS(.*?)(?=## 5\.)/s) { print $1 }')"
  [ -n "$sec4" ] || return 1
  grep -q 'Option A' <<< "$sec4" || return 1
  grep -q 'Option B' <<< "$sec4" || return 1
  grep -q 'Option C' <<< "$sec4" || return 1
  [ "$(printf '%s\n' "$sec4" | grep -c 'Pros')" -ge 3 ] || return 1
  [ "$(printf '%s\n' "$sec4" | grep -c 'Cons')" -ge 3 ] || return 1
  grep -Eqi 'raycast' <<< "$sec4" || return 1
  grep -Eqi 'recommend' <<< "$sec4" || return 1
  grep -q 'Chosen option: C' <<< "$sec4" || return 1
  grep -q '2026-12-14' <<< "$sec4" || return 1
  grep -q 'meetings-list-layout.swift' <<< "$plan_blob" || return 1
  grep -q 'meetings-view.swift' <<< "$plan_blob" || return 1
  for sym in MeetingsGrouping MeetingsListSection sections folderAccessoryHidden groupingUnavailable; do
    grep -q "$sym" <<< "$plan_blob" || return 1
  done
  grep -Eq '[A-Za-z0-9_-]+\.swift:[0-9]+' <<< "$plan_blob" || return 1
  grep -qi 'count' <<< "$plan_blob" || return 1
  grep -Eqi 'sidebar.*filter|filter.*sidebar' <<< "$plan_blob" || return 1
  grep -qi 'scope chip' <<< "$plan_blob" || return 1
  grep -Eqi 'path accessory|row accessory' <<< "$plan_blob" || return 1
  grep -Eqi 'move flow|folderSections' <<< "$plan_blob" || return 1
  grep -qi 'Today band' <<< "$plan_blob" || return 1
  grep -qi 'keyboard' <<< "$plan_blob" || return 1
  grep -q 'What A would add' <<< "$plan_blob" || return 1
  grep -q 'What B would change' <<< "$plan_blob" || return 1
  grep -q 'feature-catalog/meetings-library/meeting-folders.md' <<< "$plan_blob" || return 1
  grep -q 'meetings-screen.md' <<< "$plan_blob" || return 1
  grep -q 'manual-testing-playbook/meetings-library/' <<< "$plan_blob" || return 1
  return 0
}

leg5() {
  local catalog_a="$APP/feature-catalog/meetings-library/meeting-folders.md"
  local catalog_b="$APP/feature-catalog/meetings-library/meetings-screen.md"
  local playbook_dir="$APP/manual-testing-playbook/meetings-library"
  local changelog_dir="$APP/changelog"
  local baseline_path="$tmp_dir/baseline.txt"
  local check_dir="$tmp_dir/app-extract"
  local a_blob="" b_blob="" summary_blob="" files="" file="" blob="" found=0
  local catalog_out="" playbook_out="" conv_src_out="" conv_tests_out=""
  a_blob="$(landed_show "$catalog_a")" || return 1
  b_blob="$(landed_show "$catalog_b")" || return 1
  summary_blob="$(landed_show "$summary_rel")" || return 1
  [ -n "$a_blob" ] && [ -n "$b_blob" ] && [ -n "$summary_blob" ] || return 1
  grep -Eqi 'group(ed|s|ing)? by' <<< "$a_blob" || return 1
  grep -Eqi 'group(ed|s|ing)? by' <<< "$b_blob" || return 1
  grep -qi 'date' <<< "$a_blob" || return 1
  grep -qi 'folder' <<< "$a_blob" || return 1
  grep -qi 'date' <<< "$b_blob" || return 1
  grep -qi 'folder' <<< "$b_blob" || return 1
  files="$(git ls-tree -r --name-only "$LANDED" -- "$playbook_dir" 2>/dev/null | grep '\.md$' || true)"
  while IFS= read -r file; do
    [ -n "$file" ] || continue
    blob="$(landed_show "$file")" || continue
    if grep -Eqi 'group(ed|s|ing)? by' <<< "$blob" \
      && grep -Eqi 'folder filter|filtered folder' <<< "$blob" \
      && grep -Eqi 'folder mode' <<< "$blob" \
      && grep -Eqi 'search' <<< "$blob" \
      && grep -Eqi 'delet(ed|e).*folder|folder.*delet(ed|e)' <<< "$blob" \
      && grep -Eqi 'narrow' <<< "$blob" \
      && grep -Eqi 'voiceover' <<< "$blob" \
      && grep -Eqi 'verdict|(^|[^A-Za-z])(PASS|FAIL|SKIP)([^A-Za-z]|$)' <<< "$blob"; then
      found=1
      break
    fi
  done <<< "$files"
  [ "$found" = 1 ] || return 1
  found=0
  files="$(git ls-tree -r --name-only "$LANDED" -- "$changelog_dir" 2>/dev/null | grep '\.md$' || true)"
  while IFS= read -r file; do
    [ -n "$file" ] || continue
    blob="$(landed_show "$file")" || continue
    if grep -Eqi 'group(ed|s|ing)? by.*(date|folder)|(date|folder).*group(ed|s|ing)? by' <<< "$blob"; then
      found=1
      break
    fi
  done <<< "$files"
  [ "$found" = 1 ] || return 1
  grep -Eqi 'mock' <<< "$summary_blob" || return 1
  grep -Eqi 'differ|deviat|not match|matches the mock' <<< "$summary_blob" || return 1
  grep -Eqi 'per.folder|header line|group header|header count|count line|last meeting line' <<< "$summary_blob" || return 1
  grep -Eqi 'defer|built|not built|reason|because' <<< "$summary_blob" || return 1
  if scratch_present "$scratch/baseline.txt"; then
    materialize_scratch "$scratch/baseline.txt" "$baseline_path" || return 1
  else
    grep -E '^(catalog|playbook|convention) .*(entries=|scenarios=|violations=)' <<< "$summary_blob" > "$baseline_path" || return 1
  fi
  [ -s "$baseline_path" ] || return 1
  rm -rf "$check_dir"
  mkdir -p "$check_dir" || return 1
  if ! git archive "$LANDED" -- "$APP" 2>/dev/null | tar -x -C "$check_dir" 2>/dev/null; then
    rm -rf "$check_dir"
    return 1
  fi
  catalog_out="$(python3 -I "$check_dir/$APP/fork/conversion/check_catalog_anchors.py" \
    --catalog "$check_dir/$APP/feature-catalog" --root "$check_dir/$APP" 2>/dev/null | tail -n 1 || true)"
  playbook_out="$(python3 -I "$check_dir/$APP/fork/conversion/check_playbook_scenarios.py" \
    --playbook "$check_dir/$APP/manual-testing-playbook" --catalog "$check_dir/$APP/feature-catalog" 2>/dev/null | tail -n 1 || true)"
  conv_src_out="$(python3 -I "$check_dir/$APP/fork/conversion/convention_check.py" \
    "$check_dir/$APP/native/sources" 2>/dev/null | tail -n 1 || true)"
  conv_tests_out="$(python3 -I "$check_dir/$APP/fork/conversion/convention_check.py" \
    "$check_dir/$APP/native/tests" 2>/dev/null | tail -n 1 || true)"
  rm -rf "$check_dir"
  python3 - "$baseline_path" "$catalog_out" "$playbook_out" "$conv_src_out" "$conv_tests_out" <<'PY' || return 1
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


def select(required, prefer=None):
    found = []
    for index, line in enumerate(lines):
        pairs = keypairs(line)
        if all(key in pairs for key in required):
            found.append((index, pairs, line))
    if not found:
        return None
    if prefer:
        for item in found:
            if re.search(prefer, item[2], re.I):
                return item
    return found[0]


def labeled_violations(label_re):
    for index, line in enumerate(lines):
        if not re.search(label_re, line, re.I):
            continue
        pairs = keypairs(line)
        if "violations" in pairs:
            return index, pairs["violations"]
        nums = violation_nums(line)
        if nums:
            return index, nums[0]
    return None


try:
    baseline = open(baseline_path, encoding="utf-8", errors="replace").read()
except OSError:
    sys.exit(1)
lines = baseline.splitlines()

catalog_actual = keypairs(catalog_out)
if not all(key in catalog_actual for key in ("entries", "anchors", "violations")):
    sys.exit(1)
catalog_base = select(("entries", "anchors", "violations"), r"catalog|anchor")
used = set()
if catalog_base is not None:
    used.add(catalog_base[0])
    if catalog_actual["violations"] != catalog_base[1]["violations"]:
        sys.exit(1)
    if catalog_actual["entries"] < catalog_base[1]["entries"]:
        sys.exit(1)
    if catalog_actual["anchors"] < catalog_base[1]["anchors"]:
        sys.exit(1)
else:
    fallback = labeled_violations(r"catalog|anchor")
    if fallback is None or catalog_actual["violations"] != fallback[1]:
        sys.exit(1)
    used.add(fallback[0])

playbook_actual = keypairs(playbook_out)
if not all(key in playbook_actual for key in ("scenarios", "entries", "violations")):
    sys.exit(1)
playbook_base = select(("scenarios", "entries", "violations"), r"playbook|scenario")
if playbook_base is not None:
    used.add(playbook_base[0])
    if playbook_actual["violations"] != playbook_base[1]["violations"]:
        sys.exit(1)
    if playbook_actual["scenarios"] < playbook_base[1]["scenarios"]:
        sys.exit(1)
    if playbook_actual["entries"] < playbook_base[1]["entries"]:
        sys.exit(1)
else:
    fallback = labeled_violations(r"playbook|scenario")
    if fallback is None or playbook_actual["violations"] != fallback[1]:
        sys.exit(1)
    used.add(fallback[0])

src_actual = keypairs(conv_src_out).get("violations")
tests_actual = keypairs(conv_tests_out).get("violations")
if src_actual is None or tests_actual is None:
    sys.exit(1)

conv_nums = []
for index, line in enumerate(lines):
    if index in used:
        continue
    if re.search(r"convention|sk[-_ ]?code", line, re.I):
        nums = violation_nums(line)
        if not nums:
            nums = [int(value) for value in re.findall(r"\b\d+\b", line)]
        conv_nums.extend(nums)
if not conv_nums:
    for index, line in enumerate(lines):
        if index in used:
            continue
        if "anchors" in keypairs(line) or "scenarios" in keypairs(line):
            continue
        conv_nums.extend(violation_nums(line))
if not conv_nums:
    sys.exit(1)
if len(conv_nums) == 1:
    if src_actual != conv_nums[0] or tests_actual != 0:
        sys.exit(1)
else:
    if src_actual != conv_nums[0] or tests_actual != conv_nums[1]:
        sys.exit(1)
sys.exit(0)
PY
  return 0
}

gate_log_ok() {
  local log="$1" name="" layout_blob="" names="" added="" found=0
  [ -s "$log" ] || return 1
  tail -n 1 "$log" | grep -Eq '^gate exit=0 seconds=[0-9]+$' || return 1
  if grep -Eq 'Suite "[^"]+" failed|Test "[^"]+" failed|Test run with [0-9]+ tests.*failed' "$log"; then
    return 1
  fi
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" || return 1
  grep -Eq 'Suite "(Screenshot reference renders|ScreenshotReferenceRenderTests)" (passed|skipped)' "$log" || return 1
  log_head_valid "$log" || return 1
  layout_blob="$(landed_show "$layout_tests_rel")" || return 1
  names="$(suite_names_blob "$layout_blob")"
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    case "$name" in
      "Skilled Transcriber list selection"|"Skilled Transcriber key routing"|"Skilled Transcriber action panel"|"Today overview"|"Meetings bottom edge"|"Meetings preview copy"|"Meetings figures line")
        ;;
      *)
        grep -qF "Suite \"$name\" passed" "$log" || return 1
        git grep -q -F -e "$name" "$LANDED" -- "$app_tests" 2>/dev/null || return 1
        found=1
        ;;
    esac
  done <<< "$names"
  added="$(added_suites 2>/dev/null || true)"
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    grep -qF "Suite \"$name\" passed" "$log" || return 1
    git grep -q -F -e "$name" "$LANDED" -- "$app_tests" 2>/dev/null || return 1
    found=1
  done <<< "$added"
  if [ "$found" = 0 ]; then
    grep -Eq 'Suite "[^"]*(MeetingsListLayoutTests|[Ll]ist [Ll]ayout|[Gg]roup|[Ff]older)[^"]*" passed' "$log" || return 1
  fi
  return 0
}

leg6() {
  local build="$tmp_dir/build.log"
  local gate1="$tmp_dir/gate1.log"
  local gate2="$tmp_dir/gate2.log"
  local base_copy="$tmp_dir/baseline.txt"
  local summary_blob="" baseline_text="" pair="" bt="" bs="" counts1="" counts2="" t1="" s1=""
  [ -n "$LANDED" ] || return 1
  materialize_scratch "$scratch/build.log" "$build" || return 1
  materialize_scratch "$scratch/gate1.log" "$gate1" || return 1
  materialize_scratch "$scratch/gate2.log" "$gate2" || return 1
  [ -s "$build" ] || return 1
  grep -Eq '^ok    .*: signature, com\.(skilled\.transcriber|[a-z]+\.app), no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$build" || return 1
  log_head_valid "$build" || return 1
  gate_log_ok "$gate1" || return 1
  gate_log_ok "$gate2" || return 1
  log_head_valid "$gate1" || return 1
  log_head_valid "$gate2" || return 1
  counts1="$(gate_counts "$gate1")" || return 1
  counts2="$(gate_counts "$gate2")" || return 1
  [ -n "$counts1" ] && [ "$counts1" = "$counts2" ] || return 1
  t1="${counts1%% *}"
  s1="${counts1##* }"
  summary_blob="$(landed_show "$summary_rel")" || return 1
  [ -n "$summary_blob" ] || return 1
  if scratch_present "$scratch/baseline.txt"; then
    materialize_scratch "$scratch/baseline.txt" "$base_copy" || return 1
    baseline_text="$(cat "$base_copy" 2>/dev/null || true)"
  fi
  pair="$(parse_baseline_counts "$baseline_text" 2>/dev/null || true)"
  if [ -z "$pair" ]; then
    pair="$(parse_baseline_counts "$summary_blob" 2>/dev/null || true)"
  fi
  [ -n "$pair" ] || return 1
  bt="${pair%% *}"
  bs="${pair##* }"
  [ -n "$bt" ] && [ -n "$bs" ] || return 1
  [ "$t1" -ge "$bt" ] && [ "$s1" -ge "$bs" ] || return 1
  grep -q '/local-skilled-alignment' <<< "$summary_blob" || return 1
  grep -q 'P0' <<< "$summary_blob" || return 1
  grep -q 'P1' <<< "$summary_blob" || return 1
  grep -Eqi 'fixed|recorded|resolved|no findings|none' <<< "$summary_blob" || return 1
  return 0
}

leg7() {
  local summary_blob=""
  summary_blob="$(landed_show "$summary_rel")" || return 1
  [ -n "$summary_blob" ] || return 1
  grep -q 'open -g -j' <<< "$summary_blob" || return 1
  grep -q 'transcriber-cli' <<< "$summary_blob" || return 1
  grep -Eqi 'nothing[^.]*recording|no-recording|no recording|not recording' <<< "$summary_blob" || return 1
  grep -Eqi 'install' <<< "$summary_blob" || return 1
  return 0
}

if [ -n "$LANDED" ] && git cat-file -e "$LANDED^{commit}" 2>/dev/null; then
  say_ok "landed commit ${LANDED:0:7} on origin/main carries the packet Spec trailer"
else
  say_fail "no commit on origin/main carries the packet Spec trailer"
fi
if leg_tree; then say_ok "working tree matches origin/main on packet code and test paths"; else say_fail "working tree differs from origin/main on packet code and test paths"; fi
if leg1; then say_ok "grouping logic and list-layout tests"; else say_fail "grouping logic and list-layout tests"; fi
if leg2; then say_ok "meetings view grouping controls and navigation tests"; else say_fail "meetings view grouping controls and navigation tests"; fi
if leg3; then say_ok "decision-page frames and screenshot render pages"; else say_fail "decision-page frames and screenshot render pages"; fi
if leg4; then say_ok "acceptance, spec and plan records"; else say_fail "acceptance, spec and plan records"; fi
if leg5; then say_ok "catalog, playbook, changelog, summary and checker baseline"; else say_fail "catalog, playbook, changelog, summary and checker baseline"; fi
if leg6; then say_ok "build log, gate logs and alignment record"; else say_fail "build log, gate logs and alignment record"; fi
if leg7; then say_ok "hidden install after no-recording check"; else say_fail "hidden install after no-recording check"; fi

exit "$fail"
