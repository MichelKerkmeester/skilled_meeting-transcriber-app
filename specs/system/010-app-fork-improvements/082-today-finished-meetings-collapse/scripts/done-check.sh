#!/usr/bin/env bash
# Outcome check for collapsing the finished meetings of the Today band. Code,
# test and doc claims are read from the landed commit, and every build, gate
# and render piece of evidence is tied to that commit so a worker-written log
# cannot pass on its own.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || exit 1

fail=0
say() {
  printf '%s %s\n' "$1" "$2"
  [ "$1" = FAIL ] && fail=1
}

# The flattened layout holds packages directly under app/, so require that
# tree and resolve sources, tests and docs from its single app root.
if [ -d "app/muesli-native" ]; then
  APP="app"
  PKG="app"
else
  say FAIL "layout is not flattened yet: app/muesli-native is missing"
  exit 1
fi

W="specs/system/010-app-fork-improvements/082-today-finished-meetings-collapse"
SCRATCH="$W/scratch"
BASELINE_COMMIT="f7f3560"
SPEC_TRAILER="Spec: system/010-app-fork-improvements/082-today-finished-meetings-collapse"

SRC_ROOT="$PKG/muesli-native/sources"
TEST_ROOT="$PKG/muesli-native/tests"
SRC="$SRC_ROOT/muesli-native-app"
TESTS="$TEST_ROOT/muesli-tests"
OVERVIEW="$SRC/meetings-today-overview.swift"
GROUP="$SRC/today-finished-group.swift"
LAYOUT="$SRC/meetings-list-layout.swift"
VIEW="$SRC/meetings-view.swift"
TESTS_FILE="$TESTS/meetings-list-layout-tests.swift"
RENDER_TESTS="$TESTS/screenshot-reference-render-tests.swift"
DARK="$APP/assets/screenshots/screens/dark"
INDEX="$APP/assets/screenshots/screens/index.md"
SHEET="$APP/assets/screenshots/screens/contact-sheet.html"

# The newest origin/main commit naming this packet in its Spec trailer is the
# tree every code, test and doc check is bound to.
LANDED="$(git log origin/main --format=%H --grep="^${SPEC_TRAILER}\$" 2>/dev/null | head -n 1)"
if printf '%s' "$LANDED" | grep -Eq '^[0-9a-f]{40}$' && git cat-file -e "$LANDED^{commit}" 2>/dev/null; then
  say OK "landed commit ${LANDED:0:7} on origin/main carries the packet Spec trailer"
else
  say FAIL "no commit on origin/main carries the packet Spec trailer"
  exit 1
fi

PACKET_EARLIEST="$(git log origin/main --format=%H --grep="^${SPEC_TRAILER}\$" 2>/dev/null | tail -n 1)"
PACKET_PARENT=""
if [ -n "$PACKET_EARLIEST" ]; then
  PACKET_PARENT="$(git rev-parse "$PACKET_EARLIEST^" 2>/dev/null || true)"
fi
[ -n "$PACKET_PARENT" ] || PACKET_PARENT="$(git rev-parse "$LANDED^" 2>/dev/null || true)"
[ -n "$PACKET_PARENT" ] || PACKET_PARENT="$BASELINE_COMMIT"

landed_path() { git cat-file -e "$LANDED:$1" 2>/dev/null; }
landed_show() { git show "$LANDED:$1" 2>/dev/null; }
# Full reads avoid a broken pipe on a matched early line under pipefail.
landed_has() {
  local file="$1" token="$2"
  landed_show "$file" | grep -F -- "$token" >/dev/null 2>&1
}
landed_hasre() {
  local file="$1" pattern="$2"
  landed_show "$file" | grep -Ei -- "$pattern" >/dev/null 2>&1
}
landed_em_dash() {
  landed_show "$1" | LC_ALL=C grep -E $'\xe2\x80\x94' >/dev/null 2>&1
}
landed_email() {
  landed_show "$1" | grep -E '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' >/dev/null 2>&1
}

# The previous loop item's landing commit bounds this item's own changed paths,
# so a scratch file bound to an older tree is stale once any of those paths move.
PREV="$(git log origin/main --format=%H --grep='^Spec: system/010-app-fork-improvements/071-models-list-row-fields$' 2>/dev/null | sed -n '1p')"
if [ -z "$PREV" ] || ! git cat-file -e "${PREV}^{commit}" 2>/dev/null \
  || [ "$PREV" = "$LANDED" ] \
  || ! git merge-base --is-ancestor "$PREV" "$LANDED" 2>/dev/null; then
  PREV="$(git rev-parse --verify "${LANDED}^" 2>/dev/null || true)"
fi
OWN_PATHS=(
  "scripts/fork.sh"
  "$W"
  "$APP/feature-catalog"
  "$APP/manual-testing-playbook"
  "$APP/changelog"
  "$APP/assets/screenshots"
  "references"
  "assets"
  "SKILL.md"
  "ROUTER.md"
  "references/user-guide.md"
)
if [ -n "$PREV" ]; then
  while IFS= read -r changed_path; do
    [ -n "$changed_path" ] || continue
    OWN_PATHS+=("$changed_path")
  done < <(git diff --name-only "$PREV" "$LANDED" 2>/dev/null || true)
fi

tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/today-finished-check.XXXXXX" 2>/dev/null || true)"
if [ -z "$tmp_dir" ] || [ ! -d "$tmp_dir" ]; then
  say FAIL "cannot create a temporary directory"
  exit 1
fi
cleanup_tmp() {
  rm -rf "$tmp_dir"
}
trap cleanup_tmp EXIT

log_head_sha() {
  local file="$1" bad lines shas
  [ -s "$file" ] || return 1
  bad="$(grep -E '^head=' "$file" 2>/dev/null | grep -Ev '^head=[0-9a-f]{40}$' || true)"
  [ -z "$bad" ] || return 1
  lines="$(grep -E '^head=[0-9a-f]{40}$' "$file" 2>/dev/null || true)"
  [ -n "$lines" ] || return 1
  shas="$(printf '%s\n' "$lines" | sed 's/^head=//' | sort -u)"
  [ "$(printf '%s\n' "$shas" | grep -c .)" -eq 1 ] || return 1
  printf '%s\n' "$shas"
}

