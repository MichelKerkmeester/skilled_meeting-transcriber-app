#!/usr/bin/env bash
# Item completion check for child 009 chat-window of the design review wave.
# Code, test, doc and render legs read the committed tree, and every build, gate and render log
# must carry a full head=<sha> bound to the packet code. Read-only and fast: no builds, no test
# suites, no gate runs and no network. Manual and VoiceOver rows are the only allowed FAILs.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }

fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; }
report() { if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi }

APP="app"
SRC="$APP/muesli-native/sources/muesli-native-app"
TESTS="$APP/muesli-native/tests/muesli-tests"
PKT="specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window"
SCRATCH="$PKT/scratch"
CODE_PATHS=("$SRC" "$TESTS" "$APP/muesli-native/Package.swift" "scripts/fork.sh" "$APP/design-system" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md" "$APP/fork/features.tsv")
# The parent plan head is the planning base. The build lane starts from its rebased head and
# updates this constant to that start head, as packet 112's done-check did.
BASE_SHA="bb70798c3de00e3d59e82845189a2fadf3da975f"
# Planning floor from the newest recorded gate count in the repository. The build lane raises it
# to the count captured in scratch/baseline.txt before its edits.
TEST_FLOOR=3179
TRAILER='Spec: system/010-app-fork-improvements/115-design-review-wave/009-chat-window'

HEAD_SHA="$(git rev-parse HEAD 2>/dev/null || true)"

# 1. Branch commits carry the packet trailer and a body.
leg_commits=1
[ -n "$HEAD_SHA" ] || leg_commits=0
if [ "$leg_commits" = 1 ]; then
  count="$(git log --format=%B "$BASE_SHA..HEAD" 2>/dev/null | grep -cx "$TRAILER" || true)"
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
report "$leg_commits" "branch carries at least 4 commits with a body and the packet Spec trailer"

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
grep -Eq '^ok[[:space:]]+[^:]+: signature, com\.muesli\.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$BUILD_LOG" 2>/dev/null || leg_build=0
grep -q '^build exit=0$' "$BUILD_LOG" 2>/dev/null || leg_build=0
report "$leg_build" "build log holds the fork ok line and build exit 0 under a head bound to the code"

# 3. Two passing gate runs at or above the test floor.
leg_gate=1
for n in 1 2; do
  g="$SCRATCH/gate$n.log"
  log_binds "$g" || leg_gate=0
  tail -n 1 "$g" 2>/dev/null | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg_gate=0
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null || leg_gate=0
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed|recorded an issue|with [1-9][0-9]* failures?' "$g" 2>/dev/null; then leg_gate=0; fi
  tests="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null | tail -n 1 | awk '{print $4}')"
  [ -n "$tests" ] && [ "$tests" -ge "$TEST_FLOOR" ] 2>/dev/null || leg_gate=0
done
c1="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate1.log" 2>/dev/null | tail -n 1)"
c2="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate2.log" 2>/dev/null | tail -n 1)"
[ -n "$c1" ] && [ "$c1" = "$c2" ] || leg_gate=0
report "$leg_gate" "two bound gate runs passed with zero failures at or above $TEST_FLOOR tests and equal counts"

# 4. Chat suites, named tests, shared highlight adoption and private tinting deletion.
leg_tests=1
filters="$(awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/fork.sh)"
for suite in ChatModelSettingsTests ChatModelPickerTests ChatComposerRowTests ChatSkillsCatalogTests ChatSkillsSlashTests ChatSkillsPanelTests ChatPageModeTests ChatPopoverLayoutTests ChatPopoverKeyTests ChatWindowControllerTests ChatPopoverNavigationTests AgentTerminalLaunchPlanTests AgentTerminalFolderPreparerTests AgentTerminalGuardrailTests MeetingChatRetrievalTests MeetingChatContextBudgetTests ChatAnswerMarkdownTests; do
  grep -qx "$suite" <<< "$filters" || leg_tests=0
