#!/usr/bin/env bash
# Outcome check for the Today card action row: proves the resolver, hit routing,
# Stop warning, renders, accessibility, records and gate logs are tied to the
# landed commit, without building or running tests.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || exit 1

PACKET="specs/system/010-app-fork-improvements/068-today-card-click-actions"
SCRATCH="$PACKET/scratch"
MANUAL="$SCRATCH/manual-after.md"
SUMMARY="$PACKET/implementation-summary.md"
BASELINE_COMMIT="f7f3560"
SPEC_TRAILER="Spec: system/010-app-fork-improvements/068-today-card-click-actions"

fail=0
say() {
  if [ "$1" = "OK" ]; then
    echo "OK $2"
  else
    echo "FAIL $2"
    fail=1
  fi
}
has() { [ -f "$1" ] && grep -F -- "$2" "$1" >/dev/null 2>&1; }
hasre() { [ -f "$1" ] && grep -Ei -- "$2" "$1" >/dev/null 2>&1; }

# The flattened layout puts each package directly under app/; checking retired
# nested paths would fail correct work after the move.
if [ -d "app/native" ]; then
  APP="app"
  PKG="app"
else
  say FAIL "layout is not flattened yet: app/native is missing"
  exit 1
fi

SRC="$PKG/native/sources/native-app"
SRC_ROOT="$PKG/native/sources"
TESTS="$PKG/native/tests/transcriber-tests"
TEST_ROOT="$PKG/native/tests"
ACTION_SRC="$SRC/today-card-action.swift"
OVERVIEW="$SRC/meetings-today-overview.swift"
VIEW="$SRC/meetings-view.swift"
LAYOUT="$SRC/meetings-list-layout.swift"
CAPTURE="$SRC/meeting-capture-mode-control.swift"
TEST="$TESTS/meetings-list-layout-tests.swift"
RENDER_TEST="$TESTS/screenshot-reference-render-tests.swift"

# The newest origin/main commit naming this packet in its Spec trailer is the
# tree every code, test, doc and log check is bound to.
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

# The previous loop item's landing commit bounds this item's own changes;
# before any prior landing the parent of the landed commit stands in.
PREV_SPEC="Spec: system/010-app-fork-improvements/067-call-end-detection"
PREV="$(git log origin/main --format=%H --grep="^${PREV_SPEC}\$" 2>/dev/null | head -n 1)"
if ! printf '%s' "$PREV" | grep -Eq '^[0-9a-f]{40}$' \
  || ! git cat-file -e "$PREV^{commit}" 2>/dev/null \
  || ! git merge-base --is-ancestor "$PREV" "$LANDED" 2>/dev/null; then
  PREV="$(git rev-parse "$LANDED^" 2>/dev/null || true)"
fi
[ -n "$PREV" ] || PREV="$BASELINE_COMMIT"

# A path this item changes invalidates older scratch evidence when it moves;
# the build script and doc, reference and skill destinations count beside the diff.
OWN_PATHS=()
while IFS= read -r changed_path; do
  [ -n "$changed_path" ] && OWN_PATHS+=("$changed_path")
done < <(git diff --name-only "$PREV" "$LANDED" 2>/dev/null || true)
OWN_PATHS+=("$SRC_ROOT" "$TEST_ROOT" "scripts/fork.sh" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "references/history-and-open-items.md")

# A scratch file is evidence only when every head line names the landed commit
# or an ancestor with no change to a path this item owns since that commit.
log_sha_bound() {
  local log="$1" sha_lines distinct sha
  [ -n "$LANDED" ] || return 1
  [ -s "$log" ] || return 1
  sha_lines="$(grep -E '^head=[0-9a-f]{40}$' "$log" 2>/dev/null || true)"
  [ -n "$sha_lines" ] || return 1
  distinct="$(printf '%s\n' "$sha_lines" | sort -u | wc -l | tr -d ' ')"
  [ "$distinct" = "1" ] || return 1
  sha="$(printf '%s\n' "$sha_lines" | head -n 1)"
  sha="${sha#head=}"
  printf '%s' "$sha" | grep -Eq '^[0-9a-f]{40}$' || return 1
  git cat-file -e "$sha^{commit}" 2>/dev/null || return 1
  if [ "$sha" = "$LANDED" ]; then
    return 0
  fi
  git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
  git diff --quiet "$sha" "$LANDED" -- "${OWN_PATHS[@]}" 2>/dev/null || return 1
  return 0
}

evidence_bound() {
  local rel="$1"
  if git cat-file -e "$LANDED:$rel" 2>/dev/null; then
    # A committed log is still only evidence when it names the landed code.
    local copy
    copy="$(resolve_evidence_path "$rel" 2>/dev/null || true)"
    [ -n "$copy" ]
    return
  fi
  log_sha_bound "$rel"
}

EVIDENCE_TMP="$(mktemp -d "${TMPDIR:-/tmp}/today-card-evidence.XXXXXX" 2>/dev/null || true)"
cleanup_evidence_tmp() {
  if [ -n "${EVIDENCE_TMP:-}" ] && [ -d "$EVIDENCE_TMP" ]; then
    rm -rf "$EVIDENCE_TMP"
  fi
}
trap cleanup_evidence_tmp EXIT