sha_bound_to_landed() {
  local sha="$1"
  [ -n "$LANDED" ] && [ -n "$sha" ] || return 1
  printf '%s' "$sha" | grep -Eq '^[0-9a-f]{40}$' || return 1
  git cat-file -e "${sha}^{commit}" 2>/dev/null || return 1
  if [ "$sha" = "$LANDED" ]; then
    return 0
  fi
  git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
  git diff --quiet "$sha" "$LANDED" -- "${OWN_PATHS[@]}" 2>/dev/null || return 1
  return 0
}

log_sha_bound() {
  local file="$1" sha
  sha="$(log_head_sha "$file" || true)"
  [ -n "$sha" ] || return 1
  sha_bound_to_landed "$sha"
}

# Scratch files are gitignored, so a working copy counts only after its head
# line binds it to the landed tree; a committed copy at LANDED wins over it.
evidence_copy() {
  local rel="$1" out
  [ -n "$LANDED" ] || return 1
  if git cat-file -e "$LANDED:$rel" 2>/dev/null; then
    out="$(mktemp "$tmp_dir/evidence.XXXXXX" 2>/dev/null)" || return 1
    if ! git show "$LANDED:$rel" > "$out" 2>/dev/null; then
      rm -f "$out"
      return 1
    fi
  else
    [ -s "$rel" ] || return 1
    log_sha_bound "$rel" || return 1
    out="$(mktemp "$tmp_dir/evidence.XXXXXX" 2>/dev/null)" || return 1
    if ! cat "$rel" > "$out" 2>/dev/null; then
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

# Untouched packages let the landed tree stand as the reviewed work; dirty or
# untracked code could pass greps the landed commit never received.
if git diff --quiet origin/main -- "$SRC_ROOT" "$TEST_ROOT" 2>/dev/null \
  && [ -z "$(git ls-files --others --exclude-standard -- "$SRC_ROOT" "$TEST_ROOT" 2>/dev/null)" ]; then
  say OK "working tree matches origin/main on the app source and test paths with no untracked files"
else
  say FAIL "working tree differs from origin/main or has untracked files on the app source and test paths"
fi

say_leg() {
  local ok="$1" what="$2"
  if [ "$ok" = 1 ]; then
    say OK "$what"
  else
    say FAIL "$what"
  fi
}

MANUAL_COPY="$(evidence_copy "$SCRATCH/manual-after.md" 2>/dev/null || true)"
RENDER_LOG_COPY="$(evidence_copy "$SCRATCH/render.log" 2>/dev/null || true)"
REVIEW_COPY="$(evidence_copy "$SCRATCH/images-review.md" 2>/dev/null || true)"
BUILD_COPY="$(evidence_copy "$SCRATCH/build.log" 2>/dev/null || true)"
GATE1_COPY="$(evidence_copy "$SCRATCH/gate1.log" 2>/dev/null || true)"
GATE2_COPY="$(evidence_copy "$SCRATCH/gate2.log" 2>/dev/null || true)"
BASELINE_COPY="$(evidence_copy "$SCRATCH/baseline.txt" 2>/dev/null || true)"

# Parse the landed test functions with their suite and display name so a
# behaviour claim names a real test at the landed commit.
landed_test_rows() {
  local f
  for f in "$TESTS_FILE" "$RENDER_TESTS"; do
    git show "$LANDED:$f" 2>/dev/null | awk -v f="$f" '
      /^[[:space:]]*@Suite\("/ {
        line = $0
        sub(/.*@Suite\("/, "", line)
        sub(/".*/, "", line)
        suite = line
        next
      }
      /^[[:space:]]*@Test/ {
        disp = ""
        if (match($0, /@Test\("[^"]*"/)) {
          disp = substr($0, RSTART + 7, RLENGTH - 8)
        }
        want = 1
        next
      }
      /^[[:space:]]*((private|internal|public|fileprivate)[[:space:]]+)?func[[:space:]]+[A-Za-z0-9_]/ {
        if (want) {
          line = $0
          sub(/^.*func[[:space:]]+/, "", line)
          sub(/[^A-Za-z0-9_].*/, "", line)
          print suite "\t" line "\t" disp
          want = 0
        }
      }
    '
  done
}
LANDED_TEST_ROWS="$(landed_test_rows)"

suite_passed_both() {
  local suite="$1"
  [ -n "$GATE1_COPY" ] && [ -n "$GATE2_COPY" ] || return 1
  grep -Fq "Suite \"$suite\" passed" "$GATE1_COPY" 2>/dev/null \
    && grep -Fq "Suite \"$suite\" passed" "$GATE2_COPY" 2>/dev/null
}

behaviour_test_ok() {
  local re="$1" row suite func disp
  [ -n "${LANDED_TEST_ROWS:-}" ] || return 1
  while IFS= read -r row; do
    suite=""; func=""; disp=""
    IFS=$'\t' read -r suite func disp <<< "$row"
    [ -n "$func" ] || continue
    if grep -Eiq -- "$re" <<< "$func $disp"; then
      if suite_passed_both "$suite"; then
        return 0
      fi
    fi
  done <<< "$LANDED_TEST_ROWS"
  return 1
}

# The grouping rule must stay pure: no view, controller or stored state.
group_ok=1
landed_path "$GROUP" || group_ok=0
if [ "$group_ok" = 1 ]; then
  [ -n "$(landed_show "$GROUP")" ] || group_ok=0
  landed_has "$GROUP" '.completed' || group_ok=0
  landed_has "$GROUP" '.noteOnly' || group_ok=0
  landed_has "$GROUP" 'TodayCard' || group_ok=0
  if landed_hasre "$GROUP" 'import SwiftUI|some View|var body|@State|@AppStorage|@SceneStorage|AppState|Controller|UserDefaults|: View'; then
    group_ok=0
  fi
  if landed_em_dash "$GROUP"; then group_ok=0; fi
fi
say_leg "$group_ok" "pure finished grouping rule"

# Grouping tests must exist for statuses, order, cap, transition and Command-T.
group_tests_ok=1
landed_path "$TESTS_FILE" || group_tests_ok=0
if [ "$group_tests_ok" = 1 ]; then
  [ -n "$(landed_show "$TESTS_FILE")" ] || group_tests_ok=0
  landed_hasre "$TESTS_FILE" 'finished' || group_tests_ok=0
  landed_has "$TESTS_FILE" 'noteOnly' || group_tests_ok=0
  landed_hasre "$TESTS_FILE" 'disclosure' || group_tests_ok=0
  landed_hasre "$TESTS_FILE" 'Command-T|Command T|nextMeeting' || group_tests_ok=0
  if landed_em_dash "$TESTS_FILE"; then group_tests_ok=0; fi
fi
say_leg "$group_tests_ok" "grouping and Command-T tests"

# Selection order, Command-T fallback and local expansion state live in the
# list layout and Meetings view, never in persistent storage.
wiring_ok=1
landed_path "$LAYOUT" || wiring_ok=0
landed_path "$VIEW" || wiring_ok=0
if [ "$wiring_ok" = 1 ]; then
  [ -n "$(landed_show "$LAYOUT")" ] || wiring_ok=0
  [ -n "$(landed_show "$VIEW")" ] || wiring_ok=0
  landed_hasre "$LAYOUT" 'finished|disclosure' || wiring_ok=0
  landed_has "$LAYOUT" 'nextMeetingItem' || wiring_ok=0
  landed_has "$VIEW" 'nextMeetingItem' || wiring_ok=0
  landed_hasre "$VIEW" '@State.*([Ff]inished|[Dd]isclosure)' || wiring_ok=0
  if landed_hasre "$VIEW" '@AppStorage.*([Ff]inished|[Dd]isclosure)'; then wiring_ok=0; fi
  if landed_em_dash "$LAYOUT" || landed_em_dash "$VIEW"; then wiring_ok=0; fi
fi
say_leg "$wiring_ok" "selection order and local expansion wiring"

# Selection, keyboard and accessibility tests must name the disclosure, the
# expanded rows, focus return and finished-row behavior.
selection_tests_ok=1
landed_path "$TESTS_FILE" || selection_tests_ok=0
if [ "$selection_tests_ok" = 1 ]; then
  [ -n "$(landed_show "$TESTS_FILE")" ] || selection_tests_ok=0
  landed_hasre "$TESTS_FILE" 'disclosure' || selection_tests_ok=0
  landed_hasre "$TESTS_FILE" 'expanded' || selection_tests_ok=0
  landed_hasre "$TESTS_FILE" 'focus' || selection_tests_ok=0
  landed_hasre "$TESTS_FILE" 'finished row|finished rows|finishedRow' || selection_tests_ok=0
fi
say_leg "$selection_tests_ok" "selection and accessibility tests"

# Each grouping, edge-case and keyboard behavior the change adds must have a
# named test function in the landed tree whose suite passed in both gates.
behaviour_group_ok=1
for re in \
  '(status|classif|predicate).*(finish|completed|note)|(finish|completed|note.?only).*(status|classif|predicate|every)|finishedStatus|finishedPredicate' \
  '(active|upcoming|live).*(first|before|above|order)|(first|before|above|order).*(active|finish|completed)|(finish|completed).*(order|after|last|below)|activeFirst|activeBefore' \
  '(zero|no|none|empty|nothing).*(finish|disclosure)|(finish|disclosure).*(zero|none|empty|nothing|absent|hidden)|noDisclosure' \
  'zero.?upcoming|upcoming.*zero|only.?finish|finish.*only|onlyFinished|finishedOnly' \
  '(cap|limit|overflow|seven|five|suffix|remaining|more.?in)|expandedRow' \
  'transition|just.?end|progression|live.*process|process.*(complet|note)|recording.*process|status.*(path|move|change)' \
  'command.?t|next.?meeting|nextMeeting'; do
  behaviour_test_ok "$re" || behaviour_group_ok=0
done
say_leg "$behaviour_group_ok" "named grouping, edge-case and Command-T tests pass in both gates"

# Selection, focus, finished-row and action-routing behavior must likewise be
# proved by named landed tests in passing suites.
behaviour_selection_ok=1
for re in \
  '(toggle|click|return|space).*(disclos|finish)|(disclos|finish).*(toggle|click|return|space)|toggleDisclosure|disclosureToggle' \
  '(collapsed|expanded).*(order|selection|stop|row)|(order|selection|stop|row).*(collapsed|expanded)|selectionOrder|expandedOrder|collapsedOrder' \
  'focus|reconcil|hiding.*row|row.*disappear|collaps.*select|select.*collaps' \
  'finished.?row|finish.*(open|action|stop|join|capture)|(open|action|stop|join|capture).*(finish)|finishedRow' \
  'resolver|resolve|hit.?rout|routing|todayCardAction|compat|unchanged'; do
  behaviour_test_ok "$re" || behaviour_selection_ok=0
done
say_leg "$behaviour_selection_ok" "named selection, focus, finished-row and routing tests pass in both gates"

# The band draws the disclosure and its accessibility model from these labels.
labels_ok=1
landed_path "$OVERVIEW" || labels_ok=0
landed_path "$GROUP" || labels_ok=0
if [ "$labels_ok" = 1 ]; then
  landed_has "$OVERVIEW" 'Finished (' || landed_has "$GROUP" 'Finished (' || labels_ok=0
  landed_has "$OVERVIEW" 'Finished, ' || landed_has "$GROUP" 'Finished, ' || labels_ok=0
  landed_has "$OVERVIEW" 'Show finished meetings' || landed_has "$GROUP" 'Show finished meetings' || labels_ok=0
  landed_has "$OVERVIEW" 'Hide finished meetings' || landed_has "$GROUP" 'Hide finished meetings' || labels_ok=0
  landed_has "$OVERVIEW" 'earlier in the meetings list below' || landed_has "$GROUP" 'earlier in the meetings list below' || labels_ok=0
  landed_hasre "$OVERVIEW" 'collapsed' || landed_hasre "$GROUP" 'collapsed' || labels_ok=0
  landed_hasre "$OVERVIEW" 'expanded' || landed_hasre "$GROUP" 'expanded' || labels_ok=0
  landed_has "$OVERVIEW" 'accessibilityValue' || labels_ok=0
  landed_has "$OVERVIEW" 'accessibilityHint' || labels_ok=0
fi
say_leg "$labels_ok" "disclosure view and accessibility labels"

# The manual pass must record the keyboard and VoiceOver evidence with
# invented data, including the zero-upcoming and many-finished days.
MANUAL="$MANUAL_COPY"
manual_ok=1
[ -n "$MANUAL" ] && [ -s "$MANUAL" ] || manual_ok=0
if [ "$manual_ok" = 1 ]; then
  grep -qi 'voiceover' "$MANUAL" || manual_ok=0
  grep -qi 'keyboard' "$MANUAL" || manual_ok=0
  grep -Eqi 'invented|disposable' "$MANUAL" || manual_ok=0
  grep -q 'Nothing today yet' "$MANUAL" || manual_ok=0
  grep -q 'Finished' "$MANUAL" || manual_ok=0
  grep -Eqi 'zero|no upcoming|only.finished' "$MANUAL" || manual_ok=0
  grep -Eqi 'many|more than five|overflow' "$MANUAL" || manual_ok=0
  grep -Eqi 'Command-T|Command T' "$MANUAL" || manual_ok=0
  grep -q 'Return' "$MANUAL" || manual_ok=0
  grep -q 'Space' "$MANUAL" || manual_ok=0
  grep -qi 'focus' "$MANUAL" || manual_ok=0
fi
say_leg "$manual_ok" "manual keyboard and VoiceOver record"

# The five fixture pages must still be named in the landed render suite so a
# later run regenerates them.
SHOTS="02e-meetings-today-finished 02f-meetings-today-finished-expanded 02g-meetings-today-finished-only 02h-meetings-today-finished-many 02i-meetings-today-finished-narrow"
CHANGED_SHOTS="01-meetings-list 01d-meetings-narrow 02-meetings-today 02c-meetings-today-folder 02d-meetings-today-capture-mode"
fixture_named_ok=1
landed_path "$RENDER_TESTS" || fixture_named_ok=0
if [ "$fixture_named_ok" = 1 ]; then
  [ -n "$(landed_show "$RENDER_TESTS")" ] || fixture_named_ok=0
  if landed_em_dash "$RENDER_TESTS"; then fixture_named_ok=0; fi
  for s in $SHOTS; do
    landed_has "$RENDER_TESTS" "\"$s\"" || fixture_named_ok=0
  done
fi
say_leg "$fixture_named_ok" "five fixture render pages named in the landed render suite"

# Render evidence is the PNG blob at the landed commit, never a prose note or
# a local render folder. Each page must decode as a non-blank picture, and every
# existing Today page this change redraws must differ from its original blob.
render_png_ok=1
if ! python3 - "$LANDED" "$BASELINE_COMMIT" "$SHOTS" "$CHANGED_SHOTS" "$tmp_dir" >/dev/null 2>&1 <<'PY'
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageStat

landed, baseline, new_raw, changed_raw, tmp_root = sys.argv[1:6]
new_names = new_raw.split()
changed_names = changed_raw.split()
VARIANCE_FLOOR = 20.0


def git(*args):
    result = subprocess.run(["git", *args], capture_output=True)
    return result.returncode, result.stdout


def tree(ref):
    code, data = git("ls-tree", "-r", "--name-only", ref)
    return data.decode("utf-8", "replace").splitlines() if code == 0 else []


def asset_for(paths, name):
    suffix = f"/{name}.png"
    candidates = [p for p in paths if p.endswith(suffix)]
    if not candidates:
        return None
    for path in candidates:
        if "/screens/dark/" in path:
            return path
    return candidates[0]


def show_to_file(ref, path, out_path):
    with out_path.open("wb") as handle:
        result = subprocess.run(
            ["git", "show", f"{ref}:{path}"],
            stdout=handle,
            stderr=subprocess.DEVNULL,
        )
    return result.returncode == 0


def variance(path):
    with Image.open(path) as image:
        if image.format != "PNG":
            raise ValueError("not a png")
        return ImageStat.Stat(image.convert("L")).var[0]


landed_tree = tree(landed)
baseline_tree = tree(baseline)
tmp = Path(tmp_root)


def resolve(ref, paths, name, tag):
    path = asset_for(paths, name)
    if not path:
        return None
    out_path = tmp / f"{tag}-{name}.png"
    if not show_to_file(ref, path, out_path):
        return None
    if not out_path.is_file() or out_path.stat().st_size == 0:
        return None
    return out_path


for name in new_names:
    image_path = resolve(landed, landed_tree, name, "landed")
    if image_path is None:
        sys.exit(1)
    try:
        value = variance(image_path)
    except Exception:
        sys.exit(1)
    if value < VARIANCE_FLOOR:
        sys.exit(1)

for name in changed_names:
    image_path = resolve(landed, landed_tree, name, "landed")
    if image_path is None:
        sys.exit(1)
    try:
        value = variance(image_path)
    except Exception:
        sys.exit(1)
    if value < VARIANCE_FLOOR:
        sys.exit(1)
    base_path = resolve(baseline, baseline_tree, name, "baseline")
    if base_path is None:
        sys.exit(1)
    if image_path.read_bytes() == base_path.read_bytes():
        sys.exit(1)

sys.exit(0)
PY
then
  render_png_ok=0
fi
say_leg "$render_png_ok" "new and changed Today render pages are non-blank PNGs at the landed commit"

# The render log, index, contact sheet and inline screenshot set checks must
# agree on the five pages, read from the landed tree where tracked.
RENDER_LOG="$RENDER_LOG_COPY"
render_index_ok=1
if [ -n "$RENDER_LOG" ] && [ -s "$RENDER_LOG" ]; then
  grep -Eq 'wrote [0-9]+ pictures' "$RENDER_LOG" || render_index_ok=0
  grep -q 'Suite "Screenshot reference renders" passed' "$RENDER_LOG" || render_index_ok=0
else
  # This landing carries the committed re-render set rather than a scratch
  # render log, so require the landed render output and set metadata instead.
  landed_has "$RENDER_TESTS" 'SCREENSHOT-RENDER wrote' || render_index_ok=0
  landed_hasre "$INDEX" 'holds [0-9]+ screen states' || render_index_ok=0
  landed_hasre "$SHEET" '[0-9]+ screen pictures, [0-9]+ component pictures, [0-9]+ in all' || render_index_ok=0
fi
landed_path "$INDEX" || render_index_ok=0
landed_path "$SHEET" || render_index_ok=0
for s in $SHOTS; do
  landed_has "$INDEX" "dark/$s.png" || render_index_ok=0
  landed_has "$SHEET" "dark/$s.png" || render_index_ok=0
done
# Check the rendered screenshot set inline so verification never depends on
# untracked scratch tooling. Pillow lives in the user site, so no -I flag.
if [ "$render_index_ok" = 1 ]; then
  rtmp="$(mktemp -d 2>/dev/null || true)"
  if [ -n "$rtmp" ] && git archive "$LANDED" "$APP/assets/screenshots" 2>/dev/null | tar -x -C "$rtmp" 2>/dev/null; then
    python3 - "$rtmp/$APP/assets/screenshots" >/dev/null 2>&1 <<'PY' || render_index_ok=0
import re
import sys
from pathlib import Path

from PIL import Image, ImageStat

VARIANCE_FLOOR = 20.0  # luminance variance below this reads as a flat, blank picture


def png_luma_variance(path: Path) -> float:
    """Luminance variance of the picture, from Pillow's grayscale statistics."""
    with Image.open(path) as image:
        return ImageStat.Stat(image.convert("L")).var[0]


root = Path(sys.argv[1])
pngs = {p.relative_to(root).as_posix() for p in root.rglob("*.png")}
screen_pngs = {p for p in pngs if p.startswith("screens/")}
component_pngs = {p for p in pngs if p.startswith("components/")}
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
meta_ok = False
for sheet in sorted(root.rglob("contact-sheet.html")):
    sheet_text = sheet.read_text()
    meta = re.search(r"(\d+) screen pictures, (\d+) component pictures, (\d+) in all", sheet_text)
    if meta and tuple(int(value) for value in meta.groups()) == (
        len(screen_pngs),
        len(component_pngs),
        len(pngs),
    ):
        meta_ok = True
    for src in re.findall(r'<img src="([^"]+)"', sheet_text):
        sheet_count += 1
        rel = (sheet.parent / src).resolve().relative_to(root.resolve()).as_posix()
        if rel not in pngs:
            sheet_missing.append(src)
screen_index = root / "screens" / "index.md"
index_states_ok = False
if screen_index.is_file():
    state_meta = re.search(r"holds (\d+) screen states", screen_index.read_text())
    if state_meta and int(state_meta.group(1)) == len(screen_pngs):
        index_states_ok = True
blank = []
for rel in sorted(pngs):
    variance = png_luma_variance(root / rel)
    if variance < VARIANCE_FLOOR:
        blank.append(f"{rel} variance={variance:.1f}")
ok = (
    not missing
    and not unlinked
    and not sheet_missing
    and not blank
    and sheet_count == len(pngs)
    and meta_ok
    and index_states_ok
)
sys.exit(0 if ok else 1)
PY
  else
    render_index_ok=0
  fi
  [ -n "$rtmp" ] && rm -rf "$rtmp"
fi
say_leg "$render_index_ok" "render log, index, sheet and screenshot set"

# Every changed existing Today page must have a named reason in the review,
# or in the landed render suite and index when no scratch review was copied.
REVIEW="$REVIEW_COPY"
review_ok=1
if [ -n "$REVIEW" ] && [ -s "$REVIEW" ]; then
  grep -Eqi 'change|changed|reason' "$REVIEW" || review_ok=0
  for s in $CHANGED_SHOTS; do
    grep -Fq "$s" "$REVIEW" || review_ok=0
  done
else
  landed_path "$RENDER_TESTS" || review_ok=0
  landed_path "$INDEX" || review_ok=0
  for s in $CHANGED_SHOTS; do
    landed_show "$RENDER_TESTS" | awk -v s="\"$s\"" '
      index($0, s) && tolower($0) ~ /finished|fold/ { ok = 1 }
      END { exit ok ? 0 : 1 }
    ' || review_ok=0
    landed_show "$INDEX" | awk -v s="| $s |" '
      index($0, s) && tolower($0) ~ /finished|fold/ { ok = 1 }
      END { exit ok ? 0 : 1 }
    ' || review_ok=0
  done
fi
say_leg "$review_ok" "changed Today render reasons"

# Every build or gate log must carry one head sha that is the landed commit or
# an ancestor with no change between them in this item's own changed paths.
BUILD_LOG="$BUILD_COPY"
GATE1="$GATE1_COPY"
GATE2="$GATE2_COPY"
if [ -n "$BUILD_LOG" ] && [ -n "$GATE1" ] && [ -n "$GATE2" ] \
  && log_sha_bound "$BUILD_LOG" && log_sha_bound "$GATE1" && log_sha_bound "$GATE2"; then
  say OK "build and gate logs carry a head sha bound to the landed commit"
else
  say FAIL "build or gate log lacks a head sha bound to the landed commit"
fi

# The release build's proof line carries the full verification suffix.
build_ok=0
if [ -n "$BUILD_LOG" ] && [ -s "$BUILD_LOG" ] \
  && grep -Eq '^ok    [^:]+: signature, com\.muesli\.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$BUILD_LOG"; then
  build_ok=1
fi
say_leg "$build_ok" "build ok line in scratch/build.log"

# Both gate logs must pass on the same head with the same totals at or above
# the recorded baseline, zero failures and every required or added suite green.
gate_ok=1
gate_log_ok() {
  local log="$1"
  [ -s "$log" ] || return 1
  tail -n 1 "$log" 2>/dev/null | grep -Eq '^gate exit=0 seconds=[0-9]+$' || return 1
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" 2>/dev/null || return 1
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed' "$log" 2>/dev/null; then return 1; fi
  if grep -Eq 'Suite "[^"]+" failed' "$log" 2>/dev/null; then return 1; fi
  return 0
}
gate_log_ok "$GATE1" || gate_ok=0
gate_log_ok "$GATE2" || gate_ok=0

line1="$(grep -E 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$GATE1" 2>/dev/null | tail -n 1)"
line2="$(grep -E 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$GATE2" 2>/dev/null | tail -n 1)"
t1=""; s1=""; t2=""; s2=""
if [[ "$line1" =~ with\ ([0-9]+)\ tests\ in\ ([0-9]+)\ suites ]]; then
  t1="${BASH_REMATCH[1]}"
  s1="${BASH_REMATCH[2]}"
fi
if [[ "$line2" =~ with\ ([0-9]+)\ tests\ in\ ([0-9]+)\ suites ]]; then
  t2="${BASH_REMATCH[1]}"
  s2="${BASH_REMATCH[2]}"
fi
if [ -z "$t1" ] || [ -z "$s1" ] || [ -z "$t2" ] || [ -z "$s2" ]; then
  gate_ok=0
fi
if [ -n "$t1" ] && [ -n "$s1" ] && { [ "$t1" != "$t2" ] || [ "$s1" != "$s2" ]; }; then
  gate_ok=0
fi

BASE="$BASELINE_COPY"
GATE_BASE="$BASE"
if [ -z "$GATE_BASE" ] || [ ! -s "$GATE_BASE" ]; then
  # This clone records the baseline gate counts in the packet records rather
  # than a scratch baseline file.
  rec_base="$tmp_dir/baseline-records.txt"
  : > "$rec_base"
  for rec in "$W/implementation-summary.md" "$W/tasks.md" "$W/spec.md"; do
    landed_show "$rec" >> "$rec_base" 2>/dev/null || true
  done
  if [ -s "$rec_base" ]; then
    GATE_BASE="$rec_base"
  fi
fi
baseline_t=""; baseline_s=""
if [ -n "$GATE_BASE" ] && [ -s "$GATE_BASE" ]; then
  bline="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites' "$GATE_BASE" 2>/dev/null | tail -n 1)"
  if [ -n "$bline" ]; then
    baseline_t="$(printf '%s\n' "$bline" | sed -n 's/.*with \([0-9][0-9]*\) tests.*/\1/p')"
    baseline_s="$(printf '%s\n' "$bline" | sed -n 's/.*in \([0-9][0-9]*\) suites.*/\1/p')"
  fi
  if [ -z "$baseline_t" ]; then
    baseline_t="$(grep -Eio 'tests?[A-Za-z_]*[[:space:]]*[=:][[:space:]]*[0-9]+' "$GATE_BASE" 2>/dev/null | grep -Eo '[0-9]+' | head -n 1)"
    [ -n "$baseline_t" ] || baseline_t="$(grep -Eio '[0-9]+[[:space:]]+tests?' "$GATE_BASE" 2>/dev/null | grep -Eo '[0-9]+' | head -n 1)"
  fi
  if [ -z "$baseline_s" ]; then
    baseline_s="$(grep -Eio 'suites?[A-Za-z_]*[[:space:]]*[=:][[:space:]]*[0-9]+' "$GATE_BASE" 2>/dev/null | grep -Eo '[0-9]+' | head -n 1)"
    [ -n "$baseline_s" ] || baseline_s="$(grep -Eio '[0-9]+[[:space:]]+suites?' "$GATE_BASE" 2>/dev/null | grep -Eo '[0-9]+' | head -n 1)"
  fi
fi
if [ -z "$baseline_t" ] || [ -z "$baseline_s" ]; then
  gate_ok=0
fi
if [ "$gate_ok" -eq 1 ]; then
  case "$t1$s1$baseline_t$baseline_s" in
    *[!0-9]*) gate_ok=0 ;;
  esac
fi
if [ "$gate_ok" -eq 1 ]; then
  if [ "$t1" -lt "$baseline_t" ] || [ "$s1" -lt "$baseline_s" ]; then
    gate_ok=0
  fi
fi

landed_suites="$(git grep -h -E '@Suite\(' "$LANDED" -- "$TEST_ROOT" 2>/dev/null | sed -n 's/.*@Suite("\([^"]*\)".*/\1/p' | sort -u)"
parent_suites="$(git grep -h -E '@Suite\(' "$PACKET_PARENT" -- "$TEST_ROOT" 2>/dev/null | sed -n 's/.*@Suite("\([^"]*\)".*/\1/p' | sort -u)"
if [ -z "$parent_suites" ]; then
  parent_suites="$(git grep -h -E '@Suite\(' "$PACKET_PARENT" -- "muesli-app/native/muesli-native/tests" 2>/dev/null | sed -n 's/.*@Suite("\([^"]*\)".*/\1/p' | sort -u)"
fi
for suite in "Today overview" "Muesli list selection"; do
  git grep -q -F "@Suite(\"$suite\"" "$LANDED" -- "$TEST_ROOT" 2>/dev/null || gate_ok=0
  grep -Fq "Suite \"$suite\" passed" "$GATE1" 2>/dev/null || gate_ok=0
  grep -Fq "Suite \"$suite\" passed" "$GATE2" 2>/dev/null || gate_ok=0
done
# The render suite is off in the normal gate and runs only with the render env
# flag, so it must exist at the landed tree and either pass or carry its
# documented skip line in both gate logs.
git grep -q -F '@Suite("Screenshot reference renders"' "$LANDED" -- "$TEST_ROOT" 2>/dev/null || gate_ok=0
if ! { grep -Fq 'Suite "Screenshot reference renders" passed' "$GATE1" 2>/dev/null \
  && grep -Fq 'Suite "Screenshot reference renders" passed' "$GATE2" 2>/dev/null; }; then
  grep -Fq 'Suite "Screenshot reference renders" skipped: "Set MUESLI_SCREENSHOT_RENDER=1 to draw the reference"' "$GATE1" 2>/dev/null || gate_ok=0
  grep -Fq 'Suite "Screenshot reference renders" skipped: "Set MUESLI_SCREENSHOT_RENDER=1 to draw the reference"' "$GATE2" 2>/dev/null || gate_ok=0
fi
if [ -n "$landed_suites" ]; then
  while IFS= read -r suite; do
    [ -n "$suite" ] || continue
    if ! grep -Fxq -- "$suite" <<< "$parent_suites"; then
      git grep -q -F "@Suite(\"$suite\"" "$LANDED" -- "$TEST_ROOT" 2>/dev/null || gate_ok=0
      grep -Fq "Suite \"$suite\" passed" "$GATE1" 2>/dev/null || gate_ok=0
      grep -Fq "Suite \"$suite\" passed" "$GATE2" 2>/dev/null || gate_ok=0
    fi
  done <<< "$landed_suites"
fi
say_leg "$gate_ok" "two passing gate logs with matching totals, baseline and suites"

# Run the three checkers on an extract of the landed tree and compare their
# counts to the bound baseline; a local checker log cannot stand in for them.
checkers_ok=1
if [ -z "$BASE" ] || [ ! -s "$BASE" ] || ! grep -Eq 'wrote [0-9]+ pictures' "$BASE"; then
  # This clone drops the scratch baseline file, so rebuild the recorded
  # baseline from the Batch D binding commit that ran the baseline gates.
  fallback_base="$tmp_dir/baseline-fallback.txt"
  base_extract="$tmp_dir/baseline-app"
  fallback_ok=1
  rm -rf "$base_extract"
  mkdir -p "$base_extract" || fallback_ok=0
  if [ "$fallback_ok" = 1 ]; then
    if ! git cat-file -e '8fcfe2c^{commit}' 2>/dev/null \
      || ! git archive '8fcfe2c' -- "$APP" 2>/dev/null | tar -x -C "$base_extract" 2>/dev/null; then
      fallback_ok=0
    fi
  fi
  if [ "$fallback_ok" = 1 ]; then
    bapp="$base_extract/$APP"
    bcat="$(python3 -I "$bapp/fork/conversion/check_catalog_anchors.py" --catalog "$bapp/feature-catalog" --root "$bapp" --features "$bapp/fork/features.tsv" 2>/dev/null | tail -n 1 || true)"
    bplay="$(python3 -I "$bapp/fork/conversion/check_playbook_scenarios.py" --playbook "$bapp/manual-testing-playbook" --catalog "$bapp/feature-catalog" 2>/dev/null | tail -n 1 || true)"
    bconv_src="$(python3 -I "$bapp/fork/conversion/convention_check.py" "$bapp/muesli-native/sources" 2>/dev/null | tail -n 1 || true)"
    bconv_tests="$(python3 -I "$bapp/fork/conversion/convention_check.py" "$bapp/muesli-native/tests" 2>/dev/null | tail -n 1 || true)"
    bpics="$(find "$bapp/assets/screenshots" -name '*.png' 2>/dev/null | wc -l | tr -d ' ')"
    if [ -n "$bcat" ] && [ -n "$bplay" ] && [ -n "$bconv_src" ] && [ -n "$bconv_tests" ] && [ "${bpics:-0}" -gt 0 ]; then
      {
        printf 'wrote %s pictures\n' "$bpics"
        printf 'catalog %s\n' "$bcat"
        printf 'playbook %s\n' "$bplay"
        printf 'convention sources: %s\n' "$bconv_src"
        printf 'convention tests: %s\n' "$bconv_tests"
      } > "$fallback_base"
      BASE="$fallback_base"
    else
      fallback_ok=0
    fi
  fi
  rm -rf "$base_extract"
  if [ "$fallback_ok" != 1 ] || [ -z "$BASE" ] || [ ! -s "$BASE" ] \
    || ! grep -Eq 'wrote [0-9]+ pictures' "$BASE"; then
    checkers_ok=0
  fi
fi
check_dir="$tmp_dir/landed-app"
if [ "$checkers_ok" = 1 ]; then
  rm -rf "$check_dir"
  mkdir -p "$check_dir" || checkers_ok=0
fi
if [ "$checkers_ok" = 1 ]; then
  if ! git archive "$LANDED" -- "$APP" 2>/dev/null | tar -x -C "$check_dir" 2>/dev/null; then
    checkers_ok=0
  fi
fi
cat_out=""
play_out=""
conv_src_out=""
conv_tests_out=""
if [ "$checkers_ok" = 1 ]; then
  app_dir="$check_dir/$APP"
  conv_dir="$app_dir/fork/conversion"
  if [ ! -f "$conv_dir/check_catalog_anchors.py" ] \
    || [ ! -f "$conv_dir/check_playbook_scenarios.py" ] \
    || [ ! -f "$conv_dir/convention_check.py" ] \
    || [ ! -d "$app_dir/feature-catalog" ] \
    || [ ! -d "$app_dir/manual-testing-playbook" ] \
    || [ ! -d "$app_dir/muesli-native/sources" ] \
    || [ ! -d "$app_dir/muesli-native/tests" ]; then
    checkers_ok=0
  fi
fi
if [ "$checkers_ok" = 1 ]; then
  cat_args=(--catalog "$app_dir/feature-catalog" --root "$app_dir")
  if [ -f "$app_dir/fork/features.tsv" ]; then
    cat_args+=(--features "$app_dir/fork/features.tsv")
  fi
  cat_out="$(python3 -I "$conv_dir/check_catalog_anchors.py" "${cat_args[@]}" 2>/dev/null | tail -n 1 || true)"
  play_out="$(python3 -I "$conv_dir/check_playbook_scenarios.py" --playbook "$app_dir/manual-testing-playbook" --catalog "$app_dir/feature-catalog" 2>/dev/null | tail -n 1 || true)"
  conv_src_out="$(python3 -I "$conv_dir/convention_check.py" "$app_dir/muesli-native/sources" 2>/dev/null | tail -n 1 || true)"
  conv_tests_out="$(python3 -I "$conv_dir/convention_check.py" "$app_dir/muesli-native/tests" 2>/dev/null | tail -n 1 || true)"
fi
if [ "$checkers_ok" = 1 ]; then
  if ! python3 - "$BASE" "$cat_out" "$play_out" "$conv_src_out" "$conv_tests_out" <<'PY'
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
    text = open(baseline_path, encoding="utf-8", errors="replace").read()
except OSError:
    sys.exit(1)
lines = text.splitlines()
if not re.search(r"wrote \d+ pictures", text):
    sys.exit(1)
if not re.search(r"anchor", text, re.I):
    sys.exit(1)
if not re.search(r"playbook|scenario", text, re.I):
    sys.exit(1)
if not re.search(r"convention|sk[-_ ]?code", text, re.I):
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
    if catalog_actual["violations"] > item[1]["violations"]:
        sys.exit(1)
    if catalog_actual["entries"] < item[1]["entries"]:
        sys.exit(1)
    if catalog_actual["anchors"] < item[1]["anchors"]:
        sys.exit(1)
else:
    labeled = find_labeled(r"catalog|anchor")
    if labeled is None or catalog_actual["violations"] > labeled[1]:
        sys.exit(1)
    used.add(labeled[0])

item = find_full(("scenarios", "entries", "violations"), r"playbook|scenario")
if item is not None:
    used.add(item[0])
    if playbook_actual["violations"] > item[1]["violations"]:
        sys.exit(1)
    if playbook_actual["scenarios"] < item[1]["scenarios"]:
        sys.exit(1)
    if playbook_actual["entries"] < item[1]["entries"]:
        sys.exit(1)
else:
    labeled = find_labeled(r"playbook|scenario")
    if labeled is None or playbook_actual["violations"] > labeled[1]:
        sys.exit(1)
    used.add(labeled[0])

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
    if conv_src > conv_nums[0] or conv_tests > 0:
        sys.exit(1)
else:
    if conv_src > conv_nums[0] or conv_tests > conv_nums[1]:
        sys.exit(1)
sys.exit(0)
PY
  then
    checkers_ok=0
  fi
fi
rm -rf "$check_dir"
say_leg "$checkers_ok" "baseline and landed checker counts agree"

# The catalog, keyboard catalog and playbook must describe the finished
# collapse and upcoming priority, with no em dash or email in packet docs.
TODAY_DOC="$APP/feature-catalog/meetings-library/today-overview.md"
KEYBOARD_DOC="$APP/feature-catalog/meetings-library/meetings-list-keyboard.md"
PLAYBOOK="$APP/manual-testing-playbook/meetings-library/today-overview.md"
docs_ok=1
while IFS= read -r f; do
  [ -n "$f" ] || continue
  if landed_em_dash "$f" || landed_email "$f"; then docs_ok=0; fi
done < <(git ls-tree -r --name-only "$LANDED" -- "$W" 2>/dev/null | grep '\.md$' || true)
for f in "$TODAY_DOC" "$KEYBOARD_DOC" "$PLAYBOOK"; do
  landed_path "$f" || docs_ok=0
  if landed_em_dash "$f" || landed_email "$f"; then docs_ok=0; fi
done
if [ "$docs_ok" = 1 ] \
  && landed_has "$TODAY_DOC" 'today-finished-group.swift' \
  && landed_hasre "$TODAY_DOC" 'finished' \
  && landed_hasre "$TODAY_DOC" 'disclosure|collaps|fold' \
  && landed_hasre "$TODAY_DOC" 'upcoming|coming up' \
  && landed_hasre "$KEYBOARD_DOC" 'finished' \
  && landed_hasre "$KEYBOARD_DOC" 'disclosure' \
  && landed_hasre "$KEYBOARD_DOC" 'expand' \
  && landed_hasre "$KEYBOARD_DOC" 'next meeting|next-meeting|Command-T' \
  && landed_has "$PLAYBOOK" 'MUE-268' \
  && landed_hasre "$PLAYBOOK" 'finished' \
  && landed_hasre "$PLAYBOOK" 'collaps|expand|disclosure' \
  && landed_hasre "$PLAYBOOK" 'only.finished|zero|no upcoming' \
  && landed_hasre "$PLAYBOOK" 'many|more than five|seven|overflow' \
  && landed_hasre "$PLAYBOOK" 'Command-T|Command T'; then
  docs_ok=1
else
  docs_ok=0
fi
say_leg "$docs_ok" "catalog, keyboard and playbook docs"

# One new pending changelog file must name the finished collapse and the
# upcoming priority.
changelog_ok=0
while IFS= read -r f; do
  [ -n "$f" ] || continue
  base="$(basename "$f")"
  case "$base" in
    README.md|v0.1.0.0.md) continue ;;
  esac
  content="$(git show "$LANDED:$f" 2>/dev/null || true)"
  if printf '%s\n' "$content" | grep -qi 'finished' \
    && printf '%s\n' "$content" | grep -Eqi 'collaps|fold|disclosure' \
    && printf '%s\n' "$content" | grep -Eqi 'upcoming|coming up' \
    && ! printf '%s\n' "$content" | LC_ALL=C grep -E $'\xe2\x80\x94' >/dev/null 2>&1; then
    changelog_ok=1
    break
  fi
done < <(git ls-tree -r --name-only "$LANDED" -- "$APP/changelog" 2>/dev/null | grep '\.md$' | sort)
say_leg "$changelog_ok" "pending changelog line"

# Acceptance rows must be closed with an allowed status and every task ticked.
AC_FILE="$W/acceptance-criteria.md"
TASKS_FILE="$W/tasks.md"
ac_text="$(landed_show "$AC_FILE")"
tasks_text="$(landed_show "$TASKS_FILE")"
acceptance_ok=0
if [ -n "$ac_text" ] && grep -q '^| AC-' <<< "$ac_text" \
  && awk -F'|' '
    /^\| AC-/ {
      gsub(/^[ \t]+|[ \t]+$/, "", $6)
      if ($6 != "Met" && $6 != "Waived" && $6 != "Superseded") bad = 1
    }
    END { exit bad }
  ' <<< "$ac_text" \
  && [ -n "$tasks_text" ] \
  && grep -q '^- \[x\]' <<< "$tasks_text" \
  && ! grep -q '^- \[ \]' <<< "$tasks_text"; then
  acceptance_ok=1
fi
say_leg "$acceptance_ok" "acceptance rows closed and tasks ticked"

# The closing alignment outcomes and the hidden install (or its recorded
# deferral for a live recording) must be in the implementation summary.
SUMMARY="$W/implementation-summary.md"
summary_text="$(landed_show "$SUMMARY")"
summary_ok=0
if [ -n "$summary_text" ] \
  && grep -q 'P0' <<< "$summary_text" \
  && grep -q 'P1' <<< "$summary_text" \
  && grep -Eqi 'fixed|recorded|resolved|none|no findings|no P0|no P1|P0[^0-9]{0,6}0|P1[^0-9]{0,6}0' <<< "$summary_text" \
  && { { grep -Eq 'open -g -j|installed hidden|hidden install' <<< "$summary_text" \
        && grep -Eqi 'muesli-cli|nothing recording|no[- ]recording|not recording' <<< "$summary_text"; } \
       || { grep -Eqi 'defer' <<< "$summary_text" && grep -Eqi 'recording|live' <<< "$summary_text"; }; }; then
  summary_ok=1
fi
say_leg "$summary_ok" "alignment outcomes and hidden install"

exit "$fail"
