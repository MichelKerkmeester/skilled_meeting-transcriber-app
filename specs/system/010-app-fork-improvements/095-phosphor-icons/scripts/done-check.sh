#!/usr/bin/env bash
# Item completion check for the Phosphor icon migration: the pinned subset, the generator, the
# glyph tokens, the licence notices, the read-time translation, the shared renderers, the screen
# and AppKit moves, Lucide removal, the design-system entries and the convention guard. Code,
# test, doc and render legs read the newest feat, fix or style app commit that carries the packet
# Spec trailer, so a refinement on top of the first build is the commit they check, not the
# working tree. Every build and gate log must carry a head line whose app tree matches HEAD, so a
# log cannot be invented or reused from another tree. Read-only and fast: no builds, no test
# suites and no network. The manual and VoiceOver rows stay FAIL until the operator ticks them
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

PKT="specs/system/010-app-fork-improvements/095-phosphor-icons"
SCRATCH="$PKT/scratch"
BASE_COMMIT="7cdc8ff2b6179d5de02650fb08d55ec034d52689"
MIN_TESTS=2928
RENDER_COUNT=215
SRC="app/muesli-native/sources/muesli-native-app"
CORE="app/muesli-native/sources/muesli-core"
TESTS="app/muesli-native/tests/muesli-tests"
AI="app/ai-elements-swift"
RENDER_TESTS="$TESTS/screenshot-reference-render-tests.swift"

# Reads a file from a commit, or nothing.
blob() { git show "$1:$2" 2>/dev/null; }
# A here-string, not a pipe: grep -q exits early and pipefail would read the
# writer's SIGPIPE as a miss.
has() { grep -Fq -- "$3" <<< "$(blob "$1" "$2")"; }
exists() { git cat-file -e "$1:$2" 2>/dev/null; }

# 0. Code commit: the newest feat, fix or style app commit with the packet Spec trailer on this branch.
CODE="$(git log HEAD -E --format=%H --grep='^Spec: system/010-app-fork-improvements/095-phosphor-icons$' \
  --grep='^(feat|fix|style)\(app\): ' --all-match -n 1 2>/dev/null | sed -n '1p')"
if [ -n "$CODE" ] && git merge-base --is-ancestor "$BASE_COMMIT" "$CODE" 2>/dev/null; then
  say OK "code commit ${CODE:0:8} carries the packet Spec trailer and builds on ${BASE_COMMIT:0:8}"
else
  CODE=""
  say FAIL "no feat, fix or style app commit on this branch carries the packet Spec trailer"
fi