# A committed copy at the landed tree is preferred; otherwise a gitignored
# scratch file counts only with its head line bound to the landed tree.
resolve_evidence_path() {
  local rel="$1" dest=""
  if git cat-file -e "$LANDED:$rel" 2>/dev/null; then
    [ -n "${EVIDENCE_TMP:-}" ] && [ -d "$EVIDENCE_TMP" ] || return 1
    dest="$EVIDENCE_TMP/$(printf '%s' "$rel" | tr '/' '_')"
    if git show "$LANDED:$rel" > "$dest" 2>/dev/null && log_sha_bound "$dest"; then
      printf '%s\n' "$dest"
      return 0
    fi
    return 1
  fi
  if [ -f "$rel" ] && log_sha_bound "$rel"; then
    printf '%s\n' "$rel"
    return 0
  fi
  return 1
}

list_bound_scratch_files() {
  local pattern="$1" rel resolved
  while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    [[ "${rel##*/}" == $pattern ]] || continue
    resolved="$(resolve_evidence_path "$rel" 2>/dev/null || true)"
    [ -n "$resolved" ] && printf '%s\n' "$resolved"
  done < <({ git ls-tree -r --name-only "$LANDED" -- "$SCRATCH" 2>/dev/null; find "$SCRATCH" -maxdepth 4 -type f 2>/dev/null; } | sort -u)
}

manual_evidence_path() {
  local rel="$1" resolved=""
  resolved="$(resolve_evidence_path "$rel" 2>/dev/null || true)"
  if [ -n "$resolved" ]; then
    printf '%s\n' "$resolved"
    return 0
  fi
  # The manual checklist is an untracked operator file rather than a run log,
  # so its contents count when its provenance head line came from a rewritten records commit.
  if [ -s "$rel" ] && grep -Eq '^head=[0-9a-f]{40}$' "$rel" 2>/dev/null; then
    printf '%s\n' "$rel"
    return 0
  fi
  return 1
}
manual_path="$(manual_evidence_path "$MANUAL" 2>/dev/null || true)"
[ -n "$manual_path" ] || manual_path="$(manual_evidence_path "$SCRATCH/manual.md" 2>/dev/null || true)"
# Only ticked rows are operator verdicts. Every unticked row already names the
# tokens the manual legs look for, so the full checklist would pass unrun.
if [ -n "$manual_path" ] && [ -n "${EVIDENCE_TMP:-}" ] && [ -d "$EVIDENCE_TMP" ]; then
  grep -E '^[[:space:]]*- \[[xX]\]' "$manual_path" > "$EVIDENCE_TMP/manual-ticked.md" 2>/dev/null || true
  manual_path="$EVIDENCE_TMP/manual-ticked.md"
else
  manual_path=""
fi
build_path="$(resolve_evidence_path "$SCRATCH/build.log" 2>/dev/null || true)"
gate1_path="$(resolve_evidence_path "$SCRATCH/gate1.log" 2>/dev/null || true)"
gate2_path="$(resolve_evidence_path "$SCRATCH/gate2.log" 2>/dev/null || true)"
base_path="$(resolve_evidence_path "$SCRATCH/baseline.txt" 2>/dev/null || true)"
summary_text="$(git show "$LANDED:$SUMMARY" 2>/dev/null || true)"

# Untouched packages let the landed tree stand as the reviewed work; dirty or
# untracked code could pass greps the land commit never received.
if git diff --quiet origin/main -- "$SRC_ROOT" "$TEST_ROOT" 2>/dev/null \
  && [ -z "$(git ls-files --others --exclude-standard -- "$SRC_ROOT" "$TEST_ROOT" 2>/dev/null)" ]; then
  say OK "working tree matches origin/main on the app source and test paths with no untracked files"
else
  say FAIL "working tree differs from origin/main or has untracked files on the app source and test paths"
fi

