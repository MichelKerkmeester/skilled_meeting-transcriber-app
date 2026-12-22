#!/usr/bin/env bash
# Item completion check for the component library and search highlight packet.
# Code, test, design-system and doc legs read the committed tree, and every build, gate and
# render log must carry a full head=<sha> bound to the packet code. Read-only and fast: no
# builds, no test suites, no gate runs and no network. Manual and VoiceOver rows are the only
# allowed FAILs.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }

fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; }
report() { if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi }

APP="app"
SRC="$APP/native/sources/native-app"
CORE="$APP/native/sources/transcriber-core"
TESTS="$APP/native/tests/transcriber-tests"
DS="$APP/design-system"
PKT="specs/system/010-app-fork-improvements/115-design-review-wave/011-component-library-and-search-highlight"
SCRATCH="$PKT/scratch"
CODE_PATHS=("$SRC" "$CORE" "$TESTS" "$APP/native/Package.swift" "scripts/app.sh" "scripts/gate-config.sh" "$APP/design-system" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md" "$APP/maintenance/features.tsv")
BASE_SHA=""
if [ -f "$SCRATCH/base-sha" ]; then BASE_SHA="$(tr -d '[:space:]' < "$SCRATCH/base-sha")"; fi
[ -n "$BASE_SHA" ] || BASE_SHA="bb70798c3de00e3d59e82845189a2fadf3da975f"
MIN_TESTS=3182
TRAILER="Spec: system/010-app-fork-improvements/115-design-review-wave/011-component-library-and-search-highlight"
CHECK_SET="specs/system/010-app-fork-improvements/112-merged-meetings-browser/scripts/check_set.py"
HL="$SRC/design-system/molecules/search-highlight.swift"

HEAD_SHA="$(git rev-parse HEAD 2>/dev/null || true)"

# 1. Branch commits carry the child Spec trailer and a body.
leg_commits=1
[ -n "$HEAD_SHA" ] || leg_commits=0
if [ "$leg_commits" = 1 ]; then
  count="$(git log --format=%B "$BASE_SHA..HEAD" 2>/dev/null | grep -c "^${TRAILER}$" || true)"
  [ "${count:-0}" -ge 1 ] || leg_commits=0
  total="$(git rev-list --count "$BASE_SHA..HEAD" 2>/dev/null || echo 0)"
  [ "$total" = "$count" ] || leg_commits=0
  while IFS= read -r sha; do
    [ -n "$sha" ] || continue
    body="$(git log --format=%B -n 1 "$sha" 2>/dev/null | sed '/^Spec: /d' | sed '/^$/d')"
    lines="$(printf '%s\n' "$body" | grep -c . || true)"
    [ "${lines:-0}" -ge 2 ] || leg_commits=0
  done < <(git rev-list "$BASE_SHA..HEAD" 2>/dev/null)
fi
report "$leg_commits" "branch carries at least 1 commit with a body and the child Spec trailer"

# Log binding: a log head=<full sha> is bound when it is HEAD or an ancestor with no code diff to HEAD.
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
sha_bound() {
  local sha="$1"
  [ -n "$sha" ] && [ -n "$HEAD_SHA" ] || return 1
  [[ "$sha" =~ ^[0-9a-f]{40}$ ]] || return 1
  git cat-file -e "${sha}^{commit}" 2>/dev/null || return 1
  if [ "$sha" = "$HEAD_SHA" ]; then return 0; fi
  git merge-base --is-ancestor "$sha" "$HEAD_SHA" 2>/dev/null || return 1
  git diff --quiet "$sha" "$HEAD_SHA" -- "${CODE_PATHS[@]}" 2>/dev/null
}
log_binds() {
  local sha; sha="$(log_head_sha "$1" || true)"
  [ -n "$sha" ] || return 1
  sha_bound "$sha"
}

# 2. Build log: ok line, build exit 0 and a bound head.
leg_build=1
BUILD_LOG="$SCRATCH/build.log"
log_binds "$BUILD_LOG" || leg_build=0
grep -Eq '^ok[[:space:]]+[^:]+: signature, com\.(skilled\.transcriber|[a-z]+\.app), no update feed, LocalVQE, (fork|maintenance) settings, (fork|maintenance) markers, Shortcuts metadata$' "$BUILD_LOG" 2>/dev/null || leg_build=0
grep -q '^build exit=0$' "$BUILD_LOG" 2>/dev/null || leg_build=0
report "$leg_build" "build log holds the fork ok line and build exit 0 under a head bound to the code"

# 3. Two passing gate runs at or above 3182 tests.
leg_gate=1
for n in 1 2; do
  g="$SCRATCH/gate$n.log"
  log_binds "$g" || leg_gate=0
  tail -n 1 "$g" 2>/dev/null | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg_gate=0
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null || leg_gate=0
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed|recorded an issue|with [1-9][0-9]* failures?' "$g" 2>/dev/null; then leg_gate=0; fi
  tests="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null | tail -n 1 | awk '{print $4}')"
  [ -n "$tests" ] && [ "$tests" -ge "$MIN_TESTS" ] 2>/dev/null || leg_gate=0
  grep -q '^DESIGN-SYSTEM-MANIFEST parity: 0 finding(s)' "$g" 2>/dev/null || leg_gate=0
  grep -q '^DESIGN-SYSTEM-MANIFEST unlisted: 0 finding(s)' "$g" 2>/dev/null || leg_gate=0
  grep -q 'Suite "Skilled Transcriber search highlight" passed' "$g" 2>/dev/null || leg_gate=0
  grep -q 'Suite "Design system manifest" passed' "$g" 2>/dev/null || leg_gate=0
  grep -q 'Suite "Design token export" passed' "$g" 2>/dev/null || leg_gate=0
done
c1="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate1.log" 2>/dev/null | tail -n 1)"
c2="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate2.log" 2>/dev/null | tail -n 1)"
[ -n "$c1" ] && [ "$c1" = "$c2" ] || leg_gate=0
report "$leg_gate" "two bound gate runs passed with zero failures at or above 3182 tests and equal counts, with zero manifest parity and unlisted findings"