# 1. Slice 1 inventory and the pinned subset, generator and generated icon source.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  grep -Fq -- "256 distinct names in 1003 uses across 104 Swift files" "$PKT/research/inventory.md" 2>/dev/null || leg=0
  grep -Fq -- "24 of them drawn by 49 call sites" "$PKT/research/inventory.md" 2>/dev/null || leg=0
  has HEAD "$PKT/mapping.tsv" "sf-symbol	clock.badge.questionmark	" || leg=0
  has HEAD "$PKT/mapping.tsv" "sf-symbol	timer	1	timer	bold	yes" || leg=0
  has HEAD "$PKT/mapping.tsv" "custom-drawn	VidshotIcon	sidebar	keep" || leg=0
  svg_count="$(git ls-tree -r --name-only "$CODE" "$AI/upstream/phosphor" 2>/dev/null | grep -c '\.svg$')"
  [ "$svg_count" -eq 600 ] || leg=0
  has "$CODE" "$AI/upstream/phosphor/manifest.json" '"package": "@phosphor-icons/core"' || leg=0
  has "$CODE" "$AI/upstream/phosphor/manifest.json" '"version": "2.1.1"' || leg=0
  has "$CODE" "$AI/scripts/generate_icons.py" "def artwork(file):" || leg=0
  has "$CODE" "$AI/scripts/generate_icons.py" "elif upper == 'S':" || leg=0
  has "$CODE" "$AI/scripts/generate_icons.py" "Unexpected viewBox" || leg=0
  has "$CODE" "$AI/sources/ai-elements-swift/ai-icon.swift" "public enum AIIconName" || leg=0
  has "$CODE" "$AI/sources/ai-elements-swift/ai-icon.swift" "public enum AIIconWeight" || leg=0
  has "$CODE" "$AI/sources/ai-elements-swift/ai-icon.swift" "public enum AIIconBadge" || leg=0
  has "$CODE" "$AI/sources/ai-elements-swift/ai-icon.swift" "public struct AIIcon: View" || leg=0
  has "$CODE" "$AI/sources/ai-elements-swift/ai-icon.swift" "public struct AIIconShape" || leg=0
  has "$CODE" "$AI/sources/ai-elements-swift/ai-icon-image.swift" "public enum AIIconImage" || leg=0
  has "$CODE" "$AI/sources/ai-elements-swift/ai-icon-image.swift" "image.isTemplate = true" || leg=0
  # Badges keep a clear gap from the main glyph through one layout both renderers share.
  has "$CODE" "$AI/sources/ai-elements-swift/ai-icon.swift" "public enum AIIconBadgeLayout" || leg=0
  has "$CODE" "$AI/sources/ai-elements-swift/ai-icon.swift" "public struct AIIconBadgedShape: Shape" || leg=0
  has "$CODE" "$AI/sources/ai-elements-swift/ai-icon.swift" "glyph.subtracting(knockout(around: mark, gap: size * gapScale))" || leg=0
  has "$CODE" "$AI/scripts/generate_icons.py" "public enum AIIconBadgeLayout" || leg=0
  has "$CODE" "$AI/sources/ai-elements-swift/ai-icon-image.swift" "AIIconBadgeLayout.paths(name, weight: weight, badge: badge, in: frame)" || leg=0
  python3 - "$CODE" <<'PY' || leg=0
import re, subprocess, sys
code = sys.argv[1]
def blob(path):
    return subprocess.run(["git", "show", f"{code}:{path}"], capture_output=True, text=True).stdout
icons = blob("app/ai-elements-swift/sources/ai-elements-swift/ai-icon.swift")
names = re.findall(r"^    case (\w+)$", icons.split("public enum AIIconWeight")[0], re.M)
if len(names) != 200:
    sys.exit(1)
manifest = blob("app/ai-elements-swift/upstream/phosphor/manifest.json")
if manifest.count(".svg") != 600:
    sys.exit(1)
PY
fi
report "$leg" "slice 1 regenerated the inventory and mapping, the pinned Phosphor subset holds 600 SVGs with a 600-hash manifest, the generator fills outlines and expands smooth curves, and AIIconName has 200 cases in three weights with AIIcon, AIIconShape, AIIconBadge and AIIconImage, and badges keep a gap through AIIconBadgeLayout"