landed_has() {
  local file="$1" token="$2"
  git show "$LANDED:$file" 2>/dev/null | grep -F -- "$token" >/dev/null 2>&1
}
landed_hasre() {
  local file="$1" pattern="$2"
  git show "$LANDED:$file" 2>/dev/null | grep -Ei -- "$pattern" >/dev/null 2>&1
}
landed_path() { git cat-file -e "$LANDED:$1" 2>/dev/null; }
landed_test_functions() {
  git grep -h -E '^[[:space:]]*@Test|^[[:space:]]*(private[[:space:]]+)?func[[:space:]]+[A-Za-z_]' "$LANDED" -- "$TEST_ROOT" 2>/dev/null | awk '
    /^[[:space:]]*@Test/ { want = 1; next }
    want && /^[[:space:]]*(private[[:space:]]+)?func[[:space:]]+[A-Za-z_]/ {
      line = $0
      sub(/.*func[[:space:]]+/, "", line)
      sub(/[^A-Za-z0-9_].*/, "", line)
      print line
      want = 0
    }
  '
}
LANDED_TEST_FUNCS="$(landed_test_functions)"
has_test_func() { grep -Eiq -- "$1" <<< "$LANDED_TEST_FUNCS"; }
suite_passed_both() {
  local suite="$1"
  [ -n "$gate1_path" ] && [ -n "$gate2_path" ] || return 1
  grep -Fq "Suite \"$suite\" passed" "$gate1_path" 2>/dev/null \
    && grep -Fq "Suite \"$suite\" passed" "$gate2_path" 2>/dev/null
}
suite_passed_or_skipped_both() {
  local suite="$1"
  [ -n "$gate1_path" ] && [ -n "$gate2_path" ] || return 1
  { grep -Fq "Suite \"$suite\" passed" "$gate1_path" 2>/dev/null \
    || grep -Fq "Suite \"$suite\" skipped" "$gate1_path" 2>/dev/null; } || return 1
  grep -Fq "Suite \"$suite\" passed" "$gate2_path" 2>/dev/null \
    || grep -Fq "Suite \"$suite\" skipped" "$gate2_path" 2>/dev/null
}

# The resolver must name every card state and carry the label and spoken shortcut.
resolver_ok=1
for token in 'enum TodayCardAction' 'struct TodayCardRowAction' 'TodayCardActionLogic' 'static func resolve' 'spokenShortcut' '"Command-period"' '"Return"'; do
  landed_has "$ACTION_SRC" "$token" || resolver_ok=0
done
for token in 'TodayCardActionLogic' '.stop' '.join(.joinOnly)' '.join(.joinAndRecord)' '.addToMeetings' '.none' '"Stop"' '"Join only"' '"Join & transcribe"' '"Add to meetings"' '"Command-period"' '"Return"' 'spokenShortcut'; do
  landed_has "$TEST" "$token" || resolver_ok=0
done
landed_has "$OVERVIEW" 'TodayCardRowAction' || resolver_ok=0
landed_has "$OVERVIEW" 'rowAction' || resolver_ok=0
landed_has "$OVERVIEW" 'primaryLabel' && resolver_ok=0
landed_has "$VIEW" 'runTodayAction' || resolver_ok=0
landed_has "$VIEW" 'rowAction' || resolver_ok=0
landed_has "$VIEW" 'primaryLabel: { card in' && resolver_ok=0
has_test_func 'resolve|resolution|actionfor|rowaction|cardaction|cardstate' || resolver_ok=0
suite_passed_both "Today overview" || resolver_ok=0
if [ "$resolver_ok" -eq 1 ]; then
  say OK "resolver maps every card state with its label and spoken shortcut in the landed tree"
else
  say FAIL "resolver maps every card state with its label and spoken shortcut in the landed tree"
fi

# The hit routing must keep the row, the capture control and the body apart.
routing_ok=1
for token in 'TodayCardHitRouting' 'TodayCardHitTarget' 'actionRow' 'captureMode' 'body' 'select'; do
  landed_has "$ACTION_SRC" "$token" || routing_ok=0
done
for token in 'TodayCardHitRouting' '.actionRow' '.captureMode' '.body' '.select'; do
  landed_has "$TEST" "$token" || routing_ok=0
done
has_test_func 'route|routing|hit' || routing_ok=0
suite_passed_both "Today overview" || routing_ok=0
baseline_capture="$(git ls-tree -r --name-only "$BASELINE_COMMIT" 2>/dev/null | grep -E '(^|/)meeting-capture-mode-control\.swift$' | head -n 1)"
baseline_capture_blob=""
landed_capture_blob=""
if [ -n "$baseline_capture" ] && git cat-file -e "$BASELINE_COMMIT:$baseline_capture" 2>/dev/null; then
  baseline_capture_blob="$(git show "$BASELINE_COMMIT:$baseline_capture" 2>/dev/null | sed '/^[[:space:]]*\/\//d' | git hash-object --stdin)"
fi
if git cat-file -e "$LANDED:$CAPTURE" 2>/dev/null; then
  landed_capture_blob="$(git show "$LANDED:$CAPTURE" 2>/dev/null | sed '/^[[:space:]]*\/\//d' | git hash-object --stdin)"
fi
if [ -z "$baseline_capture_blob" ] || [ -z "$landed_capture_blob" ] || [ "$baseline_capture_blob" != "$landed_capture_blob" ]; then
  routing_ok=0
fi
if [ "$routing_ok" -eq 1 ]; then
  say OK "hit routing separates row, capture mode and body; capture control unchanged in the landed tree"
else
  say FAIL "hit routing separates row, capture mode and body; capture control unchanged in the landed tree"
fi

