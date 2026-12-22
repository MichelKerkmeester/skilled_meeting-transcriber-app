#!/usr/bin/env bash
# Item completion check for the sidebar, empty states and experimental surfaces child.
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
SRC="$APP/native/sources/native-app"
DS="$SRC/design-system"
TESTS="$APP/native/tests/transcriber-tests"
PKT="specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental"
SCRATCH="$PKT/scratch"
MIN_TESTS=3234
TRAILER="Spec: system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental"
CODE_PATHS=("$SRC" "$TESTS" "$APP/native/Package.swift" "scripts/app.sh" "scripts/gate-config.sh" "$APP/design-system" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md" "$APP/maintenance/features.tsv")

# This build forks from the component library foundation commit recorded in the foundation contract note.
# When it is absent, fall back to the commit that added this packet so planning history is never
# treated as build history. Only commits carrying the 007 Spec trailer are checked.
PACKET_BASE="$(git log --diff-filter=A --format=%H -- "$PKT/spec.md" 2>/dev/null | tail -n 1 || true)"
FOUNDATION_SHA=""
if [ -f "$SCRATCH/011-contract.md" ]; then
  FOUNDATION_SHA="$(sed -n 's/^foundation=//p' "$SCRATCH/011-contract.md" 2>/dev/null | head -n 1 | tr -d '[:space:]')"
  if ! [[ "$FOUNDATION_SHA" =~ ^[0-9a-f]{40}$ ]] || ! git cat-file -e "${FOUNDATION_SHA}^{commit}" 2>/dev/null; then
    FOUNDATION_SHA=""
  fi
fi
BASE_SHA="${FOUNDATION_SHA:-$PACKET_BASE}"

HEAD_SHA="$(git rev-parse HEAD 2>/dev/null || true)"

# 1. Build commits after the 011 foundation base carry the packet trailer and a body.
leg_commits=1
if [ -z "$HEAD_SHA" ] || [ -z "$BASE_SHA" ]; then
  leg_commits=0
else
  count=0
  while IFS= read -r sha; do
    [ -n "$sha" ] || continue
    body="$(git log --format=%B -n 1 "$sha" 2>/dev/null || true)"
    if printf '%s\n' "$body" | grep -Fqx "$TRAILER"; then
      count=$((count + 1))
      lines="$(printf '%s\n' "$body" | grep -Fv 'Spec: ' | grep -v '^Commit-Id:' | grep -v '^$' | grep -c . || true)"
      [ "${lines:-0}" -ge 2 ] || leg_commits=0
    fi
  done < <(git rev-list "$BASE_SHA..HEAD" 2>/dev/null)
  [ "$count" -ge 2 ] || leg_commits=0
fi
report "$leg_commits" "branch carries at least 2 build commits after the 011 foundation commit with a body and the packet Spec trailer"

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

# 3. Two passing gate runs at or above the floor with equal counts and the named suites.
leg_gate=1
for n in 1 2; do
  g="$SCRATCH/gate$n.log"
  log_binds "$g" || leg_gate=0
  tail -n 1 "$g" 2>/dev/null | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg_gate=0
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null || leg_gate=0
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed|recorded an issue|with [1-9][0-9]* failures?' "$g" 2>/dev/null; then leg_gate=0; fi
  tests="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null | tail -n 1 | awk '{print $4}')"
  [ -n "$tests" ] && [ "$tests" -ge "$MIN_TESTS" ] 2>/dev/null || leg_gate=0
  for suite in 'Design review experimental' 'Design system manifest' 'Design system catalog' 'Design system conventions' 'Design token export'; do
    grep -Fq "Suite \"$suite\" passed" "$g" 2>/dev/null || leg_gate=0
  done
done
c1="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate1.log" 2>/dev/null | tail -n 1)"
c2="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate2.log" 2>/dev/null | tail -n 1)"
[ -n "$c1" ] && [ "$c1" = "$c2" ] || leg_gate=0
report "$leg_gate" "two bound gate runs passed with zero failures at or above $MIN_TESTS tests and equal counts, with the new and design-system suites passed"

# 4. Named tests exist and the board copy and action wiring are present.
leg_tests=1
filters="$(awk '/^GATE_TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/gate-config.sh)"
for suite in DesignReviewExperimentalTests ResponsiveSidebarTests SidebarSectionTests DesignSystemManifestTests DesignSystemCatalogTests DesignSystemConventionTests; do
  grep -qx "$suite" <<< "$filters" || leg_tests=0