# 4. Shared search highlight component, token, tests and retired names.
leg_tests=1
[ -s "$HL" ] || leg_tests=0
if [ -s "$HL" ]; then
  grep -Eq 'struct TranscriberSearchHighlight|enum TranscriberSearchHighlight' "$HL" || leg_tests=0
  for term in 'func terms(in ' 'func ranges(in ' 'func attributed(' 'func highlighted('; do
    grep -Fq "$term" "$HL" || leg_tests=0
  done
fi
grep -Eq 'static (var|let) searchHighlight' "$SRC/design-system/tokens/theme.swift" || leg_tests=0
if grep -RqsE 'searchMatchOpacity|Mue''sliTheme\.searchMatch\b|static var searchMatch\b' "$SRC" "$TESTS"; then leg_tests=0; fi
grep -Fq 'TranscriberSearchHighlight' "$SRC/design-system/molecules/list-row.swift" || leg_tests=0
grep -Fq 'enum TranscriberMatchCount' "$SRC/design-system/molecules/search-bar.swift" || leg_tests=0
grep -Fq 'restingText' "$SRC/design-system/atoms/field-style.swift" || leg_tests=0
grep -Fq 'restingText' "$SRC/design-system/organisms/editable-table.swift" || leg_tests=0
grep -Fq 'TranscriberMatchCount.accessory' "$SRC/activity-list-layout.swift" || leg_tests=0
filters="$(awk '/^GATE_TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/gate-config.sh)"
grep -qx 'TranscriberSearchHighlightTests' <<< "$filters" || leg_tests=0
grep -qx 'SearchExcerptHighlightTests' <<< "$filters" && leg_tests=0
[ -s "$TESTS/search-highlight-tests.swift" ] || leg_tests=0
[ -e "$TESTS/search-excerpt-highlight-tests.swift" ] && leg_tests=0
if [ -s "$TESTS/search-highlight-tests.swift" ]; then
  for term in 'TranscriberSearchHighlight' '@Suite("Skilled Transcriber search highlight")' 'struct TranscriberSearchHighlightTests' 'textPrimary' 'searchHighlight' '1 match' 'matches'; do
    grep -Fq "$term" "$TESTS/search-highlight-tests.swift" || leg_tests=0
  done