# 2. Licence notices and the glyph tokens.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  exists "$CODE" "app/muesli-native/sources/muesli-native-app/resources/licenses/Phosphor-Icons-MIT.txt" || leg=0
  exists "$CODE" "$AI/licenses/Phosphor-Icons-MIT.txt" || leg=0
  exists "$CODE" "$AI/sources/ai-elements-swift/resources/licenses/Phosphor-Icons-MIT.txt" || leg=0
  has "$CODE" "app/muesli-native/sources/muesli-native-app/resources/licenses/Phosphor-Icons-MIT.txt" "Copyright (c) 2023 Phosphor Icons" || leg=0
  has "$CODE" "$SRC/about-acknowledgements.swift" 'id: "phosphor"' || leg=0
  has "$CODE" "$SRC/about-acknowledgements.swift" 'name: "Phosphor Icons"' || leg=0
  has "$CODE" "$SRC/about-acknowledgements.swift" 'copyright: "Copyright (c) 2023 Phosphor Icons"' || leg=0
  has "$CODE" THIRD-PARTY-NOTICES "Phosphor icons inside AI Elements Swift" || leg=0
  has "$CODE" THIRD-PARTY-NOTICES "Copyright (c) 2023 Phosphor Icons" || leg=0
  has "$CODE" app/NOTICE "Phosphor icons under MIT" || leg=0
  has "$CODE" "$AI/NOTICE" "Phosphor icon artwork" || leg=0
  has "$CODE" "$SRC/design-system/tokens/muesli-theme.swift" "var glyphSmall: CGFloat { rem(14) }" || leg=0
  has "$CODE" "$SRC/design-system/tokens/muesli-theme.swift" "var glyphMedium: CGFloat { rem(16) }" || leg=0
  has "$CODE" "$SRC/design-system/tokens/muesli-theme.swift" "var glyphLarge: CGFloat { rem(20) }" || leg=0
  has "$CODE" "$SRC/design-system/tokens/muesli-theme.swift" "var glyphDisplay: CGFloat { rem(32) }" || leg=0
  has "$CODE" "$SRC/design-system/tokens/muesli-theme.swift" "var glyphWeightLine: AIIconWeight { .bold }" || leg=0
  has "$CODE" "$SRC/design-system/tokens/muesli-theme.swift" "var glyphWeightState: AIIconWeight { .fill }" || leg=0
  has "$CODE" "$SRC/design-system/tokens/muesli-theme.swift" "var glyphWeightDisplay: AIIconWeight { .regular }" || leg=0
  has "$CODE" app/design-system/tokens/tokens.json '"glyphSmall"' || leg=0
  has "$CODE" app/design-system/tokens/tokens.json '"glyphDisplay"' || leg=0
  if grep -Eq 'iconSmall|iconMedium|iconLarge' <<< "$(blob "$CODE" "$SRC/design-system/tokens/muesli-theme.swift")"; then leg=0; fi
fi
report "$leg" "the Phosphor MIT notice sits in app resources and package licences, About and THIRD-PARTY-NOTICES and both NOTICE files credit Phosphor Icons, the four glyph sizes and three weight roles exist in the theme and tokens.json, and the old icon tokens are retired"

# 3. The glyph components and the 255-row translation table.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in "enum MuesliGlyphWeight: String, CaseIterable, Sendable {" "enum MuesliIconBadge: String, CaseIterable, Sendable {" \
              "struct MuesliIcon: View {" "struct MuesliStoredIcon: View {" "enum MuesliGlyphImage {"; do
    has "$CODE" "$SRC/muesli-icon.swift" "$want" || leg=0
  done
  for want in "struct MuesliGlyphDescriptor: Equatable {" "enum MuesliGlyphTranslation {" "static func descriptor(for symbol: String) -> MuesliGlyphDescriptor?"; do
    has "$CODE" "$SRC/muesli-glyph-translation.swift" "$want" || leg=0
  done
  python3 - "$CODE" <<'PY' || leg=0
import re, subprocess, sys
code = sys.argv[1]
text = subprocess.run(["git", "show", f"{code}:app/muesli-native/sources/muesli-native-app/muesli-glyph-translation.swift"], capture_output=True, text=True).stdout
rows = re.findall(r'^        "[^"]+": MuesliGlyphDescriptor\(name: \.\w+, weight: \.\w+(?:, badge: \.\w+)?\)', text, re.M)
if len(rows) != 255:
    sys.exit(1)
badged = [r for r in rows if ", badge: ." in r]
if len(badged) != 17:
    sys.exit(1)
for need in ['"mic.badge.plus": MuesliGlyphDescriptor(name: .microphone, weight: .line, badge: .plus)',
             '"play.fill": MuesliGlyphDescriptor(name: .play, weight: .state)',
             '"clock.badge.questionmark": MuesliGlyphDescriptor(name: .clock, weight: .line, badge: .questionMark)',
             '"waveform.badge.microphone": MuesliGlyphDescriptor(name: .waveform, weight: .line, badge: .microphone)']:
    if need not in text:
        sys.exit(1)
if '"apple.logo"' in text:
    sys.exit(1)