done
T="$TESTS/design-review-experimental-tests.swift"
[ -s "$T" ] || leg_tests=0
for term in '@Suite("Design review experimental")' 'sidebarUpdateRowKeepsLabelWhole' 'sidebarUpdateAnnouncesAvailability' 'sidebarCountColumnStableOnHoverAndFocus' 'sidebarNewTagRetiresAfterVisit' 'compactOverlayFocusAndDismissContract' 'compactRailTooltipAndFocusRing' 'timeTurnerSetupCardForEmptyHistory' 'timeTurnerHistoryKeepsBrowsing' 'timeTurnerPopulatedHeaderAlignment' 'timeTurnerActionBarAndFocusReturn' 'timeTurnerPermissionRecheckDoesNotEnable' 'vidshotsBlockedOpensExperimental' 'vidshotsActionBarShowsPrivacyAskActions' 'vidshotsReadyStartIsCentral' 'vidshotsBlockersDifferByCause' 'vidshotsActionPanelValidCommand' 'vidshotsPickerEscapeReturnsToStart' 'emptyMeetingsSinglePane' 'emptyMeetingsActionsAndShortcut' 'emptyMeetingsFilteredMissOffersClearFilters' 'emptyMeetingsHidesUnavailableTools' 'compactRailTitleFirstRows' 'compactRailSingleListLevel' 'compactRailExplicitColumnsHorizontal' 'compactRailHidesPreviewBeforeTitles' 'compactRailPathKeepsScope' 'compactRailFooterCommands' 'emptyPeopleStartingPoints' 'emptyPeopleUnnamedMeetingRoute' 'emptyPeopleHidesSortAndScope' 'emptyPeopleKeyboardAndFocusReturn' 'emptyDictationsShowsHoldAndRelease' 'emptyDictationsKeyMatchesBinding' 'emptyDictationsChangeShortcutRoute' 'emptyDictationsMissingStates' 'dictionarySuggestionsExplainAndAnnounce' 'dictionaryEmptyCenteredAndKeyboardActions' 'emptyStatesShareCreationActions'; do
  grep -Fq "$term" "$T" || leg_tests=0
done
for term in 'Find something you saw earlier' 'Focused window only' 'Storage on this Mac' 'Pause or exclude apps' 'Capture starts only when you confirm.' 'Screen history off' 'Set up Time Turner'; do
  grep -Rqs "$term" "$SRC/time-turner-page.swift" "$SRC/time-turner-view.swift" "$SRC/time-turner-setup-card.swift" || leg_tests=0
done
for term in 'Record a Vidshot' 'Narrate a window or a selected screen region.' 'Vidshot is off' 'Turn it on in Settings under Experimental.' 'Open settings'; do
  grep -Fq "$term" "$SRC/activity-feed-view.swift" || leg_tests=0
done
for term in 'No people yet' 'Name speakers in a meeting to add them here.' 'No meetings yet' 'Record a meeting or use an audio file.' 'New meeting' 'Import audio' 'Clear filters'; do
  grep -Rqs "$term" "$SRC/people-view.swift" "$SRC/meetings-view.swift" || leg_tests=0
done
for term in 'Dictate into any text field' 'Place your cursor where you want the text.' 'Release to insert.' 'Change shortcut' 'No dictations yet'; do
  grep -Fq "$term" "$SRC/dictations-view.swift" || leg_tests=0
done
grep -Fq 'struct TranscriberUpdateBadge' "$DS/atoms/update-badge.swift" || leg_tests=0
grep -Fq 'prompt' "$DS/atoms/key-cap.swift" || leg_tests=0
grep -Fq 'blocker' "$DS/molecules/notice.swift" || leg_tests=0
grep -Fq 'struct TranscriberCreationActions' "$DS/molecules/creation-actions.swift" || leg_tests=0
grep -Fq 'TranscriberCreationActions(' "$SRC/people-view.swift" || leg_tests=0
grep -Fq 'TranscriberCreationActions(' "$SRC/meetings-view.swift" || leg_tests=0
report "$leg_tests" "the new suite and its named tests are registered, the board copy is present and the shared component variants exist"

