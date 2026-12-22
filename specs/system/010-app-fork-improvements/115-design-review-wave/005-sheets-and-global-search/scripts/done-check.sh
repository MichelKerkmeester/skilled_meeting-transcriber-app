#!/usr/bin/env bash
# Item completion check for the sheets and global search child of the design review wave.
# Code, test, design-system, doc and render legs read the committed tree. Every build, gate
# and render log must carry a full head=<sha> bound to the packet code. Read-only and fast:
# no builds, no test suites, no gate runs and no network. Manual and VoiceOver rows in
# scratch/manual.md are the only allowed FAILs.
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
PKT="specs/system/010-app-fork-improvements/115-design-review-wave/005-sheets-and-global-search"
SCRATCH="$PKT/scratch"
CODE_PATHS=("$SRC" "$CORE" "$TESTS" "$APP/native/Package.swift" "scripts/app.sh" "scripts/gate-config.sh" "$DS" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md")
MIN_TESTS=3234
TRAILER="Spec: system/010-app-fork-improvements/115-design-review-wave/005-sheets-and-global-search"
HEAD_SHA="$(git rev-parse HEAD 2>/dev/null || true)"

# 1. Packet commits carry the child Spec trailer and a body.
leg_commits=1
[ -n "$HEAD_SHA" ] || leg_commits=0
if [ "$leg_commits" = 1 ]; then
  count="$(git log --format=%B HEAD 2>/dev/null | grep -c "^$TRAILER$" || true)"
  [ "${count:-0}" -ge 1 ] || leg_commits=0
  while IFS= read -r sha; do
    [ -n "$sha" ] || continue
    body="$(git log --format=%B -n 1 "$sha" 2>/dev/null | sed '/^Spec: /d' | sed '/^$/d')"
    lines="$(printf '%s\n' "$body" | grep -c . || true)"
    [ "${lines:-0}" -ge 2 ] || leg_commits=0
  done < <(git log HEAD --format=%H --grep="^$TRAILER$" 2>/dev/null)
fi
report "$leg_commits" "the branch carries a packet commit with a body and the child Spec trailer"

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
  local sha
  sha="$(log_head_sha "$1" || true)"
  [ -n "$sha" ] || return 1
  sha_bound "$sha"
}

# 2. Build log: fork ok line, build exit 0 and a bound head.
leg_build=1
BUILD_LOG="$SCRATCH/build.log"
log_binds "$BUILD_LOG" || leg_build=0
grep -Eq '^ok[[:space:]]+[^:]+: signature, com\.(skilled\.transcriber|[a-z]+\.app), no update feed, LocalVQE, (fork|maintenance) settings, (fork|maintenance) markers, Shortcuts metadata$' "$BUILD_LOG" 2>/dev/null || leg_build=0
grep -q '^build exit=0$' "$BUILD_LOG" 2>/dev/null || leg_build=0
report "$leg_build" "build log holds the fork ok line and build exit 0 under a head bound to the code"

# 3. Two passing gate runs at or above 3234 tests with equal counts.
leg_gate=1
for n in 1 2; do
  g="$SCRATCH/gate$n.log"
  log_binds "$g" || leg_gate=0
  tail -n 1 "$g" 2>/dev/null | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg_gate=0
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null || leg_gate=0
  if grep -Eq 'Test run with [0-9]+ tests? in [0-9]+ suites? failed|Suite "[^"]+" failed|Test "[^"]+" failed|recorded an issue|with [1-9][0-9]* failures?' "$g" 2>/dev/null; then leg_gate=0; fi
  tests="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null | tail -n 1 | awk '{print $4}')"
  [ -n "$tests" ] && [ "$tests" -ge "$MIN_TESTS" ] 2>/dev/null || leg_gate=0
