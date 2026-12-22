#!/usr/bin/env bash
# Item completion check for the floating surfaces child.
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
CORE="$APP/native/sources/transcriber-core"
TESTS="$APP/native/tests/transcriber-tests"
DS="$APP/design-system"
PKT="specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces"
SCRATCH="$PKT/scratch"
CODE_PATHS=("$SRC" "$CORE" "$TESTS" "$APP/native/Package.swift" "scripts/app.sh" "scripts/gate-config.sh" "$DS" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md" "$APP/maintenance/features.tsv")
BASE_SHA=""
if [ -f "$SCRATCH/base-sha" ]; then BASE_SHA="$(tr -d '[:space:]' < "$SCRATCH/base-sha")"; fi
[ -n "$BASE_SHA" ] || BASE_SHA="bb70798c3de00e3d59e82845189a2fadf3da975f"
SPEC_TRAILER="Spec: system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces"

HEAD_SHA="$(git rev-parse HEAD 2>/dev/null || true)"
has_spec_trailer() {
  git log --format=%B -n 1 "$1" 2>/dev/null | grep -qx "$SPEC_TRAILER"
}

# 1. Branch commits carry the packet trailer and a body.
leg_commits=1
[ -n "$HEAD_SHA" ] || leg_commits=0
if [ "$leg_commits" = 1 ]; then
  count="$(git log --format=%B "$BASE_SHA..HEAD" 2>/dev/null | grep -c "^${SPEC_TRAILER}$" || true)"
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
grep -Eq '^ok[[:space:]]+[^:]+: signature, com\.(skilled\.transcriber|[a-z]+\.app), no update feed, LocalVQE, (fork|maintenance) settings, (fork|maintenance) markers, Shortcuts metadata$' "$BUILD_LOG" 2>/dev/null || leg_build=0
grep -q '^build exit=0$' "$BUILD_LOG" 2>/dev/null || leg_build=0
report "$leg_build" "build log holds the fork ok line and build exit 0 under a head bound to the code"

# 3. Two passing gate runs at or above the recorded baseline.
leg_gate=1
baseline_tests="$(sed -n 's/^gate_tests=\([0-9][0-9]*\).*/\1/p' "$SCRATCH/baseline.log" 2>/dev/null | head -n 1)"
[ -n "$baseline_tests" ] || baseline_tests=3210
for n in 1 2; do
  g="$SCRATCH/gate$n.log"
  log_binds "$g" || leg_gate=0
  tail -n 1 "$g" 2>/dev/null | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg_gate=0
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null || leg_gate=0
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed|recorded an issue|with [1-9][0-9]* failures?' "$g" 2>/dev/null; then leg_gate=0; fi
  tests="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null | tail -n 1 | awk '{print $4}')"
  [ -n "$tests" ] && [ "$tests" -ge "$baseline_tests" ] 2>/dev/null || leg_gate=0
done
c1="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate1.log" 2>/dev/null | tail -n 1)"
c2="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate2.log" 2>/dev/null | tail -n 1)"
[ -n "$c1" ] && [ "$c1" = "$c2" ] || leg_gate=0
report "$leg_gate" "two bound gate runs passed with zero failures at or above $baseline_tests tests and equal counts"

# 4. Named suites are registered, the new tests exist and retired copy is gone.
leg_tests=1
filters="$(awk '/^GATE_TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/gate-config.sh)"
for suite in FloatingSurfacesTests NotchIndicatorTests FeedbackCapturePillTests RecordingIndicatorStyleTests QuillAssistantTests MeetingNotificationControllerTests MeetingNowOverlayLogicTests MeetingNowOverlayLifecycleTests MeetingNowOverlayTimerTests MeetingCaptureModeControlTests; do
  grep -qx "$suite" <<< "$filters" || leg_tests=0
done
T="$TESTS/floating-surfaces-tests.swift"
for term in '@Suite("Floating surfaces")' 'countdownNoticeCopyAndSingularSecond' 'signalLostNoticeCopyAndStopRecording' 'undoNoticeRemainingTime' 'meetingNowStatusLineAndSources' 'meetingNowNoLinkVariant' 'meetingNowNarrowOrder' 'reviewStateLeadsWithReviewNeeded' 'reviewStateGroupsActionsAndGuardsFocus' 'previewStateTriggerLabel' 'recordingIndicatorRows' 'quillAnswerFooterAndSizing' 'vidshotFailureCopyAndActions' 'vidshotReadyCopyEnabled' 'vidshotDiscardLabelAndPreserveMedia' 'vidshotMicDeadCue' 'noSearchHighlightInFloatingSources'; do
  grep -Fq "$term" "$T" || leg_tests=0