PY
  has "$CODE" "$SRC/muesli-icon.swift" "if let glyph = MuesliGlyphTranslation.descriptor(for: symbol)" || leg=0
  has "$CODE" "$SRC/muesli-icon.swift" "Image(systemName: symbol)" || leg=0
  has "$CODE" "$SRC/muesli-icon.swift" "?? NSImage(systemSymbolName: symbol, accessibilityDescription: accessibilityDescription)" || leg=0
  # A glyph that carries meaning takes its own label, and AppKit callers get described copies.
  has "$CODE" "$SRC/muesli-icon.swift" "badge: MuesliIconBadge = .none, label: String? = nil" || leg=0
  has "$CODE" "$SRC/muesli-icon.swift" "private struct MuesliIconAccessibility<Glyph: View>: View" || leg=0
  has "$CODE" "$SRC/muesli-icon.swift" "static func inked(_ template: NSImage, _ color: NSColor) -> NSImage" || leg=0
  has "$CODE" "$SRC/muesli-icon.swift" "copy.accessibilityDescription = description" || leg=0
fi
report "$leg" "MuesliIcon, MuesliStoredIcon and MuesliGlyphImage exist with the optional glyph label, described AppKit copies and inked menu glyphs, the translation table holds 255 SF names with exactly 17 composed badges, apple.logo stays system-owned and an unknown name falls back to the system symbol"

# 4. Migration: shared renderers, no SF Symbol or Lucide glyph left outside the allowlist.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" "$SRC/muesli-empty-state.swift" "MuesliStoredIcon(symbol: symbol, size: MuesliTheme.glyphDisplay, weight: .display)" || leg=0
  has "$CODE" "$SRC/muesli-list-components.swift" "MuesliStoredIcon(symbol: action.symbol" || leg=0
  has "$CODE" "$SRC/muesli-list-components.swift" "MuesliStoredIcon(symbol: name, size: MuesliTheme.glyphSmall, label: label)" || leg=0
  has "$CODE" "$SRC/design-system/tokens/muesli-theme.swift" "guard let glyph = MuesliGlyphImage.image(forSFSymbol: name, size: glyphSmall) else { return nil }" || leg=0
  has "$CODE" "$SRC/design-system/tokens/muesli-theme.swift" "func menuLabelSymbol(_ name: String, ink: Color = MuesliTheme.textSecondary) -> Image" || leg=0
  has "$CODE" "$SRC/design-system/tokens/muesli-theme.swift" "return MuesliGlyphImage.inked(glyph, NSColor(ink))" || leg=0
  has "$CODE" "$SRC/meeting-now-overlay-view.swift" 'menuLabelSymbol("chevron.down", ink: MuesliTheme.onAccent)' || leg=0
  has "$CODE" "$SRC/meeting-detail-view.swift" 'menuLabelSymbol("chevron.down", ink: MuesliTheme.onAccent)' || leg=0
  has "$CODE" "$SRC/sidebar-view.swift" "MuesliStoredIcon(symbol: icon" || leg=0
  has "$CODE" "$SRC/menu-bar-icon-renderer.swift" "MuesliGlyphImage.image(forSFSymbol: choice, size: 18, accessibilityDescription: name)" || leg=0
  has "$CODE" "$SRC/menu-bar-icon-renderer.swift" "MuesliGlyphImage.image(.waveform, size: displaySize.width," || leg=0
  has "$CODE" "$SRC/dictionary-suggestion-prompt-controller.swift" 'accessibilityDescription: "Dictionary")' || leg=0
  has "$CODE" "$SRC/search-results-view.swift" '.accessibilityLabel("Copy")' || leg=0
  has "$CODE" "$SRC/iphone-bridge-card.swift" '.accessibilityLabel("Close")' || leg=0
  has "$CODE" "$SRC/muesli-control-styles.swift" "MuesliStoredIcon(symbol: leadingSymbol" || leg=0
  has "$CODE" "$SRC/muesli-control-styles.swift" "MuesliStoredIcon(symbol: symbol, size: MuesliTheme.glyphSmall)" || leg=0
  has "$CODE" "$AI/sources/ai-elements-swift/ai-disclosure.swift" "AIIcon(.caretDown, size: 14)" || leg=0
  has "$CODE" "$AI/sources/ai-elements-swift/ai-tool.swift" "AIIcon(.checkCircle, size: 14)" || leg=0
  # Lucide is gone: no upstream, audit, coverage, licence or notice.
  exists "$CODE" "$AI/upstream/lucide" && leg=0
  exists "$CODE" "$AI/upstream/chat-icon-coverage.json" && leg=0
  exists "$CODE" "$AI/scripts/audit_chat_icons.py" && leg=0
  exists "$CODE" "$AI/licenses/Lucide-LICENSE" && leg=0
  exists "$CODE" "$AI/sources/ai-elements-swift/resources/licenses/Lucide-LICENSE" && leg=0
  grep -iq 'lucide' <<< "$(blob "$CODE" app/NOTICE; blob "$CODE" "$AI/NOTICE"; blob "$CODE" THIRD-PARTY-NOTICES)" && leg=0
  # No SF Symbol rendering outside the allowlist: the translator fallback, apple.logo and App Shortcuts.
  hits="$(git grep -n -E 'Image\(systemName:|NSImage\(systemSymbolName:' "$CODE" -- app/muesli-native/sources app/ai-elements-swift/sources 2>/dev/null | grep -vE 'muesli-icon\.swift:|muesli-theme\.swift:|muesli-app-shortcuts\.swift:|models-list-layout\.swift:.*apple\.logo' || true)"
  [ -z "$hits" ] || leg=0
  # The custom marks stay custom files.
  exists "$CODE" "$SRC/vidshot-icon.swift" || leg=0
  exists "$CODE" "$SRC/time-turner-icon.swift" || leg=0
  exists "$CODE" "$SRC/quill-icon.swift" || leg=0