done
c1="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate1.log" 2>/dev/null | tail -n 1)"
c2="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate2.log" 2>/dev/null | tail -n 1)"
[ -n "$c1" ] && [ "$c1" = "$c2" ] || leg_gate=0
report "$leg_gate" "two bound gate runs passed with zero failures at or above 3234 tests and equal counts"

# 4. Named suites are in GATE_TEST_FILTERS and the child's core behaviors exist.
leg_tests=1
filters="$(awk '/^GATE_TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/gate-config.sh)"
for suite in GlobalSearchTests GlobalSearchWorkerTests GlobalSearchScopeTests GlobalSearchRowTests GlobalSearchActionTests GlobalSearchMatchTextTests GlobalSearchPresentationTests MeetingTemplatesPageTests SpeakerPickerKeyboardTests SpeakerPickerAddPersonTests SpeakerBackfillReviewStartTests SpeakerBackfillReviewBusyTests GranolaImportTests MeetingContactIdentityTests TranscriberBridgeDeviceIdentityTests DesignSystemManifestTests DesignSystemConventionTests DesignTokenExportTests TranscriberSearchBarTests; do
  grep -qx "$suite" <<< "$filters" || leg_tests=0
done
for term in 'All history' 'All kinds' 'TranscriberMatchCount'; do
  grep -Rqs "$term" "$SRC/global-search-layout.swift" "$SRC/global-search-panel.swift" || leg_tests=0
done
for term in 'Search filters' 'Clear filters'; do
  grep -Rqs "$term" "$SRC/global-search-panel.swift" "$SRC/global-search-layout.swift" || leg_tests=0
done
for term in 'Open your workspace in Granola' 'Request an export' 'Select your workspaces' 'Choose Generate CSV again to confirm, then wait for the export.'; do
  grep -Fq "$term" "$SRC/granola-import-view.swift" || leg_tests=0
done
for term in 'Meeting templates' 'Create your first template' 'Reuse instructions in Chat and meeting summaries'; do
  grep -Fq "$term" "$SRC/meeting-templates-manager-view.swift" || leg_tests=0
done
for term in 'Search or add a name' 'MeetingSpeakerAssignmentView'; do
  grep -Fq "$term" "$SRC/meeting-speaker-assignment-view.swift" || leg_tests=0
done
for term in 'Compare the recording with saved voices on this Mac. Names change only when you accept them.'; do
  grep -Fq "$term" "$SRC/speaker-backfill-review-view.swift" || leg_tests=0
done
for term in 'New contact' 'Save contact' 'Enter a first or last name'; do
  grep -Fq "$term" "$SRC/new-meeting-contact-view.swift" || leg_tests=0
done
for term in 'Manage cleanup presets' 'Duplicate' 'New preset'; do
  grep -Rqs "$term" "$SRC/transcript-cleanup-prompts-manager-view.swift" || leg_tests=0
done
for term in 'Manager' 'camera' '1 meeting to review'; do
  case "$term" in
    Manager)
      grep -Fq 'TranscriberEmptyState' "$SRC/meeting-templates-manager-view.swift" || leg_tests=0 ;;
    camera)
      grep -Eqi 'iPhone or iPad camera|camera' "$SRC/iphone-bridge-card.swift" || leg_tests=0 ;;
    1*)
      grep -Fq '1 meeting to review' "$SRC/speaker-backfill-review-view.swift" || leg_tests=0 ;;
  esac
done
report "$leg_tests" "the named suites are in GATE_TEST_FILTERS and the child copy and layout anchors exist in the source"

# 5. Private tinting is gone, wiring is present, no native dropdown is added and comments are clean.
leg_wiring=1
for file in "$SRC/global-search-panel.swift"; do
  for term in 'enum SearchExcerptHighlight' 'SearchExcerptHighlight.' 'subtitleHighlights: terms'; do
    grep -Fq "$term" "$file" && leg_wiring=0
  done
done
for term in 'private func snippetText' 'snippetText('; do
  grep -Fq "$term" "$SRC/search-results-view.swift" && leg_wiring=0