done
NAMES="$SCRATCH/011-names.txt"
HIGHLIGHT_TYPE="$(sed -n 's/^highlight=//p' "$NAMES" 2>/dev/null | head -n 1)"
COUNT_TYPE="$(sed -n 's/^count=//p' "$NAMES" 2>/dev/null | head -n 1)"
[ -n "$HIGHLIGHT_TYPE" ] || leg_tests=0
[ -n "$COUNT_TYPE" ] || leg_tests=0
file_terms() {
  local file="$1" term
  shift
  for term in "$@"; do
    grep -Fq "$term" "$file" || leg_tests=0
  done
}
file_terms "$TESTS/chat-popover-layout-tests.swift" draftClearsHistorySelection historyMetaSitsBelowTitle historyEmptyLibraryDiffersFromNoMatch escapeClosesFindThenStopsAndKeepsPartial dimmedControlsReadUnavailable composerDropsGlyphAtMinimumHeight findUsesSharedHighlight
grep -Fq 'findHighlightsAnswers' "$TESTS/chat-popover-layout-tests.swift" && leg_tests=0
file_terms "$TESTS/chat-settings-and-model-selector-tests.swift" settingsScopeSwitchSitsUnderMeeting settingsOverlayHidesHistoryAt720 settingsActionNamesNewChats creativityDefaultHasDistinctState pickerOpensOnCurrentModel pickerCapabilitiesAlignTrailing
file_terms "$TESTS/chat-skills-menu-tests.swift" slashRanksTitlePrefixesFirst slashSuppressesSendAndKeepsDraftOnEscape slashMarksMatchesWithSharedHighlight hiddenSkillStaysSearchable skillsTipKeepsFocusInSearch managerKeepsDistinctKeyboardTargets
file_terms "$TESTS/agent-terminal-guardrail-tests.swift" terminalNoticeNamesLibraryLink terminalStartCopySeparatesShell terminalPathsTruncateWithAccessibleNames privateModeLeadsAndAnnounces
file_terms "$TESTS/chat-markdown-answer-tests.swift" ChatAnswerMarkdownTests markdownLinkFocusAndTaskListAccessibility markdownHeadingSpacing markdownWrapsAt420 markdownSelectionExposesCopy
for f in meeting-chat-response-view.swift meeting-chat-view.swift; do
  for term in 'MeetingChatView.highlighted' 'SearchExcerptHighlight' 'MuesliTheme.searchMatch' 'func highlighted('; do
    grep -Fq "$term" "$SRC/$f" && leg_tests=0
  done
done
for f in "$SRC"/chat-*.swift "$SRC"/meeting-chat-*.swift; do
  grep -Fq 'SearchExcerptHighlight' "$f" && leg_tests=0
done
if [ -n "$HIGHLIGHT_TYPE" ]; then
  for f in meeting-chat-response-view.swift meeting-chat-view.swift; do
    grep -Fq "$HIGHLIGHT_TYPE" "$SRC/$f" || leg_tests=0
  done
fi
if [ -n "$COUNT_TYPE" ]; then
  found=0
  for f in meeting-chat-view.swift chat-popover-chrome.swift chat-popover-metrics.swift chat-skills-menu.swift; do
    grep -Fq "$COUNT_TYPE" "$SRC/$f" && found=1
  done
  [ "$found" = 1 ] || leg_tests=0
fi
report "$leg_tests" "chat suites and named tests are registered, the shared highlight and count style are adopted and the private chat tinting is gone"

# 5. Wiring, board copy, native dropdown boundary and comment hygiene.
leg_wiring=1
for term in 'What would you like to know?' 'Use @ to add a meeting or / to choose a skill.' 'This chat' 'Use for new chats' 'Can search all meetings' 'This chat can search your entire meeting library, including unattached meetings.' 'Keep /sum' 'Insert skill' 'Review before sending' 'Link your entire meeting library' 'Opens a shell in the agent folder. You choose which agent to run.' 'Private mode is on' 'In menu' 'Hidden from the Skills menu'; do
  grep -Rqs -- "$term" "$SRC" || leg_wiring=0
