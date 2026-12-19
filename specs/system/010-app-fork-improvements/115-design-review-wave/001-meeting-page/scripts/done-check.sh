#!/usr/bin/env bash
# Item completion check for the approved meeting page, child 001 of the design review wave.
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
DS="$APP/design-system"
PKT="specs/system/010-app-fork-improvements/115-design-review-wave/001-meeting-page"
SCRATCH="$PKT/scratch"
CODE_PATHS=("$SRC" "$TESTS" "$APP/muesli-native/Package.swift" "scripts/fork.sh" "$DS" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md" "$APP/fork/features.tsv")
SPEC_TRAILER="system/010-app-fork-improvements/115-design-review-wave/001-meeting-page"
# The gate floor is packet 110's baseline and may only rise once 011 and 001 add tests.
MIN_TESTS=3125
# Checker baselines at planning head bb70798c may only fall.
CATALOG_VIOLATION_BASELINE=40
PLAYBOOK_VIOLATION_BASELINE=0
CONVENTION_VIOLATION_BASELINE=0

HEAD_SHA="$(git rev-parse HEAD 2>/dev/null || true)"
PACKET_BASE="$(git log --diff-filter=A --format=%H -- "$PKT/spec.md" 2>/dev/null | tail -n 1 || true)"

# 1. Build commits after the planning commit carry the child trailer and a real body.
leg_commits=1
if [ -z "$HEAD_SHA" ] || [ -z "$PACKET_BASE" ]; then
  leg_commits=0
else
  count=0
  while IFS= read -r sha; do
    [ -n "$sha" ] || continue
    if git log --format=%B -n 1 "$sha" 2>/dev/null | grep -qx "Spec: $SPEC_TRAILER"; then
      count=$((count + 1))
      body="$(git log --format=%B -n 1 "$sha" 2>/dev/null | sed '/^Spec: /d' | sed '/^Commit-Id:/d' | sed '/^$/d')"
      lines="$(printf '%s\n' "$body" | grep -c . || true)"
      [ "${lines:-0}" -ge 2 ] || leg_commits=0
    fi
  done < <(git rev-list "$PACKET_BASE..HEAD" 2>/dev/null)
  [ "$count" -ge 1 ] || leg_commits=0
fi
report "$leg_commits" "at least one build commit after the planning commit carries a body and the child Spec trailer"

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

# 3. Two passing gate runs at or above MIN_TESTS with equal counts and the new suite.
leg_gate=1
for n in 1 2; do
  g="$SCRATCH/gate$n.log"
  log_binds "$g" || leg_gate=0
  tail -n 1 "$g" 2>/dev/null | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg_gate=0
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null || leg_gate=0
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed|recorded an issue|with [1-9][0-9]* failures?' "$g" 2>/dev/null; then leg_gate=0; fi
  grep -q 'Suite "Meeting page" passed' "$g" 2>/dev/null || leg_gate=0
  tests="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null | tail -n 1 | awk '{print $4}')"
  [ -n "$tests" ] && [ "$tests" -ge "$MIN_TESTS" ] 2>/dev/null || leg_gate=0
done
c1="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate1.log" 2>/dev/null | tail -n 1)"
c2="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate2.log" 2>/dev/null | tail -n 1)"
[ -n "$c1" ] && [ "$c1" = "$c2" ] || leg_gate=0
report "$leg_gate" "two bound gate runs passed with zero failures at or above $MIN_TESTS tests, equal counts and the Meeting page suite"

# 4. Named tests exist, the new shared components exist and the retired private pieces are gone.
leg_tests=1
filters="$(awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/fork.sh)"
for suite in MeetingPageTests TranscriptFindTests DesignSystemManifestTests DesignSystemCatalogTests DesignTokenExportTests DesignSystemConventionTests; do
  grep -qx "$suite" <<< "$filters" || leg_tests=0