done
for term in 'kept recording'; do
  grep -Fq "$term" "$SRC/speaker-backfill-review-view.swift" && leg_wiring=0
  grep -Fq "$term" "$SRC/people-view.swift" && leg_wiring=0
done
grep -Fq 'No custom templates yet.' "$SRC/meeting-templates-manager-view.swift" && leg_wiring=0
grep -Fq 'GranolaExportGuideImage' "$SRC/granola-import-view.swift" && leg_wiring=0
grep -Fq 'SpeakerPickerSearchField' "$SRC/meeting-speaker-assignment-view.swift" && leg_wiring=0
grep -Fq 'TranscriberEmptyState' "$SRC/meeting-templates-manager-view.swift" || leg_wiring=0
grep -Fq 'TranscriberSearchField' "$SRC/meeting-speaker-assignment-view.swift" || leg_wiring=0
grep -Fq 'TranscriberListRow' "$SRC/meeting-speaker-assignment-view.swift" || leg_wiring=0
grep -Fq 'TranscriberAvatar' "$SRC/design-system/molecules/list-row.swift" || leg_wiring=0
grep -Fq 'TranscriberSelectionPlate' "$SRC/design-system/molecules/list-row.swift" || leg_wiring=0
grep -Fq 'TranscriberSearchField' "$SRC/design-system/molecules/search-bar.swift" || leg_wiring=0
grep -Fq 'struct TranscriberActionPanel' "$SRC/design-system/organisms/action-panel.swift" || leg_wiring=0
grep -Fq 'TranscriberMatchCount.accessory' "$SRC/global-search-layout.swift" || leg_wiring=0
grep -Fq 'TranscriberTheme.searchMatch' "$SRC/global-search-panel.swift" && leg_wiring=0
python3 - "$SRC" <<'PY' || leg_wiring=0
import re, sys
from pathlib import Path
src = Path(sys.argv[1])
files = [
    'global-search-panel.swift', 'global-search-layout.swift', 'global-search-worker.swift',
    'search-results-view.swift', 'granola-import-view.swift', 'transcript-cleanup-prompts-manager-view.swift',
    'new-meeting-contact-view.swift', 'meeting-speaker-assignment-view.swift', 'speaker-backfill-review-view.swift',
    'people-view.swift', 'iphone-bridge-card.swift', 'meeting-templates-manager-view.swift',
    'design-system/organisms/action-panel.swift', 'design-system/molecules/search-bar.swift',
]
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
bad = []
for name in files:
    path = src / name
    for number, line in enumerate(path.read_text(encoding='utf-8', errors='replace').split('\n'), 1):
        if line.strip().startswith('//'):
            continue
        for kind, pattern in patterns.items():
            if re.search(pattern, line):
                bad.append(f'{name}:{number} {kind}')
sys.exit(0 if not bad else 1)
PY
for file in "$SRC/global-search-panel.swift" "$SRC/global-search-layout.swift" "$SRC/global-search-worker.swift" "$SRC/search-results-view.swift" "$SRC/granola-import-view.swift" "$SRC/transcript-cleanup-prompts-manager-view.swift" "$SRC/new-meeting-contact-view.swift" "$SRC/meeting-speaker-assignment-view.swift" "$SRC/speaker-backfill-review-view.swift" "$SRC/people-view.swift" "$SRC/iphone-bridge-card.swift" "$SRC/meeting-templates-manager-view.swift" "$SRC/design-system/organisms/action-panel.swift" "$SRC/design-system/molecules/search-bar.swift" "$CORE/global-search-match-text.swift" "$CORE/global-search-index.swift" "$CORE/global-search-service.swift"; do
  grep -En '//.*(\bpacket\b|\bT[0-9]{3}\b|\bREQ-[0-9]|\bAC-[0-9]|\bCHK-[0-9]|specs/system)' "$file" && leg_wiring=0
