#!/usr/bin/env bash
# Item completion check for the approved onboarding redesign.
# Code, test, doc, render and ledger legs read the committed tree, and every build, gate and render log
# must carry a full head=<sha> bound to the packet code. Read-only and fast: no builds, no test
# suites, no gate runs and no network. Manual and VoiceOver rows are the only allowed FAILs.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }

fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; }
report() { if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi }

APP="app"
SRC="$APP/native/sources/native-app"
DS_SWIFT="$SRC/design-system"
TESTS="$APP/native/tests/transcriber-tests"
DS="$APP/design-system"
PKT="specs/system/010-app-fork-improvements/115-design-review-wave/003-onboarding"
SCRATCH="$PKT/scratch"
CODE_PATHS=("$SRC" "$TESTS" "$APP/native/Package.swift" "scripts/app.sh" "scripts/gate-config.sh" "$APP/design-system" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md" "$APP/maintenance/features.tsv")
# The phase parent commit this planned child was authored on. The build lane starts from this
# branch, and every build commit carries this child's Spec trailer.
# The build branch starts from the design branch head recorded in the scratch base-sha file. Without that record,
# use the merge base with origin/design so sibling planning commits are never counted as build
# commits. The phase parent commit remains the last-resort fallback.
BRANCH_BASE=""
if [ -f "$SCRATCH/base-sha" ]; then BRANCH_BASE="$(tr -d '[:space:]' < "$SCRATCH/base-sha")"; fi
if [ -z "$BRANCH_BASE" ] && git rev-parse --verify origin/design >/dev/null 2>&1; then
  BRANCH_BASE="$(git merge-base HEAD origin/design 2>/dev/null || true)"
fi
BASE_SHA="${BRANCH_BASE:-bb70798c3de00e3d59e82845189a2fadf3da975f}"
MIN_TESTS=3234
# The catalog baseline at the planning head had 40 known stale anchors owned by earlier lanes.
# A build may lower it. It may never raise it.
CATALOG_BASELINE="${TRANSCRIBER_CATALOG_VIOLATIONS_BASELINE:-40}"

HEAD_SHA="$(git rev-parse HEAD 2>/dev/null || true)"

# 1. Branch commits carry the packet trailer and a body.
leg_commits=1
[ -n "$HEAD_SHA" ] || leg_commits=0
if [ "$leg_commits" = 1 ]; then
  count="$(git log --format=%B "$BASE_SHA..HEAD" 2>/dev/null | grep -c '^Spec: system/010-app-fork-improvements/115-design-review-wave/003-onboarding$' || true)"
  [ "${count:-0}" -ge 4 ] || leg_commits=0
  total="$(git rev-list --count "$BASE_SHA..HEAD" 2>/dev/null || echo 0)"
  [ "$total" = "$count" ] || leg_commits=0
  while IFS= read -r sha; do
    [ -n "$sha" ] || continue
    body="$(git log --format=%B -n 1 "$sha" 2>/dev/null | sed '/^Spec: /d' | sed '/^$/d')"
    lines="$(printf '%s\n' "$body" | grep -c . || true)"
    [ "${lines:-0}" -ge 2 ] || leg_commits=0
  done < <(git rev-list "$BASE_SHA..HEAD" 2>/dev/null)
fi
report "$leg_commits" "branch carries at least 4 commits with a body and the child Spec trailer"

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

# 3. Two passing gate runs at or above the baseline with the onboarding suites passed.
leg_gate=1
for n in 1 2; do
  g="$SCRATCH/gate$n.log"
  log_binds "$g" || leg_gate=0
  tail -n 1 "$g" 2>/dev/null | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg_gate=0
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null || leg_gate=0
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed|recorded an issue|with [1-9][0-9]* failures?' "$g" 2>/dev/null; then leg_gate=0; fi
  grep -q 'Suite "OnboardingFlow" passed' "$g" 2>/dev/null || leg_gate=0
  grep -q 'Suite "OnboardingProgress" passed' "$g" 2>/dev/null || leg_gate=0
  grep -q 'Suite "OnboardingRedesign" passed' "$g" 2>/dev/null || leg_gate=0
  tests="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null | tail -n 1 | awk '{print $4}')"
  [ -n "$tests" ] && [ "$tests" -ge "$MIN_TESTS" ] 2>/dev/null || leg_gate=0
done
c1="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate1.log" 2>/dev/null | tail -n 1)"
c2="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate2.log" 2>/dev/null | tail -n 1)"
[ -n "$c1" ] && [ "$c1" = "$c2" ] || leg_gate=0
report "$leg_gate" "two bound gate runs passed with zero failures at or above $MIN_TESTS tests, equal counts and the three onboarding suites passed"