done
T="$TESTS/meeting-page-tests.swift"
[ -s "$T" ] || leg_tests=0
grep -Fq '@Suite("Meeting page")' "$T" 2>/dev/null || leg_tests=0
for term in pageFrame headerAndPersonCard playerCardPersistsAcrossTabs notesReadingSurface decisionTimeLinksSeek actionItemTogglePersists notesSearchUsesSharedHighlight contextRailSections contextRailHiddenStates transcriptGutter transcriptFindBar transcriptFindSharedHighlight transcriptTimeSeeksInPlace followingPlaybackSuspends reducedMotionJumps recordingLayoutChooser recordingBarStates recordingPanesKeepNotesCaret processingProgressHonest processingSummaryQueued processingNotesRemainEditable narrowLayoutHidesContextRail narrowControlsFit; do
  grep -Fq "func $term" "$T" 2>/dev/null || leg_tests=0
done
for term in 'struct MuesliTimeLink' 'struct MuesliDecisionRow' 'struct MuesliActionItemRow' 'struct MuesliTranscriptTurn' 'struct MuesliRecordingBar' 'struct MuesliContextRail' 'struct ContextRailModel' 'struct MeetingPageMetrics'; do
  grep -Rqs "$term" "$SRC/design-system" || leg_tests=0
done
grep -q 'progressBanner' "$SRC/design-system/molecules/muesli-notice.swift" 2>/dev/null || leg_tests=0
grep -Rqs 'MuesliBadge(text: "Processing"' "$SRC/meeting-detail-view.swift" && leg_tests=0
grep -q 'SearchExcerptHighlight' "$SRC/meeting-detail-view.swift" 2>/dev/null && leg_tests=0
grep -q 'SearchExcerptHighlight' "$SRC/meeting-notes-view.swift" 2>/dev/null && leg_tests=0
[ -e "$SRC/meetings-column.swift" ] && leg_tests=0
grep -Rqs 'MeetingsColumn' "$SRC" && leg_tests=0
for term in 'struct TranscriptChatBubble' 'struct TranscriptTimeLink' 'private struct RelatedMeetingsSection'; do
  grep -Rqs "$term" "$SRC" && leg_tests=0
done
metrics_file="$SRC/design-system/tokens/muesli-meeting-page-metrics.swift"
[ -s "$metrics_file" ] || leg_tests=0
if [ -s "$metrics_file" ]; then
  while IFS=: read -r name value; do
    grep -Eq "${name}[^0-9]*${value}([^0-9]|$)" "$metrics_file" || leg_tests=0
  done <<'METRICS'
headerHeight:104
readingMaxWidth:720
contentColumnWidth:760
narrowContentColumnWidth:624
contextRailWidth:344
recordingBarHeight:68
processingBannerMaxWidth:960
processingNotesMaxWidth:760
narrowBreakpoint:760
transcriptSpeakerColumnWidth:118
playerCardHeight:58
METRICS
fi
report "$leg_tests" "MeetingPageTests with its named cases is registered, the shared components and metrics exist, and the meetings column and private transcript and highlight pieces are gone"