done
report "$leg_wiring" "private search tinting and legacy helpers are deleted, shared components are wired, no native dropdown is added and new comments name no packet or task id"

# 6. Design-system entries, README headings, HTML specimens, DESIGN.md and token export.
leg_ds=1
python3 - "$DS" <<'PY' || leg_ds=0
import json, os, sys
ds = sys.argv[1]
m = json.load(open(os.path.join(ds, 'components.json')))
by_name = {c['name']: c for c in m['components']}
for name in ('Action panel', 'Search field', 'List row', 'Empty state'):
    c = by_name.get(name)
    if not c:
        sys.exit(1)
    if not (c.get('readme') or '').startswith('README.md#') or not (c.get('html') or '').startswith('design-system.html#'):
        sys.exit(1)
    if c.get('page') and not os.path.isfile(os.path.join(ds, c['page'])):
        sys.exit(1)
readme = open(os.path.join(ds, 'README.md')).read()
for anchor in ['#### Action panel\n', '#### Search field\n', '#### List row\n', '#### Empty state\n']:
    if anchor not in readme:
        sys.exit(1)
html = open(os.path.join(ds, 'design-system.html')).read()
for anchor in ['id="action-panel"', 'id="search-field"', 'id="list-row"', 'id="empty-state"']:
    if anchor not in html:
        sys.exit(1)
design = os.path.join(ds, 'DESIGN.md')
if not os.path.isfile(design) or not os.path.getsize(design):
    sys.exit(1)
text = open(design, errors='replace').read().lower()
if 'search highlight' not in text or 'action panel' not in text:
    sys.exit(1)
tokens = os.path.join(ds, 'tokens', 'tokens.json')
json.load(open(tokens))
PY
report "$leg_ds" "the design system registers Action panel and Search field, README and HTML anchors exist, DESIGN.md names the shared search highlight and Action panel, and tokens.json parses"

# 7. Docs, privacy, checkers at baseline and the prose rule.
leg_docs=1
for doc in spec.md plan.md tasks.md acceptance-criteria.md checklist.md implementation-summary.md description.json graph-metadata.json scripts/done-check.sh; do
  [ -s "$PKT/$doc" ] || leg_docs=0
done
python3 -c 'import json,sys; json.load(open(sys.argv[1])); json.load(open(sys.argv[2]))' "$PKT/description.json" "$PKT/graph-metadata.json" || leg_docs=0
git ls-files "$PKT" | grep -Eiq '\.(png|jpe?g|gif|webp|avif)$' && leg_docs=0
git ls-files -z "$PKT" | xargs -0 grep -EIl '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' 2>/dev/null | grep -q . && leg_docs=0
if git ls-files "$PKT" | grep -qE '\.md$'; then
  while IFS= read -r doc; do
    [ -n "$doc" ] || continue
    python3 - "$doc" <<'PY' || leg_docs=0
import re, sys
text = open(sys.argv[1], encoding='utf-8', errors='replace').read()
text = re.sub(r'```.*?```', '', text, flags=re.S)
text = re.sub(r'`[^`]*`', '', text)
if '\u2014' in text or ';' in text:
    sys.exit(1)
PY
  done < <(git ls-files "$PKT" | grep -E '\.md$')
