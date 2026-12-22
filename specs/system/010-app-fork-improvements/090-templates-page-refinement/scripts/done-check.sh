#!/usr/bin/env bash
# Item completion check for the Templates page guided stack and the shared
# form parts. Code, test, doc and render legs read the code commit that carries
# the packet Spec trailer, not the working tree. Every build and gate log must
# carry a head line whose app tree matches HEAD, so a log cannot be invented or
# reused from another tree. Read-only and fast: no builds, no test suites and no
# network. The manual and VoiceOver rows stay FAIL until the operator ticks them
# in scratch/manual.md.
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

PKT="specs/system/010-app-fork-improvements/090-templates-page-refinement"
SCRATCH="$PKT/scratch"
BASE_COMMIT="51f7b1a2"
MIN_TESTS=2928
SRC="app/native/sources/native-app"
TESTS="app/native/tests/transcriber-tests"
VIEW="$SRC/meeting-templates-view.swift"
PARTS="$SRC/form-parts.swift"
MENU="$SRC/item-context-menu.swift"
THEME="$SRC/design-system/tokens/theme.swift"
GUIDED_TESTS="$TESTS/meeting-templates-guided-stack-tests.swift"
RENDER_TESTS="$TESTS/screenshot-reference-render-tests.swift"

# Reads a file from a commit, or nothing.
blob() { git show "$1:$2" 2>/dev/null; }
# A here-string, not a pipe: grep -q exits early and pipefail would read the
# writer's SIGPIPE as a miss.
has() { grep -Fq -- "$3" <<< "$(blob "$1" "$2")"; }

# 0. Code commit: the newest app code commit with the packet Spec trailer on this branch,
# the feature commit or a later fix or style refinement of it, so the code, doc and render
# legs read the code the renders were drawn from.
CODE="$(git log HEAD -E --format=%H --grep='^Spec: system/010-app-fork-improvements/090-templates-page-refinement$' \
  --grep='^(feat|fix|style)\(app\): ' --all-match -n 1 2>/dev/null | sed -n '1p')"
if [ -n "$CODE" ] && git merge-base --is-ancestor "$BASE_COMMIT" "$CODE" 2>/dev/null; then
  say OK "code commit ${CODE:0:8} carries the packet Spec trailer and builds on $BASE_COMMIT"
else
  CODE=""
  say FAIL "no feat, fix or style (app) commit on this branch carries the packet Spec trailer"
fi

# 1. Shared parts and the token in code.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in "struct TranscriberFormSectionHeader" "struct TranscriberCallout" "struct TranscriberTagGroup" "struct TranscriberInsertTag" \
              "struct TranscriberPopoverTitle" "struct TranscriberTextAreaChrome: ViewModifier"; do
    has "$CODE" "$PARTS" "$want" || leg=0
  done
  has "$CODE" "$MENU" "struct TranscriberMenuButton: View" || leg=0
  has "$CODE" "$THEME" "var editorColumnMaxWidth: CGFloat { rem(760) }" || leg=0
fi
report "$leg" "form section header, callout, insert tag group, popover title, text area, menu button and the editor column token are in the code commit"

# 2. The page in code: custom first, sidebar alignment, both heading levels, no native menu.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in "static func listOrder(" "static func promptHeadings(" "static func promptHeadingOutline(" \
              "static func sectionsWithoutModelPlaceholder(" "static func headingHelperNote(" "static func statusLine(" \
              "static func defaultSwitchHelp(" 'trimmed.hasPrefix("### ")' "TranscriberTagGroup(" "TranscriberCallout(" \
              "TranscriberMenuButton(" "TranscriberPopoverTitle(" 'accessories.append(.tag("Fallback", .neutral))' \
              "TranscriberTheme.editorColumnMaxWidth" "Read-only. Duplicate one to change it." "Auto is the general fallback."; do
    has "$CODE" "$VIEW" "$want" || leg=0
  done
  view="$(blob "$CODE" "$VIEW")"
  # Custom is listed before Starters in the list column.
  c="$(grep -n 'TranscriberListSectionHeader(title: "Custom")' <<< "$view" | head -1 | cut -d: -f1)"
  s="$(grep -n 'TranscriberListSectionHeader(title: "Starters")' <<< "$view" | head -1 | cut -d: -f1)"
  { [ -n "$c" ] && [ -n "$s" ] && [ "$c" -lt "$s" ]; } || leg=0
  # The wide-page frame, the native menus and the placeholder table are gone from the page.
  grep -Eq 'mue''sliPage\(wide: true\)|Menu \{|\.menuStyle\(|Grid\(alignment:|DisclosureGroup\(isExpanded: \$showIconPicker' <<< "$view" && leg=0