done
for term in 'Save as chat default' 'sidebarTitle = "Recent"' 'Ask about your meetings below.' 'Folder setup' 'Nothing runs until you click Start.'; do
  grep -Rqs -- "$term" "$SRC/meeting-chat-view.swift" "$SRC/chat-popover-chrome.swift" "$SRC/chat-popover-metrics.swift" "$SRC/chat-settings-inspector.swift" "$SRC/agent-terminal-screen.swift" && leg_wiring=0
done
grep -q 'static func searchMatch' "$SRC/design-system/tokens/muesli-theme.swift" && leg_wiring=0
grep -q 'searchMatchOpacity' "$SRC/design-system/tokens/muesli-theme.swift" && leg_wiring=0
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
files = sorted(p for p in glob.glob(os.path.join(src, '*.swift'))
               if os.path.basename(p).startswith(('chat-', 'meeting-chat-', 'agent-terminal-')))
counts = {}
for path in files:
    lines = open(path, encoding='utf-8', errors='replace').read().split('\n')
    for k, p in patterns.items():
        n = sum(1 for l in lines if not l.strip().startswith('//') and re.search(p, l))
        if n:
            counts.setdefault(k, {})[os.path.basename(path)] = n
expected = {'popover': {'meeting-chat-view.swift': 1}}
sys.exit(0 if counts == expected else 1)
PY
added_comments="$(git diff "$BASE_SHA" HEAD -- "$SRC" "$TESTS" 2>/dev/null | grep -E '^\+[^+]' | grep -E '//' | grep -Ei '(\bpacket\b|\bT0[0-9]{2}\b|\bREQ-[0-9]|\bAC-[0-9]|\bCHK-[0-9]|specs/system)' || true)"
[ -z "$added_comments" ] || leg_wiring=0
report "$leg_wiring" "board copy and wiring are present, old chat copy and the old Mist search tint are gone, no native dropdown is added and new comments name no packet or task id"

# 6. Design system entries, A1 component folders, README, HTML, DESIGN.md and token export.
leg_ds=1
[ -s "$APP/design-system/DESIGN.md" ] || leg_ds=0
python3 - "$APP/design-system" "$APP/assets/screenshots/components" "$APP/muesli-native/sources/muesli-native-app" <<'PY' || leg_ds=0
import json, os, re, subprocess, sys
ds, compshots, source_root = sys.argv[1], sys.argv[2], sys.argv[3]
m = json.load(open(os.path.join(ds, 'components.json')))
by_name = {c['name']: c for c in m['components']}
want = {
    'List row': 'list-row',
    'Side panel': 'side-panel',
    'Action panel': 'action-panel',
    'Stepped slider': 'stepped-slider',
    'Segmented control': 'segmented-control',
}
headings = ('**Anatomy.**', '**Variants and sizes.**', '**States.**', '**Keyboard and accessibility.**', '**Usage.**')
for name in want:
    if name not in by_name:
        sys.exit(1)
if 'badge' not in by_name['Side panel']['slots'] or 'key cap' not in by_name['Side panel']['slots']:
    sys.exit(1)
if 'header' not in by_name['Action panel']['slots'] or 'footer' not in by_name['Action panel']['slots']:
    sys.exit(1)
readme = open(os.path.join(ds, 'README.md')).read()
html = open(os.path.join(ds, 'muesli-design-system.html')).read()
anchors = set()
for line in readme.splitlines():
    if line.startswith('#'):
        title = line.lstrip('#').strip().lower()
        kept = ''.join(c for c in title if c.isalnum() or c in ' -')
        anchors.add(kept.replace(' ', '-'))