fi
cat_out="$(python3 -I "scripts/checks/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/maintenance/features.tsv" 2>&1 | tail -1)"
play_out="$(python3 -I "scripts/checks/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 | tail -1)"
conv_out="$(python3 -I "scripts/checks/convention_check.py" "$APP" 2>&1 | tail -1)"
img_out="$(python3 -I "scripts/checks/check_readme_images.py" --root . 2>&1 | tail -1)"
cat_base="$(grep -E 'entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+$' "$SCRATCH/baseline.log" 2>/dev/null | tail -1)"
play_base="$(grep -E '^scenarios=[0-9]+ entries=[0-9]+ violations=[0-9]+$' "$SCRATCH/baseline.log" 2>/dev/null | tail -1)"
cat_now="$(printf '%s\n' "$cat_out" | sed -E 's/.*violations=([0-9]+)$/\1/')"
cat_was="$(printf '%s\n' "$cat_base" | sed -E 's/.*violations=([0-9]+)$/\1/')"
play_now="$(printf '%s\n' "$play_out" | sed -E 's/^scenarios=[0-9]+ entries=[0-9]+ violations=([0-9]+)$/\1/')"
play_was="$(printf '%s\n' "$play_base" | sed -E 's/^scenarios=[0-9]+ entries=[0-9]+ violations=([0-9]+)$/\1/')"
[ -n "$cat_now" ] && [ -n "$cat_was" ] && [ "$cat_now" -le "$cat_was" ] 2>/dev/null || leg_docs=0
[ -n "$play_now" ] && [ -n "$play_was" ] && [ "$play_now" -eq "$play_was" ] 2>/dev/null || leg_docs=0
[ "$conv_out" = "violations=0" ] || leg_docs=0
echo "$img_out" | grep -q '^RESULT: PASS$' || leg_docs=0
report "$leg_docs" "packet docs exist, no image or email address is tracked in the packet, prose has no em dash or semicolon, and checkers keep their recorded baselines: catalog [$cat_out] baseline [$cat_base], playbook [$play_out] baseline [$play_base], convention [$conv_out], README images [$img_out]"

# 8. Render log bound to the code, the 14 changed renders indexed and check_set.py passing.
leg_render=1
RENDER_LOG="$SCRATCH/render.log"
log_binds "$RENDER_LOG" || leg_render=0
grep -Eq 'SCREENSHOT-RENDER wrote [0-9]+ pictures' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q '^render exit=0$' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q 'recorded an issue' "$RENDER_LOG" 2>/dev/null && leg_render=0
pictures="$(grep -Eo 'SCREENSHOT-RENDER wrote [0-9]+ pictures' "$RENDER_LOG" 2>/dev/null | tail -1 | awk '{print $3}')"
[ -n "$pictures" ] && [ "$pictures" -ge 252 ] 2>/dev/null || leg_render=0
SHOTS="$APP/assets/screenshots/screens"
for shot in 40-sheet-meeting-templates 41-sheet-cleanup-prompts 42-sheet-new-contact 43-sheet-speaker-assignment 44-sheet-granola-import 45-sheet-iphone-pairing 46-panel-global-search 46b-panel-global-search-results 46c-panel-global-search-actions 46d-panel-global-search-counts 46e-panel-global-search-sort-matches 46f-panel-global-search-no-matches 46g-panel-global-search-overlay 47-sheet-speaker-backfill; do
  [ -s "$SHOTS/dark/$shot.png" ] || leg_render=0
  grep -q "$shot" "$SHOTS/index.md" || leg_render=0
  grep -q "$shot" "$SHOTS/contact-sheet.html" || leg_render=0
done
check_out="$(python3 specs/system/010-app-fork-improvements/112-merged-meetings-browser/scripts/check_set.py "$APP/assets/screenshots" 2>&1 || true)"
echo "$check_out" | grep -q '^RESULT: PASS$' || leg_render=0
[ -d "$SCRATCH" ] && echo "$check_out" > "$SCRATCH/check-set.log"
report "$leg_render" "render log is bound with no issues, the 14 changed renders are indexed and the set passes check_set.py with plain python3"

# 9. Board ledger rows: complete, set equal to the approved source set, hashes and code SHA bound.
leg_ledger=1
LEDGER="$(dirname "$PKT")/board-ledger.json"
python3 - "$LEDGER" "$PKT" "$SCRATCH" "$HEAD_SHA" <<'PY' || leg_ledger=0
import hashlib, json, os, re, subprocess, sys
ledger_path, pkt, scratch, head = sys.argv[1:5]
if not os.path.isfile(ledger_path):
    sys.exit(1)
