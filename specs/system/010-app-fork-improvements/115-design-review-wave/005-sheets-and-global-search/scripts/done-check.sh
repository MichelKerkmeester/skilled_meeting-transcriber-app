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
SRC="$APP/muesli-native/sources/muesli-native-app"
CORE="$APP/muesli-native/sources/muesli-core"
TESTS="$APP/muesli-native/tests/muesli-tests"
DS="$APP/design-system"
PKT="specs/system/010-app-fork-improvements/115-design-review-wave/005-sheets-and-global-search"
SCRATCH="$PKT/scratch"
CODE_PATHS=("$SRC" "$CORE" "$TESTS" "$APP/muesli-native/Package.swift" "scripts/fork.sh" "$DS" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md")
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
grep -Eq '^ok[[:space:]]+[^:]+: signature, com\.muesli\.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$BUILD_LOG" 2>/dev/null || leg_build=0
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

# 4. Named suites are in TEST_FILTERS and the child's core behaviors exist.
leg_tests=1
filters="$(awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/fork.sh)"
for suite in GlobalSearchTests GlobalSearchWorkerTests GlobalSearchScopeTests GlobalSearchRowTests GlobalSearchActionTests GlobalSearchMatchTextTests GlobalSearchPresentationTests MeetingTemplatesPageTests SpeakerPickerKeyboardTests SpeakerPickerAddPersonTests SpeakerBackfillReviewStartTests SpeakerBackfillReviewBusyTests GranolaImportTests MeetingContactIdentityTests MuesliBridgeDeviceIdentityTests DesignSystemManifestTests DesignSystemConventionTests DesignTokenExportTests MuesliSearchBarTests; do
  grep -qx "$suite" <<< "$filters" || leg_tests=0
done
for term in 'All history' 'All kinds' 'MuesliMatchCount'; do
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
      grep -Fq 'MuesliEmptyState' "$SRC/meeting-templates-manager-view.swift" || leg_tests=0 ;;
    camera)
      grep -Eqi 'iPhone or iPad camera|camera' "$SRC/iphone-bridge-card.swift" || leg_tests=0 ;;
    1*)
      grep -Fq '1 meeting to review' "$SRC/speaker-backfill-review-view.swift" || leg_tests=0 ;;
  esac
done
report "$leg_tests" "the named suites are in TEST_FILTERS and the child copy and layout anchors exist in the source"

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
grep -Fq 'MuesliEmptyState' "$SRC/meeting-templates-manager-view.swift" || leg_wiring=0
grep -Fq 'MuesliSearchField' "$SRC/meeting-speaker-assignment-view.swift" || leg_wiring=0
grep -Fq 'MuesliAvatar' "$SRC/meeting-speaker-assignment-view.swift" || leg_wiring=0
grep -Fq 'MuesliSelectionPlate' "$SRC/meeting-speaker-assignment-view.swift" || leg_wiring=0
grep -Fq 'MuesliSearchField' "$SRC/design-system/molecules/muesli-search-bar.swift" || leg_wiring=0
grep -Fq 'struct MuesliActionPanel' "$SRC/design-system/organisms/muesli-action-panel.swift" || leg_wiring=0
grep -Fq 'MuesliMatchCount.accessory' "$SRC/global-search-layout.swift" || leg_wiring=0
grep -Fq 'MuesliTheme.searchMatch' "$SRC/global-search-panel.swift" && leg_wiring=0
python3 - "$SRC" <<'PY' || leg_wiring=0
import re, sys
from pathlib import Path
src = Path(sys.argv[1])
files = [
    'global-search-panel.swift', 'global-search-layout.swift', 'global-search-worker.swift',
    'search-results-view.swift', 'granola-import-view.swift', 'transcript-cleanup-prompts-manager-view.swift',
    'new-meeting-contact-view.swift', 'meeting-speaker-assignment-view.swift', 'speaker-backfill-review-view.swift',
    'people-view.swift', 'iphone-bridge-card.swift', 'meeting-templates-manager-view.swift',
    'design-system/organisms/muesli-action-panel.swift', 'design-system/molecules/muesli-search-bar.swift',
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
for file in "$SRC/global-search-panel.swift" "$SRC/global-search-layout.swift" "$SRC/global-search-worker.swift" "$SRC/search-results-view.swift" "$SRC/granola-import-view.swift" "$SRC/transcript-cleanup-prompts-manager-view.swift" "$SRC/new-meeting-contact-view.swift" "$SRC/meeting-speaker-assignment-view.swift" "$SRC/speaker-backfill-review-view.swift" "$SRC/people-view.swift" "$SRC/iphone-bridge-card.swift" "$SRC/meeting-templates-manager-view.swift" "$SRC/design-system/organisms/muesli-action-panel.swift" "$SRC/design-system/molecules/muesli-search-bar.swift" "$CORE/global-search-match-text.swift" "$CORE/global-search-index.swift" "$CORE/global-search-service.swift"; do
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
    if not (c.get('readme') or '').startswith('README.md#') or not (c.get('html') or '').startswith('muesli-design-system.html#'):
        sys.exit(1)
    if c.get('page') and not os.path.isfile(os.path.join(ds, c['page'])):
        sys.exit(1)
readme = open(os.path.join(ds, 'README.md')).read()
for anchor in ['#### Action panel\n', '#### Search field\n', '#### List row\n', '#### Empty state\n']:
    if anchor not in readme:
        sys.exit(1)
html = open(os.path.join(ds, 'muesli-design-system.html')).read()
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
cat_out="$(python3 -I "$APP/fork/conversion/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/fork/features.tsv" 2>&1 | tail -1)"
play_out="$(python3 -I "$APP/fork/conversion/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 | tail -1)"
conv_out="$(python3 -I "$APP/fork/conversion/convention_check.py" "$APP" 2>&1 | tail -1)"
img_out="$(python3 -I "$APP/fork/conversion/check_readme_images.py" --root . 2>&1 | tail -1)"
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
fi

exit "$fail"