fi
report "$leg_tests" "the shared TranscriberSearchHighlight, the searchHighlight role, the one match count style and their tests exist, and the old searchMatch names and excerpt test are gone"

# 5. Wiring, native dropdown boundary and comment hygiene.
leg_wiring=1
for term in 'chartGrid' 'chartAxisLabel' 'chartCrosshair' 'chartSeries' 'chartSequential1' 'chartSequential5' 'warningTintRest' 'warningBorder'; do
  grep -Fq "$term" "$SRC/design-system/tokens/theme.swift" || leg_wiring=0
done
for term in 'focusRingGap' 'focusRingWidth'; do
  grep -Rqs "$term" "$SRC/control-styles.swift" "$SRC/design-system" || leg_wiring=0
done
for term in '1100' '450' '900' '300' '120' '500' 'accessibilityReduceMotion'; do
  grep -Fq "$term" "$DS/DESIGN.md" 2>/dev/null || leg_wiring=0
done
python3 - "$SRC" <<'PY' || leg_wiring=0
import glob, os, re, sys
src = sys.argv[1]
patterns = {
    'appKitMenu': r'NSMenu\(',
    'popUpButton': r'NSPopUpButton',
    'swiftUIMenu': r'\bMenu\s*[\{\(]',
    'picker': r'\bPicker\s*\(',
    'pickerStyleMenu': r'\.pickerStyle\(\.menu\)',
    'popover': r'\.popover\(',
    'datePicker': r'\bDatePicker\(',
    'statusItemMenu': r'statusItem\.menu\s*=',
    'contextMenu': r'\.contextMenu\s*[\{\(]',
}
counts = {}
for path in sorted(glob.glob(os.path.join(src, '*.swift'))):
    lines = open(path, encoding='utf-8', errors='replace').read().split('\n')
    for k, p in patterns.items():
        n = sum(1 for l in lines if not l.strip().startswith('//') and re.search(p, l))
        if n:
            counts.setdefault(k, {})[os.path.basename(path)] = n
expected = {
    'appKitMenu': {'app-delegate.swift': 7},
    'popover': {'dictionary-view.swift': 1, 'insights-view.swift': 1, 'meeting-chat-view.swift': 1,
                'meeting-detail-view.swift': 1, 'meeting-participants-view.swift': 2,
                'time-turner-recap-view.swift': 1, 'time-turner-view.swift': 1},
}
sys.exit(0 if counts == expected else 1)
PY
added_comments="$(git diff "$BASE_SHA" HEAD -- "$SRC" "$TESTS" 2>/dev/null | grep -E '^\+[^+]' | grep -E '//' | grep -Ei '(\bpacket\b|\bT0[0-9]{2}\b|\bREQ-[A-Z0-9-]+|\bAC-[0-9]|\bCHK-[0-9]|specs/system)' || true)"
[ -z "$added_comments" ] || leg_wiring=0
report "$leg_wiring" "chart and board roles, focus metrics and DESIGN.md motion values are wired, no native dropdown is added and new comments name no packet or task id"