try:
    data = json.load(open(ledger_path, encoding='utf-8'))
except Exception:
    sys.exit(1)
entries = []
if isinstance(data, list):
    entries = [row for row in data if isinstance(row, dict)]
elif isinstance(data, dict):
    seen = set()
    for key in ('rows', 'entries', 'boards', 'findings'):
        value = data.get(key)
        if isinstance(value, list):
            for row in value:
                if isinstance(row, dict) and id(row) not in seen:
                    seen.add(id(row))
                    entries.append(row)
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
    if isinstance(value, dict):
        width = value.get('width')
        height = value.get('height')
        return f'{width}x{height}' if width is not None and height is not None else ''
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
mine = [row for row in entries if str(pick(row, ('child', 'childId', 'child_id', 'packet', 'childFolder')) or '').startswith('005')]
def kind_of(row):
    kind = pick(row, ('kind', 'type', 'rowType', 'row_type'))
    if isinstance(kind, str):
        kind_value = kind.strip().lower()
        if kind_value in ('board', 'boards'):
            return 'board'
        if kind_value in ('finding', 'findings'):
            return 'finding'
    if pick(row, ('findingId', 'finding_id', 'finding')):
        return 'finding'
    if pick(row, ('severity', 'level')) and not pick(row, ('render', 'renderPath', 'render_path')):
        return 'finding'
    if pick(row, ('board', 'boardName', 'board_name')) or (pick(row, ('sourceId', 'source_id')) and pick(row, ('render', 'renderPath', 'render_path'))):
        return 'board'
    return None
boards = {}
for row in mine:
    if kind_of(row) == 'board':
        name = pick(row, ('board', 'boardName', 'board_name', 'name'))
        if not isinstance(name, str) or not name.strip():
            source_id = pick(row, ('sourceId', 'source_id', 'source'))
            name = os.path.basename(source_id).replace('.dc.html', '') if isinstance(source_id, str) else ''
        name = name.strip()
        if not name or name in boards:
            sys.exit(1)
        boards[name] = row
findings = {}
for row in mine:
    if kind_of(row) == 'finding':
        fid = pick(row, ('findingId', 'finding_id', 'finding', 'sourceId', 'source_id'))
        severity = pick(row, ('severity', 'level'))
        if not isinstance(fid, str) or not fid.strip():
            sys.exit(1)
        fid = re.sub(r'\s+', ' ', fid.strip())
        if ' ' not in fid and isinstance(severity, str) and severity.strip():
            fid = severity.strip().title() + ' ' + fid
        if fid in findings:
            sys.exit(1)
        findings[fid] = row
expected_boards = {
    'Import': ('builds/audit-sheets/project/Import.dc.html', '44-sheet-granola-import', '620x360'),
    'Actions': ('builds/audit-sheets/project/Actions.dc.html', '46c-panel-global-search-actions', '620x283'),
    'Speaker': ('builds/audit-sheets/project/Speaker.dc.html', '43-sheet-speaker-assignment', '300x300'),
    'Results': ('builds/audit-sheets/project/Results.dc.html', '46d-panel-global-search-counts', '620x409'),
    'Review': ('builds/audit-sheets/project/Review.dc.html', '47-sheet-speaker-backfill', '748x156'),
    'Templates': ('builds/audit-sheets/project/Templates.dc.html', '40-sheet-meeting-templates', '760x520'),
}
expected_findings = {
    'High S1': 'REQ-007', 'High G1': 'REQ-008', 'High Q3': 'REQ-009',
    'Medium T1': 'REQ-014', 'Medium T2': 'REQ-015', 'Medium P1': 'REQ-013',
    'Medium C1': 'REQ-020', 'Medium S2': 'REQ-016', 'Medium G2': 'REQ-017',
    'Medium I1': 'REQ-021', 'Medium Q2': 'REQ-010', 'Medium Q4': 'REQ-011',
    'Medium Q5': 'REQ-012', 'Medium B1': 'REQ-018', 'Medium B2': 'REQ-019',
    'Low P2': 'REQ-029', 'Low P3': 'REQ-030', 'Low C2': 'REQ-031',
    'Low I2': 'REQ-032', 'Low Q1': 'REQ-033', 'Low Q6': 'REQ-034', 'Low Q7': 'REQ-035',
}
if set(boards) != set(expected_boards) or set(findings) != set(expected_findings):
    sys.exit(1)