# 5. Wiring, native dropdown boundary and comment hygiene.
leg_wiring=1
# 011 moved sidebar-view.swift into the design-system organisms tier before this lane started.
grep -Fq 'TranscriberUpdateBadge(' "$DS/organisms/sidebar-view.swift" || leg_wiring=0
grep -Fq 'compactDetailWidthThreshold' "$SRC/meetings-list-layout.swift" || leg_wiring=0
grep -Fq 'TranscriberMetrics(factor: factor).rem(compactDetailWidthThreshold)' "$SRC/meetings-list-layout.swift" || leg_wiring=0
grep -Fq 'TimeTurnerSetupCard' "$SRC/time-turner-page.swift" || leg_wiring=0
grep -Fq '.blocker' "$SRC/activity-feed-view.swift" || leg_wiring=0
grep -Fq 'chrome' "$SRC/dashboard-root-view.swift" || leg_wiring=0
grep -Fq 'timeTurner' "$SRC/meetings-list-layout.swift" || leg_wiring=0
grep -Fq 'Open meeting' "$SRC/meetings-view.swift" || grep -Fq 'Open meeting' "$SRC/meetings-list-layout.swift" || grep -Fq 'Open meeting' "$SRC/meetings-folder-browser.swift" || leg_wiring=0
# Native menu boundary counts are recaptured from the recorded 011 foundation commit (BASE_SHA)
# so the comparison is 011's landed tree, never the older planning head.
python3 - "$SRC" "$BASE_SHA" <<'PY' || leg_wiring=0
import glob, os, re, subprocess, sys
src, base = sys.argv[1], sys.argv[2]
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
def count_map(entries):
    counts = {}
    for name, text in entries:
        lines = text.split('\n')
        for k, p in patterns.items():
            n = sum(1 for l in lines if not l.strip().startswith('//') and re.search(p, l))
            if n:
                counts.setdefault(k, {})[name] = n
    return counts
if not re.fullmatch(r'[0-9a-f]{40}', base or ''):
    sys.exit(1)
current = count_map((os.path.basename(path), open(path, encoding='utf-8', errors='replace').read()) for path in sorted(glob.glob(os.path.join(src, '*.swift'))))
listed = subprocess.run(['git', 'ls-tree', '--name-only', f'{base}:{src}'], capture_output=True, text=True)
if listed.returncode != 0:
    sys.exit(1)
baseline_entries = []
for name in sorted(listed.stdout.split()):
    if not name.endswith('.swift'):
        continue
    blob = subprocess.run(['git', 'show', f'{base}:{src}/{name}'], capture_output=True)
    if blob.returncode != 0:
        sys.exit(1)
    baseline_entries.append((name, blob.stdout.decode('utf-8', errors='replace')))
baseline = count_map(baseline_entries)
sys.exit(0 if current == baseline else 1)
PY
added_comments="$(git diff "$BASE_SHA" HEAD -- "$SRC" "$TESTS" 2>/dev/null | grep -E '^\+[^+]' | grep -E '//' | grep -Ei '(\b007\b|packet|\bT0[0-9]{2}\b|\bREQ-[0-9]|\bAC-[0-9]|\bCHK-[0-9]|specs/system)' || true)"
[ -z "$added_comments" ] || leg_wiring=0
added_tint="$(git diff "$BASE_SHA" HEAD -- "$SRC" 2>/dev/null | grep -E '^\+[^+]' | grep -E 'SearchExcerptHighlight|highlightTerms|snippetText|subtitleHighlights|highlighted|searchMatch|Mue""sliMatchCount' || true)"
[ -z "$added_tint" ] || leg_wiring=0
report "$leg_wiring" "the update badge, Time Turner setup card, Vidshots blocker, action bar wiring and compact rail names are wired, no native dropdown over the 011 foundation baseline, private search highlight or match count is added and new comments name no packet or task id"

# 6. Design-system entries, README headings, HTML anchors, pages and gallery shots.
leg_ds=1
python3 - "$APP/design-system" "$APP/assets/screenshots/components" <<'PY' || leg_ds=0
import json, os, sys
ds, comp = sys.argv[1], sys.argv[2]
m = json.load(open(os.path.join(ds, 'components.json')))
by_name = {c['name']: c for c in m['components']}
upd = by_name.get('Update badge')
if not upd or upd['tier'] != 1:
    sys.exit(1)
if not any(set(a['values']) == {'label', 'indicator'} for a in upd.get('axes', [])):
    sys.exit(1)
key = by_name.get('Key cap')
if not key or not any(set(a['values']) == {'inline', 'prompt'} for a in key.get('axes', [])):
    sys.exit(1)
notice = by_name.get('Notice')
if not notice or not any('blocker' in a.get('values', []) for a in notice.get('axes', [])):
    sys.exit(1)
creation = by_name.get('Creation actions')
if not creation or creation['tier'] != 1 or creation['file'] != 'design-system/molecules/creation-actions.swift':
    sys.exit(1)
readme = open(os.path.join(ds, 'README.md')).read()
for anchor in ['#### Update badge\n', '#### Key cap\n', '#### Notice\n', '#### Creation actions\n']:
    if anchor not in readme:
        sys.exit(1)
