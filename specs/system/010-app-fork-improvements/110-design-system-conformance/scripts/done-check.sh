#!/usr/bin/env bash
# Item completion check for the design-system conformance work: the held follow-ups, the merged segmented control,
# the completed and enforced design-system manifest and docs, and the content-aware table
# columns with their tests, renders and records. Code, test and doc legs read the code commit
# that carries the packet Spec trailer, not the working tree. Build and gate logs must carry a
# head line matching the app and gate-filter tree of HEAD. Read-only and fast: no builds, no
# test suites and no network. Operator rows stay FAIL until ticked in scratch/manual.md.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }

fail=0
say() {
  echo "$1 $2"
  [ "$1" = "FAIL" ] && fail=1
}
report() {
  if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi
}

PKT="specs/system/010-app-fork-improvements/110-design-system-conformance"
SCRATCH="$PKT/scratch"
MIN_TESTS=3125
COMPONENTS=49
SRC="app/mue""sli-native/sources/mue""sli-native-app"
TESTS="app/mue""sli-native/tests/mue""sli-tests"
DS="app/design-system"

blob() { git show "$1:$2" 2>/dev/null; }
has() { grep -Fq -- "$3" <<< "$(blob "$1" "$2")"; }
missing_re() { [ -n "$1" ] && grep -Eq -- "$2" <<< "$1"; }

# 0. Code commit: the feat(app) commit on this branch carrying the packet Spec trailer.
CODE="$(git log HEAD --format=%H --grep='^Spec: system/010-app-fork-improvements/110-design-system-conformance$' \
  --grep='^feat(app): ' --all-match -n 1 2>/dev/null | sed -n '1p')"
if [ -n "$CODE" ] && git cat-file -e "${CODE}^{commit}" 2>/dev/null; then
  say OK "code commit ${CODE:0:8} carries the packet Spec trailer"
else
  CODE=""
  say FAIL "no feat(app) commit on this branch carries the packet Spec trailer"
fi

# 1. Manifest and enforced guards, with every entry documented and the new models and Root.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" "$TESTS/design-system-manifest-tests.swift" 'static let enforced = true' || leg=0
  if has "$CODE" "$TESTS/design-system-manifest-tests.swift" 'report mode'; then leg=0; fi
  has "$CODE" "$DS/components.json" '"swiftType": "Mue''sliSegmentedControl"' || leg=0
  has "$CODE" "$DS/components.json" '"swiftType": "Mue''sliEditableTable"' || leg=0
  has "$CODE" "$DS/components.json" '"Mue''sliTagGroupLogic"' || leg=0
  has "$CODE" "$DS/components.json" '"Mue''sliUnderlineTabsLogic"' || leg=0
  has "$CODE" "$SRC/mue""sli-inline-table.swift" 'struct Mue''sliEditableTable<' || leg=0
  has "$CODE" "$SRC/mue""sli-underline-tabs.swift" 'enum Mue''sliUnderlineTabsLogic' || leg=0
  has "$CODE" "$SRC/mue""sli-form-parts.swift" 'struct Mue''sliRemovableTag' || leg=0
  has "$CODE" "$SRC/mue""sli-inline-table.swift" 'struct Mue''sliEditableTable' || leg=0
  # Every manifest component carries a dedicated README heading and HTML id, with a reference link.
  if ! python3 -I -B - <(blob "$CODE" "$DS/components.json") <(blob "$CODE" "$DS/README.md") <(blob "$CODE" "$DS/mue""sli-design-system.html") <<'PY'
import json, re, sys
manifest = json.load(open(sys.argv[1]))
readme = open(sys.argv[2]).read()
html = open(sys.argv[3]).read()
anchors = set()
for line in readme.splitlines():
    if line.startswith('#'):
        title = line.lstrip('#').strip().lower()
        kept = ''.join(c for c in title if c.isalnum() or c in ' -')
        anchors.add(kept.replace(' ', '-'))