done
for term in 'Call ended. Stopping in' 'Recording continues until the countdown ends.' 'Recording continues. Stop if the meeting ended.' 'Stop transcribing' 'Your attention is needed.' 'Cancel Vidshot'; do
  grep -Rqs "$term" "$SRC" && leg_tests=0
done
grep -q 'LazyVGrid' "$SRC/design-system/organisms/recording-indicator-picker.swift" && leg_tests=0
for term in 'Recording stops in' 'The call ended. Keep recording to continue.' 'Recording continues even if this notice closes.' 'Stop recording' 'Review needed' 'Preview state' 'Records call audio and your microphone.' 'Records your microphone only.' 'No meeting link' 'Microphone only.' 'A quiet bar until you start recording.' 'Vidshot saved without transcript' 'Open Vidshot' 'No microphone signal'; do
  grep -Rqs "$term" "$SRC" || leg_tests=0
done
for term in 'struct TranscriberCallNotice' 'enum TranscriberCallNoticeLogic' 'enum FeedbackCapturePillLogic' 'enum NotchInstructionLogic' 'enum RecordingIndicatorStyleLogic'; do
  grep -Rq "$term" "$SRC" || leg_tests=0
done
grep -q 'TranscriberCallNotice' "$SRC/meeting-notification-controller.swift" || leg_tests=0
report "$leg_tests" "floating suites are registered, the new tests and shared models exist, the retired copy and grid are gone and the approved copy and types are present"

# 5. Native dropdown boundary and comment hygiene.
leg_wiring=1
python3 - "$BASE_SHA" "$SRC" <<'PY' || leg_wiring=0
import re, subprocess, sys
base, src = sys.argv[1], sys.argv[2]
diff = subprocess.run(["git", "diff", f"{base}..HEAD", "--", src], capture_output=True, text=True).stdout
patterns = [
    r'NSMenu\(', r'NSPopUpButton', r'\bMenu\s*[\{\(]', r'\bPicker\s*\(',
    r'\.pickerStyle\(\.menu\)', r'\.popover\(', r'\bDatePicker\(',
    r'statusItem\.menu\s*=', r'\.contextMenu\s*[\{\(]',
]
added = [line[1:] for line in diff.splitlines() if line.startswith('+') and not line.startswith('+++')]
bad = [line for line in added if not line.lstrip().startswith('//') and any(re.search(p, line) for p in patterns)]
sys.exit(1 if bad else 0)
PY
added_comments="$(git diff "$BASE_SHA" HEAD -- "$SRC" "$TESTS" 2>/dev/null | grep -E '^\+[^+]' | grep -E '//' | grep -Ei '(\bT0[0-9]{2}\b|\bREQ-[0-9]|\bAC-[0-9]|\bCHK-[0-9]|specs/system|115-design-review-wave|006-floating-surfaces|design-006)' || true)"
[ -z "$added_comments" ] || leg_wiring=0
report "$leg_wiring" "no native dropdown, menu, picker or context menu is added and new comments name no packet or task id"