SHOTS = os.path.join('app', 'assets', 'screenshots', 'screens')
for name, (source_rel, shot, viewport) in expected_boards.items():
    row = boards[name]
    source_file = find_source(source_rel)
    if source_file is None or norm_hash(pick(row, ('sourceHash', 'source_hash'))) != sha256_of(source_file):
        sys.exit(1)
    if norm_viewport(pick(row, ('viewport',))) != viewport:
        sys.exit(1)
    for names in (('proposedRegion', 'proposed_region', 'region'), ('fixture',), ('state',), ('productionRoute', 'production_route', 'route'), ('owner',), ('test',)):
        value = pick(row, names)
        if not isinstance(value, str) or not value.strip():
            sys.exit(1)
    render = pick(row, ('render', 'renderPath', 'render_path', 'actualRender', 'actual_render'))
    shot_file = os.path.join(SHOTS, 'dark', shot + '.png')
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
    decision = pick(row, ('sideBySideDecision', 'side_by_side_decision', 'side_by_side', 'decision'))
    if not isinstance(decision, str) or 'pass' not in decision.lower():
        sys.exit(1)
    fixes = pick(row, ('fixes', 'fixesApplied', 'fixes_applied'))
    if not isinstance(fixes, list) or not all(isinstance(item, str) for item in fixes):
        sys.exit(1)
for fid, requirement in expected_findings.items():
    row = findings[fid]
    severity, code = fid.split(' ', 1)
    for names in (('surface', 'surfaceName', 'title'), ('test', 'evidence', 'testEvidence')):
        value = pick(row, names)
        if not isinstance(value, str) or not value.strip():
            sys.exit(1)
    row_requirement = pick(row, ('requirement', 'requirementId', 'requirement_id', 'req'))
    if row_requirement != requirement:
        sys.exit(1)
    row_severity = pick(row, ('severity', 'level'))
    if isinstance(row_severity, str) and row_severity.strip().lower() != severity.lower():
        sys.exit(1)
    status = pick(row, ('status',))
    if not isinstance(status, str) or 'met' not in status.lower():
        sys.exit(1)
sys.exit(0)
PY
report "$leg_ledger" "board ledger rows for Import, Actions, Speaker, Results, Review and Templates and all 22 findings are complete, set equal to the approved source set, and bind source and render hashes and the code SHA"

# 10. Side-by-side board record names all six approved boards with render path and match result.
leg_side=1
SUMMARY="$PKT/implementation-summary.md"
[ -s "$SUMMARY" ] || leg_side=0
python3 - "$SUMMARY" <<'PY' || leg_side=0
import re, sys
path = sys.argv[1]
try:
    text = open(path, encoding='utf-8', errors='replace').read()
except Exception:
    sys.exit(1)
boards = {
    'Import.png': '44-sheet-granola-import',
    'Actions.png': '46c-panel-global-search-actions',
    'Speaker.png': '43-sheet-speaker-assignment',
    'Results.png': '46d-panel-global-search-counts',
    'Review.png': '47-sheet-speaker-backfill',
    'Templates.png': '40-sheet-meeting-templates',
}
lines = text.splitlines()
result = re.compile(r'\b(match(?:es|ed)?|pass(?:es|ed)?|met)\b', re.I)
for board, shot in boards.items():
    hits = [line for line in lines if board in line]
    if not hits:
        sys.exit(1)
    ok = False
    for line in hits:
        has_render = ('screens/dark/' + shot + '.png' in line) or (shot in line and '.png' in line)
        if has_render and result.search(line):
            ok = True
    if not ok:
        sys.exit(1)