# 6. Design system manifest, component folders, symlinks, README, HTML, gallery, DESIGN pointer and token export.
leg_ds=1
python3 - "$DS" "$APP/assets/screenshots/components" "$APP" <<'PY' || leg_ds=0
import json, os, re, subprocess, sys
ds, compshots, app_dir = sys.argv[1], sys.argv[2], sys.argv[3]
repo = os.getcwd()
manifest = json.load(open(os.path.join(ds, 'components.json')))
readme = open(os.path.join(ds, 'README.md')).read()
html = open(os.path.join(ds, 'design-system.html')).read()
anchors = set()
for line in readme.splitlines():
    if line.startswith('#'):
        title = line.lstrip('#').strip().lower()
        kept = ''.join(c for c in title if c.isalnum() or c in ' -')
        anchors.add(kept.replace(' ', '-'))
ids = set(re.findall(r'\sid="([^"]+)"', html))
entries = {c['name']: c for c in manifest['components']}
search = entries.get('Search highlight')
if not search or not search.get('swiftType') or search.get('tier') not in (1, 2):
    sys.exit(1)
if len(manifest['components']) < 60:
    sys.exit(1)
if len({c.get('gallery') for c in manifest['components']}) != len(manifest['components']):
    sys.exit(1)
ok = True
headings = ['**Anatomy.**', '**Variants and sizes.**', '**States.**', '**Keyboard and accessibility.**', '**Usage.**']
index = open(os.path.join(compshots, 'index.md')).read()
sheet = open(os.path.join(compshots, 'contact-sheet.html')).read()
component_dirs = {e for e in os.listdir(os.path.join(ds, 'components'))
                  if os.path.isdir(os.path.join(ds, 'components', e))}
expected_dirs = set()
def mode_of(path):
    out = subprocess.run(['git', 'ls-files', '-s', '--', os.path.relpath(path, repo)],
                         capture_output=True, text=True).stdout
    return out.split(' ', 1)[0] if out else ''
def check_symlink(link, expected_target, allowed_root):
    if not os.path.islink(link):
        return False
    if os.readlink(link) != expected_target:
        return False
    if mode_of(link) != '120000':
        return False
    resolved = os.path.normpath(os.path.join(os.path.dirname(link), expected_target))
    if not resolved.startswith(allowed_root + os.sep):
        return False
    return os.path.exists(resolved)
for c in manifest['components']:
    r = c.get('readme') or ''
    h = c.get('html') or ''
    ok &= r.startswith('README.md#') and r.split('#', 1)[1] in anchors
    ok &= h.startswith('design-system.html#') and h.split('#', 1)[1] in ids
    page = c.get('page') or ''
    if not (page.startswith('components/') and page.endswith('/README.md')):
        ok = False
        continue
    parts = page.split('/')
    if len(parts) != 3:
        ok = False
        continue
    expected_dirs.add(parts[1])
    folder = os.path.join(ds, 'components', parts[1])
    path = os.path.join(ds, page)
    if not os.path.isfile(path):
        ok = False
        continue
    text = open(path).read()
    ok &= all(hd in text for hd in headings)
    rel_file = c.get('file') or ''
    real_source = os.path.join(app_dir, 'transcriber-native', 'sources', 'transcriber-native-app', rel_file)
    if not rel_file or not os.path.isfile(real_source) or os.path.islink(real_source):
        ok = False
    else:
        source_rel = os.path.relpath(real_source, folder)
        source_link = os.path.join(folder, os.path.basename(rel_file))
        ok &= check_symlink(source_link, source_rel, os.path.join(app_dir, 'transcriber-native', 'sources', 'transcriber-native-app', 'design-system'))
        ok &= source_rel in text
    gallery = c.get('gallery') or ''
    real_png = os.path.join(compshots, 'dark', gallery + '.png')
    if not gallery or not os.path.isfile(real_png):
        ok = False
    else:
        png_rel = os.path.relpath(real_png, folder)
        png_link = os.path.join(folder, gallery + '.png')
        ok &= check_symlink(png_link, png_rel, os.path.join(app_dir, 'assets', 'screenshots', 'components', 'dark'))
        ok &= png_rel in text
        with open(real_png, 'rb') as handle:
            ok &= handle.read(8) == b'\x89PNG\r\n\x1a\n'
        ok &= ('./dark/' + gallery + '.png') in index
        ok &= ('src="dark/' + gallery + '.png"') in sheet