ids = set(re.findall(r'\sid="([^"]+)"', html))
index = open(os.path.join(compshots, 'index.md')).read()
sheet = open(os.path.join(compshots, 'contact-sheet.html')).read()
def mode_of(path):
    out = subprocess.run(['git', 'ls-files', '-s', '--', os.path.relpath(path)], capture_output=True, text=True).stdout
    return out.split(' ', 1)[0] if out else ''
def check_link(link, target_file, allowed_root, page_text):
    if not os.path.islink(link):
        return False
    expected = os.path.relpath(target_file, os.path.dirname(link))
    if os.readlink(link) != expected or mode_of(link) != '120000':
        return False
    resolved = os.path.normpath(os.path.join(os.path.dirname(link), expected))
    if not resolved.startswith(allowed_root + os.sep) or not os.path.isfile(resolved):
        return False
    return expected in page_text
for name, slug in want.items():
    entry = by_name[name]
    if entry.get('page') != 'components/' + slug + '/README.md':
        sys.exit(1)
    if entry.get('readme') != 'README.md#' + slug or slug not in anchors:
        sys.exit(1)
    if entry.get('html') != 'muesli-design-system.html#' + slug or slug not in ids:
        sys.exit(1)
    if ('#### ' + name + '\n') not in readme or ('id="' + slug + '"') not in html:
        sys.exit(1)
    folder = os.path.join(ds, 'components', slug)
    page = os.path.join(folder, 'README.md')
    if not os.path.isfile(page):
        sys.exit(1)
    if os.path.exists(os.path.join(ds, 'components', slug + '.md')):
        sys.exit(1)
    text = open(page).read()
    if not all(label in text for label in headings):
        sys.exit(1)
    rel_file = entry.get('file') or ''
    real_source = os.path.join(source_root, rel_file)
    if not rel_file or not os.path.isfile(real_source) or os.path.islink(real_source):
        sys.exit(1)
    if not check_link(os.path.join(folder, os.path.basename(rel_file)), real_source, source_root, text):
        sys.exit(1)
    gallery = entry.get('gallery') or ''
    real_png = os.path.join(compshots, 'dark', gallery + '.png')
    if not isinstance(gallery, str) or not gallery or gallery.endswith('.png') or '/' in gallery or not os.path.isfile(real_png):
        sys.exit(1)
    with open(real_png, 'rb') as handle:
        if handle.read(8) != b'\x89PNG\r\n\x1a\n':
            sys.exit(1)
    if not check_link(os.path.join(folder, gallery + '.png'), real_png, os.path.join(compshots, 'dark'), text):
        sys.exit(1)
    if ('./dark/' + gallery + '.png') not in index or ('src="dark/' + gallery + '.png"') not in sheet:
        sys.exit(1)
if any(name.endswith('.md') for name in os.listdir(os.path.join(ds, 'components'))):
    sys.exit(1)
for term in ['scrim', 'In menu', 'This chat', 'Provider default']:
    if term.lower() not in readme.lower() or term.lower() not in html.lower():
        sys.exit(1)
design = open(os.path.join(ds, 'DESIGN.md')).read()
for term in ['search highlight', 'chat window', 'scrim']:
    if term.lower() not in design.lower():
        sys.exit(1)
tokens = json.load(open(os.path.join(ds, 'tokens', 'tokens.json')))
blob = json.dumps(tokens).lower()
for term in ['chat', 'search']:
    if term not in blob:
        sys.exit(1)
PY
report "$leg_ds" "design system gives the changed chat components A1 component folders with five-heading README pages and relative symlinks, README and HTML anchors resolve, and DESIGN.md and the token export carry the chat and search highlight roles"