ids = set(re.findall(r'\sid="([^"]+)"', html))
ok = len(manifest['components']) == 49
for c in manifest['components']:
    r = c.get('readme') or ''
    h = c.get('html') or ''
    ok &= r.startswith('README.md#') and r.split('#', 1)[1] in anchors
    ok &= h.startswith('mue''sli-design-system.html#') and h.split('#', 1)[1] in ids
    if c.get('tier') == 2:
        ok &= bool(c.get('model')) and c.get('swiftType') is not None and bool(c.get('slots'))
book = readme.split('#### Button', 1)[1].split('## 5. SOURCE OF TRUTH', 1)[0]
for heading in ('**Anatomy.**', '**Variants and sizes.**', '**States.**', '**Keyboard and accessibility.**', '**Usage.**'):
    ok &= book.count(heading) >= 20
ok &= 'http' in book
ok &= 'CSS table layout' in readme and 'NSTableView' in readme
sys.exit(0 if ok else 1)
PY
  then leg=0; fi
fi
report "$leg" "the manifest guard is enforced, all 49 components have five-heading README entries and HTML anchors with linked references, and the new models and Root exist"

# 2. Merged segmented control and the two built held shared parts.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" "$SRC/mue""sli-segmented-control.swift" 'struct Mue''sliSegmentedControl<' || leg=0
  has "$CODE" "$SRC/mue""sli-segmented-control.swift" 'case `switch`, keyed' || leg=0
  has "$CODE" "$SRC/mue""sli-segmented-control.swift" 'enum Mue''sliSegmentedControlLogic' || leg=0
  [ -z "$(blob "$CODE" "$SRC/mue''sli-segmented-switch.swift")" ] || leg=0
  [ -z "$(blob "$CODE" "$SRC/mue''sli-keyed-segments.swift")" ] || leg=0
  if git grep -qE 'Mue''sliSegmentedSwitch|Mue''sliKeyedSegments' "$CODE" -- "$SRC" "$TESTS" 2>/dev/null; then leg=0; fi
  has "$CODE" "$SRC/mue""sli-slider.swift" 'struct Mue''sliSliderMark' || leg=0
  has "$CODE" "$SRC/mue""sli-slider.swift" 'extension Mue''sliSlider where Value == Double' || leg=0
  if git grep -qE 'private struct ThresholdSlider' "$CODE" -- "$SRC" 2>/dev/null; then leg=0; fi
  has "$CODE" "$SRC/mue""sli-form-parts.swift" 'enum Mue''sliTagGroupLogic' || leg=0
  has "$CODE" "$SRC/mue""sli-form-parts.swift" 'case insert, removable' || leg=0
  has "$CODE" "$SRC/dictionary-view.swift" 'style: .removable' || leg=0
  has "$CODE" "$SRC/dictionary-view.swift" 'Mue''sliSlider(' || leg=0
  has "$CODE" "$SRC/settings-window.swift" 'Mue''sliSearchFieldLogic.escape(text: query)' || leg=0
fi
report "$leg" "Mue""sliSegmentedControl merged with radio keys and every call site converted, the shared range slider and removable tag group are built, and the Escape rule delegates to the search field"