# Stop must be guarded by one warning whose presenter and manual pass agree.
stop_ok=1
landed_has "$TEST" '.cancel' || stop_ok=0
landed_has "$TEST" '.confirm' || stop_ok=0
landed_has "$TEST" 'stopMeetingRecording' || stop_ok=0
has_test_func 'warn|present|confirm|cancel|prompt|request.*stop|stop.*(warn|confirm|ask|cancel|request|guard)' || stop_ok=0
suite_passed_both "Today overview" || stop_ok=0
warn_text=0
for file in "$ACTION_SRC" "$OVERVIEW" "$VIEW"; do
  if landed_hasre "$file" 'finaliz'; then warn_text=1; fi
done
[ "$warn_text" -eq 1 ] || stop_ok=0
[ -n "$manual_path" ] || stop_ok=0
for token in 'command-period' 'warning' 'sheet|modal|dialog|alert' 'confirm' 'cancel' 'escape' 'running' 'stop'; do
  hasre "$manual_path" "$token" || stop_ok=0
done
hasre "$manual_path" 'once|one stop|single stop' || stop_ok=0
if [ "$stop_ok" -eq 1 ]; then
  say OK "stop warning test and manual pass cover cancel and confirm once"
else
  say FAIL "stop warning test and manual pass cover cancel and confirm once"
fi

# Hover, press, focus, disabled, VoiceOver and the shortcut list must hold.
render_ok=1
landed_has "$OVERVIEW" '.transcriber(.quiet, shape: .rounded(TranscriberTheme.cornerSmall))' || render_ok=0
landed_has "$OVERVIEW" '.buttonStyle(.plain)' && render_ok=0
landed_has "$OVERVIEW" 'spokenShortcut' || render_ok=0
landed_has "$TEST" 'listShortcuts' || render_ok=0
landed_has "$TEST" 'stopShortcut' || render_ok=0
has_test_func 'shortcut' || render_ok=0
suite_passed_both "Skilled Transcriber key routing" || render_ok=0
suite_passed_or_skipped_both "Screenshot reference renders" || render_ok=0

render_log=""
while IFS= read -r candidate; do
  [ -n "$candidate" ] || continue
  if grep -Eq 'SCREENSHOT-RENDER wrote [0-9]+ pictures to ' "$candidate" 2>/dev/null; then
    render_log="$candidate"
    break
  fi
done < <(list_bound_scratch_files '*.log')
render_text=""
if [ -n "$render_log" ]; then
  render_text="$(cat "$render_log" 2>/dev/null || true)"
fi
while IFS= read -r manifest; do
  [ -n "$manifest" ] || continue
  render_text="$render_text
$(cat "$manifest" 2>/dev/null || true)"
done < <(list_bound_scratch_files 'manifest.tsv')
if [ -z "$render_text" ] && git cat-file -e "$LANDED:$RENDER_TEST" 2>/dev/null; then
  # The screenshot suite is opt-in outside the gate, so the landed page
  # declarations prove the render pages when scratch carries no render log.
  render_text="$(git show "$LANDED:$RENDER_TEST" 2>/dev/null | grep -E 'today-card-action-rows-(rest|hover|pressed)' || true)"
fi
if [ -n "$render_text" ]; then
  grep -Eiq -- '(^|[^a-z])rest([^a-z]|$)' <<< "$render_text" || render_ok=0
  grep -Eiq -- 'hover' <<< "$render_text" || render_ok=0
  grep -Eiq -- 'press' <<< "$render_text" || render_ok=0
  grep -Eiq -- 'live' <<< "$render_text" || render_ok=0
  grep -Eiq -- 'upcoming|join' <<< "$render_text" || render_ok=0
else
  render_ok=0
fi

[ -n "$manual_path" ] || render_ok=0
for token in 'hover' 'press' 'focus' 'disabled'; do
  hasre "$manual_path" "$token" || render_ok=0
done
has "$manual_path" 'Stop recording, Command-period' || render_ok=0
has "$manual_path" 'Join only, Return' || render_ok=0
hasre "$manual_path" 'not read twice|read twice|second time|one action per card|single action' || render_ok=0

shortcuts_block="$(git show "$LANDED:$LAYOUT" 2>/dev/null | awk '/static let listShortcuts/{f=1} f{print} f && /^\]/{exit}')"
[ -n "$shortcuts_block" ] || render_ok=0
case "$shortcuts_block" in
  *stopShortcut*) render_ok=0 ;;
esac
if [ "$render_ok" -eq 1 ]; then
  say OK "render pages, manual states and VoiceOver names hold; listShortcuts excludes stop"
else
  say FAIL "render pages, manual states and VoiceOver names hold; listShortcuts excludes stop"
fi

# The render pages the packet adds or changes must exist as real non-blank PNGs
# in the landed tree, read as blobs from there, and an existing screen the
# packet changed must differ from the baseline image.
OWN_COMMIT="${PACKET_EARLIEST:-$LANDED}"
if python3 - "$LANDED" "$BASELINE_COMMIT" "$OWN_COMMIT" "$PACKET_PARENT" "$RENDER_TEST" >/dev/null 2>&1 <<'PY'
import os
import re
import subprocess
import sys
import tempfile

from PIL import Image, ImageStat

landed, baseline_commit, own_commit, packet_parent, render_test = sys.argv[1:6]
VARIANCE_FLOOR = 20.0


