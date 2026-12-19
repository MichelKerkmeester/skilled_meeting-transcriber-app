#!/usr/bin/env bash
# Item completion check for the library pages child of the design review wave.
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
PKT="specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages"
SCRATCH="$PKT/scratch"
CODE_PATHS=("$SRC" "$TESTS" "$APP/muesli-native/Package.swift" "scripts/fork.sh" "$APP/design-system" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md" "$APP/fork/features.tsv")
BASE_SHA="bb70798c3de00e3d59e82845189a2fadf3da975f"
TRAILER="Spec: system/010-app-fork-improvements/115-design-review-wave/004-library-pages"
MIN_TESTS=3125

PEOPLE_FILES=("$SRC/people-table-layout.swift" "$SRC/people-table.swift" "$SRC/people-view.swift" "$SRC/people-list-layout.swift" "$SRC/people-view-model.swift")
DICTIONARY_FILES=("$SRC/dictionary-list-layout.swift" "$SRC/dictionary-view.swift" "$SRC/dictionary-browser-views.swift")
DICTATION_FILES=("$SRC/dictations-view.swift" "$SRC/activity-list-layout.swift" "$SRC/activity-list-components.swift")

HEAD_SHA="$(git rev-parse HEAD 2>/dev/null || true)"
has_spec_trailer() {
  git log --format=%B -n 1 "$1" 2>/dev/null | grep -qx "$TRAILER"
}

# 1. Branch commits carry the packet trailer and a body.
leg_commits=1
[ -n "$HEAD_SHA" ] || leg_commits=0
if [ "$leg_commits" = 1 ]; then
  count="$(git log --format=%B "$BASE_SHA..HEAD" 2>/dev/null | grep -c "^${TRAILER}$" || true)"
  [ "${count:-0}" -ge 4 ] || leg_commits=0
  total="$(git rev-list --count "$BASE_SHA..HEAD" 2>/dev/null || echo 0)"
  [ "$total" = "$count" ] || leg_commits=0
  while IFS= read -r sha; do
    [ -n "$sha" ] || continue
    body="$(git log --format=%B -n 1 "$sha" 2>/dev/null | sed '/^Spec: /d' | sed '/^Commit-Id: /d' | sed '/^$/d')"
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
  local sha
  sha="$(log_head_sha "$1" || true)"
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

# 3. Two passing gate runs at or above the baseline, never below 3125 tests.
leg_gate=1
for n in 1 2; do
  g="$SCRATCH/gate$n.log"
  log_binds "$g" || leg_gate=0
  tail -n 1 "$g" 2>/dev/null | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg_gate=0
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null || leg_gate=0
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed|recorded an issue|with [1-9][0-9]* failures?' "$g" 2>/dev/null; then leg_gate=0; fi
  tests="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$g" 2>/dev/null | tail -n 1 | awk '{print $4}')"
  [ -n "$tests" ] && [ "$tests" -ge "$MIN_TESTS" ] 2>/dev/null || leg_gate=0
done
c1="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate1.log" 2>/dev/null | tail -n 1)"
c2="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/gate2.log" 2>/dev/null | tail -n 1)"
[ -n "$c1" ] && [ "$c1" = "$c2" ] || leg_gate=0
report "$leg_gate" "two bound gate runs passed with zero failures at or above $MIN_TESTS tests and equal counts"

# 4. Shared search highlight adopted, private tinting gone, named tests registered.
leg_highlight=1
filters="$(awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/fork.sh)"
for suite in PeopleTableTests PeopleListLayoutTests DictionaryTableTests DictionaryBrowserTests MeetingTemplatesPageTests MeetingTemplatesGuidedStackTests ActivityRowTests ActivityActionTests ActivityHeaderTests DesignSystemManifestTests DesignSystemConventionTests DesignTokenExportTests DesignSystemComponentsTests MuesliSearchBarTests ResponsiveSidebarTests; do
  grep -qx "$suite" <<< "$filters" || leg_highlight=0
done
for f in "${PEOPLE_FILES[@]}" "${DICTIONARY_FILES[@]}" "${DICTATION_FILES[@]}"; do
  [ -f "$f" ] || leg_highlight=0
  grep -Eq 'highlightTerms|SearchExcerptHighlight\.attributed|subtitleHighlights' "$f" 2>/dev/null && leg_highlight=0