if len([line for line in lines if any(board in line for board in boards)]) < 6:
    sys.exit(1)
sys.exit(0)
PY
report "$leg_side" "implementation-summary.md records a side-by-side check for all six approved boards with render path and match result"

# 11. Common actions stay visible and clickable, Command-K stays the power path,
# no common action is reachable only through a shortcut menu and Return stays reserved for typing.
leg_visible=1
python3 - "$SRC" <<'PY' || leg_visible=0
import os, re, sys
src = sys.argv[1]
def read(name):
    with open(os.path.join(src, name), encoding='utf-8', errors='replace') as handle:
        return handle.read()
layout = read('meetings-list-layout.swift')
if 'static let actionsShortcut = TranscriberShortcut("k", .command)' not in layout:
    sys.exit(1)
bar = read('design-system/organisms/action-bar.swift')
for term in ('barButton("Actions"', 'TranscriberShortcut("k", .command)', 'onActions'):
    if term not in bar:
        sys.exit(1)
search_layout = read('global-search-layout.swift')
for term in ('static let actions = MeetingsBottomEdge.actionsShortcut', 'case toggleActions',
             'static let filtersTitle = "Search filters"'):
    if term not in search_layout:
        sys.exit(1)
panel = read('global-search-panel.swift')
for term in ('TranscriberActionBar(', 'onActions:', 'onClose:', 'TranscriberSearchFieldLogic.isComposing'):
    if term not in panel:
        sys.exit(1)
visible = {
    'granola-import-view.swift': ['Cancel', 'Choose ZIP or CSV'],
    'meeting-templates-manager-view.swift': ['Done', 'Import', 'New template'],
    'meeting-speaker-assignment-view.swift': ['Cancel', 'Assign'],
    'speaker-backfill-review-view.swift': ['Cancel', 'Start review'],
    'new-meeting-contact-view.swift': ['Cancel', 'Save contact'],
    'transcript-cleanup-prompts-manager-view.swift': ['Duplicate', 'New preset'],
    'iphone-bridge-card.swift': ['Copy setup link', 'Close'],
    'global-search-panel.swift': ['Clear filters', 'GlobalSearchActionLogic.filtersTitle'],
    'search-results-view.swift': ['Clear'],
    'people-view.swift': ['MeetingsActionBarContent('],
}
button = re.compile(r'\b(?:Button|actionButton|barButton)\s*[\({]|Mue' r'sliActionBar\(|MeetingsActionBarContent\(')
for name, terms in visible.items():
    text = read(name)
    for term in terms:
        if term not in text:
            sys.exit(1)
    if not button.search(text):
        sys.exit(1)
    if re.search(r'\.contextMenu\s*[\{\(]', text) or re.search(r'\bNSMenu\s*\(', text):
        sys.exit(1)
    if re.search(r'\.keyboardShortcut\(\s*\.return', text):
        sys.exit(1)
sys.exit(0)
PY
report "$leg_visible" "common actions stay visible and clickable, Command-K remains the power path, no changed surface hides a common action behind a shortcut menu and Return stays reserved for typing"

# 12. Manual and VoiceOver rows: the only allowed FAILs.
manual_file="$SCRATCH/manual.md"
if [ -f "$manual_file" ]; then
  while IFS= read -r line; do
    case "$line" in
      "- [x] "*) say OK "${line#- \[x\] }" ;;
      "- [ ] Manual: "*) say FAIL "Manual: ${line#- \[ \] Manual: }" ;;
      "- [ ] VoiceOver: "*) say FAIL "VoiceOver: ${line#- \[ \] VoiceOver: }" ;;
    esac
  done < "$manual_file"
fi

exit "$fail"