fi
report "$leg" "the shared renderers route through the translator, chat draws Phosphor glyphs, Lucide and its notices are removed, no Image(systemName:) or NSImage(systemSymbolName:) remains outside the allowlist, and the custom marks stay"

# 5. Design system: manifest entries, README entries, HTML catalogue and mapping.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  python3 - "$CODE" <<'PY' || leg=0
import json, subprocess, sys
code = sys.argv[1]
def blob(path):
    return subprocess.run(["git", "show", f"{code}:{path}"], capture_output=True, text=True).stdout
manifest = json.loads(blob("app/design-system/components.json"))
by_name = {c["name"]: c for c in manifest["components"]}
for name, swift, file, tier, axes, slots in [
    ("Icon", "MuesliIcon", "muesli-icon.swift", 1, ["weight", "badge"], ["glyph", "badge"]),
    ("Stored icon", "MuesliStoredIcon", "muesli-icon.swift", 1, [], ["glyph"]),
]:
    c = by_name.get(name)
    if not c:
        sys.exit(1)
    if (c["swiftType"], c["file"], c["tier"], [a["property"] for a in c["axes"]], c["slots"]) != (swift, file, tier, axes, slots):
        sys.exit(1)
    if c.get("readme") != f"README.md#{name.lower().replace(' ', '-')}" or c.get("html") != f"muesli-design-system.html#{name.lower().replace(' ', '-')}":
        sys.exit(1)
if [a["values"] for a in by_name["Icon"]["axes"] if a["property"] == "weight"] != [["line", "state", "display"]]:
    sys.exit(1)
if [a["values"] for a in by_name["Icon"]["axes"] if a["property"] == "badge"] != [["none", "plus", "gear", "warning", "questionMark", "arrowRight", "microphone", "magnifyingGlass", "check", "record", "waveform", "text", "chat"]]:
    sys.exit(1)
if not any(i["swiftType"] == "MuesliGlyphImage" for i in manifest.get("internals", [])):
    sys.exit(1)