done
grep -Eq 'static func highlightTerms|var highlight: \[String\]' "${PEOPLE_FILES[@]}" "${DICTIONARY_FILES[@]}" 2>/dev/null && leg_highlight=0
component="$(sed -n 's/^component=//p' "$SCRATCH/011-contract.md" 2>/dev/null | head -1)"
if [ -n "$component" ]; then
  grep -Fq "$component" "$SRC/people-table.swift" 2>/dev/null || grep -Fq "$component" "$SRC/people-view.swift" 2>/dev/null || leg_highlight=0
  grep -Fq "$component" "$SRC/dictionary-view.swift" 2>/dev/null || leg_highlight=0
  grep -Fq "$component" "$SRC/dictations-view.swift" 2>/dev/null || grep -Fq "$component" "$SRC/activity-list-components.swift" 2>/dev/null || leg_highlight=0
else
  leg_highlight=0
fi
check_test() {
  local file="$1" name="$2"
  grep -Fq "func $name" "$TESTS/$file" 2>/dev/null || leg_highlight=0
}
for name in unnamedVoiceKeepsMeetingTitle unnamedVoiceKeepsPlayAtMinimumWidth foldedMeetingDateAlignsWithLastMet focusStaysOnPersonAfterSaveAndCancel; do check_test people-table-tests.swift "$name"; done
for name in peopleActionPanelNamesOneVerbAndMergeReason peopleEmptyStateRoutesToMeetings compactCountKeepsUnnamedSplit peopleEditingBarShowsContextAndEscape; do check_test people-list-layout-tests.swift "$name"; done
for name in dictationsHeaderNamesThePeriod dictationMatchesHighlightEveryOccurrence dictationMatchCountsDoNotShiftAppChips dictationPanelNamesTimeSourceAndDestination dictationSetupGroupsCommands dictationPanelScrollsWholeRows dismissedSetupTipStaysHiddenForSession; do check_test activity-list-layout-tests.swift "$name"; done
for name in createRowPercentAlignsWithWordRows checkGutterReservesColumns tagsCollapseToCountButton; do check_test dictionary-table-tests.swift "$name"; done
for name in matchTermIsUsedAcrossActionsAndHelp singleTagsSubmenuAndNewTag dictionaryPanelScrollsSelectedRowWhole bulkActionsNameTheCount tagPanelListsFullNamesFromActions arrowGutterClearsFocusedField savedWordIsRevealedAndFilterExplained narrowBarDropsAddWordFirst; do check_test dictionary-browser-tests.swift "$name"; done
for name in validationNamesUnknownPlaceholder validationMarksOffendingLine footerOffersGoToErrorWhileInvalid removeLinePreservesDraft listRowMetadataSitsBelowName shortInstructionsTakeLessHeight previewOpensFromHeaderAndPreservesDraft previewRendersReadingNotes modelInputStaysBehindDisclosure narrowHeaderKeepsBackAndPreview backRestoresListFocus backGuardsUnsavedChanges instructionsOnlyNamesFillableSectionsBeforeConversion autoFallbackExplainedOnce starterUsesReadingText; do check_test meeting-templates-page-tests.swift "$name"; done
check_test responsive-sidebar-tests.swift compactRailRevealsCompleteSelectedTargetAtZoom
report "$leg_highlight" "the 011 shared highlight is called in People, Dictionary and Dictations, private tinting and its helpers are gone, and the named tests are registered"

# 5. Wiring, native dropdown boundary and comment hygiene.
leg_wiring=1
grep -Fq '"Rename"' "$SRC/people-list-layout.swift" 2>/dev/null || leg_wiring=0
grep -Eq '"Edit name"' "${PEOPLE_FILES[@]}" 2>/dev/null && leg_wiring=0
grep -Fq 'Remove line' "$SRC/meeting-templates-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'Go to error' "$SRC/meeting-templates-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'layout error' "$SRC/meeting-templates-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'Paste into' "$SRC/activity-list-layout.swift" "$SRC/activity-list-components.swift" "$SRC/dictations-view.swift" 2>/dev/null || leg_wiring=0
python3 - "$SRC" "$SCRATCH/native-boundary.tsv" <<'PY' || leg_wiring=0
import glob, os, re, sys
src = sys.argv[1]
baseline_path = sys.argv[2]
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
            counts[(k, os.path.basename(path))] = n
