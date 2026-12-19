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
SRC="$APP/muesli-native/sources/muesli-native-app"
CORE="$APP/muesli-native/sources/muesli-core"
TESTS="$APP/muesli-native/tests/muesli-tests"
DS="$APP/design-system"
PKT="specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces"
SCRATCH="$PKT/scratch"
CODE_PATHS=("$SRC" "$CORE" "$TESTS" "$APP/muesli-native/Package.swift" "scripts/fork.sh" "$DS" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md" "$APP/fork/features.tsv")
BASE_SHA="bb70798c3de00e3d59e82845189a2fadf3da975f"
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
grep -Eq '^ok[[:space:]]+[^:]+: signature, com\.muesli\.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$BUILD_LOG" 2>/dev/null || leg_build=0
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
filters="$(awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/fork.sh)"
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
grep -q 'LazyVGrid' "$SRC/recording-indicator-style-picker.swift" && leg_tests=0
for term in 'Recording stops in' 'The call ended. Keep recording to continue.' 'Recording continues even if this notice closes.' 'Stop recording' 'Review needed' 'Preview state' 'Records call audio and your microphone.' 'Records your microphone only.' 'No meeting link' 'Microphone only.' 'A quiet bar until you start recording.' 'Vidshot saved without transcript' 'Open Vidshot' 'No microphone signal'; do
  grep -Rqs "$term" "$SRC" || leg_tests=0
done
for term in 'struct MuesliCallNotice' 'enum MuesliCallNoticeLogic' 'enum FeedbackCapturePillLogic' 'enum NotchInstructionLogic' 'enum RecordingIndicatorStyleLogic'; do
  grep -Rq "$term" "$SRC" || leg_tests=0
done
grep -q 'MuesliCallNotice' "$SRC/meeting-notification-controller.swift" || leg_tests=0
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

# 6. Design system entries, README entries, HTML anchors and reference links.
leg_ds=1
python3 - "$DS" <<'PY' || leg_ds=0
import json, os, re, sys
ds = sys.argv[1]
m = json.load(open(os.path.join(ds, 'components.json')))
by_name = {c['name']: c for c in m['components']}
want = {
    'Call notice': (2, 'MuesliCallNotice', 'components/call-notice.md'),
    'Capture mode switch': (1, 'MeetingCaptureModeSwitch', 'components/capture-mode-switch.md'),
    'Meeting now overlay': (2, 'MeetingNowOverlay', 'components/meeting-now-overlay.md'),
    'Notch instruction': (2, 'NotchLiveInstructionView', 'components/notch-instruction.md'),
    'Quill answer panel': (2, 'QuillAssistantView', 'components/quill-answer-panel.md'),
    'Recording indicator style picker': (2, 'RecordingIndicatorStylePicker', 'components/recording-indicator-style-picker.md'),
    'Vidshot pill': (2, 'FeedbackCapturePillView', 'components/vidshot-pill.md'),
}
for name, (tier, swift_type, page) in want.items():
    c = by_name.get(name)
    if not c or c['tier'] != tier or c.get('swiftType') != swift_type:
        sys.exit(1)
    if tier == 2 and (not c.get('model') or not c.get('slots')):
        sys.exit(1)
    if not c.get('readme') or not c.get('html'):
        sys.exit(1)
    if not os.path.isfile(os.path.join(ds, page)):
        sys.exit(1)
readme = open(os.path.join(ds, 'README.md')).read()
html = open(os.path.join(ds, 'muesli-design-system.html')).read()
anchors = set()
for line in readme.splitlines():
    if line.startswith('#'):
        title = line.lstrip('#').strip().lower()
        kept = ''.join(ch for ch in title if ch.isalnum() or ch in ' -')
        anchors.add(kept.replace(' ', '-'))
ids = set(re.findall(r'\sid="([^"]+)"', html))
for c in m['components']:
    r = c.get('readme') or ''
    h = c.get('html') or ''
    if not (r.startswith('README.md#') and r.split('#', 1)[1] in anchors):
        sys.exit(1)
    if not (h.startswith('muesli-design-system.html#') and h.split('#', 1)[1] in ids):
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
report "$leg_ds" "design system registers the seven components with pages, README entries, HTML anchors, reference links and DESIGN.md sections"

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
cat_out="$(python3 -I "$APP/fork/conversion/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/fork/features.tsv" 2>&1 || true)"
echo "$cat_out" | tail -n 1 | grep -Eq '^entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+$' || leg_docs=0
cat_violations="$(echo "$cat_out" | tail -n 1 | sed -n 's/.*violations=\([0-9][0-9]*\)$/\1/p')"
[ -n "$cat_violations" ] && [ "$cat_violations" -le "$base_cat_violations" ] 2>/dev/null || leg_docs=0
play_out="$(python3 -I "$APP/fork/conversion/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 || true)"
echo "$play_out" | tail -n 1 | grep -Eq '^scenarios=([0-9]+) entries=([0-9]+) violations=0$' || leg_docs=0
conv_out="$(python3 -I "$APP/fork/conversion/convention_check.py" "$APP" 2>&1 || true)"
echo "$conv_out" | grep -q '^violations=0$' || leg_docs=0
img_out="$(python3 -I "$APP/fork/conversion/check_readme_images.py" --root . 2>&1 || true)"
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