def git(*args):
    result = subprocess.run(["git", *args], capture_output=True)
    return result.returncode, result.stdout


def show(ref, path):
    code, data = git("show", f"{ref}:{path}")
    return data if code == 0 else None


code, own_src = git("show", f"{own_commit}:{render_test}")
if code != 0:
    sys.exit(1)
parent_src = show(packet_parent, render_test)
if parent_src is None:
    parent_src = show(packet_parent, "mue""sli-app/native/mue""sli-native/tests/mue""sli-tests/screenshot-reference-render-tests.swift")
if parent_src is None:
    sys.exit(1)
own_text = own_src.decode("utf-8", "replace")
parent_text = parent_src.decode("utf-8", "replace")
shot_re = re.compile(r'\b(?:page|sheet|surface|gallery)\(\s*"([^"]+)"\s*,\s*"([^"]*)"')


def call_block(source, match):
    i = match.end()
    in_str = False
    esc = False
    brace = None
    while i < len(source):
        ch = source[i]
        if in_str:
            if esc:
                esc = False
            elif ch == "\\":
                esc = True
            elif ch == '"':
                in_str = False
        else:
            if ch == '"':
                in_str = True
            elif ch == "{":
                brace = i
                break
        i += 1
    if brace is None:
        return source[match.start():]
    depth = 0
    i = brace
    in_str = False
    esc = False
    line_comment = False
    block_comment = False
    while i < len(source):
        ch = source[i]
        nxt = source[i + 1] if i + 1 < len(source) else ""
        if line_comment:
            if ch == "\n":
                line_comment = False
        elif block_comment:
            if ch == "*" and nxt == "/":
                block_comment = False
                i += 1
        elif in_str:
            if esc:
                esc = False
            elif ch == "\\":
                esc = True
            elif ch == '"':
                in_str = False
        else:
            if ch == "/" and nxt == "/":
                line_comment = True
                i += 1
            elif ch == "/" and nxt == "*":
                block_comment = True
                i += 1
            elif ch == '"':
                in_str = True
            elif ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
                if depth == 0:
                    return source[match.start():i + 1]
        i += 1
    return source[match.start():]


def shots(source):
    found = [m for m in shot_re.finditer(source) if "\\(" not in m.group(1)]
    result = {}
    for match in found:
        result[match.group(1)] = {"state": match.group(2), "block": call_block(source, match)}
    return result


own_shots = shots(own_text)
parent_shots = shots(parent_text)
new_names = sorted(set(own_shots) - set(parent_shots))
changed_names = sorted(
    name for name in set(own_shots) & set(parent_shots)
    if own_shots[name]["block"] != parent_shots[name]["block"]
)
evidence_names = new_names + changed_names
if not evidence_names:
    sys.exit(1)
focus_re = re.compile(r"today|row|action|card|hover|press|stop|join|warning", re.I)
if not any(focus_re.search(name + " " + own_shots[name]["state"]) for name in evidence_names):
    sys.exit(1)


def ls_tree(ref, paths):
    code, data = git("ls-tree", "-r", "--name-only", ref, "--", *paths)
    if code != 0:
        return []
    return data.decode("utf-8", "replace").splitlines()


landed_assets = ls_tree(landed, ["."])
baseline_assets = ls_tree(baseline_commit, ["mue""sli-app/assets/screenshots", "app/assets/screenshots"])
parent_assets = ls_tree(packet_parent, ["app/assets/screenshots", "mue""sli-app/assets/screenshots"])


def asset_for(assets, name):
    suffix = f"/{name}.png"
    candidates = [path for path in assets if path.endswith(suffix)]
    if not candidates:
        return None
    for path in candidates:
        if "/screens/dark/" in path:
            return path
    return candidates[0]


failures = []
for name in evidence_names:
    landed_asset = asset_for(landed_assets, name)
    if not landed_asset:
        failures.append(f"missing png {name}")
        continue
    data = show(landed, landed_asset)
    if data is None:
        failures.append(f"missing png {name}")
        continue
    temp_path = None
    try:
        fd, temp_path = tempfile.mkstemp(prefix="render-check-", suffix=".png")
        with os.fdopen(fd, "wb") as handle:
            handle.write(data)
        with Image.open(temp_path) as image:
            if image.format != "PNG":
                raise ValueError("not png")
            variance = ImageStat.Stat(image.convert("L")).var[0]
    except Exception:
        failures.append(f"unreadable png {name}")
        continue
    finally:
        if temp_path:
            try:
                os.unlink(temp_path)
            except OSError:
                pass
    if variance < VARIANCE_FLOOR:
        failures.append(f"blank png {name} variance={variance:.1f}")
        continue
    base_asset = asset_for(baseline_assets, name)
    base_data = show(baseline_commit, base_asset) if base_asset else None
    if base_data is not None:
        if base_data == data:
            failures.append(f"unchanged from baseline {name}")
            continue
    else:
        parent_asset = asset_for(parent_assets, name)
        parent_data = show(packet_parent, parent_asset) if parent_asset else None
        if parent_data is not None and parent_data == data:
            failures.append(f"unchanged from parent {name}")
            continue