# 4. Named tests exist, the onboarding suites are registered and the retired UI is gone.
leg_tests=1
filters="$(awk '/^GATE_TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/gate-config.sh)"
for suite in OnboardingFlowTests OnboardingProgressTests OnboardingRedesignTests; do
  grep -qx "$suite" <<< "$filters" || leg_tests=0
done
grep -Fq '@Suite("OnboardingFlow")' "$TESTS/onboarding-flow-tests.swift" 2>/dev/null || leg_tests=0
grep -Fq 'struct OnboardingFlowTests' "$TESTS/onboarding-flow-tests.swift" 2>/dev/null || leg_tests=0
grep -Fq 'struct OnboardingProgressTests' "$TESTS/onboarding-progress-tests.swift" 2>/dev/null || leg_tests=0
grep -Fq '@Suite("OnboardingRedesign")' "$TESTS/onboarding-redesign-tests.swift" 2>/dev/null || leg_tests=0
grep -Fq 'struct OnboardingRedesignTests' "$TESTS/onboarding-redesign-tests.swift" 2>/dev/null || leg_tests=0
for term in 'struct TranscriberSetupSteps' 'TranscriberSetupStepsLogic' 'struct TranscriberKeyCap' 'struct TranscriberListRow'; do
  grep -Rq "$term" "$DS_SWIFT" || leg_tests=0
done
grep -Rq 'OnboardingSetupState' "$SRC" || leg_tests=0
for term in 'case finish' 'case meetings' 'case dictationTest'; do
  grep -Fq "$term" "$SRC/onboarding-flow.swift" 2>/dev/null || leg_tests=0
done
for term in 'Meeting Summaries' 'Bring your meetings into' 'Change Shortcut' 'Other models' 'Permission \(displayIndex' 'ForEach(Array(orderedSteps'; do
  grep -Fqs "$term" "$SRC/onboarding-view.swift" "$SRC/onboarding-flow.swift" && leg_tests=0
done
grep -Fq 'The download will continue while you finish setup.' "$SRC/onboarding-setup-state.swift" || leg_tests=0
grep -Fq 'Text(presentation.detailLine' "$SRC/onboarding-view.swift" || leg_tests=0
for term in 'Turn conversations into notes and dictate into any app on your Mac.' 'What will you use it for?' 'Select all that apply' 'Choose a speech model' 'Set your dictation shortcut' 'Recording shortcut' 'Release to set this key' 'Supported keys' 'Set up access on your Mac' 'You can change these permissions later in System Settings.' 'Meeting setup' 'When a call starts' 'Choose when to start taking notes.' 'Try dictation' 'Finish test' 'Open Meetings' 'Quick reference'; do
  grep -Fq "$term" "$SRC/onboarding-view.swift" 2>/dev/null || leg_tests=0
done
report "$leg_tests" "the three onboarding suites are registered, their named tests exist, the board copy and shared types are present, and the retired UI strings are gone"