# 7. Docs, privacy and checkers at baseline.
leg_docs=1
grep -qi 'chat window' "$APP/changelog/v0.1.1.0.md" || leg_docs=0
grep -qi 'this chat' "$APP/feature-catalog/meeting-chat/chat-scope.md" || leg_docs=0
grep -qi 'this chat' "$APP/manual-testing-playbook/meeting-chat/chat-scope.md" || leg_docs=0
grep -qi 'link your entire meeting library' "$APP/feature-catalog/app-shell/agent-terminal.md" || leg_docs=0
grep -qi 'link your entire meeting library' "$APP/manual-testing-playbook/app-shell/agent-terminal.md" || leg_docs=0
grep -qi 'chat window' "$APP/ARCHITECTURE.md" || leg_docs=0
for doc in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json graph-metadata.json scripts/done-check.sh scripts/check_set.py mockups/DESIGN-NOTES.md; do
  [ -s "$PKT/$doc" ] || leg_docs=0
done
python3 -c 'import json,sys; json.load(open(sys.argv[1])); json.load(open(sys.argv[2]))' "$PKT/description.json" "$PKT/graph-metadata.json" || leg_docs=0
git ls-files "$PKT" | grep -Eiq '\.(png|jpe?g|gif|webp|avif)$' && leg_docs=0
git ls-files -z "$PKT" | xargs -0 grep -EIl '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' 2>/dev/null | grep -q . && leg_docs=0
cat_out="$(python3 -I "$APP/fork/conversion/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/fork/features.tsv" 2>&1 || true)"
echo "$cat_out" | grep -Eq 'entries=[0-9]+ anchors=[0-9]+ violations=1$' || leg_docs=0
play_out="$(python3 -I "$APP/fork/conversion/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 || true)"
echo "$play_out" | grep -Eq 'scenarios=[0-9]+ entries=[0-9]+ violations=0$' || leg_docs=0
conv_out="$(python3 -I "$APP/fork/conversion/convention_check.py" "$APP" 2>&1 || true)"
echo "$conv_out" | grep -q '^violations=0$' || leg_docs=0
img_out="$(python3 -I "$APP/fork/conversion/check_readme_images.py" --root . 2>&1 || true)"
echo "$img_out" | grep -q '^RESULT: PASS$' || leg_docs=0
report "$leg_docs" "packet docs exist, no image or email address is tracked in the packet, product docs name the chat changes and the checkers keep their baselines"

# 8. Render log bound to the code, the chat renders indexed, the board check recorded and the set valid.
leg_render=1
RENDER_LOG="$SCRATCH/render.log"
log_binds "$RENDER_LOG" || leg_render=0
grep -Eq 'SCREENSHOT-RENDER wrote [0-9]+ pictures' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q '^render exit=0$' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q 'recorded an issue' "$RENDER_LOG" 2>/dev/null && leg_render=0
SHOTS="$APP/assets/screenshots/screens"
for shot in 19-chat-window 19b-chat-window-conversation 19c-chat-window-sidebar 19d-chat-window-answering 19e-chat-model-picker 19f-chat-settings-docked 19g-chat-settings-overlay 19h-chat-answer-markdown 19i-chat-skills-menu 19j-chat-skills-slash 19k-chat-skills-manager 19l-chat-window-terminal 19m-chat-window-terminal-private; do
  [ -s "$SHOTS/dark/$shot.png" ] || leg_render=0
  grep -q "$shot" "$SHOTS/index.md" || leg_render=0
  grep -q "$shot" "$SHOTS/contact-sheet.html" || leg_render=0
done
board_rows="$(grep -c '^| \(Draft\|Docked\|Overlay\|Slash\|Manager\|Terminal\)' "$SCRATCH/board-check.md" 2>/dev/null || true)"
[ "${board_rows:-0}" = 6 ] || leg_render=0
check_out="$(python3 "$PKT/scripts/check_set.py" "$APP/assets/screenshots" 2>&1 || true)"
echo "$check_out" | tee "$SCRATCH/check-set.log" | grep -q '^RESULT: PASS$' || leg_render=0
report "$leg_render" "render log is bound with no issues, the chat renders are indexed, the six-board check is recorded and the set passes check_set.py with plain python3"