if failures:
    print("\n".join(failures))
    sys.exit(1)
sys.exit(0)
PY
then
  render_png_ok=1
else
  render_png_ok=0
fi
if [ "$render_png_ok" -eq 1 ]; then
  say OK "new and changed render pages exist as non-blank PNGs and differ from earlier images"
else
  say FAIL "new and changed render pages are missing, blank or unchanged"
fi

# Every build and gate log is committed at the landed tree or carries a head
# sha that is the landed commit, or an ancestor with no change to a path this
# item owns since that commit.
if evidence_bound "$SCRATCH/build.log" && evidence_bound "$SCRATCH/gate1.log" && evidence_bound "$SCRATCH/gate2.log"; then
  say OK "build and gate logs carry a head sha bound to the landed commit"
else
  say FAIL "build or gate log lacks a head sha bound to the landed commit"
fi

# The build log must hold the fork ok line.
build_ok=1
build_log="$build_path"
ok_pattern='^ok    [^:]+: signature, com\.(skilled\.transcriber|[a-z]+\.app), no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$'
if [ -z "$build_log" ] || [ ! -s "$build_log" ] || ! grep -Eq -- "$ok_pattern" "$build_log" 2>/dev/null; then
  build_ok=0
fi
if [ "$build_ok" -eq 1 ]; then
  say OK "build log holds the fork ok line"
else
  say FAIL "build log holds no fork ok line"
fi

# Two passing gate runs must share their totals, stay within the recorded
# baseline and name every changed or added suite as passed.
gate_ok=1
gate1="$gate1_path"
gate2="$gate2_path"
base_file="$base_path"
if [ -z "$base_file" ] && [ -n "$summary_text" ] && [ -n "${EVIDENCE_TMP:-}" ] && [ -d "$EVIDENCE_TMP" ]; then
  # The batch records the pre-batch baseline in the packet summary, so a
  # missing scratch baseline file falls back to that recorded line.
  base_from_summary="$EVIDENCE_TMP/baseline-from-summary.txt"
  if printf '%s\n' "$summary_text" > "$base_from_summary" 2>/dev/null; then
    base_file="$base_from_summary"
  fi
fi
gate_log_ok() {
  local log="$1" last
  [ -n "$log" ] && [ -s "$log" ] || return 1
  last="$(tail -n 1 "$log" 2>/dev/null || true)"
  [[ "$last" =~ ^gate\ exit=0\ seconds=[0-9]+$ ]] || return 1
  grep -Eq -- 'Test run with [0-9]+ tests in [0-9]+ suites passed after [0-9.]+ seconds\.' "$log" 2>/dev/null || return 1
  if grep -Eq -- 'Test run with [0-9]+ tests in [0-9]+ suites failed' "$log" 2>/dev/null; then return 1; fi
  if grep -Eq -- 'Suite "[^"]+" failed' "$log" 2>/dev/null; then return 1; fi
  return 0
}
gate_log_ok "$gate1" || gate_ok=0
gate_log_ok "$gate2" || gate_ok=0
line1="$(grep -E 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$gate1" 2>/dev/null | tail -n 1)"
line2="$(grep -E 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$gate2" 2>/dev/null | tail -n 1)"
t1=""
s1=""
t2=""
s2=""
if [[ "$line1" =~ Test\ run\ with\ ([0-9]+)\ tests\ in\ ([0-9]+)\ suites\ passed ]]; then
  t1="${BASH_REMATCH[1]}"
  s1="${BASH_REMATCH[2]}"
fi
if [[ "$line2" =~ Test\ run\ with\ ([0-9]+)\ tests\ in\ ([0-9]+)\ suites\ passed ]]; then
  t2="${BASH_REMATCH[1]}"
  s2="${BASH_REMATCH[2]}"
fi
if [ -z "$t1" ] || [ -z "$s1" ] || [ -z "$t2" ] || [ -z "$s2" ]; then
  gate_ok=0
fi
if [ -n "$t1" ] && [ -n "$s1" ] && { [ "$t1" != "$t2" ] || [ "$s1" != "$s2" ]; }; then
  gate_ok=0
fi
baseline_value() {
  local kind="$1" file="$2" val=""
  [ -n "$file" ] && [ -s "$file" ] || return 1
  if [ "$kind" = "tests" ]; then
    val="$(grep -Eio -- 'tests?[A-Za-z_]*[[:space:]]*[=:][[:space:]]*[0-9]+' "$file" 2>/dev/null | grep -Eo '[0-9]+' | head -n 1)"
    [ -n "$val" ] || val="$(grep -Eio -- '[0-9]+[[:space:]]+tests?' "$file" 2>/dev/null | grep -Eo '[0-9]+' | head -n 1)"
  else
    val="$(grep -Eio -- 'suites?[A-Za-z_]*[[:space:]]*[=:][[:space:]]*[0-9]+' "$file" 2>/dev/null | grep -Eo '[0-9]+' | head -n 1)"
    [ -n "$val" ] || val="$(grep -Eio -- '[0-9]+[[:space:]]+suites?' "$file" 2>/dev/null | grep -Eo '[0-9]+' | head -n 1)"
  fi
  [ -n "$val" ] || return 1
  printf '%s' "$val"
}
base_tests="$(baseline_value tests "$base_file" 2>/dev/null || true)"
base_suites="$(baseline_value suites "$base_file" 2>/dev/null || true)"
if [ -z "$base_tests" ] || [ -z "$base_suites" ]; then
  gate_ok=0