baseline = {}
if os.path.isfile(baseline_path) and os.path.getsize(baseline_path) > 0:
    for line in open(baseline_path, encoding='utf-8', errors='replace'):
        parts = line.rstrip('\n').split('\t')
        if len(parts) == 3 and parts[2].isdigit():
            baseline[(parts[0], parts[1])] = int(parts[2])
if not baseline:
    baseline = {
        ('appKitMenu', 'app-delegate.swift'): 7,
        ('popover', 'dictionary-view.swift'): 1,
        ('popover', 'insights-view.swift'): 1,
        ('popover', 'meeting-chat-view.swift'): 1,
        ('popover', 'meeting-detail-view.swift'): 1,
        ('popover', 'meeting-participants-view.swift'): 2,
        ('popover', 'time-turner-recap-view.swift'): 1,
        ('popover', 'time-turner-view.swift'): 1,
    }
for key, n in counts.items():
    if n > baseline.get(key, 0):
        sys.exit(1)
PY
added_comments="$(git diff "$BASE_SHA" HEAD -- "$SRC" "$TESTS" 2>/dev/null | grep -E '^\+[^+]' | grep -E '//' | grep -Ei '(\bpacket\b|\bT0[0-9]{2}\b|\bREQ-[0-9]|\bAC-[0-9]|\bCHK-[0-9]|specs/system)' || true)"
[ -z "$added_comments" ] || leg_wiring=0
report "$leg_wiring" "People, Dictations and Templates wiring is present, no native dropdown is added over the baseline and new comments name no packet or task id"

# 6. Design system entries, README headings, component pages, HTML specimens and DESIGN.md.
leg_ds=1
python3 - "$APP/design-system" <<'PY' || leg_ds=0
import json, os, sys
ds = sys.argv[1]
m = json.load(open(os.path.join(ds, 'components.json')))
by_name = {c['name']: c for c in m['components']}
want = ['Line-numbered editor', 'Sample notes preview', 'List row', 'Tag group', 'Editable table', 'Action bar', 'Notice']
for name in want:
    c = by_name.get(name)
    if not c:
        sys.exit(1)
    if c.get('readme') is None or c.get('html') is None:
        sys.exit(1)
    if c.get('tier') == 2:
        if not c.get('model') or not c.get('swiftType') or not c.get('slots'):
            sys.exit(1)
    page = c.get('page')
    if page and not os.path.isfile(os.path.join(ds, page)):
        sys.exit(1)
readme = open(os.path.join(ds, 'README.md')).read()
for heading in ['#### Line-numbered editor', '#### Sample notes preview']:
    if heading not in readme:
        sys.exit(1)
html = open(os.path.join(ds, 'muesli-design-system.html')).read()
for anchor in ['id="line-numbered-editor"', 'id="sample-notes-preview"']:
    if anchor not in html:
        sys.exit(1)
design_path = os.path.join(ds, 'DESIGN.md')
if not os.path.isfile(design_path):
    sys.exit(1)
design = open(design_path).read()
for term in ['Line-numbered editor', 'Sample notes preview']:
    if term not in design:
        sys.exit(1)
if 'search highlight' not in design.lower():
    sys.exit(1)
PY
report "$leg_ds" "design system registers Line-numbered editor and Sample notes preview, refreshed shared entries have pages, README entries, HTML anchors and DESIGN.md sections"

# 7. Docs, privacy and checkers at the build-head baseline.
leg_docs=1
grep -q 'Library Pages' "$APP/changelog/v0.1.1.0.md" || leg_docs=0
for doc in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json graph-metadata.json scripts/done-check.sh scripts/check_set.py; do
  [ -s "$PKT/$doc" ] || leg_docs=0