# 3. Content-aware table layout and its tests.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  layout="$(blob "$CODE" "$SRC/mue''sli-inline-table-layout.swift")"
  has "$CODE" "$SRC/mue""sli-inline-table-layout.swift" 'enum Mue''sliTableMeasurement' || leg=0
  has "$CODE" "$SRC/mue""sli-inline-table-layout.swift" 'measuredWidths: [Key: CGFloat]' || leg=0
  has "$CODE" "$SRC/mue""sli-inline-table-layout.swift" 'static func preferredWidth(' || leg=0
  if missing_re "$layout" 'Mue''sliTableColumn|fraction'; then
    if grep -Eq 'var fraction' <<< "$(awk '/struct Mue""sliTableColumn/,/^}/' <<< "$layout")"; then leg=0; fi
  fi
  if git grep -qE '\bfraction:' "$CODE" -- "$SRC" 2>/dev/null; then leg=0; fi
  has "$CODE" "$SRC/dictionary-list-layout.swift" 'measuredWidths' || leg=0
  has "$CODE" "$SRC/people-table-layout.swift" 'measuredWidths' || leg=0
  has "$CODE" "$SRC/meetings-list-layout.swift" 'measuredListWidths' || leg=0
  has "$CODE" "$SRC/meetings-view.swift" 'measuredListWidths' || leg=0
  has "$CODE" "$SRC/dictionary-view.swift" 'DictionaryTable.measuredWidths' || leg=0
  has "$CODE" "$SRC/people-view.swift" 'PeopleTable.measuredWidths' || leg=0
  for name in shortFolderNamesGiveLatestTheRoom longTitleMeetingListKeepsNameReadable columnsNeverExceedTableWidth dropOrderHoldsAtTwoZoomFactors truncationTakesFromTheWidestFirst; do
    has "$CODE" "$TESTS/mue""sli-inline-table-tests.swift" "func $name" || leg=0
  done
  has "$CODE" "$TESTS/design-system-components-tests.swift" 'struct DesignSystemComponentsTests' || leg=0
  filters="$(blob "$CODE" scripts/fork.sh | awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/ /,"");print}')"
  for suite in DesignSystemComponentsTests DesignSystemManifestTests DesignTokenExportTests Mue''sliInlineTableTests; do
    grep -qx "$suite" <<< "$filters" || leg=0
  done
fi
report "$leg" "the content-aware layout takes measured widths with no fraction, all three tables measure their rows, the required layout tests exist and the new suite is in TEST_FILTERS"

# Log binding: a log is bound when its head line names a commit whose app tree and gate filters equal HEAD's.
bound() {
  local log="$1" sha
  [ -s "$log" ] || return 1
  sha="$(sed -n '1s/^head=\([0-9a-f]\{40\}\)$/\1/p' "$log")"
  [ -n "$sha" ] && git cat-file -e "${sha}^{commit}" 2>/dev/null || return 1
  git merge-base --is-ancestor "$sha" HEAD 2>/dev/null || return 1
  git diff --quiet "$sha" HEAD -- app scripts/fork.sh 2>/dev/null
}

# 4. Build log.
leg=0
if bound "$SCRATCH/build.log" && grep -q '^ok    .*Skilled Transcriber.app: signature' "$SCRATCH/build.log" \
   && grep -q '^build exit=0' "$SCRATCH/build.log"; then
  leg=1
fi
report "$leg" "scratch/build.log is bound to HEAD's app tree, prints the fork.sh ok line and build exit=0"

# 5. Two gate logs at equal counts and zero failures.
counts=()
for n in 1 2; do
  leg=0
  count=""
  log="$SCRATCH/gate$n.log"
  if bound "$log" && grep -q '^gate exit=0' "$log"; then
    line="$(grep -oE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" | tail -1)"
    count="$(sed -E 's/Test run with ([0-9]+) tests.*/\1/' <<< "$line")"
    if [[ "$count" =~ ^[0-9]+$ ]] && [ "$count" -ge "$MIN_TESTS" ] \
       && ! grep -qE 'Test run with [0-9]+ tests? in [0-9]+ suites? failed|recorded an issue|Suite "[^"]+" failed|Test "[^"]+" failed' "$log" \
       && grep -q 'Suite "Design token export" passed' "$log" \
       && grep -q 'Suite "Design system manifest" passed' "$log" \
       && grep -q 'Suite "Design system components" passed' "$log" \
       && grep -q 'Suite "Mue''sli inline table" passed' "$log" \
       && grep -q '^DESIGN-SYSTEM-MANIFEST parity: 0 finding(s)' "$log" \
       && grep -q '^DESIGN-SYSTEM-MANIFEST unlisted: 0 finding(s)' "$log"; then
      leg=1
      counts+=("$count")
    fi
  fi
  report "$leg" "scratch/gate$n.log is bound to HEAD's app tree, passes with ${count:-no} tests at or above $MIN_TESTS and zero failures, and prints zero parity and unlisted findings"