readme = blob("app/design-system/README.md")
for head in ["### Icons", "#### Icon", "#### Stored icon"]:
    if head not in readme:
        sys.exit(1)
for word in ["**Anatomy.**", "**Variants and sizes.**", "**States.**", "**Keyboard and accessibility.**", "**Usage.**"]:
    if readme.count(word) < 7:
        sys.exit(1)
if "Phosphor Icons 2.1.1" not in readme or "Untitled UI" not in readme:
    sys.exit(1)
html = blob("app/design-system/muesli-design-system.html")
for link in ["https://www.untitledui.com/react/components/buttons", "https://www.radix-ui.com/primitives/docs/utilities/accessible-icon"]:
    if link not in readme or link not in html:
        sys.exit(1)
html = blob("app/design-system/muesli-design-system.html")
for anchor in ['id="icons"', 'id="icon"', 'id="stored-icon"', "<!-- icons:start -->"]:
    if anchor not in html:
        sys.exit(1)
if "Phosphor icons" not in html:
    sys.exit(1)
mapping = blob("app/design-system/styles/mapping.md")
if "Icons, as Phosphor glyphs" not in mapping or "`glyphSmall`, `glyphMedium`, `glyphLarge`, `glyphDisplay`" not in mapping:
    sys.exit(1)
tokens = blob("app/design-system/tokens/tokens.json")
if '"glyphSmall"' not in tokens or '"glyphDisplay"' not in tokens or '"iconSmall"' in tokens:
    sys.exit(1)
PY
fi
report "$leg" "components.json registers Icon (Tier 1, weight and badge axes) and Stored icon (Tier 1) and lists MuesliGlyphImage as internal, the README has the Icons section and five-heading entries naming Phosphor Icons 2.1.1 and Untitled UI, the HTML has the generated Icons section and both anchors, mapping has the ledger and glyph rows and tokens.json has the four glyph sizes"

# 6. Named tests, registered in the gate filters.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in '@Suite("Phosphor icon system")' "func glyphTokens" "func translationTableCoversMapping" "func weakMatchesComposeBadges" \
              "func weightsFollowTheSymbolMeaning" "func menuBarChoicesTranslate" "func everyPhosphorNameResolves" "func mappingRowsResolve"; do
    has "$CODE" "$TESTS/phosphor-icon-tests.swift" "$want" || leg=0
  done
  has "$CODE" "$TESTS/ui-polish-convention-tests.swift" "func glyphsUsePhosphorIcons" || leg=0
  has "$CODE" "$TESTS/ui-polish-convention-tests.swift" "func glyphLabelsGoThroughTheIcon" || leg=0
  for want in "func labelledGlyphsAreRead" "func menuLabelGlyphIsInked" "func menuLabelGlyphTakesItsLabelInk" "func describedGlyphImageIsACopy"; do
    has "$CODE" "$TESTS/phosphor-icon-tests.swift" "$want" || leg=0
  done
  has "$CODE" "$AI/tests/ai-elements-swift-tests/icon-geometry-tests.swift" "testBadgeKeepsAClearGapFromTheMainGlyph" || leg=0
  has "$CODE" "$TESTS/ui-polish-convention-tests.swift" "Image(systemName:" || leg=0
  has "$CODE" "$TESTS/ui-polish-convention-tests.swift" "NSImage(systemSymbolName:" || leg=0
  for want in "final class IconGeometryTests" "AIIconShape" "testPinnedPhosphorSubsetMatchesManifest" "testBadgesDrawInsideTheGlyphFrame"; do
    has "$CODE" "$AI/tests/ai-elements-swift-tests/icon-geometry-tests.swift" "$want" || leg=0
  done
  filters="$(blob "$CODE" scripts/fork.sh | awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/ /,"");print}')"
  grep -qx "PhosphorIconTests" <<< "$filters" || leg=0
fi
report "$leg" "PhosphorIconTests holds the named token, translation, badge, weight, menu bar and manifest tests and sits in TEST_FILTERS, UIPolishConventionTests holds the glyph guard, and IconGeometryTests checks every name in each weight and the manifest"