if component_dirs != expected_dirs:
    ok = False
if any(name.endswith('.md') for name in os.listdir(os.path.join(ds, 'components'))):
    ok = False
tokens = json.load(open(os.path.join(ds, 'tokens', 'tokens.json')))
keys = set()
def walk(node):
    if isinstance(node, dict):
        for k, v in node.items():
            keys.add(k)
            walk(v)
walk(tokens)
need = {'searchHighlight', 'chartGrid', 'chartAxisLabel', 'chartCrosshair', 'chartSeries',
        'chartSequential1', 'chartSequential2', 'chartSequential3', 'chartSequential4', 'chartSequential5',
        'warningTintRest', 'warningBorder'}
ok &= need <= keys
ok &= not ({'searchMatch', 'searchMatchOpacity'} & keys)
# DESIGN.md required content and the app pointer.
design = open(os.path.join(ds, 'DESIGN.md')).read()
for term in ['searchHighlight', '1100', '450', '900', '1.4', '300', '30', '20', '120', '500',
             'accessibilityReduceMotion', 'cubic-bezier(0.85, 0, 0.15, 1)', 'palette', 'molecule',
             'organism', 'one owner', 'slots', 'variants', 'accessibility', 'sk-code', 'unscanned helpers']:
    ok &= term in design
pointer = os.path.join(app_dir, 'DESIGN.md')
if not os.path.isfile(pointer):
    ok = False
else:
    ok &= 'design-system/DESIGN.md' in open(pointer).read()
app_readme = os.path.join(app_dir, 'README.md')
if not os.path.isfile(app_readme) or 'DESIGN.md' not in open(app_readme).read():
    ok = False
sys.exit(0 if ok else 1)
PY
report "$leg_ds" "the manifest, component folders, relative symlinks, README embeds and source links, HTML, dedicated galleries and tokens export cover every component, the app DESIGN.md pointer exists, and DESIGN.md records the motion and review contract"

# 7. Docs, privacy and checkers at baseline.
leg_docs=1
grep -Eiq 'search highlight|design system|DESIGN\.md' "$APP/changelog/v0.1.1.0.md" || leg_docs=0
grep -Eiq 'search highlight|DESIGN\.md|design system' "$APP/ARCHITECTURE.md" || leg_docs=0
for doc in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json graph-metadata.json scripts/done-check.sh; do
  [ -s "$PKT/$doc" ] || leg_docs=0
done
python3 -c 'import json,sys; json.load(open(sys.argv[1])); json.load(open(sys.argv[2]))' "$PKT/description.json" "$PKT/graph-metadata.json" || leg_docs=0
git ls-files "$PKT" | grep -Eiq '\.(png|jpe?g|gif|webp|avif)$' && leg_docs=0
git ls-files -z "$PKT" | xargs -0 grep -EIl '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' 2>/dev/null | grep -q . && leg_docs=0
cat_out="$(python3 -I "scripts/checks/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/maintenance/features.tsv" 2>&1 || true)"
echo "$cat_out" | grep -Eq 'entries=[0-9]+ anchors=[0-9]+ violations=1$' || leg_docs=0
play_out="$(python3 -I "scripts/checks/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 || true)"
echo "$play_out" | grep -Eq 'scenarios=[0-9]+ entries=[0-9]+ violations=0$' || leg_docs=0
conv_out="$(python3 -I "scripts/checks/convention_check.py" "$APP" 2>&1 || true)"
echo "$conv_out" | grep -q '^violations=0$' || leg_docs=0
img_out="$(python3 -I "scripts/checks/check_readme_images.py" --root . 2>&1 || true)"
echo "$img_out" | grep -q '^RESULT: PASS$' || leg_docs=0
report "$leg_docs" "packet docs exist, no image or email address is tracked in the packet, product docs name the changes and the checkers keep their baselines"