# 5. Wiring, window size, shortcut keys, native dropdown boundary and comment hygiene.
leg_wiring=1
grep -Fq 'baseContentSize = CGSize(width: 800, height: 560)' "$SRC/onboarding-window-controller.swift" || leg_wiring=0
grep -Fq 'TranscriberSetupSteps(' "$SRC/onboarding-view.swift" || leg_wiring=0
grep -Fq 'TranscriberKeyCap' "$SRC/onboarding-view.swift" || leg_wiring=0
grep -Fq 'TranscriberSegmentedControl' "$SRC/onboarding-view.swift" || leg_wiring=0
grep -Fq 'TranscriberListRow' "$SRC/onboarding-view.swift" || leg_wiring=0
grep -Fq 'TranscriberNotice' "$SRC/onboarding-view.swift" || leg_wiring=0
grep -Fq '.transcriberField' "$SRC/onboarding-view.swift" || leg_wiring=0
grep -Fq 'accessibilityReduceMotion' "$SRC/onboarding-view.swift" || leg_wiring=0
grep -Fq 'OnboardingFlow.completionTab' "$SRC/onboarding-view.swift" || leg_wiring=0
grep -Fq 'finishOnboarding' "$SRC/onboarding-view.swift" || leg_wiring=0
grep -Fq 'TranscriberShortcutHint' "$SRC/onboarding-view.swift" || leg_wiring=0
grep -Fq 'Set up later' "$SRC/onboarding-view.swift" || leg_wiring=0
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
# Scan the app target files that are not in design-system subfolders, matching the convention tests.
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
added_comments="$(git diff "$BASE_SHA" HEAD -- "$SRC" "$TESTS" 2>/dev/null | grep -E '^\+[^+]' | grep -E '//' | grep -Ei '(\bq003\b|packet|\bT[0-9]{3}\b|\bREQ-[0-9]|\bAC-[0-9]|\bCHK-[0-9]|specs/system)' || true)"
[ -z "$added_comments" ] || leg_wiring=0
report "$leg_wiring" "the 800 by 560 window, Setup rail, key caps, field, list rows, notices, segmented control and completion are wired, no native dropdown is added and new comments name no packet or task id"

# 6. Design system entries, A1 component folders with symlinks, dedicated galleries, README headings, HTML specimens and DESIGN.md.
leg_ds=1
python3 - "$DS" "$APP/assets/screenshots/components" "$APP" <<'PY' || leg_ds=0
import json, os, subprocess, sys
ds, compshots, app_dir = sys.argv[1], sys.argv[2], sys.argv[3]
repo = os.getcwd()
m = json.load(open(os.path.join(ds, 'components.json')))
by_name = {c['name']: c for c in m['components']}
required = ['Setup steps', 'Key cap', 'Shortcut hint', 'List row', 'Pane header', 'Action bar']
for name in required:
    if name not in by_name:
        sys.exit(1)
setup = by_name['Setup steps']
if setup.get('tier') != 2 or not any('Logic' in str(model) for model in setup.get('model', [])):
    sys.exit(1)
headings = ('**Anatomy.**', '**Variants and sizes.**', '**States.**', '**Keyboard and accessibility.**', '**Usage.**')
def mode_of(path):
    out = subprocess.run(['git', 'ls-files', '-s', '--', os.path.relpath(path, repo)], capture_output=True, text=True).stdout
    return out.split(' ', 1)[0] if out else ''
def check_link(link, expected_target, allowed_root, readme):
    if not os.path.islink(link):
        return False
    if os.readlink(link) != expected_target or mode_of(link) != '120000':
        return False
    resolved = os.path.normpath(os.path.join(os.path.dirname(link), expected_target))
    if not resolved.startswith(allowed_root + os.sep) or not os.path.isfile(resolved):
        return False
    return expected_target in readme