html = open(os.path.join(ds, 'design-system.html')).read()
for anchor in ['id="update-badge"', 'id="key-cap"', 'id="notice"', 'id="creation-actions"']:
    if anchor not in html:
        sys.exit(1)
headings = ('**Anatomy.**', '**Variants and sizes.**', '**States.**', '**Keyboard and accessibility.**', '**Usage.**')
for page in ['update-badge/README.md', 'key-cap/README.md', 'notice/README.md', 'creation-actions/README.md']:
    text = open(os.path.join(ds, 'components', page)).read()
    if any(h not in text for h in headings):
        sys.exit(1)
for gallery in ['update-badge', 'creation-actions']:
    shot = os.path.join(comp, 'dark', gallery + '.png')
    if not os.path.isfile(shot):
        sys.exit(1)
    index = open(os.path.join(comp, 'index.md')).read()
    sheet = open(os.path.join(comp, 'contact-sheet.html')).read()
    if f'[dark](./dark/{gallery}.png)' not in index:
        sys.exit(1)
    if f'src="dark/{gallery}.png"' not in sheet:
        sys.exit(1)
PY
report "$leg_ds" "design system registers Update badge, Key cap prompt size, Notice blocker and Creation actions with README entries, HTML anchors, component folder READMEs and gallery shots"

# 7. Docs, privacy and checkers at baseline.
leg_docs=1
for doc in spec.md plan.md tasks.md acceptance-criteria.md checklist.md description.json graph-metadata.json scripts/done-check.sh; do
  [ -s "$PKT/$doc" ] || leg_docs=0
done
python3 -c 'import json,sys; json.load(open(sys.argv[1])); json.load(open(sys.argv[2]))' "$PKT/description.json" "$PKT/graph-metadata.json" || leg_docs=0
python3 - "$PKT" <<'PY' || leg_docs=0
import glob, os, sys
for path in sorted(glob.glob(os.path.join(sys.argv[1], '*.md'))):
    text = open(path, encoding='utf-8', errors='replace').read()
    if '\u2014' in text or ';' in text:
        sys.exit(1)
PY
git ls-files "$PKT" | grep -Eiq '\.(png|jpe?g|gif|webp|avif)$' && leg_docs=0
git ls-files -z "$PKT" | xargs -0 grep -EIl '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' 2>/dev/null | grep -q . && leg_docs=0
[ -s "$APP/design-system/DESIGN.md" ] || leg_docs=0
grep -Fqi 'update badge' "$APP/design-system/DESIGN.md" || leg_docs=0
grep -Fq 'Time Turner' "$APP/changelog/v0.1.1.0.md" || leg_docs=0
grep -Fqi 'vidshots' "$APP/changelog/v0.1.1.0.md" || leg_docs=0
cat_out="$(python3 -I "scripts/checks/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/maintenance/features.tsv" 2>&1 || true)"
echo "$cat_out" | tail -n 1 | grep -Eq '^entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+$' || leg_docs=0
cat_violations="$(echo "$cat_out" | tail -n 1 | sed -E 's/.*violations=([0-9]+)$/\1/')"
[ -n "$cat_violations" ] && [ "$cat_violations" -le 40 ] 2>/dev/null || leg_docs=0
play_out="$(python3 -I "scripts/checks/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 || true)"
echo "$play_out" | grep -Eq 'violations=0$' || leg_docs=0
conv_out="$(python3 -I "scripts/checks/convention_check.py" "$APP" 2>&1 || true)"
echo "$conv_out" | grep -q '^violations=0$' || leg_docs=0
img_out="$(python3 -I "scripts/checks/check_readme_images.py" --root . 2>&1 || true)"
echo "$img_out" | grep -q '^RESULT: PASS$' || leg_docs=0
report "$leg_docs" "packet docs exist, no image or email address is tracked, DESIGN.md and changelog name the surfaces, and the checkers keep their baselines"

# 8. Render log bound to the code, the board renders indexed and the check set passes with plain python3.
leg_render=1
RENDER_LOG="$SCRATCH/render.log"
log_binds "$RENDER_LOG" || leg_render=0
grep -Eq 'SCREENSHOT-RENDER wrote [0-9]+ pictures' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q '^render exit=0$' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q 'recorded an issue' "$RENDER_LOG" 2>/dev/null && leg_render=0
SHOTS="$APP/assets/screenshots/screens"
for shot in 24-time-turner 25-vidshots 03-meetings-empty 13-people-empty 16-dictations-empty 18-dictionary-empty 23e-sidebar-settings-update 01s-sidebar-compact-rail-600 01t-sidebar-compact-overlay-600 01z-meetings-compact-rail-740; do
  [ -s "$SHOTS/dark/$shot.png" ] || leg_render=0
  grep -q "$shot" "$SHOTS/index.md" || leg_render=0
  grep -q "$shot" "$SHOTS/contact-sheet.html" || leg_render=0