done
python3 -c 'import json,sys; json.load(open(sys.argv[1])); json.load(open(sys.argv[2]))' "$PKT/description.json" "$PKT/graph-metadata.json" || leg_docs=0
git ls-files "$PKT" | grep -Eiq '\.(png|jpe?g|gif|webp|avif)$' && leg_docs=0
git ls-files -z "$PKT" | xargs -0 grep -EIl '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' 2>/dev/null | grep -q . && leg_docs=0
base="$SCRATCH/baseline.md"
[ -s "$base" ] || leg_docs=0
viol() { echo "$1" | sed -n 's/.*violations=\([0-9][0-9]*\).*/\1/p'; }
num_after() { echo "$1" | sed -n "s/.*$2=\([0-9][0-9]*\).*/\1/p"; }
cat_out="$(python3 -I "$APP/fork/conversion/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/fork/features.tsv" 2>&1 | tail -1 || true)"
base_cat="$(grep '^catalog ' "$base" 2>/dev/null | tail -1)"
if [ -z "$base_cat" ] || [ "$(viol "$cat_out")" != "$(viol "$base_cat")" ] || [ "$(num_after "$cat_out" entries)" -lt "$(num_after "$base_cat" entries)" ] 2>/dev/null; then leg_docs=0; fi
play_out="$(python3 -I "$APP/fork/conversion/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 | tail -1 || true)"
base_play="$(grep '^playbook ' "$base" 2>/dev/null | tail -1)"
if [ -z "$base_play" ] || [ "$(viol "$play_out")" != "$(viol "$base_play")" ] || [ "$(num_after "$play_out" scenarios)" -lt "$(num_after "$base_play" scenarios)" ] 2>/dev/null; then leg_docs=0; fi
conv_out="$(python3 -I "$APP/fork/conversion/convention_check.py" "$APP" 2>&1 | tail -1 || true)"
echo "$conv_out" | grep -q '^violations=0$' || leg_docs=0
img_out="$(python3 -I "$APP/fork/conversion/check_readme_images.py" --root . 2>&1 | tail -1 || true)"
echo "$img_out" | grep -q '^RESULT: PASS$' || leg_docs=0
report "$leg_docs" "packet docs exist, no image or email address is tracked in the packet, product docs name Library Pages and the checkers keep the build-head baseline"

# 8. Render log bound to the code, library renders indexed, side-by-side recorded and check_set passes.
leg_render=1
RENDER_LOG="$SCRATCH/render.log"
log_binds "$RENDER_LOG" || leg_render=0
grep -Eq 'SCREENSHOT-RENDER wrote [0-9]+ pictures' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q '^render exit=0$' "$RENDER_LOG" 2>/dev/null || leg_render=0
grep -q 'recorded an issue' "$RENDER_LOG" 2>/dev/null && leg_render=0
SHOTS="$APP/assets/screenshots/screens"
for shot in 12f-people-voices 15e-dictations-matches 17h-dictionary-tags 57h-templates-repair 57i-templates-preview 12-people 12b-people-action-panel 12c-people-editing 12d-people-200 12e-people-min 13-people-empty 15-dictations 15b-dictations-action-panel 15c-dictations-sync-notice 15d-dictations-search-counts 16-dictations-empty 17-dictionary 17b-dictionary-editing 17c-dictionary-action-panel 17d-dictionary-bulk 17e-dictionary-search 17f-dictionary-200 17g-dictionary-min 18-dictionary-empty 57-templates-structured 57b-templates-validation-error 57c-templates-preview 57d-templates-empty 57e-templates-narrow 57f-templates-starter 57g-templates-instructions-only; do
  [ -s "$SHOTS/dark/$shot.png" ] || leg_render=0
  grep -q "$shot" "$SHOTS/index.md" || leg_render=0
  grep -q "$shot" "$SHOTS/contact-sheet.html" || leg_render=0
done
side="$SCRATCH/side-by-side.md"
[ -s "$side" ] || leg_render=0
side_rows="$(grep -Ec '^\| (Voices|Matches|Tags|Repair|Preview) \|.*\| Pass \|' "$side" 2>/dev/null || true)"
[ "${side_rows:-0}" -eq 5 ] || leg_render=0
check_out="$(python3 "$PKT/scripts/check_set.py" "$APP/assets/screenshots" 2>&1 || true)"
echo "$check_out" | tee "$SCRATCH/check-set.log" | grep -q '^RESULT: PASS$' || leg_render=0
report "$leg_render" "render log is bound with no issues, the 26 library renders and 5 board renders are indexed, side-by-side records 5 boards and check_set.py passes with plain python3"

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

echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