# 5. Wiring, shared highlight use, native dropdown boundary and comment hygiene.
leg_wiring=1
grep -q 'MuesliPathBar(' "$SRC/meeting-detail-view.swift" 2>/dev/null || leg_wiring=0
grep -q 'MuesliAvatarStack(' "$SRC/meeting-detail-view.swift" 2>/dev/null || leg_wiring=0
grep -q 'MuesliContextRail(' "$SRC/meeting-detail-view.swift" 2>/dev/null || leg_wiring=0
grep -q 'MuesliRecordingBar(' "$SRC/meeting-detail-view.swift" 2>/dev/null || leg_wiring=0
grep -q 'MuesliTranscriptTurn(' "$SRC/meeting-detail-view.swift" 2>/dev/null || leg_wiring=0
grep -q 'MuesliTimeLink(' "$SRC/meeting-detail-view.swift" 2>/dev/null || leg_wiring=0
grep -q 'MuesliTimeLink(' "$SRC/meeting-notes-view.swift" 2>/dev/null || leg_wiring=0
grep -q 'MuesliDecisionRow(' "$SRC/meeting-notes-view.swift" 2>/dev/null || leg_wiring=0
grep -q 'MuesliActionItemRow(' "$SRC/meeting-notes-view.swift" 2>/dev/null || leg_wiring=0
grep -q 'MuesliMatchCount' "$SRC/meeting-detail-view.swift" 2>/dev/null || leg_wiring=0
grep -q 'MuesliSearchField' "$SRC/meeting-detail-view.swift" 2>/dev/null || leg_wiring=0
grep -q 'progressBanner' "$SRC/meeting-detail-view.swift" 2>/dev/null || leg_wiring=0
grep -q 'MuesliUnderlineTabs(' "$SRC/meeting-detail-view.swift" 2>/dev/null || leg_wiring=0
grep -q 'MuesliPlayerControls' "$SRC/meeting-detail-view.swift" 2>/dev/null || leg_wiring=0
python3 - "$PACKET_BASE" "$HEAD_SHA" "$SRC" <<'PY' || leg_wiring=0
import re, subprocess, sys
base, head, src = sys.argv[1:4]
patterns = {
    'appKitMenu': r'NSMenu\(',
    'popUpButton': r'NSPopUpButton',
    'swiftUIMenu': r'\bMenu\s*[\{\(]',
    'picker': r'\bPicker\s*\(',
    'pickerStyleMenu': r'\.pickerStyle\(\.menu\)',
    'datePicker': r'\bDatePicker\(',
    'statusItemMenu': r'statusItem\.menu\s*=',
    'contextMenu': r'\.contextMenu\s*[\{\(]',
}
diff = subprocess.run(['git', 'diff', '-U0', base, head, '--', src], capture_output=True, text=True).stdout
bad = []
for line in diff.splitlines():
    if not line.startswith('+') or line.startswith('+++'):
        continue
    code = line[1:].strip()
    if code.startswith('//'):
        continue
    for name, pattern in patterns.items():
        if re.search(pattern, code):
            bad.append(f'{name}: {code[:140]}')
            break
if bad:
    print('\n'.join(bad))
sys.exit(1 if bad else 0)
PY
added_comments="$(git diff "$PACKET_BASE" "$HEAD_SHA" -- "$SRC" "$TESTS" 2>/dev/null | grep -E '^\+[^+]' | grep -E '//' | grep -Ei '(\b001-meeting-page\b|packet|\bT0[0-9]{2}\b|\bR-0[0-9]{2}\b|\bX-0[0-9]{2}\b|\bREQ-[0-9]|\bAC-[0-9]|\bCHK-[0-9]|specs/system)' || true)"
[ -z "$added_comments" ] || leg_wiring=0
report "$leg_wiring" "the page wires the shared header, rail, transcript, notes and processing components, adds no native dropdown, and new comments name no packet or task id"

# 6. Design system manifest entries, README headings, HTML anchors and component pages.
leg_ds=1
python3 - "$DS" <<'PY' || leg_ds=0
import json, os, sys
ds = sys.argv[1]
m = json.load(open(os.path.join(ds, 'components.json')))
by_name = {c['name']: c for c in m['components']}
want = {
    'Time link': ('MuesliTimeLink', 1),
    'Decision row': ('MuesliDecisionRow', 1),
    'Action item row': ('MuesliActionItemRow', 1),
    'Transcript turn': ('MuesliTranscriptTurn', 1),
    'Recording bar': ('MuesliRecordingBar', 1),
    'Context rail': ('MuesliContextRail', 2),
}
for name, (swift, tier) in want.items():
    c = by_name.get(name)
    if not c or c.get('swiftType') != swift or c.get('tier') != tier:
        sys.exit(1)
    if tier == 2 and (not c.get('model') or not c.get('slots')):
        sys.exit(1)
    if not c.get('page') or not os.path.isfile(os.path.join(ds, c['page'])):
        sys.exit(1)