# 9. Board ledger: 009's six approved board rows are complete, set equal to the six
# approved audit-chat boards, and bind source and render hashes, viewports and the code SHA.
leg_ledger=1
LEDGER="$(dirname "$PKT")/board-ledger.json"
[ -s "$LEDGER" ] || leg_ledger=0
if [ -s "$LEDGER" ]; then
  python3 - "$LEDGER" "$HEAD_SHA" "${CODE_PATHS[@]}" <<'PY' || leg_ledger=0
import hashlib, json, os, re, subprocess, sys

ledger_path = sys.argv[1]
head = sys.argv[2]
code_paths = sys.argv[3:]
child = "009-chat-window"
expected_boards = {
    "Draft": ("builds/audit-chat/project/Draft.dc.html", "720x313", "19c-chat-window-sidebar"),
    "Docked": ("builds/audit-chat/project/Docked.dc.html", "1040x760", "19f-chat-settings-docked"),
    "Overlay": ("builds/audit-chat/project/Overlay.dc.html", "720x760", "19g-chat-settings-overlay"),
    "Slash": ("builds/audit-chat/project/Slash.dc.html", "720x620", "19j-chat-skills-slash"),
    "Manager": ("builds/audit-chat/project/Manager.dc.html", "760x600", "19k-chat-skills-manager"),
    "Terminal": ("builds/audit-chat/project/Terminal.dc.html", "720x760", "19l-chat-window-terminal"),
}
expected_ids = {f"REQ-{i:03d}" for i in range(1, 37)}

def fail():
    sys.exit(1)

def pick(row, names):
    for name in names:
        if name in row and row[name] not in (None, ""):
            return row[name]
    return None

def norm_hash(value):
    if not isinstance(value, str):
        return ""
    value = value.strip().lower()
    if value.startswith("sha256:"):
        value = value.split("sha256:", 1)[1]
    return value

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
    candidate = os.path.join(os.path.expanduser("~"), "muesli-recovery", source_id)
    return candidate if os.path.isfile(candidate) else None

def norm_viewport(value):
    if isinstance(value, dict):
        width = value.get("width")
        height = value.get("height")
        return f"{width}x{height}" if width is not None and height is not None else ""
    if not isinstance(value, str):
        return ""
    return value.strip().lower().replace("\u00d7", "x").replace(" ", "")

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

try:
    with open(ledger_path, encoding="utf-8") as handle:
        data = json.load(handle)
except Exception:
    fail()
rows = []
if isinstance(data, dict) and isinstance(data.get("boards"), list):
    rows = [row for row in data["boards"] if isinstance(row, dict) and row.get("child") == child]
elif isinstance(data, list):
    rows = [row for row in data if isinstance(row, dict) and row.get("child") == child]
if len(rows) != 6:
    fail()
by_board = {}
for row in rows:
    name = row.get("board")
    if name not in expected_boards or name in by_board:
        fail()
    by_board[name] = row
if set(by_board) != set(expected_boards):
    fail()