# 8. Render log bound to the code, board surface galleries indexed, side-by-side record and check set passing.
leg_render=1
RENDER_LOG="$SCRATCH/render.log"
log_binds "$RENDER_LOG" || leg_render=0
grep -Eq 'SCREENSHOT-RENDER wrote [0-9]+ pictures' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q '^render exit=0$' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q 'recorded an issue' "$RENDER_LOG" 2>/dev/null && leg_render=0
SHOTS="$APP/assets/screenshots/components"
for shot in today-card-stop-warning meeting-discard-sheet meeting-discard-sheet-processing capture-mode-control buttons field editor form-parts search-bar search-field action-panel notice inline-table-parts; do
  [ -s "$SHOTS/dark/$shot.png" ] || leg_render=0
  grep -q "$shot" "$SHOTS/index.md" || leg_render=0
  grep -q "$shot" "$SHOTS/contact-sheet.html" || leg_render=0
done
SIDE="$SCRATCH/side-by-side.md"
[ -s "$SIDE" ] || leg_render=0
if [ -s "$SIDE" ]; then
  for board in Recording Capture Buttons Validation; do
    grep -qi "$board" "$SIDE" || leg_render=0
  done
  grep -qi 'pass' "$SIDE" || leg_render=0
fi
check_out="$(python3 "$CHECK_SET" "$APP/assets/screenshots" 2>&1 || true)"
echo "$check_out" | tee "$SCRATCH/check-set.log" | grep -q '^RESULT: PASS$' || leg_render=0
report "$leg_render" "render log is bound with no issues, the board surface galleries are indexed, the four side-by-side rows are recorded and the set passes check_set.py with plain python3"

# 9. Board ledger: 011's four approved board rows are complete, set equal to the four
# approved audit-components boards, and match source and render hashes, viewport, code SHA and decision.
leg_ledger=1
LEDGER="specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json"
[ -s "$LEDGER" ] || leg_ledger=0
if [ -s "$LEDGER" ]; then
  python3 - "$LEDGER" "$HEAD_SHA" "${CODE_PATHS[@]}" <<'PY' || leg_ledger=0
import hashlib
import json
import os
import re
import subprocess
import sys

ledger_path = sys.argv[1]
head = sys.argv[2]
code_paths = sys.argv[3:]
child = "011-component-library-and-search-highlight"
expected_boards = {
    "Recording": "builds/audit-components/project/Recording.dc.html",
    "Capture": "builds/audit-components/project/Capture.dc.html",
    "Buttons": "builds/audit-components/project/Buttons.dc.html",
    "Validation": "builds/audit-components/project/Validation.dc.html",
}
expected_ids = {f"REQ-B{i:02d}" for i in range(1, 5)}
expected_ids |= {f"REQ-H{i:02d}" for i in range(1, 8)}
expected_ids |= {f"REQ-M{i:02d}" for i in range(1, 30)}
expected_ids |= {f"REQ-L{i:02d}" for i in range(1, 32)}

def fail():
    sys.exit(1)

try:
    with open(ledger_path, encoding="utf-8") as handle:
        data = json.load(handle)
except Exception:
    fail()
boards = data.get("boards") if isinstance(data, dict) else None
if not isinstance(boards, list):
    fail()
rows = [row for row in boards if isinstance(row, dict) and row.get("child") == child]
if len(rows) != 4:
    fail()
by_board = {}
for row in rows:
    name = row.get("board")
    if name not in expected_boards or name in by_board:
        fail()
    by_board[name] = row
if set(by_board) != set(expected_boards):
    fail()

def sha256(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 16), b""):
            digest.update(chunk)
    return digest.hexdigest()