fi
report "$leg" "page lists Custom first, sits against the sidebar, reads ## and ### headings and uses the shared parts with no native menu"

# 3. Named tests, registered in the gate filters.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in '@Suite("Templates page guided stack")' "func customFirstOrder" "func keyboardFollowsScreenOrder" \
              "func reconciliationWithCustomFirst" "func headingsAtBothLevels" "func layoutFromBothLevels" \
              "func sectionsWithoutPlaceholder" "func helperNoteWords" "func statusAndDefaultCopy" "func helpFollowsLayout" \
              "func chipGroups"; do
    has "$CODE" "$GUIDED_TESTS" "$want" || leg=0
  done
  filters="$(blob "$CODE" scripts/fork.sh | awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/ /,"");print}')"
  for suite in MeetingTemplatesGuidedStackTests MeetingTemplatesPageTests MeetingTemplatesDefaultFallbackTests; do
    grep -qx "$suite" <<< "$filters" || leg=0
  done
fi
report "$leg" "MeetingTemplatesGuidedStackTests holds the named order, keyboard, heading and copy tests and sits in TEST_FILTERS"

# 4. Design system.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/design-system/README.md "### Guided forms" || leg=0
  has "$CODE" app/design-system/README.md "- **Menu button.** \`TranscriberMenuButton\`" || leg=0
  has "$CODE" app/design-system/README.md "Untitled UI" || leg=0
  # Every part names its open-source reference with a link, in the README and the HTML.
  has "$CODE" app/design-system/README.md "#### References" || leg=0
  for part in "Section header" "Callout" "Insert tag group" "Popover title" "Menu button" "Text area"; do
    grep -Eq "^- \*\*$part\*\* follows .*\]\(https://" <<< "$(blob "$CODE" app/design-system/README.md)" || leg=0
  done
  has "$CODE" app/design-system/design-system.html '<tr><th>Part</th><th>Tokens and values</th><th>Reference</th></tr>' || leg=0
  has "$CODE" app/design-system/design-system.html '<h3 id="guided-form">Guided Form</h3>' || leg=0
  has "$CODE" app/design-system/styles/mapping.md "Badge tag, as an insert chip" || leg=0
  has "$CODE" app/design-system/styles/mapping.md "Edge-highlight card, as an inline callout" || leg=0
  # The additions add no color: the role map is unchanged from the base.
  [ "$(blob "$BASE_COMMIT" app/design-system/styles/mapping.md | sed -n '/role-map:start/,/role-map:end/p')" \
    = "$(blob "$CODE" app/design-system/styles/mapping.md | sed -n '/role-map:start/,/role-map:end/p')" ] || leg=0
  # No raw color in the new or changed page code.
  for f in "$PARTS" "$VIEW"; do
    grep -Eq 'Color\(red:|Color\(hex:|#[0-9A-Fa-f]{6}|NSColor\(' <<< "$(blob "$CODE" "$f")" && leg=0
  done
fi
report "$leg" "design system documents the Guided Form in README, HTML and mapping, with no new color role and no raw color"