notice = by_name.get('Notice')
if not notice:
    sys.exit(1)
if not any('progress' in s.lower() or 'status row' in s.lower() for s in notice.get('slots', [])):
    sys.exit(1)
readme = open(os.path.join(ds, 'README.md')).read()
sections = ['#### ' + n for n in want] + ['#### Notice']
for heading in sections:
    start = readme.find(heading + '\n')
    if start < 0:
        sys.exit(1)
    rest = readme[start + len(heading) + 1:]
    end = len(rest)
    for marker in ('\n#### ', '\n### ', '\n## '):
        pos = rest.find(marker)
        if pos >= 0:
            end = min(end, pos)
    block = rest[:end]
    for label in ('**Anatomy.**', '**Variants and sizes.**', '**States.**', '**Keyboard and accessibility.**', '**Usage.**'):
        if label not in block:
            sys.exit(1)
    if 'http' not in block:
        sys.exit(1)
html = open(os.path.join(ds, 'muesli-design-system.html')).read()
for anchor in ['id="time-link"', 'id="decision-row"', 'id="action-item-row"', 'id="transcript-turn"', 'id="recording-bar"', 'id="context-rail"']:
    if anchor not in html:
        sys.exit(1)
design = os.path.join(ds, 'DESIGN.md')
if not os.path.isfile(design) or os.path.getsize(design) == 0:
    sys.exit(1)
design_text = open(design).read()
for term in ('Time link', 'Context rail', 'Meeting page'):
    if term not in design_text:
        sys.exit(1)
json.load(open(os.path.join(ds, 'tokens', 'tokens.json')))
PY
python3 - "$DS/components.json" <<'PY' || leg_ds=0
import json, sys
m = json.load(open(sys.argv[1]))
for c in m['components']:
    for key in ('readme', 'html'):
        if not c.get(key):
            sys.exit(1)
PY
report "$leg_ds" "design system registers Time link, Decision row, Action item row, Transcript turn, Recording bar, Context rail and the Notice progress banner, with README entries, HTML anchors, component pages, DESIGN.md sections and valid tokens"

# 7. Docs, privacy and checkers at or under baseline.
leg_docs=1
grep -qi 'meeting page' "$APP/changelog/v0.1.1.0.md" || leg_docs=0
grep -Eqi 'context rail|time link|speaker gutter' "$APP/feature-catalog/meetings-library/meeting-detail.md" || leg_docs=0
grep -Eqi 'context rail|time link|speaker gutter' "$APP/manual-testing-playbook/meetings-library/meeting-detail.md" || leg_docs=0
grep -Eqi 'context rail|time link|speaker gutter' "$APP/ARCHITECTURE.md" || leg_docs=0
grep -Eqi 'MeetingPageMetrics|time link|context rail' "$SRC/README.md" || leg_docs=0
for doc in spec.md plan.md tasks.md checklist.md acceptance-criteria.md description.json graph-metadata.json scripts/done-check.sh scripts/check_set.py mockups/DESIGN-NOTES.md mockups/project/canvas.json mockups/project/Notes.dc.html mockups/project/Transcript.dc.html mockups/project/Recording.dc.html mockups/project/Processing.dc.html mockups/project/Narrow.dc.html; do
  [ -s "$PKT/$doc" ] || leg_docs=0
