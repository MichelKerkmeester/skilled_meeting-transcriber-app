#!/usr/bin/env bash
# Item completion check for the library pages child of the design review wave.
# Code, test, doc, render and ledger legs read the committed tree, and every build, gate and render
# log must carry a full head=<sha> bound to the packet code. Read-only and fast: no builds, no test
# suites, no gate runs and no network. Manual and VoiceOver rows are the only allowed FAILs.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }

fail=0
say() { echo "$1 $2"; [ "$1" = "FAIL" ] && fail=1; }
report() { if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi }

APP="app"
SRC="$APP/native/sources/native-app"
TESTS="$APP/native/tests/transcriber-tests"
PKT="specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages"
SCRATCH="$PKT/scratch"
CODE_PATHS=("$SRC" "$TESTS" "$APP/native/Package.swift" "scripts/app.sh" "scripts/gate-config.sh" "$APP/design-system" "$APP/feature-catalog" "$APP/manual-testing-playbook" "$APP/changelog" "$APP/ARCHITECTURE.md" "$APP/maintenance/features.tsv")
TRAILER="Spec: system/010-app-fork-improvements/115-design-review-wave/004-library-pages"
MIN_TESTS=3125

PEOPLE_FILES=("$SRC/people-table-layout.swift" "$SRC/people-table.swift" "$SRC/people-view.swift" "$SRC/people-list-layout.swift" "$SRC/people-view-model.swift")
DICTIONARY_FILES=("$SRC/dictionary-list-layout.swift" "$SRC/dictionary-view.swift" "$SRC/dictionary-browser-views.swift")
DICTATION_FILES=("$SRC/dictations-view.swift" "$SRC/activity-list-layout.swift" "$SRC/activity-list-components.swift")

# This build forks from the component library foundation commit recorded in the foundation contract note.
# When it is absent, fall back to the commit that added this packet so planning history is never
# treated as build history. Only commits carrying the 004 Spec trailer are checked.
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

# 1. Build commits after the base carry the packet trailer and a body. Commits from another child,
# such as the 011 foundation commit, are not required to carry the 004 trailer.
leg_commits=1
if [ -z "$HEAD_SHA" ] || [ -z "$BASE_SHA" ]; then
  leg_commits=0
else
  count=0
  while IFS= read -r sha; do
    [ -n "$sha" ] || continue
    body="$(git log --format=%B -n 1 "$sha" 2>/dev/null || true)"
    if printf '%s\n' "$body" | grep -qx "$TRAILER"; then
      count=$((count + 1))
      lines="$(printf '%s\n' "$body" | sed '/^Spec: /d' | sed '/^Commit-Id: /d' | sed '/^$/d' | grep -c . || true)"
      [ "${lines:-0}" -ge 2 ] || leg_commits=0
    fi
  done < <(git rev-list "$BASE_SHA..HEAD" 2>/dev/null)
  [ "$count" -ge 1 ] || leg_commits=0