# 6. Design system entries, A1 component folders, relative symlinks, dedicated galleries, README
# entries, HTML anchors and reference links.
leg_ds=1
python3 - "$DS" "$APP" <<'PY' || leg_ds=0
import json, os, re, subprocess, sys
ds, app_dir = sys.argv[1], sys.argv[2]
repo = os.getcwd()
m = json.load(open(os.path.join(ds, 'components.json')))
compshots = os.path.join(app_dir, 'assets', 'screenshots', 'components')
by_name = {c['name']: c for c in m['components']}
want = {
    'Call notice': (2, 'TranscriberCallNotice', 'call-notice'),
    'Capture mode switch': (1, 'MeetingCaptureModeSwitch', 'capture-mode-switch'),
    'Meeting now overlay': (2, 'MeetingNowOverlay', 'meeting-now-overlay'),
    'Notch instruction': (2, 'NotchLiveInstructionView', 'notch-instruction'),
    'Quill answer panel': (2, 'QuillAssistantView', 'quill-answer-panel'),
    'Recording indicator style picker': (2, 'RecordingIndicatorStylePicker', 'recording-indicator-style-picker'),
    'Vidshot pill': (2, 'FeedbackCapturePillView', 'vidshot-pill'),
}
readme = open(os.path.join(ds, 'README.md')).read()
html = open(os.path.join(ds, 'design-system.html')).read()
index = open(os.path.join(compshots, 'index.md')).read()
sheet = open(os.path.join(compshots, 'contact-sheet.html')).read()
headings = ['**Anatomy.**', '**Variants and sizes.**', '**States.**', '**Keyboard and accessibility.**', '**Usage.**']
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
for name, (tier, swift_type, slug) in want.items():
    c = by_name.get(name)
    if not c or c['tier'] != tier or c.get('swiftType') != swift_type:
        sys.exit(1)
    if tier == 2 and (not c.get('model') or not c.get('slots')):
        sys.exit(1)
    if c.get('page') != 'components/' + slug + '/README.md':
        sys.exit(1)
    if c.get('gallery') != slug:
        sys.exit(1)
    if not c.get('readme') or not c.get('html'):
        sys.exit(1)
    folder = os.path.join(ds, 'components', slug)
    page = os.path.join(folder, 'README.md')
    if not os.path.isdir(folder) or not os.path.isfile(page):
        sys.exit(1)
    text = open(page).read()
    if not all(heading in text for heading in headings):
        sys.exit(1)
    rel_file = c.get('file') or ''
    real_source = os.path.join(app_dir, 'transcriber-native', 'sources', 'transcriber-native-app', rel_file)
    if not rel_file or not os.path.isfile(real_source) or os.path.islink(real_source):
        sys.exit(1)
    source_rel = os.path.relpath(real_source, folder)
    source_link = os.path.join(folder, os.path.basename(rel_file))
    if not check_symlink(source_link, source_rel, os.path.join(app_dir, 'transcriber-native', 'sources')):
        sys.exit(1)
    if source_rel not in text:
        sys.exit(1)
    for entry in sorted(os.listdir(folder)):
        if entry.endswith('.swift'):
            link = os.path.join(folder, entry)
            if not os.path.islink(link):
                sys.exit(1)
            target = os.readlink(link)
            if os.path.isabs(target):
                sys.exit(1)
            resolved = os.path.normpath(os.path.join(folder, target))
            if not resolved.startswith(os.path.join(app_dir, 'transcriber-native', 'sources') + os.sep) or not os.path.isfile(resolved):
                sys.exit(1)
            if mode_of(link) != '120000':
                sys.exit(1)
            if os.path.relpath(resolved, folder) not in text:
                sys.exit(1)
    real_png = os.path.join(compshots, 'dark', slug + '.png')
    if not os.path.isfile(real_png):
        sys.exit(1)
    with open(real_png, 'rb') as handle:
        if handle.read(8) != b'\x89PNG\r\n\x1a\n':
            sys.exit(1)
    png_rel = os.path.relpath(real_png, folder)
    png_link = os.path.join(folder, slug + '.png')
    if not check_symlink(png_link, png_rel, os.path.join(app_dir, 'assets', 'screenshots', 'components', 'dark')):
        sys.exit(1)
    if png_rel not in text:
        sys.exit(1)
    if ('./dark/' + slug + '.png') not in index:
        sys.exit(1)
    if ('src="dark/' + slug + '.png"') not in sheet:
        sys.exit(1)
anchors = set()
for line in readme.splitlines():
    if line.startswith('#'):
        heading = line.lstrip('#').strip().lower()
        kept = ''.join(ch for ch in heading if ch.isalnum() or ch in ' -')
        anchors.add(kept.replace(' ', '-'))
ids = set(re.findall(r'\sid="([^"]+)"', html))
for c in m['components']:
    r = c.get('readme') or ''
    h = c.get('html') or ''
    if not (r.startswith('README.md#') and r.split('#', 1)[1] in anchors):
        sys.exit(1)
    if not (h.startswith('design-system.html#') and h.split('#', 1)[1] in ids):
        sys.exit(1)