done
if [ "${#counts[@]}" -eq 2 ] && [ "${counts[0]}" = "${counts[1]}" ]; then
  report 1 "both gate logs share one test count (${counts[0]})"
else
  report 0 "both gate logs share one test count"
fi

# 6. Checkers keep their baselines on the tree at HEAD.
leg=1
tmp="$(mktemp -d)"; trap '[ -n "$tmp" ] && rm -rf "$tmp"' EXIT
git archive HEAD app README.md | tar -x -C "$tmp" 2>/dev/null || leg=0
cat_out="$(python3 -I -B "$tmp/app/fork/conversion/check_catalog_anchors.py" --catalog "$tmp/app/feature-catalog" \
  --root "$tmp/app" --features "$tmp/app/fork/features.tsv" 2>&1 | tail -1)"
play_out="$(python3 -I -B "$tmp/app/fork/conversion/check_playbook_scenarios.py" --playbook "$tmp/app/manual-testing-playbook" \
  --catalog "$tmp/app/feature-catalog" 2>&1 | tail -1)"
conv_out="$(python3 -I -B "$tmp/app/fork/conversion/convention_check.py" "$tmp/app" 2>&1 | tail -1)"
img_out="$(python3 -I -B app/fork/conversion/check_readme_images.py --root . 2>&1 | tail -1)"
[[ "$cat_out" =~ violations=1$ ]] || leg=0
[[ "$play_out" == "scenarios=281 entries=281 violations=0" ]] || leg=0
[[ "$conv_out" == "violations=0" ]] || leg=0
[[ "$img_out" == "RESULT: PASS" ]] || leg=0
report "$leg" "checkers keep their baselines: catalog [$cat_out], playbook [$play_out], convention [$conv_out], README images [$img_out]"

# 7. Render set check.
leg=0
if [ -s "$SCRATCH/render.log" ] && grep -q 'SCREENSHOT-RENDER wrote [0-9]* pictures' "$SCRATCH/render.log" \
   && [ -s "$SCRATCH/check-set.log" ] && grep -q 'RESULT: PASS' "$SCRATCH/check-set.log"; then
  leg=1
fi
report "$leg" "the screenshot render ran under the synthetic home and check_set.py with plain python3 passed"

# 8. Packet docs.
leg=1
for f in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json \
         graph-metadata.json goal.md scripts/done-check.sh; do
  [ -s "$PKT/$f" ] || leg=0
done
report "$leg" "packet docs and done-check are present"

# 9. Operator rows.
manual="$SCRATCH/manual.md"
row() {
  if [ -s "$manual" ] && grep -Fq -- "- [x] $1" "$manual"; then
    say OK "$2"
  else
    say FAIL "$2 (operator: tick '$1' in scratch/manual.md after checking it)"
  fi
}
row "manual: segmented control and keys" "manual: in the installed app, the folder browser view switch and a keyed header show the merged control with keyboard focus and arrows moving selection"
row "manual: threshold slider and tags" "manual: the Dictionary threshold slider drags and steps with VoiceOver, and the tags cell walks with arrows, deletes with Delete and opens its add button by keyboard"
row "manual: table columns at 1225 points and two zoom factors" "manual: the folder browser list gives Latest the spare room for short folder names and keeps Name readable for long meeting titles, and the Dictionary table shows no column past the window at 100 and 200 percent"
row "VoiceOver: segmented control and tags" "VoiceOver: reads the segmented group and the selected segment, and reads and removes a Dictionary tag through its remove action"
echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