# 5. Docs aligned.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/feature-catalog/summaries-and-templates/templates-manager.md "### Heading helper and preview" || leg=0
  has "$CODE" app/feature-catalog/summaries-and-templates/templates-manager.md 'shows the "Custom" section first' || leg=0
  has "$CODE" app/manual-testing-playbook/summaries-and-templates/templates-manager.md "click **Create layout from headings**" || leg=0
  has "$CODE" app/manual-testing-playbook/summaries-and-templates/templates-manager.md "at the cursor, not at the end of the layout" || leg=0
  has "$CODE" app/changelog/v0.1.1.0.md "## Templates Page Guidance" || leg=0
  has "$CODE" references/templates-and-vocabulary.md "the prompt is labelled Instructions and the skeleton Output layout" || leg=0
  # No Templates page playbook step still reads the retired labels.
  git grep -q -F "**Output skeleton**" "$CODE" -- app/manual-testing-playbook/summaries-and-templates/templates-manager.md \
    app/manual-testing-playbook/summaries-and-templates/template-export-import.md && leg=0
  git grep -q -F "**Insert placeholder**" "$CODE" -- app/manual-testing-playbook/summaries-and-templates && leg=0
fi
report "$leg" "catalog, playbook, changelog and skill reference describe the guided stack and no Templates step reads a retired label"

# 6. Checkers at HEAD keep their baselines.
leg=1
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
git archive HEAD app README.md | tar -x -C "$tmp" 2>/dev/null || leg=0
cat_out="$(python3 -I -B "$tmp/app/fork/conversion/check_catalog_anchors.py" --catalog "$tmp/app/feature-catalog" \
  --root "$tmp/app" --features "$tmp/app/fork/features.tsv" 2>&1 | tail -1)"
play_out="$(python3 -I -B "$tmp/app/fork/conversion/check_playbook_scenarios.py" --playbook "$tmp/app/manual-testing-playbook" \
  --catalog "$tmp/app/feature-catalog" 2>&1 | tail -1)"
conv_out="$(python3 -I -B "$tmp/app/fork/conversion/convention_check.py" "$tmp/app" 2>&1 | tail -1)"
img_out="$(python3 -I -B app/fork/conversion/check_readme_images.py --root . 2>&1 | tail -1)"
# The base carries one catalog finding, the agent-terminal feature row, and no other.
[[ "$cat_out" =~ violations=1$ ]] || leg=0
[[ "$play_out" == "scenarios=276 entries=276 violations=0" ]] || leg=0
[[ "$conv_out" == "violations=0" ]] || leg=0
[[ "$img_out" == "RESULT: PASS" ]] || leg=0
report "$leg" "checkers keep their baselines: catalog [$cat_out], playbook [$play_out], convention [$conv_out], README images [$img_out]"

# Log binding: a log is bound when its head line names a commit whose app tree and
# gate filters equal HEAD's.
bound() {
  local log="$1" sha
  [ -s "$log" ] || return 1
  sha="$(sed -n '1s/^head=\([0-9a-f]\{40\}\)$/\1/p' "$log")"
  [ -n "$sha" ] && git cat-file -e "${sha}^{commit}" 2>/dev/null || return 1
  git merge-base --is-ancestor "$sha" HEAD 2>/dev/null || return 1
  git diff --quiet "$sha" HEAD -- app/mue''sli-native scripts/fork.sh 2>/dev/null
}

# 7. Build log.
leg=0
if bound "$SCRATCH/build.log" && grep -q '^ok    .*Skilled Transcriber.app: signature' "$SCRATCH/build.log" \
   && grep -q '^build exit=0' "$SCRATCH/build.log"; then
  leg=1
fi
report "$leg" "scratch/build.log is bound to HEAD's app tree, prints the fork.sh ok line and build exit=0"

# 8. Two gate logs.
for n in 1 2; do
  leg=0
  count=""
  log="$SCRATCH/gate$n.log"
  if bound "$log" && grep -q '^gate exit=0' "$log"; then
    line="$(grep -oE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" | tail -1)"
    count="$(sed -E 's/Test run with ([0-9]+) tests.*/\1/' <<< "$line")"
    if [[ "$count" =~ ^[0-9]+$ ]] && [ "$count" -ge "$MIN_TESTS" ] \
       && ! grep -qE 'Test run with [0-9]+ tests? in [0-9]+ suites? failed|issue[s]? recorded' "$log" \
       && grep -q 'Suite "Templates page guided stack" passed' "$log" \
       && grep -q 'Suite "Meeting templates page" passed' "$log"; then
      leg=1
    fi
  fi
  report "$leg" "scratch/gate$n.log is bound to HEAD's app tree, passes with ${count:-no} tests at or above $MIN_TESTS and runs the new suite and the page suite"