for heading in ['#### Call notice', '#### Capture mode switch', '#### Meeting now overlay', '#### Notch instruction', '#### Quill answer panel', '#### Recording indicator style picker', '#### Vidshot pill']:
    if heading not in readme:
        sys.exit(1)
for anchor in ['id="call-notice"', 'id="capture-mode-switch"', 'id="meeting-now-overlay"', 'id="notch-instruction"', 'id="quill-answer-panel"', 'id="recording-indicator-style-picker"', 'id="vidshot-pill"']:
    if anchor not in html:
        sys.exit(1)
links = [
    'https://www.untitledui.com/react/components/alerts',
    'https://www.radix-ui.com/primitives/docs/components/alert-dialog',
    'https://www.untitledui.com/react/components/toggles',
    'https://react-spectrum.adobe.com/react-aria/ToggleButtonGroup.html',
    'https://ark-ui.com/react/docs/components/segment-group',
    'https://www.untitledui.com/react/components/modals',
    'https://react-spectrum.adobe.com/react-aria/Dialog.html',
    'https://www.untitledui.com/react/components/buttons',
    'https://ui.shadcn.com/docs/components/button',
    'https://www.untitledui.com/react/components/tabs',
]
for link in links:
    if link not in readme or link not in html:
        sys.exit(1)
design = open(os.path.join(ds, 'DESIGN.md')).read()
for anchor in ['Floating surfaces', 'Call notice', 'Vidshot pill', 'Recording indicator style picker']:
    if anchor not in design:
        sys.exit(1)
PY
report "$leg_ds" "design system registers the seven components with A1 component folders, README pages, relative Swift and gallery symlinks, dedicated gallery renders, HTML anchors, reference links and DESIGN.md sections"

# 7. Docs, privacy and checkers at or below baseline.
leg_docs=1
grep -qi 'floating surfaces' "$APP/changelog/v0.1.1.0.md" || leg_docs=0
[ -s "$SCRATCH/baseline.log" ] || leg_docs=0
for doc in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json graph-metadata.json scripts/done-check.sh; do
  [ -s "$PKT/$doc" ] || leg_docs=0
done
python3 -c 'import json,sys; json.load(open(sys.argv[1])); json.load(open(sys.argv[2]))' "$PKT/description.json" "$PKT/graph-metadata.json" || leg_docs=0
git ls-files "$PKT" | grep -Eiq '\.(png|jpe?g|gif|webp|avif)$' && leg_docs=0
git ls-files -z "$PKT" | xargs -0 grep -EIl '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' 2>/dev/null | grep -q . && leg_docs=0
base_cat_violations="$(sed -n 's/^catalog_violations=\([0-9][0-9]*\).*/\1/p' "$SCRATCH/baseline.log" 2>/dev/null | head -n 1)"
[ -n "$base_cat_violations" ] || base_cat_violations=40
cat_out="$(python3 -I "scripts/checks/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/maintenance/features.tsv" 2>&1 || true)"
echo "$cat_out" | tail -n 1 | grep -Eq '^entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+$' || leg_docs=0
cat_violations="$(echo "$cat_out" | tail -n 1 | sed -n 's/.*violations=\([0-9][0-9]*\)$/\1/p')"
[ -n "$cat_violations" ] && [ "$cat_violations" -le "$base_cat_violations" ] 2>/dev/null || leg_docs=0
play_out="$(python3 -I "scripts/checks/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 || true)"
echo "$play_out" | tail -n 1 | grep -Eq '^scenarios=([0-9]+) entries=([0-9]+) violations=0$' || leg_docs=0
conv_out="$(python3 -I "scripts/checks/convention_check.py" "$APP" 2>&1 || true)"
echo "$conv_out" | grep -q '^violations=0$' || leg_docs=0
img_out="$(python3 -I "scripts/checks/check_readme_images.py" --root . 2>&1 || true)"
echo "$img_out" | grep -q '^RESULT: PASS$' || leg_docs=0
report "$leg_docs" "packet docs exist, no image or email address is tracked in the packet, product docs name floating surfaces and the checkers stay at or below baseline"