index_text = open(os.path.join(compshots, 'index.md')).read()
sheet_text = open(os.path.join(compshots, 'contact-sheet.html')).read()
for name in required:
    c = by_name[name]
    page = c.get('page') or ''
    if not (page.startswith('components/') and page.endswith('/README.md')):
        sys.exit(1)
    parts = page.split('/')
    if len(parts) != 3:
        sys.exit(1)
    slug = parts[1]
    folder = os.path.join(ds, 'components', slug)
    readme_path = os.path.join(folder, 'README.md')
    if not os.path.isfile(readme_path) or os.path.exists(os.path.join(ds, 'components', slug + '.md')):
        sys.exit(1)
    readme = open(readme_path).read()
    if not all(label in readme for label in headings):
        sys.exit(1)
    rel_file = c.get('file') or ''
    real_source = os.path.join(app_dir, 'transcriber-native', 'sources', 'transcriber-native-app', rel_file)
    if not rel_file or not os.path.isfile(real_source) or os.path.islink(real_source):
        sys.exit(1)
    source_rel = os.path.relpath(real_source, folder)
    if not check_link(os.path.join(folder, os.path.basename(rel_file)), source_rel, os.path.join(app_dir, 'transcriber-native', 'sources', 'transcriber-native-app', 'design-system'), readme):
        sys.exit(1)
    gallery = c.get('gallery') or ''
    if not gallery or gallery.endswith('.png') or '/' in gallery:
        sys.exit(1)
    real_png = os.path.join(compshots, 'dark', gallery + '.png')
    if not os.path.isfile(real_png) or os.path.islink(real_png):
        sys.exit(1)
    with open(real_png, 'rb') as handle:
        if handle.read(8) != b'\x89PNG\r\n\x1a\n':
            sys.exit(1)
    png_rel = os.path.relpath(real_png, folder)
    if not check_link(os.path.join(folder, gallery + '.png'), png_rel, os.path.join(compshots, 'dark'), readme):
        sys.exit(1)
    if ('./dark/' + gallery + '.png') not in index_text or ('src="dark/' + gallery + '.png"') not in sheet_text:
        sys.exit(1)
readme = open(os.path.join(ds, 'README.md')).read()
for anchor in ['#### Setup steps\n', '#### Key cap\n', '#### Shortcut hint\n', '#### List row\n']:
    if anchor not in readme:
        sys.exit(1)
if 'Untitled UI' not in readme:
    sys.exit(1)
html = open(os.path.join(ds, 'design-system.html')).read()
for anchor in ['id="setup-steps"', 'id="key-cap"', 'id="shortcut-hint"']:
    if anchor not in html:
        sys.exit(1)
design = open(os.path.join(ds, 'DESIGN.md')).read()
if 'Setup steps' not in design or 'Onboarding' not in design:
    sys.exit(1)
PY
report "$leg_ds" "design system registers Setup steps and the changed components in A1 component folders with README pages, relative Swift and gallery symlinks, dedicated gallery renders, README entries, HTML sections and DESIGN.md updates"

# 7. Docs, privacy, side-by-side board check and checkers at baseline.
leg_docs=1
grep -q 'Turn conversations into notes' "$APP/feature-catalog/app-shell/onboarding.md" || leg_docs=0
grep -q '800 by 560' "$APP/feature-catalog/app-shell/onboarding.md" || leg_docs=0
grep -q 'Finish test' "$APP/manual-testing-playbook/app-shell/onboarding.md" || leg_docs=0
grep -q 'Onboarding' "$APP/changelog/v0.1.1.0.md" || leg_docs=0
grep -qi 'onboarding' "$APP/ARCHITECTURE.md" || leg_docs=0
[ -s "$SCRATCH/board-check.md" ] || leg_docs=0
for board in Welcome Model Shortcut Access Try Done; do
  grep -q "$board" "$SCRATCH/board-check.md" 2>/dev/null || leg_docs=0
done
for doc in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json graph-metadata.json scripts/done-check.sh; do
  [ -s "$PKT/$doc" ] || leg_docs=0
done
python3 -c 'import json,sys; json.load(open(sys.argv[1])); json.load(open(sys.argv[2]))' "$PKT/description.json" "$PKT/graph-metadata.json" || leg_docs=0
git ls-files "$PKT" | grep -Eiq '\.(png|jpe?g|gif|webp|avif)$' && leg_docs=0
git ls-files -z "$PKT" | xargs -0 grep -EIl '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' 2>/dev/null | grep -q . && leg_docs=0
cat_out="$(python3 -I "scripts/checks/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/maintenance/features.tsv" 2>&1 | tail -n 1 || true)"
cat_violations="$(printf '%s\n' "$cat_out" | sed -n 's/.*violations=\([0-9][0-9]*\)$/\1/p')"
[ -n "$cat_violations" ] && [ "$cat_violations" -le "$CATALOG_BASELINE" ] 2>/dev/null || leg_docs=0
play_out="$(python3 -I "scripts/checks/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 | tail -n 1 || true)"
printf '%s\n' "$play_out" | grep -Eq '^scenarios=[0-9]+ entries=[0-9]+ violations=0$' || leg_docs=0
conv_out="$(python3 -I "scripts/checks/convention_check.py" "$APP" 2>&1 | tail -n 1 || true)"
printf '%s\n' "$conv_out" | grep -q '^violations=0$' || leg_docs=0
img_out="$(python3 -I "scripts/checks/check_readme_images.py" --root . 2>&1 | tail -n 1 || true)"
printf '%s\n' "$img_out" | grep -q '^RESULT: PASS$' || leg_docs=0
report "$leg_docs" "packet docs exist, board check names six boards, no image or email is tracked in the packet, product docs name the onboarding flow and checkers keep their baselines (catalog $cat_out, playbook $play_out, convention $conv_out, README images $img_out)"