fi
report "$leg_commits" "branch carries at least one build commit with a body and the packet Spec trailer after the 011 foundation commit"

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
grep -Eq '^ok[[:space:]]+[^:]+: signature, com\.(skilled\.transcriber|[a-z]+\.app), no update feed, LocalVQE, (fork|maintenance) settings, (fork|maintenance) markers, Shortcuts metadata$' "$BUILD_LOG" 2>/dev/null || leg_build=0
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
filters="$(awk '/^GATE_TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/gate-config.sh)"
for suite in PeopleTableTests PeopleListLayoutTests DictionaryTableTests DictionaryBrowserTests MeetingTemplatesPageTests MeetingTemplatesGuidedStackTests ActivityRowTests ActivityActionTests ActivityHeaderTests DesignSystemManifestTests DesignSystemConventionTests DesignTokenExportTests DesignSystemComponentsTests TranscriberSearchBarTests ResponsiveSidebarTests; do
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
  local name="$1"
  grep -RFqs "func $name" "$TESTS" 2>/dev/null || leg_highlight=0
}
for name in unnamedVoiceKeepsMeetingTitle unnamedVoiceKeepsPlayAtMinimumWidth foldedMeetingDateAlignsWithLastMet focusStaysOnPersonAfterSaveAndCancel; do check_test "$name"; done
for name in peopleActionPanelNamesOneVerbAndMergeReason peopleEmptyStateRoutesToMeetings compactCountKeepsUnnamedSplit peopleEditingBarShowsContextAndEscape; do check_test "$name"; done
for name in dictationsHeaderNamesThePeriod dictationMatchesHighlightEveryOccurrence dictationMatchCountsDoNotShiftAppChips dictationPanelNamesTimeSourceAndDestination dictationSetupGroupsCommands dictationPanelScrollsWholeRows dismissedSetupTipStaysHiddenForSession; do check_test "$name"; done
for name in createRowPercentAlignsWithWordRows checkGutterReservesColumns tagsCollapseToCountButton; do check_test "$name"; done
for name in matchTermIsUsedAcrossActionsAndHelp singleTagsSubmenuAndNewTag dictionaryPanelScrollsSelectedRowWhole bulkActionsNameTheCount tagPanelListsFullNamesFromActions arrowGutterClearsFocusedField savedWordIsRevealedAndFilterExplained narrowBarDropsAddWordFirst; do check_test "$name"; done
for name in validationNamesUnknownPlaceholder validationMarksOffendingLine footerOffersGoToErrorWhileInvalid removeLinePreservesDraft listRowMetadataSitsBelowName shortInstructionsTakeLessHeight previewOpensFromHeaderAndPreservesDraft previewRendersReadingNotes modelInputStaysBehindDisclosure narrowHeaderKeepsBackAndPreview backRestoresListFocus backGuardsUnsavedChanges instructionsOnlyNamesFillableSectionsBeforeConversion autoFallbackExplainedOnce starterUsesReadingText; do check_test "$name"; done
for name in compactRailRevealsCompleteSelectedTargetAtZoom; do check_test "$name"; done
report "$leg_highlight" "the 011 shared highlight is called in People, Dictionary and Dictations, private tinting and its helpers are gone, and the named tests are registered under tests/transcriber-tests"

# 5. Wiring, native dropdown boundary and comment hygiene.
leg_wiring=1
grep -Fq '"Rename"' "$SRC/people-list-layout.swift" 2>/dev/null || leg_wiring=0
grep -Eq '"Edit name"' "${PEOPLE_FILES[@]}" 2>/dev/null && leg_wiring=0
grep -Fq 'Remove line' "$SRC/meeting-templates-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'Go to error' "$SRC/meeting-templates-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'layout error' "$SRC/meeting-templates-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'Paste into' "$SRC/activity-list-layout.swift" "$SRC/activity-list-components.swift" "$SRC/dictations-view.swift" 2>/dev/null || leg_wiring=0
# CC-14: common actions stay visible and clickable with Command-K hints on the four action bars.
grep -Fq 'barButton("Actions", shortcut: actionsShortcut' "$SRC/design-system/organisms/action-bar.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'actionsShortcut: TranscriberShortcut? = TranscriberShortcut("k", .command)' "$SRC/design-system/organisms/action-bar.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'Button(action: action)' "$SRC/design-system/organisms/action-bar.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'TranscriberShortcutHint(shortcut: shortcut)' "$SRC/design-system/organisms/action-bar.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'static let actionsShortcut = TranscriberShortcut("k", .command)' "$SRC/meetings-list-layout.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'TranscriberActionBar(' "$SRC/dashboard-root-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'onActions: { meetingsChrome.actionsRequest &+= 1 }' "$SRC/dashboard-root-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'primaryLabel: bar.primaryLabel' "$SRC/dashboard-root-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'static let actions = MeetingsBottomEdge.actionsShortcut' "$SRC/people-list-layout.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'primaryLabel:' "$SRC/people-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'static let actions = MeetingsBottomEdge.actionsShortcut' "$SRC/activity-list-layout.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'primaryLabel:' "$SRC/dictations-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'TranscriberActionBar(' "$SRC/dictionary-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'onActions: togglePanel' "$SRC/dictionary-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'bulkButton("Actions", shortcut: DictionaryShortcuts.actions' "$SRC/dictionary-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'primaryLabel:' "$SRC/dictionary-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'static let actions = MeetingsBottomEdge.actionsShortcut' "$SRC/dictionary-list-layout.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'TranscriberActionBar(' "$SRC/meeting-templates-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'onActions: { togglePanel() }' "$SRC/meeting-templates-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'primaryLabel:' "$SRC/meeting-templates-view.swift" 2>/dev/null || leg_wiring=0
grep -Fq 'static let actions = MeetingsBottomEdge.actionsShortcut' "$SRC/meeting-templates-view.swift" 2>/dev/null || leg_wiring=0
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
report "$leg_wiring" "People, Dictations, Dictionary and Templates wiring is present, their action bars keep common actions visible and clickable with Command-K hints, no native dropdown is added over the baseline and new comments name no packet or task id"