# 8. Render log bound to the code, the sixteen floating renders indexed and the set check passes.
leg_render=1
RENDER_LOG="$SCRATCH/render.log"
log_binds "$RENDER_LOG" || leg_render=0
grep -Eq 'SCREENSHOT-RENDER wrote [0-9]+ pictures' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q '^render exit=0$' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q 'recorded an issue' "$RENDER_LOG" 2>/dev/null && leg_render=0
SHOTS="$APP/assets/screenshots/screens"
for shot in 48-notch-quill-listening 49-notch-live-instruction 50-notch-live-instruction-review 51-recording-indicator-styles 52-quill-answer 53-feedback-pill-recording 54-feedback-pill-ready 55-feedback-pill-failed 56-meeting-now-before-start 56b-meeting-now-started 56c-meeting-now-no-link 56d-meeting-now-narrow 58-notice-call-end-countdown 58b-notice-call-end-countdown-final 58c-notice-call-end-undo 58d-notice-call-end-signal-lost; do
  [ -s "$SHOTS/dark/$shot.png" ] || leg_render=0
  grep -q "$shot" "$SHOTS/index.md" || leg_render=0
  grep -q "$shot" "$SHOTS/contact-sheet.html" || leg_render=0
done
check_out="$(python3 specs/system/010-app-fork-improvements/112-merged-meetings-browser/scripts/check_set.py "$APP/assets/screenshots" 2>&1 || true)"
echo "$check_out" | tee "$SCRATCH/check-set.log" | grep -q '^RESULT: PASS$' || leg_render=0
report "$leg_render" "render log is bound with no issues, the sixteen floating renders are indexed and the set passes check_set.py with plain python3"

# 9. Board comparison and Mistral review records.
leg_records=1
[ -s "$SCRATCH/board-comparison.md" ] || leg_records=0
for board in Signal Meeting Review Vidshot Answer Indicator; do
  grep -q "$board" "$SCRATCH/board-comparison.md" 2>/dev/null || leg_records=0
done
[ -s "$SCRATCH/review.md" ] || leg_records=0
for heading in Architecture 'Code style' Comments Verdict; do
  grep -q "$heading" "$SCRATCH/review.md" 2>/dev/null || leg_records=0
done
report "$leg_records" "the six-board comparison and the Mistral review record for architecture, code style and comments exist"

# 10. Board ledger: 006's six approved board rows are complete, set equal to the six approved
# audit-floating boards, and match source and render hashes, viewports, code SHA and decision.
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
child = "006-floating-surfaces"
expected_boards = {
    "Signal": ("builds/audit-floating/project/Signal.dc.html", "58d-notice-call-end-signal-lost", 880, 140),
    "Meeting": ("builds/audit-floating/project/Meeting.dc.html", "56d-meeting-now-narrow", 520, 600),
    "Review": ("builds/audit-floating/project/Review.dc.html", "50-notch-live-instruction-review", 420, 184),
    "Vidshot": ("builds/audit-floating/project/Vidshot.dc.html", "55-feedback-pill-failed", 420, 67),
    "Answer": ("builds/audit-floating/project/Answer.dc.html", "52-quill-answer", 460, 242),
    "Indicator": ("builds/audit-floating/project/Indicator.dc.html", "51-recording-indicator-styles", 560, 638),
}
expected_ids = {f"R{i}" for i in range(1, 37)}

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
for name, (expected_source, shot, width, height) in expected_boards.items():
    row = by_board[name]
    for field in ("region", "fixture", "state", "route", "owner", "test"):
        value = row.get(field)
        if not isinstance(value, str) or not value.strip():
            fail()
    if row.get("source_id") != expected_source:
        fail()
    if not re.fullmatch(r"[0-9a-f]{64}", row.get("source_hash") or ""):
        fail()
    source_path = find_source(expected_source)
    if source_path is None or sha256(source_path) != row["source_hash"]:
        fail()
    if not viewport_ok(row.get("viewport"), width, height):
        fail()
    expected_render = "app/assets/screenshots/screens/dark/" + shot + ".png"
    if row.get("render_path") != expected_render:
        fail()
    if not os.path.isfile(expected_render):
        fail()
    with open(expected_render, "rb") as handle:
        if handle.read(8) != b"\x89PNG\r\n\x1a\n":
            fail()
    if not re.fullmatch(r"[0-9a-f]{64}", row.get("render_hash") or "") or sha256(expected_render) != row["render_hash"]:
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
    seen_ids.update(re.findall(r"\bR(?:[1-9]|[12][0-9]|3[0-6])\b", fixes_text))