def find_source(source_id):
    current = os.getcwd()
    for _ in range(10):
        candidate = os.path.join(current, source_id)
        if os.path.isfile(candidate):
            return candidate
        parent = os.path.dirname(current)
        if parent == current:
            break
        current = parent
    candidate = os.path.join(os.path.expanduser("~"), "mue""sli-recovery", source_id)
    return candidate if os.path.isfile(candidate) else None

def commit_bound(sha):
    if not isinstance(sha, str) or not re.fullmatch(r"[0-9a-f]{40}", sha):
        return False
    if subprocess.run(["git", "cat-file", "-e", sha + "^{commit}"], capture_output=True).returncode != 0:
        return False
    if sha == head:
        return True
    if subprocess.run(["git", "merge-base", "--is-ancestor", sha, head], capture_output=True).returncode != 0:
        return False
    return subprocess.run(["git", "diff", "--quiet", sha, head, "--"] + code_paths, capture_output=True).returncode == 0

def viewport_ok(value):
    if isinstance(value, dict):
        return value.get("width") == 1200 and value.get("height") == 900
    if isinstance(value, str):
        numbers = re.findall(r"\d+", value)
        return len(numbers) >= 2 and numbers[0] == "1200" and numbers[1] == "900"
    return False

seen_ids = set()
for name, expected_source in expected_boards.items():
    row = by_board[name]
    for field in ("region", "fixture", "state", "route", "owner", "test"):
        value = row.get(field)
        if not isinstance(value, str) or not value.strip():
            fail()
    source_id = row.get("source_id")
    if source_id != expected_source:
        fail()
    if not re.fullmatch(r"[0-9a-f]{64}", row.get("source_hash") or ""):
        fail()
    source_path = find_source(source_id)
    if source_path is None or sha256(source_path) != row["source_hash"]:
        fail()
    if not viewport_ok(row.get("viewport")):
        fail()
    render_path = row.get("render_path")
    if not isinstance(render_path, str) or not render_path.startswith("app/assets/screenshots/components/dark/") or not render_path.endswith(".png"):
        fail()
    if not os.path.isfile(render_path):
        fail()
    with open(render_path, "rb") as handle:
        if handle.read(8) != b"\x89PNG\r\n\x1a\n":
            fail()
    if not re.fullmatch(r"[0-9a-f]{64}", row.get("render_hash") or "") or sha256(render_path) != row["render_hash"]:
        fail()
    if not commit_bound(row.get("code_sha") or ""):
        fail()
    decision = row.get("side_by_side")
    if not isinstance(decision, str) or not decision.strip().lower().startswith("pass"):
        fail()
    fixes = row.get("fixes")
    if isinstance(fixes, str):
        fixes_text = fixes
    elif isinstance(fixes, list) and all(isinstance(item, str) for item in fixes):
        fixes_text = "\n".join(fixes)
    else:
        fail()
    if not fixes_text.strip():
        fail()
    seen_ids.update(re.findall(r"REQ-(?:B|H|M|L)\d{2}", fixes_text))
if not expected_ids <= seen_ids:
    fail()
sys.exit(0)
PY
fi
report "$leg_ledger" "the board ledger holds 011's four complete rows for Recording, Capture, Buttons and Validation with source and render hashes, 1200x900 viewport, bound code SHA, Pass side-by-side decisions and all 67 findings mapped"

# 10. Manual and VoiceOver rows: the only allowed FAILs.
manual_file="$SCRATCH/manual.md"
if [ -f "$manual_file" ]; then
  while IFS= read -r line; do
    case "$line" in
      "- [x] "*) say OK "${line#- \[x\] }" ;;
      "- [ ] Manual: "*) say FAIL "Manual: ${line#- \[ \] Manual: }" ;;
      "- [ ] VoiceOver: "*) say FAIL "VoiceOver: ${line#- \[ \] VoiceOver: }" ;;
    esac
  done < "$manual_file"
else
  say FAIL "Manual and VoiceOver rows await the operator in scratch/manual.md"
fi

echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