# 8. Render log bound to the code, the six onboarding renders indexed and the old ones retired.
leg_render=1
RENDER_LOG="$SCRATCH/render.log"
log_binds "$RENDER_LOG" || leg_render=0
grep -Eq 'SCREENSHOT-RENDER wrote [0-9]+ pictures' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q '^render exit=0$' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q 'recorded an issue' "$RENDER_LOG" 2>/dev/null && leg_render=0
SHOTS="$APP/assets/screenshots/screens"
for shot in 36-onboarding-welcome 37-onboarding-model 38-onboarding-shortcut 39-onboarding-access 39b-onboarding-try 39c-onboarding-done; do
  [ -s "$SHOTS/dark/$shot.png" ] || leg_render=0
  grep -q "$shot" "$SHOTS/index.md" || leg_render=0
  grep -q "$shot" "$SHOTS/contact-sheet.html" || leg_render=0
done
for retired in 38-onboarding-hotkey 39-onboarding-permissions; do
  [ -e "$SHOTS/dark/$retired.png" ] && leg_render=0
  grep -q "$retired" "$SHOTS/index.md" "$SHOTS/contact-sheet.html" && leg_render=0
done
check_out="$(python3 "specs/system/010-app-fork-improvements/112-merged-meetings-browser/scripts/check_set.py" "$APP/assets/screenshots" 2>&1 || true)"
echo "$check_out" | tee "$SCRATCH/check-set.log" | grep -q '^RESULT: PASS$' || leg_render=0
report "$leg_render" "render log is bound with no issues, the six onboarding renders are indexed, the old onboarding rows are retired and the set passes check_set.py with plain python3"

# 9. Board ledger rows for this child: complete, set equal to the six approved boards, hashes and code SHA bound.
leg_ledger=1
LEDGER="$(dirname "$PKT")/board-ledger.json"
python3 - "$LEDGER" "$PKT" "$SHOTS" "$HEAD_SHA" <<'PY' || leg_ledger=0
import hashlib, json, os, re, subprocess, sys
ledger_path, pkt, shots, head = sys.argv[1:5]
if not os.path.isfile(ledger_path):
    sys.exit(1)
data = json.load(open(ledger_path, encoding='utf-8'))
if isinstance(data, list):
    rows = data
elif isinstance(data, dict):
    rows = None
    for key in ('rows', 'boards', 'entries'):
        if isinstance(data.get(key), list):
            rows = data[key]
            break
    if rows is None:
        sys.exit(1)
else:
    sys.exit(1)
def pick(row, names):
    for name in names:
        if name in row and row[name] not in (None, ''):
            return row[name]
    return None
def norm_hash(value):
    if not isinstance(value, str):
        return ''
    value = value.strip().lower()
    if value.startswith('sha256:'):
        value = value.split('sha256:', 1)[1]
    return value
def sha256_of(path):
    digest = hashlib.sha256()
    with open(path, 'rb') as handle:
        for chunk in iter(lambda: handle.read(65536), b''):
            digest.update(chunk)
    return digest.hexdigest()
def norm_viewport(value):
    if not isinstance(value, str):
        return ''
    return value.strip().lower().replace('\u00d7', 'x').replace(' ', '')