# 7. Docs aligned.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/feature-catalog/app-shell/phosphor-icons.md "Origin: fork-added (phosphor-icons)" || leg=0
  has "$CODE" app/feature-catalog/app-shell/phosphor-icons.md "MuesliGlyphTranslation" || leg=0
  has "$CODE" app/feature-catalog/feature-catalog.md "### Phosphor icons" || leg=0
  has "$CODE" app/feature-catalog/feature-catalog.md '| `phosphor-icons` | [Phosphor icons](app-shell/phosphor-icons.md) | fork-added |' || leg=0
  has "$CODE" app/fork/features.tsv "phosphor-icons	-	feature" || leg=0
  has "$CODE" app/manual-testing-playbook/app-shell/phosphor-icons.md "Feature ID: MUE-279" || leg=0
  has "$CODE" app/manual-testing-playbook/manual-testing-playbook.md "| MUE-279 | Phosphor icons | App shell | [MUE-279](app-shell/phosphor-icons.md) |" || leg=0
  has "$CODE" app/changelog/v0.1.1.0.md "## Phosphor Icons" || leg=0
  has "$CODE" app/ARCHITECTURE.md "muesli-icon.swift" || leg=0
  has "$CODE" app/ARCHITECTURE.md "ai-icon.swift" || leg=0
  has "$CODE" README.md "Phosphor icons" || leg=0
fi
report "$leg" "catalog, features.tsv, playbook MUE-279, changelog, architecture and README describe the Phosphor icons"

# 8. Checkers at HEAD keep their baselines.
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
[[ "$play_out" == "scenarios=279 entries=279 violations=0" ]] || leg=0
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
  git diff --quiet "$sha" HEAD -- app/muesli-native scripts/fork.sh 2>/dev/null
}

# 9. Build log.
leg=0
if bound "$SCRATCH/build.log" && grep -q '^ok    .*Skilled Transcriber.app: signature' "$SCRATCH/build.log" \
   && grep -q '^build exit=0' "$SCRATCH/build.log"; then
  leg=1
fi
report "$leg" "scratch/build.log is bound to HEAD's app tree, prints the fork.sh ok line and build exit=0"

# 10 and 11. Two gate logs.
for n in 1 2; do
  leg=0
  count=""
  log="$SCRATCH/gate$n.log"
  if bound "$log" && grep -q '^gate exit=0' "$log"; then
    line="$(grep -oE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" | tail -1)"
    count="$(sed -E 's/Test run with ([0-9]+) tests.*/\1/' <<< "$line")"
    if [[ "$count" =~ ^[0-9]+$ ]] && [ "$count" -ge "$MIN_TESTS" ] \
       && ! grep -qE 'Test run with [0-9]+ tests? in [0-9]+ suites? failed|issue[s]? recorded' "$log" \
       && grep -q 'Suite "Phosphor icon system" passed' "$log" \
       && grep -q 'Suite "UI polish conventions" passed' "$log" \
       && grep -q 'Suite "Design system manifest" passed' "$log" \
       && grep -q 'Suite "Design token export" passed' "$log" \
       && grep -q 'Suite "About acknowledgements" passed' "$log" \
       && grep -q 'Suite "Chat popover layout" passed' "$log"; then
      leg=1
    fi
  fi
  report "$leg" "scratch/gate$n.log is bound to HEAD's app tree, passes with ${count:-no} tests at or above $MIN_TESTS and runs the Phosphor icon, convention, manifest, token, acknowledgement and chat layout suites"
done