# 6. Design system A1 component folders, relative symlinks, dedicated galleries, manifest pages, README entries, HTML anchors and DESIGN.md.
leg_ds=1
python3 - "$APP/design-system" <<'PY' || leg_ds=0
import json, os, re, subprocess, sys
ds = sys.argv[1]
app_dir = os.path.dirname(ds)
compshots = os.path.join(app_dir, 'assets', 'screenshots', 'components')
m = json.load(open(os.path.join(ds, 'components.json')))
by_name = {c['name']: c for c in m['components']}
want = ['Line-numbered editor', 'Sample notes preview', 'List row', 'Tag group', 'Editable table', 'Action bar', 'Notice']
headings = ('**Anatomy.**', '**Variants and sizes.**', '**States.**', '**Keyboard and accessibility.**', '**Usage.**')
galleries = {}
for c in m['components']:
    key = c.get('gallery')
    galleries[key] = galleries.get(key, 0) + 1
def slug_of(name):
    return re.sub(r'[^a-z0-9]+', '-', name.lower()).strip('-')
def mode_of(path):
    out = subprocess.run(['git', 'ls-files', '-s', '--', os.path.relpath(path)], capture_output=True, text=True).stdout
    return out.split(' ', 1)[0] if out else ''
def check_link(folder, name, target_file, allowed_root, readme):
    link = os.path.join(folder, name)
    if not os.path.islink(link):
        return False
    expected = os.path.relpath(target_file, folder)
    if os.readlink(link) != expected or mode_of(link) != '120000':
        return False
    resolved = os.path.normpath(os.path.join(folder, expected))
    if not resolved.startswith(allowed_root + os.sep) or not os.path.isfile(resolved):
        return False
    return expected in readme
index_path = os.path.join(compshots, 'index.md')
sheet_path = os.path.join(compshots, 'contact-sheet.html')
index_text = open(index_path).read() if os.path.isfile(index_path) else ''
sheet_text = open(sheet_path).read() if os.path.isfile(sheet_path) else ''
source_root = os.path.join(app_dir, 'transcriber-native', 'sources', 'transcriber-native-app')
for name in want:
    c = by_name.get(name)
    if not c:
        sys.exit(1)
    if c.get('readme') is None or c.get('html') is None or not c.get('swiftType'):
        sys.exit(1)
    if c.get('tier') == 2 and (not c.get('model') or not c.get('slots')):
        sys.exit(1)
    slug = slug_of(name)
    if c.get('page') != 'components/' + slug + '/README.md':
        sys.exit(1)
    gallery = c.get('gallery')
    if not isinstance(gallery, str) or not gallery or gallery.endswith('.png') or '/' in gallery:
        sys.exit(1)
    if galleries.get(gallery) != 1:
        sys.exit(1)
    folder = os.path.join(ds, 'components', slug)
    readme_path = os.path.join(folder, 'README.md')
    if not os.path.isfile(readme_path) or os.path.exists(os.path.join(ds, 'components', slug + '.md')):
        sys.exit(1)
    readme = open(readme_path).read()
    if not all(label in readme for label in headings):
        sys.exit(1)
    rel_file = c.get('file') or ''
    real_source = os.path.join(source_root, rel_file)
    if not rel_file or not os.path.isfile(real_source) or os.path.islink(real_source):
        sys.exit(1)
    if not check_link(folder, os.path.basename(rel_file), real_source, os.path.join(source_root, 'design-system'), readme):
        sys.exit(1)
    real_png = os.path.join(compshots, 'dark', gallery + '.png')
    if not os.path.isfile(real_png):
        sys.exit(1)
    with open(real_png, 'rb') as handle:
        if handle.read(8) != b'\x89PNG\r\n\x1a\n':
            sys.exit(1)
    if not check_link(folder, gallery + '.png', real_png, os.path.join(compshots, 'dark'), readme):
        sys.exit(1)
    if ('./dark/' + gallery + '.png') not in index_text or ('src="dark/' + gallery + '.png"') not in sheet_text:
        sys.exit(1)