done

# 9. Render pages: the Templates pictures at HEAD, indexed, on the contact sheet, nonblank,
# and drawn under a synthetic home with the index Head naming the code commit.
leg=1
shots="57-templates-structured 57b-templates-validation-error 57c-templates-preview 57d-templates-empty 57e-templates-narrow 57f-templates-starter 57g-templates-instructions-only"
for s in $shots; do
  git cat-file -e "HEAD:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null || leg=0
  has HEAD app/assets/screenshots/screens/index.md "| $s |" || leg=0
  has HEAD app/assets/screenshots/screens/contact-sheet.html "dark/$s.png" || leg=0
done
git cat-file -e "HEAD:app/assets/screenshots/components/dark/form-parts.png" 2>/dev/null || leg=0
has HEAD app/assets/screenshots/components/index.md "| form-parts |" || leg=0
[ -n "$CODE" ] && has HEAD app/assets/screenshots/screens/index.md "Head: $CODE" || leg=0
# The Templates pictures changed from the base.
for s in 57-templates-structured 57d-templates-empty; do
  [ "$(git rev-parse "$BASE_COMMIT:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null)" \
    != "$(git rev-parse "HEAD:app/assets/screenshots/screens/dark/$s.png" 2>/dev/null)" ] || leg=0
done
if [ -s "$SCRATCH/render.log" ]; then
  grep -q 'SCREENSHOT-RENDER wrote 199 pictures' "$SCRATCH/render.log" || leg=0
  [ -n "$CODE" ] && grep -q "^head: $CODE" "$SCRATCH/render.log" || leg=0
else
  leg=0
fi
has HEAD "$RENDER_TESTS" 'CFFIXED_USER_HOME' || leg=0
python3 - "$tmp/app/assets/screenshots" <<'PY' || leg=0
import re, sys
from pathlib import Path
try:
    from PIL import Image, ImageStat
except Exception:
    sys.exit(0)
root = Path(sys.argv[1])
pngs = {p.relative_to(root).as_posix() for p in root.rglob("*.png")}
linked = set()
for index in root.rglob("index.md"):
    for target in re.findall(r"\]\(\./([^)]+\.png)\)", index.read_text()):
        linked.add((index.parent.relative_to(root) / target).as_posix())
blank = [p for p in pngs if ImageStat.Stat(Image.open(root / p).convert("L")).var[0] < 20.0]
sys.exit(0 if pngs and pngs == linked and not blank else 1)
PY
report "$leg" "Templates renders and the form-parts gallery are committed, indexed, on the contact sheet, nonblank, changed from the base and drawn in one 199-picture run at the code commit"

# 10. Packet docs.
leg=1
for f in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json \
         graph-metadata.json goal.md decision.md research/research.md; do
  [ -s "$PKT/$f" ] || leg=0
done
[ -d "$PKT/research/references" ] && leg=0
grep -Eq '\.(jpe?g|webp)$' <<< "$(git ls-files "$PKT")" && leg=0
report "$leg" "packet docs are present and no third-party reference image is tracked"

# 11. Manual checks in the running app, the operator's after an install.
manual="$SCRATCH/manual.md"
row() {
  if [ -s "$manual" ] && grep -Fq -- "- [x] $1" "$manual"; then
    say OK "$2"
  else
    say FAIL "$2 (operator: tick '$1' in scratch/manual.md after checking the installed app)"
  fi
}
row "manual: caret insertion" "manual: a chip click puts its placeholder at the caret of the layout editor, Command-Z removes it, and with the caret elsewhere it goes on its own line at the end"
row "manual: menu and popover" "manual: Start from a starter opens the app's Menu panel under the button with its filter and keys, and the icon button opens the titled icon grid"
row "manual: focus and undo" "manual: Tab walks the name, switch, both editors and the chips, and undo works in both editors"
row "manual: narrow window" "manual: the page holds at the 900 point single-column threshold and the minimum window, and the list sits against the sidebar on a wide window"
row "VoiceOver: page" "VoiceOver: the block headings are headings, each chip reads Insert and its token, the callouts and the status line read, and the menu button and icon button say what they open"
echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