# 12. Render pages: the Phosphor icon gallery at HEAD, indexed, on the contact sheet, nonblank,
# and drawn under a synthetic home with the index Head naming the code commit.
leg=1
git cat-file -e "HEAD:app/assets/screenshots/components/dark/phosphor-icons.png" 2>/dev/null || leg=0
has HEAD app/assets/screenshots/components/index.md "| phosphor-icons |" || leg=0
has HEAD app/assets/screenshots/screens/contact-sheet.html "components/dark/phosphor-icons.png" || leg=0
git cat-file -e "$BASE_COMMIT:app/assets/screenshots/components/dark/phosphor-icons.png" 2>/dev/null && leg=0
[ -n "$CODE" ] && has HEAD app/assets/screenshots/screens/index.md "Head: $CODE" || leg=0
[ -n "$CODE" ] && has HEAD app/assets/screenshots/components/index.md "Head: $CODE" || leg=0
if [ -s "$SCRATCH/render.log" ]; then
  grep -q "SCREENSHOT-RENDER wrote $RENDER_COUNT pictures" "$SCRATCH/render.log" || leg=0
  [ -n "$CODE" ] && grep -q "^head: $CODE" "$SCRATCH/render.log" || leg=0
else
  leg=0
fi
has HEAD "$RENDER_TESTS" 'CFFIXED_USER_HOME' || leg=0
has HEAD "$RENDER_TESTS" 'phosphor-icons' || leg=0
if [ -s "$SCRATCH/check-set.log" ]; then
  grep -q '^RESULT: PASS$' "$SCRATCH/check-set.log" || leg=0
else
  leg=0
fi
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
report "$leg" "the full $RENDER_COUNT-picture render at the code commit is committed, indexed and nonblank, the phosphor-icons gallery is new in it, and check_set.py passes"

# 13. Packet docs.
leg=1
for f in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json \
         graph-metadata.json goal.md decision.md mapping.tsv; do
  [ -s "$PKT/$f" ] || leg=0
done
[ -d "$PKT/research/references" ] && leg=0
grep -Eq '\.(jpe?g|webp)$' <<< "$(git ls-files "$PKT")" && leg=0
report "$leg" "packet docs are present and no third-party reference image is tracked"

# 14. Manual checks in the running app, the operator's after an install.
manual="$SCRATCH/manual.md"
row() {
  if [ -s "$manual" ] && grep -Fq -- "- [x] $1" "$manual"; then
    say OK "$2"
  else
    say FAIL "$2 (operator: tick '$1' in scratch/manual.md after checking the installed app)"
  fi
}
row "manual: shared surfaces" "manual: shared surfaces (sidebar, actions panel, list rows, badges, toolbar tabs) draw Phosphor glyphs in the Bold line weight and no raw SF Symbol is left"
row "manual: state and display weights" "manual: state glyphs draw Fill and display glyphs draw Regular at 32 points in empty states"
row "manual: composed badges" "manual: the composed badges keep the weak matches meaningful (microphone with plus, folder with plus, waveform with warning, clock with question mark, scan with text), each with a clear gap between the badge and the main glyph"
row "manual: stored names and menu bar" "manual: a stored template icon and the menu bar icon choice translate to Phosphor on read, an unknown template name falls back to the system symbol without a rewrite, and the menu bar choices stay 18 point template images"
row "manual: custom marks and About" "manual: Vidshot, Time Turner and Quill stay custom and About lists Phosphor Icons with MIT and Copyright (c) 2023 Phosphor Icons, with no Lucide row"
row "manual: narrow window and zoom" "manual: at the 520 point minimum and at 200 percent zoom the glyphs stay aligned with their labels and no control clips"
row "voiceover: labels and state" "voiceover: icon-only buttons read their own labels, decorative glyphs are skipped, a state glyph is not read by an image name, and a glyph that carries meaning alone (a capture warning, a list row's status mark) is read by its label"
# 15. Scratch manual checklist exists for the operator.
if [ -s "$SCRATCH/manual.md" ]; then say OK "scratch/manual.md lists the manual and VoiceOver rows"; else say FAIL "scratch/manual.md is missing"; fi

if [ "$fail" -ne 0 ]; then
  echo "DONE-CHECK: FAIL (manual and VoiceOver rows only when every other line is OK)"
  exit 1
fi
echo "DONE-CHECK: PASS"
exit 0