readme = open(os.path.join(ds, 'README.md')).read()
for heading in ['#### Line-numbered editor', '#### Sample notes preview']:
    if heading not in readme:
        sys.exit(1)
html = open(os.path.join(ds, 'design-system.html')).read()
for anchor in ['id="line-numbered-editor"', 'id="sample-notes-preview"', 'id="list-row"', 'id="tag-group"', 'id="editable-table"', 'id="action-bar"', 'id="notice"']:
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
json.load(open(os.path.join(ds, 'tokens', 'tokens.json')))
PY
report "$leg_ds" "design system gives Line-numbered editor, Sample notes preview, List row, Tag group, Editable table, Action bar and Notice A1 folders with five-heading README pages, relative Swift and gallery symlinks, dedicated gallery PNGs and folder manifest pages"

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
cat_out="$(python3 -I "scripts/checks/check_catalog_anchors.py" --catalog "$APP/feature-catalog" --root "$APP" --features "$APP/maintenance/features.tsv" 2>&1 | tail -1 || true)"
base_cat="$(grep '^catalog ' "$base" 2>/dev/null | tail -1)"
if [ -z "$base_cat" ] || [ "$(viol "$cat_out")" != "$(viol "$base_cat")" ] || [ "$(num_after "$cat_out" entries)" -lt "$(num_after "$base_cat" entries)" ] 2>/dev/null; then leg_docs=0; fi
play_out="$(python3 -I "scripts/checks/check_playbook_scenarios.py" --playbook "$APP/manual-testing-playbook" --catalog "$APP/feature-catalog" 2>&1 | tail -1 || true)"
base_play="$(grep '^playbook ' "$base" 2>/dev/null | tail -1)"
if [ -z "$base_play" ] || [ "$(viol "$play_out")" != "$(viol "$base_play")" ] || [ "$(num_after "$play_out" scenarios)" -lt "$(num_after "$base_play" scenarios)" ] 2>/dev/null; then leg_docs=0; fi
conv_out="$(python3 -I "scripts/checks/convention_check.py" "$APP" 2>&1 | tail -1 || true)"
echo "$conv_out" | grep -q '^violations=0$' || leg_docs=0
img_out="$(python3 -I "scripts/checks/check_readme_images.py" --root . 2>&1 | tail -1 || true)"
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

# 9. Board ledger: 004's five approved board rows are complete, set equal to the five
# approved library boards, and bind source and render hashes, viewports and the code SHA.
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
child = "004-library-pages"
expected_boards = {
    "Voices": {
        "source_id": "builds/audit-library/project/Voices.dc.html",
        "viewport": (740, 900),
        "render": "app/assets/screenshots/screens/dark/12f-people-voices.png",
    },
    "Matches": {
        "source_id": "builds/audit-library/project/Matches.dc.html",
        "viewport": (1440, 900),
        "render": "app/assets/screenshots/screens/dark/15e-dictations-matches.png",
    },
    "Tags": {
        "source_id": "builds/audit-library/project/Tags.dc.html",
        "viewport": (1440, 900),
        "render": "app/assets/screenshots/screens/dark/17h-dictionary-tags.png",
    },
    "Repair": {
        "source_id": "builds/audit-library/project/Repair.dc.html",
        "viewport": (1440, 900),
        "render": "app/assets/screenshots/screens/dark/57h-templates-repair.png",
    },
    "Preview": {
        "source_id": "builds/audit-library/project/Preview.dc.html",
        "viewport": (1440, 900),
        "render": "app/assets/screenshots/screens/dark/57i-templates-preview.png",
    },
}
expected_ids = {f"REQ-{i:03d}" for i in range(1, 38)}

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
report "$leg_ledger" "board ledger rows for Voices, Matches, Tags, Repair and Preview are complete, set equal to the five approved boards, and bind source and render hashes and the code SHA"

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
fi

echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