def find_source(rel):
    current = os.getcwd()
    for _ in range(10):
        candidate = os.path.join(current, rel)
        if os.path.isfile(candidate):
            return candidate
        parent = os.path.dirname(current)
        if parent == current:
            break
        current = parent
    candidate = os.path.join(os.path.expanduser('~'), 'mue''sli-recovery', rel)
    return candidate if os.path.isfile(candidate) else None
mine = [r for r in rows if isinstance(r, dict) and str(pick(r, ('child', 'childId', 'child_id', 'packet', 'childFolder')) or '').startswith('003')]
boards = {
    'Welcome': ('36-onboarding-welcome', '800x560'),
    'Model': ('37-onboarding-model', '800x560'),
    'Shortcut': ('38-onboarding-shortcut', '800x560'),
    'Access': ('39-onboarding-access', '800x560'),
    'Try': ('39b-onboarding-try', '800x560'),
    'Done': ('39c-onboarding-done', '800x560'),
}
if len(mine) != len(boards):
    sys.exit(1)
seen = set()
for row in mine:
    source_id = pick(row, ('sourceId', 'source_id', 'source', 'board'))
    if source_id not in boards or source_id in seen:
        sys.exit(1)
    seen.add(source_id)
    shot, viewport = boards[source_id]
    source_rel = os.path.join('proposals', 'astra-2026-12-19', 'onboarding', 'project', source_id + '.dc.html')
    source_html = find_source(source_rel)
    if source_html is None or norm_hash(pick(row, ('sourceHash', 'source_hash'))) != sha256_of(source_html):
        sys.exit(1)
    if norm_viewport(pick(row, ('viewport',))) != viewport:
        sys.exit(1)
    for names in (('proposedRegion', 'proposed_region', 'region'), ('fixture',), ('state',), ('productionRoute', 'production_route', 'route'), ('owner',), ('test',)):
        value = pick(row, names)
        if not isinstance(value, str) or not value.strip():
            sys.exit(1)
    render = pick(row, ('render', 'renderPath', 'render_path', 'actualRender', 'actual_render'))
    shot_file = os.path.join(shots, 'dark', shot + '.png')
    if not isinstance(render, str) or not render.strip() or os.path.basename(render) != shot + '.png' or not os.path.isfile(shot_file):
        sys.exit(1)
    candidate = render if os.path.isabs(render) else os.path.join(os.getcwd(), render)
    if os.path.realpath(candidate) != os.path.realpath(shot_file):
        sys.exit(1)
    if norm_hash(pick(row, ('renderHash', 'render_hash'))) != sha256_of(shot_file):
        sys.exit(1)
    code_sha = pick(row, ('codeSha', 'code_sha', 'sha'))
    if not isinstance(code_sha, str) or not re.fullmatch(r'[0-9a-f]{40}', code_sha):
        sys.exit(1)
    if subprocess.run(['git', 'cat-file', '-e', code_sha + '^{commit}'], capture_output=True).returncode != 0:
        sys.exit(1)
    if subprocess.run(['git', 'merge-base', '--is-ancestor', code_sha, head], capture_output=True).returncode != 0:
        sys.exit(1)
    decision = pick(row, ('sideBySideDecision', 'side_by_side_decision', 'decision'))
    if not isinstance(decision, str) or 'pass' not in decision.lower():
        sys.exit(1)
    fixes = pick(row, ('fixes', 'fixesApplied', 'fixes_applied'))
    if not isinstance(fixes, list):
        sys.exit(1)
if seen != set(boards):
    sys.exit(1)
PY
report "$leg_ledger" "board ledger rows for Welcome, Model, Shortcut, Access, Try and Done are complete, set equal to the six approved boards, and bind source and render hashes and the code SHA"

# 10. Manual and VoiceOver rows: the only allowed FAILs.
manual_file="$SCRATCH/manual.md"
while IFS= read -r line; do
  case "$line" in
    "- [x] "*) say OK "${line#- \[x\] }" ;;
    "- [ ] Manual: "*) say FAIL "Manual: ${line#- \[ \] Manual: }" ;;
    "- [ ] VoiceOver: "*) say FAIL "VoiceOver: ${line#- \[ \] VoiceOver: }" ;;
  esac
done < "$manual_file"

exit "$fail"