done
[ -s "$APP/assets/screenshots/components/dark/creation-actions.png" ] || leg_render=0
check_out="$(python3 "$PKT/scripts/check_set.py" "$APP/assets/screenshots" 2>&1 || true)"
echo "$check_out" | tee "$SCRATCH/check-set.log" | grep -q '^RESULT: PASS$' || leg_render=0
report "$leg_render" "render log is bound with no issues, the board renders and the compact rail render are indexed and the set passes check_set.py with plain python3"

# 9. Board ledger: 007's six approved board rows are complete, set equal to the six
# approved audit-experimental boards, and bind source and render hashes, viewports and the code SHA.
leg_ledger=1
LEDGER="$(dirname "$PKT")/board-ledger.json"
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
child = "007-sidebar-empty-and-experimental"
expected_boards = {
    "History": {
        "source_id": "builds/audit-experimental/project/History.dc.html",
        "viewport": (1440, 900),
        "render": "app/assets/screenshots/screens/dark/24-time-turner.png",
    },
    "Vidshots": {
        "source_id": "builds/audit-experimental/project/Vidshots.dc.html",
        "viewport": (1440, 900),
        "render": "app/assets/screenshots/screens/dark/25-vidshots.png",
    },
    "Library": {
        "source_id": "builds/audit-experimental/project/Library.dc.html",
        "viewport": (1440, 900),
        "render": "app/assets/screenshots/screens/dark/03-meetings-empty.png",
    },
    "People": {
        "source_id": "builds/audit-experimental/project/People.dc.html",
        "viewport": (1440, 900),
        "render": "app/assets/screenshots/screens/dark/13-people-empty.png",
    },
    "Dictation": {
        "source_id": "builds/audit-experimental/project/Dictation.dc.html",
        "viewport": (740, 900),
        "render": "app/assets/screenshots/screens/dark/16-dictations-empty.png",
    },
    "Rail": {
        "source_id": "builds/audit-experimental/project/Rail.dc.html",
        "viewport": (740, 900),
        "render": "app/assets/screenshots/screens/dark/01z-meetings-compact-rail-740.png",
    },
}
expected_ids = {f"REQ-{i:03d}" for i in range(1, 30)}

def fail():
    sys.exit(1)

try:
    with open(ledger_path, encoding="utf-8") as handle:
        data = json.load(handle)
except Exception:
    fail()
if isinstance(data, dict):
    boards = data.get("boards")
elif isinstance(data, list):
    boards = data
else:
    boards = None
if not isinstance(boards, list):
    fail()
rows = [row for row in boards if isinstance(row, dict) and row.get("child") == child]
if len(rows) != len(expected_boards):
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

def viewport_ok(value, width, height):
    if isinstance(value, dict):
        return value.get("width") == width and value.get("height") == height
    if isinstance(value, str):
        numbers = re.findall(r"\d+", value)
        return len(numbers) >= 2 and int(numbers[0]) == width and int(numbers[1]) == height
    return False

seen_ids = set()
for name, spec in expected_boards.items():
    row = by_board[name]
    for field in ("region", "fixture", "state", "route", "owner", "test"):
        value = row.get(field)
        if not isinstance(value, str) or not value.strip():
            fail()
    if row.get("source_id") != spec["source_id"]:
        fail()
    if not re.fullmatch(r"[0-9a-f]{64}", row.get("source_hash") or ""):
        fail()
    source_path = find_source(spec["source_id"])
    if source_path is None or sha256(source_path) != row["source_hash"]:
        fail()
    width, height = spec["viewport"]
    if not viewport_ok(row.get("viewport"), width, height):
        fail()
    render_path = row.get("render_path")
    if render_path != spec["render"]:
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
    seen_ids.update(re.findall(r"REQ-\d{3}", fixes_text))
if not expected_ids <= seen_ids:
    fail()
sys.exit(0)
PY
fi
report "$leg_ledger" "board ledger rows for History, Vidshots, Library, People, Dictation and Rail are complete, set equal to the six approved boards, and bind source and render hashes and the code SHA"

# 10. Manual and VoiceOver rows: the only allowed FAILs.
manual_file="$SCRATCH/manual.md"
if [ -s "$manual_file" ]; then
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

exit "$fail"