if not expected_ids <= seen_ids:
    fail()
sys.exit(0)
PY
fi
report "$leg_ledger" "board ledger holds 006's six complete rows for Signal, Meeting, Review, Vidshot, Answer and Indicator with source and render hashes, exact viewports, bound code SHA, Pass side-by-side decisions and fixes covering R1 to R36"

# 11. Common actions stay visible and clickable, Command-K stays the power path,
# no common action is reachable only through a shortcut menu and Return stays reserved for typing.
leg_visible=1
python3 - "$SRC" <<'PY' || leg_visible=0
import os
import re
import sys
src = sys.argv[1]

def read(name):
    with open(os.path.join(src, name), encoding='utf-8', errors='replace') as handle:
        return handle.read()

if 'static let actionsShortcut = TranscriberShortcut("k", .command)' not in read('meetings-list-layout.swift'):
    sys.exit(1)
groups = {
    'call notices': (['meeting-notification-controller.swift', 'controller.swift', 'design-system/organisms/call-notice.swift'], ['Keep recording', 'Stop now', 'Stop recording']),
    'meeting now': (['design-system/organisms/meeting-now-overlay.swift', 'meeting-join-default-action.swift'], ['Join & transcribe', 'Snooze 1 min', 'Dismiss', 'Transcribe only', 'No meeting link']),
    'notch instruction': (['notch-indicator-controller.swift', 'design-system/organisms/notch-instruction.swift', 'notch-instruction-preview.swift'], ['Review needed', 'Review in app', 'Dismiss', 'Preview state', 'Done', 'TranscriberActionPanel']),
    'capture switch': (['design-system/molecules/capture-mode-switch.swift', 'meeting-capture-mode-control.swift'], ['Live meeting', 'In person']),
    'recording indicator picker': (['design-system/organisms/recording-indicator-picker.swift'], ['Style', 'At rest', 'Recording', 'Classic', 'Minimal', 'Notch']),
    'quill answer panel': (['design-system/organisms/quill-answer-panel.swift'], ['Copy', 'Copied', 'New conversation', 'Follow up']),
    'vidshot pill': (['design-system/molecules/vidshot-pill.swift'], ['Open Vidshot', 'Discard', 'Copy']),
}
all_text = {}
for label, (names, terms) in groups.items():
    joined = ''
    for name in names:
        path = os.path.join(src, name)
        if os.path.isfile(path):
            text = read(name)
            all_text[name] = text
            joined += '\n' + text
    for term in terms:
        if term not in joined:
            sys.exit(1)
buttons = ['meeting-notification-controller.swift', 'design-system/organisms/call-notice.swift', 'design-system/organisms/meeting-now-overlay.swift', 'design-system/molecules/capture-mode-switch.swift', 'notch-indicator-controller.swift', 'notch-instruction-preview.swift', 'design-system/organisms/recording-indicator-picker.swift', 'design-system/organisms/quill-answer-panel.swift', 'design-system/molecules/vidshot-pill.swift']
button = re.compile(r'\b(?:Button|actionButton|barButton|NSButton)\s*[\({]|Mue' r'sliActionBar\(|Mue' r'sliButtonStyle|Mue' r'sliMenuTrigger\(')
for name in buttons:
    text = all_text.get(name)
    if text is None:
        sys.exit(1)
    if not button.search(text):
        sys.exit(1)
for name, text in all_text.items():
    if re.search(r'\.contextMenu\s*[\{\(]', text) or re.search(r'\bNSMenu\s*\(', text) or re.search(r'\bNSPopUpButton\b', text):
        sys.exit(1)
    if re.search(r'\.keyboardShortcut\(\s*\.(return|defaultAction)', text):
        sys.exit(1)
    if re.search(r'Mue' r'sliShortcut\(\s*"k"', text):
        sys.exit(1)
sys.exit(0)
PY
report "$leg_visible" "common actions stay visible and clickable, Command-K remains the power path, no changed surface hides a common action behind a shortcut menu and Return stays reserved for typing"

# 12. Manual and VoiceOver rows: the only allowed FAILs.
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