done
python3 -c 'import json,sys; json.load(open(sys.argv[1])); json.load(open(sys.argv[2]))' "$PKT/description.json" "$PKT/graph-metadata.json" || leg_docs=0
git ls-files "$PKT" | grep -Eiq '\.(png|jpe?g|gif|webp|avif)$' && leg_docs=0
git ls-files -z "$PKT" | xargs -0 grep -EIl '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' 2>/dev/null | grep -q . && leg_docs=0
cat_out="$(python3 -I "$APP/fork/conversion/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/fork/features.tsv" 2>&1 || true)"
cat_v="$(printf '%s\n' "$cat_out" | tail -n 1 | sed -E 's/.*violations=([0-9]+)$/\1/')"
if ! [[ "$cat_v" =~ ^[0-9]+$ ]] || [ "$cat_v" -gt "$CATALOG_VIOLATION_BASELINE" ]; then leg_docs=0; fi
play_out="$(python3 -I "$APP/fork/conversion/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 || true)"
play_v="$(printf '%s\n' "$play_out" | tail -n 1 | sed -E 's/.*violations=([0-9]+)$/\1/')"
if ! [[ "$play_v" =~ ^[0-9]+$ ]] || [ "$play_v" -gt "$PLAYBOOK_VIOLATION_BASELINE" ]; then leg_docs=0; fi
conv_out="$(python3 -I "$APP/fork/conversion/convention_check.py" "$APP" 2>&1 || true)"
conv_v="$(printf '%s\n' "$conv_out" | tail -n 1 | sed -E 's/^violations=([0-9]+)$/\1/')"
if ! [[ "$conv_v" =~ ^[0-9]+$ ]] || [ "$conv_v" -gt "$CONVENTION_VIOLATION_BASELINE" ]; then leg_docs=0; fi
img_out="$(python3 -I "$APP/fork/conversion/check_readme_images.py" --root . 2>&1 || true)"
printf '%s\n' "$img_out" | grep -q '^RESULT: PASS$' || leg_docs=0
report "$leg_docs" "packet docs exist, no image or email address is tracked in the packet, product docs name the approved meeting page, and the four checkers hold or lower their baselines"

# 8. Render log bound to the code, the approved-size renders indexed, the side-by-side record and check_set.py.
leg_render=1
RENDER_LOG="$SCRATCH/render.log"
log_binds "$RENDER_LOG" || leg_render=0
grep -Eq 'SCREENSHOT-RENDER wrote [0-9]+ pictures' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q '^render exit=0$' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q 'recorded an issue' "$RENDER_LOG" 2>/dev/null && leg_render=0
SHOTS="$APP/assets/screenshots/screens"
for shot in 04m-meeting-notes-1440 05m-meeting-transcript-1440 07m-meeting-recording-1440 10m-meeting-processing-1440 04n-meeting-narrow-740; do
  [ -s "$SHOTS/dark/$shot.png" ] || leg_render=0
  grep -q "$shot" "$SHOTS/index.md" || leg_render=0
  grep -q "$shot" "$APP/assets/screenshots/contact-sheet.html" || leg_render=0
done
for retired in 04e-meeting-column-resized 04f-meeting-column-failed; do
  [ -e "$SHOTS/dark/$retired.png" ] && leg_render=0
  grep -q "$retired" "$SHOTS/index.md" "$APP/assets/screenshots/contact-sheet.html" && leg_render=0
done
check_out="$(python3 "$PKT/scripts/check_set.py" "$APP/assets/screenshots" 2>&1 || true)"
echo "$check_out" | tee "$SCRATCH/check-set.log" | grep -q '^RESULT: PASS$' || leg_render=0
[ -s "$SCRATCH/side-by-side.md" ] || leg_render=0
for board in Notes Transcript Recording Processing Narrow; do
  grep -q "^$board" "$SCRATCH/side-by-side.md" 2>/dev/null || leg_render=0
done
report "$leg_render" "render log is bound with no issues, the five approved-size renders are indexed, the retired column renders are gone, the side-by-side record names all five boards and check_set.py passes with plain python3"

# 9. Manual and VoiceOver rows: the only allowed FAILs.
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
  say FAIL "Manual: scratch/manual.md is missing"
fi

exit "$fail"