seen_ids = set()
shot_root = os.path.join("app", "assets", "screenshots", "screens")
for name, (source_id, viewport, shot) in expected_boards.items():
    row = by_board[name]
    for field in ("region", "fixture", "state", "route", "owner", "test"):
        value = pick(row, (field,))
        if not isinstance(value, str) or not value.strip():
            fail()
    if pick(row, ("source_id", "sourceId")) != source_id:
        fail()
    source_path = find_source(source_id)
    if source_path is None or norm_hash(pick(row, ("source_hash", "sourceHash"))) != sha256(source_path):
        fail()
    if norm_viewport(pick(row, ("viewport",))) != viewport:
        fail()
    render_path = pick(row, ("render_path", "renderPath", "render", "actual_render", "actualRender"))
    shot_file = os.path.join(shot_root, "dark", shot + ".png")
    if not isinstance(render_path, str) or not render_path.strip() or os.path.basename(render_path) != shot + ".png":
        fail()
    if not os.path.isfile(shot_file):
        fail()
    candidate = render_path if os.path.isabs(render_path) else os.path.join(os.getcwd(), render_path)
    if os.path.realpath(candidate) != os.path.realpath(shot_file):
        fail()
    with open(shot_file, "rb") as handle:
        if handle.read(8) != b"\x89PNG\r\n\x1a\n":
            fail()
    if norm_hash(pick(row, ("render_hash", "renderHash"))) != sha256(shot_file):
        fail()
    if not commit_bound(pick(row, ("code_sha", "codeSha")) or ""):
        fail()
    decision = pick(row, ("side_by_side", "sideBySideDecision", "side_by_side_decision", "sideBySide"))
    if not isinstance(decision, str) or not decision.strip().lower().startswith("pass"):
        fail()
    fixes = pick(row, ("fixes",))
    if isinstance(fixes, list) and all(isinstance(item, str) for item in fixes):
        fixes_text = "\n".join(fixes)
    elif isinstance(fixes, str):
        fixes_text = fixes
    else:
        fail()
    if not fixes_text.strip():
        fail()
    seen_ids.update(re.findall(r"REQ-\d{3}", fixes_text))
if not expected_ids <= seen_ids:
    fail()
sys.exit(0)
PY
fi
report "$leg_ledger" "board ledger rows for Draft, Docked, Overlay, Slash, Manager and Terminal are complete, set equal to the six approved audit-chat boards, and bind source and render hashes, exact viewports, render paths, bound code SHA, Pass decisions and all 30 findings mapped"

# 10. Common actions stay visible and clickable, Command-K stays the power path,
# no common action is reachable only through a shortcut menu and Return stays reserved for typing.
leg_visible=1
python3 - "$SRC" <<'PY' || leg_visible=0
import os, sys
src = sys.argv[1]
def read(name):
    with open(os.path.join(src, name), encoding="utf-8", errors="replace") as handle:
        return handle.read()
chrome = read("chat-popover-chrome.swift")
bar = read("design-system/organisms/muesli-action-bar.swift")
settings = read("chat-settings-inspector.swift")
metrics = read("chat-popover-metrics.swift")
skills = read("chat-skills-menu.swift")
manager = read("chat-skills-manager-view.swift")
terminal = read("agent-terminal-screen.swift")
view = read("meeting-chat-view.swift")
if "MuesliActionBar(" not in chrome or "onActions:" not in chrome:
    sys.exit(1)
for term in ('barButton("Actions"', 'MuesliShortcut("k", .command)', "Button(action: action)"):
    if term not in bar:
        sys.exit(1)
if "Reset" not in settings and "Reset" not in metrics:
    sys.exit(1)
if "Use for new chats" not in settings and "Use for new chats" not in metrics:
    sys.exit(1)
for term in ("Import SKILL.md…", "New skill", "Done", "Duplicate to edit…"):
    if term not in manager:
        sys.exit(1)
if "Manage…" not in skills and "Manage…" not in metrics:
    sys.exit(1)
for term in ("Prepare folder", "Start shell", "Change…"):
    if term not in terminal:
        sys.exit(1)
if "Review before sending" not in view and "Review before sending" not in skills and "Review before sending" not in metrics:
    sys.exit(1)
sys.exit(0)
PY
report "$leg_visible" "common actions stay visible and clickable with Command-K as the power path, no common action is only in a shortcut menu and the slash list keeps Return for review rather than sending"

# 11. Manual and VoiceOver rows: the only allowed FAILs.
manual_file="$SCRATCH/manual.md"
while IFS= read -r line; do
  case "$line" in
    "- [x] "*) say OK "${line#- \[x\] }" ;;
    "- [ ] Manual: "*) say FAIL "Manual: ${line#- \[ \] Manual: }" ;;
    "- [ ] VoiceOver: "*) say FAIL "VoiceOver: ${line#- \[ \] VoiceOver: }" ;;
  esac
done < "$manual_file"

exit "$fail"