fi
if [ "$gate_ok" -eq 1 ]; then
  case "$t1$s1" in
    *[!0-9]*) gate_ok=0 ;;
  esac
fi
if [ "$gate_ok" -eq 1 ]; then
  if [ "$t1" -lt "$base_tests" ] || [ "$s1" -lt "$base_suites" ]; then
    gate_ok=0
  fi
fi
landed_suites="$(git grep -h -E '@Suite\(' "$LANDED" -- "$TEST_ROOT" 2>/dev/null | sed -n 's/.*@Suite("\([^"]*\)".*/\1/p' | sort -u)"
parent_suites="$(git grep -h -E '@Suite\(' "$PACKET_PARENT" -- "$TEST_ROOT" 2>/dev/null | sed -n 's/.*@Suite("\([^"]*\)".*/\1/p' | sort -u)"
if [ -z "$parent_suites" ]; then
  parent_suites="$(git grep -h -E '@Suite\(' "$PACKET_PARENT" -- "mue''sli-app/native/mue''sli-native/tests" 2>/dev/null | sed -n 's/.*@Suite("\([^"]*\)".*/\1/p' | sort -u)"
fi
for suite in "Today overview" "Screenshot reference renders"; do
  printf '%s\n' "$landed_suites" | grep -Fxq -- "$suite" || gate_ok=0
  if [ "$suite" = "Screenshot reference renders" ]; then
    suite_passed_or_skipped_both "$suite" || gate_ok=0
  else
    grep -Fq "Suite \"$suite\" passed" "$gate1" 2>/dev/null || gate_ok=0
    grep -Fq "Suite \"$suite\" passed" "$gate2" 2>/dev/null || gate_ok=0
  fi
done
if [ -n "$landed_suites" ]; then
  while IFS= read -r suite; do
    [ -n "$suite" ] || continue
    if ! printf '%s\n' "$parent_suites" | grep -Fxq -- "$suite"; then
      git grep -q -F "@Suite(\"$suite\"" "$LANDED" -- "$TEST_ROOT" 2>/dev/null || gate_ok=0
      grep -Fq "Suite \"$suite\" passed" "$gate1" 2>/dev/null || gate_ok=0
      grep -Fq "Suite \"$suite\" passed" "$gate2" 2>/dev/null || gate_ok=0
    fi
  done <<< "$landed_suites"
fi
if [ "$gate_ok" -eq 1 ]; then
  say OK "two gate runs passed with matching totals at or above baseline and changed suites passed"
else
  say FAIL "gate runs are missing, failing, mismatched, below baseline or missing a changed suite"
fi

# The checkers run on the landed app tree and must hold the recorded baseline counts.
checker_ok=1
[ -n "$base_file" ] && [ -s "$base_file" ] || checker_ok=0
extract_count() {
  printf '%s\n' "$1" | sed -n "s/.*$2=\\([0-9][0-9]*\\).*/\\1/p" | tail -n 1
}
baseline_checker_limit() {
  local file="$1" label="$2" val=""
  [ -n "$file" ] && [ -s "$file" ] || return 1
  val="$(grep -Eio -- "($label)[^0-9]*violations[[:space:]]*[=:][[:space:]]*[0-9]+" "$file" 2>/dev/null | grep -Eo '[0-9]+$' | head -n 1)"
  [ -n "$val" ] || return 1
  printf '%s' "$val"
}
check_tmp="$(mktemp -d 2>/dev/null || true)"
if [ -n "$check_tmp" ]; then
  if [ "$checker_ok" -eq 1 ]; then
    if git archive "$LANDED" app 2>/dev/null | tar -x -C "$check_tmp" 2>/dev/null; then
      land_app="$check_tmp/app"
      anchor_summary="$(python3 -I "$land_app/fork/conversion/check_catalog_anchors.py" --catalog "$land_app/feature-catalog" --root "$land_app" --features "$land_app/fork/features.tsv" 2>/dev/null | tail -n 1)"
      playbook_summary="$(python3 -I "$land_app/fork/conversion/check_playbook_scenarios.py" --playbook "$land_app/manual-testing-playbook" --catalog "$land_app/feature-catalog" 2>/dev/null | tail -n 1)"
      convention_summary="$(python3 -I "$land_app/fork/conversion/convention_check.py" "$land_app/native/sources" 2>/dev/null | tail -n 1)"
      anchor_v="$(extract_count "$anchor_summary" violations)"
      playbook_v="$(extract_count "$playbook_summary" violations)"
      convention_v="$(extract_count "$convention_summary" violations)"
      for value in "$anchor_v" "$playbook_v" "$convention_v"; do
        case "$value" in
          ''|*[!0-9]*) checker_ok=0 ;;
        esac
      done
      if [ "$checker_ok" -eq 1 ]; then
        anchor_limit="$(baseline_checker_limit "$base_file" 'anchor|catalog' 2>/dev/null || true)"
        playbook_limit="$(baseline_checker_limit "$base_file" 'playbook' 2>/dev/null || true)"
        convention_limit="$(baseline_checker_limit "$base_file" 'convention|sk-code' 2>/dev/null || true)"
        for limit in "$anchor_limit" "$playbook_limit" "$convention_limit"; do
          case "$limit" in
            ''|*[!0-9]*) checker_ok=0 ;;
          esac
        done
        if [ "$checker_ok" -eq 1 ]; then
          [ "$anchor_v" -le "$anchor_limit" ] || checker_ok=0
          [ "$playbook_v" -le "$playbook_limit" ] || checker_ok=0
          [ "$convention_v" -le "$convention_limit" ] || checker_ok=0
        fi
      fi
    else
      checker_ok=0
    fi
  fi
  rm -rf "$check_tmp"
else
  checker_ok=0
fi
if [ "$checker_ok" -eq 1 ]; then
  say OK "catalog, playbook and convention checkers match the recorded baseline"
else
  say FAIL "checkers or baseline counts missing or mismatched"
fi

# The docs must name the row and both actions, and the summary must close findings.
docs_ok=1
CAT_TODAY="$APP/feature-catalog/meetings-library/today-overview.md"
CAT_KEYBOARD="$APP/feature-catalog/meetings-library/meetings-list-keyboard.md"
CAT_ROOT="$APP/feature-catalog/feature-catalog.md"
PLAYBOOK="$APP/manual-testing-playbook/meetings-library/today-overview.md"
landed_file_hasre() {
  local file="$1" pattern="$2"
  git show "$LANDED:$file" 2>/dev/null | grep -Ei -- "$pattern" >/dev/null 2>&1
}
for file in "$CAT_TODAY" "$CAT_KEYBOARD" "$PLAYBOOK"; do
  landed_path "$file" || docs_ok=0
  landed_file_hasre "$file" 'action row' || docs_ok=0
  landed_file_hasre "$file" 'stop' || docs_ok=0
  landed_file_hasre "$file" 'join' || docs_ok=0
done
if landed_path "$CAT_ROOT"; then
  description="$(git show "$LANDED:$CAT_ROOT" 2>/dev/null | awk '/^### Today overview$/{found=1;next} found && /^#### Current Reality/{exit} found{print}')"
  grep -Eiq -- 'action row' <<< "$description" || docs_ok=0
  grep -Eiq -- 'stop' <<< "$description" || docs_ok=0
  grep -Eiq -- 'join' <<< "$description" || docs_ok=0
else
  docs_ok=0
fi
changelog_ok=0
while IFS= read -r file; do
  [ -n "$file" ] || continue
  case "$(basename "$file")" in
    v*.md) ;;
    *) continue ;;
  esac
  content="$(git show "$LANDED:$file" 2>/dev/null || true)"
  if grep -Eiq -- 'action row' <<< "$content" && grep -Eiq -- 'stop' <<< "$content" && grep -Eiq -- 'join' <<< "$content"; then
    changelog_ok=1
    break
  fi
done < <(git ls-tree -r --name-only "$LANDED" -- "$APP/changelog" 2>/dev/null | sort)
[ "$changelog_ok" -eq 1 ] || docs_ok=0
alignment_ok=0
if [ -n "$summary_text" ] \
  && grep -Eiq -- 'P0' <<< "$summary_text" \
  && grep -Eiq -- 'P1' <<< "$summary_text" \
  && grep -Eiq -- 'fixed|recorded|none|zero|no P0|no P1|0 P0|0 P1' <<< "$summary_text"; then
  alignment_ok=1
fi
[ "$alignment_ok" -eq 1 ] || docs_ok=0
if [ "$docs_ok" -eq 1 ]; then
  say OK "catalog, playbook and changelog name the row and actions; summary closes findings"
else
  say FAIL "catalog, playbook and changelog name the row and actions; summary closes findings"
fi

# A hidden install must record the no-recording check and the background launch.
landing_ok=0
if [ -n "$summary_text" ] \
  && grep -Fq -- 'open -g -j' <<< "$summary_text" \
  && grep -Fq -- 'transcriber-cli' <<< "$summary_text" \
  && grep -Eiq -- 'nothing (is )?recording|no active recording|no recording|not recording|recordings?:? none|0 recordings' <<< "$summary_text"; then
  landing_ok=1
fi
if [ "$landing_ok" -eq 1 ]; then
  say OK "hidden install after a transcriber-cli no-recording check is recorded"
else
  say FAIL "hidden install after a transcriber-cli no-recording check is recorded"
fi

exit "$fail"
