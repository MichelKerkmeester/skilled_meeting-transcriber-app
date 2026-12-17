#!/usr/bin/env bash
# Item completion check for the design-system contract scaffold: the component manifest,
# the token export with its golden test, the entry template with the Badge entry, and the
# manifest guard tests in report mode, with no app source changed. Code, test and doc legs
# read the code commit that carries the packet Spec trailer, not the working tree. Every
# build and gate log must carry a head line whose app tree matches HEAD, so a log cannot be
# invented or reused from another tree. Read-only and fast: no builds, no test suites and no
# network. The operator rows stay FAIL until the operator ticks them in scratch/manual.md.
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

PKT="specs/system/010-app-fork-improvements/107-component-library-reference"
SCRATCH="$PKT/scratch"
BASE_COMMIT="9cbcaefb"
MIN_TESTS=2928
COMPONENTS=31
SRC="app/muesli-native/sources/muesli-native-app"
TESTS="app/muesli-native/tests/muesli-tests"
DS="app/design-system"
TOKEN_TESTS="$TESTS/design-token-export-tests.swift"
MANIFEST_TESTS="$TESTS/design-system-manifest-tests.swift"

# Reads a file from a commit, or nothing.
blob() { git show "$1:$2" 2>/dev/null; }
# A here-string, not a pipe: grep -q exits early and pipefail would read the
# writer's SIGPIPE as a miss.
has() { grep -Fq -- "$3" <<< "$(blob "$1" "$2")"; }

# 0. Code commit: the feature commit with the packet Spec trailer on this branch.
CODE="$(git log HEAD --format=%H --grep='^Spec: system/010-app-fork-improvements/107-component-library-reference$' \
  --grep='^feat(app): ' --all-match -n 1 2>/dev/null | sed -n '1p')"
if [ -n "$CODE" ] && git merge-base --is-ancestor "$BASE_COMMIT" "$CODE" 2>/dev/null; then
  say OK "code commit ${CODE:0:8} carries the packet Spec trailer and builds on $BASE_COMMIT"
else
  CODE=""
  say FAIL "no feat(app) commit on this branch carries the packet Spec trailer"
fi

# 1. No component looks or behaves differently: the app source is the base's.
leg=0
if [ -n "$CODE" ] && git diff --quiet "$BASE_COMMIT" "$CODE" -- "$SRC" app/muesli-native/Package.swift 2>/dev/null; then
  leg=1
fi
report "$leg" "no app source changed between $BASE_COMMIT and the code commit, so no component look or behaviour changed"

# 2. The manifest: every component with tier, Swift type, axes and anchors, and every type declared.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  manifest="$(blob "$CODE" "$DS/components.json")"
  sources="$(git grep -h -E '^\s*(public |internal |fileprivate |private )?(final |indirect )?(struct|enum|class) [A-Za-z]+' "$CODE" -- "$SRC" 2>/dev/null \
    | sed -E 's/^[[:space:]]*(public |internal |fileprivate |private )?(final |indirect )?(struct|enum|class) ([A-Za-z]+).*/\4/' | sort -u)"
  python3 -I -B - "$COMPONENTS" <(printf '%s' "$manifest") <(printf '%s\n' "$sources") <<'PY' || leg=0
import json, sys
want, manifest_path, types_path = int(sys.argv[1]), sys.argv[2], sys.argv[3]
doc = json.load(open(manifest_path))
declared = set(open(types_path).read().split())
comps = doc["components"]
ok = len(comps) == want and len({c["name"] for c in comps}) == want
for c in comps:
    ok &= c["tier"] in (1, 2)
    ok &= all(k in c for k in ("swiftType", "file", "axes", "slots", "parts", "model", "readme", "html"))
    for t in [c["swiftType"]] + [p["swiftType"] for p in c["parts"]] + c["model"]:
        ok &= t is None or t in declared
    for a in c["axes"]:
        ok &= bool(a["values"]) and a["swiftEnum"].split(".")[0] in declared
    if c["tier"] == 2:
        ok &= bool(c["slots"])
ok &= all(i["reason"] for i in doc["internals"])
sys.exit(0 if ok else 1)
PY
fi
report "$leg" "components.json lists $COMPONENTS components with tier, Swift type, axes with values, slots and anchors, and every type, part, model and axis enum it names is declared in the app source"

# 3. The token export: three Figma collections, aliases into the primitives, and the palette's values.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  python3 -I -B - <(blob "$CODE" "$DS/tokens/tokens.json") <(blob "$CODE" "$SRC/design-system/tokens/muesli-palette.swift") <<'PY' || leg=0
import json, re, sys
doc = json.load(open(sys.argv[1]))
palette = open(sys.argv[2]).read()
ok = [k for k in doc if not k.startswith("$")] == ["Primitives", "Roles", "Metrics"]
prims = doc["Primitives"]["color"]
hexes = {m.group(1): "#" + m.group(2).upper() for m in re.finditer(r"static let (\w+)Hex = 0x([0-9A-Fa-f]{6})", palette)}
ok &= set(prims) == set(hexes)
for name, token in prims.items():
    ok &= token["$type"] == "color" and token["$value"]["hex"] == hexes.get(name) and token["$value"]["colorSpace"] == "srgb"
for name, token in doc["Roles"]["color"].items():
    v = token["$value"]
    if isinstance(v, str):
        ok &= v.startswith("{Primitives.color.") and v[18:-1] in prims
ok &= doc["Roles"]["color"]["surfaceBorder"]["$value"]["alpha"] == 0.19
ok &= doc["Metrics"]["size"]["controlHeight"]["$value"] == 28
ok &= doc["Metrics"]["type"]["fontFamily"]["$value"] == "Inter"
sys.exit(0 if ok else 1)
PY
fi
report "$leg" "tokens.json holds the Primitives, Roles and Metrics collections, every primitive equals its palette hex, every alias resolves and the spot values match the theme"

# 4. Named tests, report mode, registered in the gate filters.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for want in '@Suite("Design token export", .serialized)' "func committedFileMatchesTheme" "func everyTokenIsExported" \
              "func rolesAliasPrimitives" "func writerAndReaders" 'MUESLI_WRITE_TOKENS'; do
    has "$CODE" "$TOKEN_TESTS" "$want" || leg=0
  done
  for want in '@Suite("Design system manifest")' "static let enforced = false" "func manifestIsWellFormed" \
              "func manifestParity" "func unlistedViews" "func checkersFindDrift"; do
    has "$CODE" "$MANIFEST_TESTS" "$want" || leg=0
  done
  filters="$(blob "$CODE" scripts/fork.sh | awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/ /,"");print}')"
  for suite in DesignTokenExportTests DesignSystemManifestTests MuesliModeStyleTests MuesliTokenTierTests; do
    grep -qx "$suite" <<< "$filters" || leg=0
  done
fi
report "$leg" "the two new suites hold the golden, coverage, alias, parity, unlisted and checker tests, the guards are in report mode and both suites sit in TEST_FILTERS beside the token suites"

# 5. Design system: template, the Badge entry, the HTML entry, and no colour role changed.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  for h in "**Anatomy.**" "**Variants and sizes.**" "**States.**" "**Keyboard and accessibility.**" "**Usage.**"; do
    has "$CODE" "$DS/component-entry-template.md" "$h" || leg=0
    grep -Fq -- "$h" <<< "$(blob "$CODE" "$DS/README.md" | sed -n '/^#### Badge$/,/^## /p')" || leg=0
  done
  has "$CODE" "$DS/README.md" "### Component manifest and entries" || leg=0
  has "$CODE" "$DS/README.md" "Follows Untitled UI's Badge" || leg=0
  has "$CODE" "$DS/README.md" "[\`tokens/tokens.json\`](./tokens/tokens.json)" || leg=0
  has "$CODE" "$DS/muesli-design-system.html" '<h3 id="component-manifest">Component Manifest and Tokens</h3>' || leg=0
  has "$CODE" "$DS/muesli-design-system.html" '<h4 id="badge"' || leg=0
  [ "$(blob "$BASE_COMMIT" "$DS/styles/mapping.md")" = "$(blob "$CODE" "$DS/styles/mapping.md")" ] || leg=0
fi
report "$leg" "the entry template and the README Badge entry carry the five headings, the README and HTML describe the manifest and tokens with Untitled UI named, and the colour mapping is unchanged"

# 6. Docs aligned.
leg=0
if [ -n "$CODE" ]; then
  leg=1
  has "$CODE" app/feature-catalog/app-shell/theme.md "design-system/tokens/tokens.json" || leg=0
  has "$CODE" app/feature-catalog/app-shell/theme.md "design-system-manifest-tests.swift" || leg=0
  has "$CODE" app/changelog/v0.1.1.0.md "## Design System Contract" || leg=0
  has "$CODE" app/ARCHITECTURE.md "**Design system contract.**" || leg=0
fi
report "$leg" "catalog, changelog and architecture describe the manifest, the token export and the guard tests"

# 7. Checkers at HEAD keep their baselines.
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
[[ "$play_out" == "scenarios=277 entries=277 violations=0" ]] || leg=0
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
  git diff --quiet "$sha" HEAD -- app scripts/fork.sh 2>/dev/null
}

# 8. Build log.
leg=0
if bound "$SCRATCH/build.log" && grep -q '^ok    .*Skilled Transcriber.app: signature' "$SCRATCH/build.log" \
   && grep -q '^build exit=0' "$SCRATCH/build.log"; then
  leg=1
fi
report "$leg" "scratch/build.log is bound to HEAD's app tree, prints the fork.sh ok line and build exit=0"

# 9. Two gate logs.
for n in 1 2; do
  leg=0
  count=""
  log="$SCRATCH/gate$n.log"
  if bound "$log" && grep -q '^gate exit=0' "$log"; then
    line="$(grep -oE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" | tail -1)"
    count="$(sed -E 's/Test run with ([0-9]+) tests.*/\1/' <<< "$line")"
    if [[ "$count" =~ ^[0-9]+$ ]] && [ "$count" -ge "$MIN_TESTS" ] \
       && ! grep -qE 'Test run with [0-9]+ tests? in [0-9]+ suites? failed|issue[s]? recorded' "$log" \
       && grep -q 'Suite "Design token export" passed' "$log" \
       && grep -q 'Suite "Design system manifest" passed' "$log" \
       && grep -q '^DESIGN-SYSTEM-MANIFEST parity: [0-9]* finding(s), report mode' "$log" \
       && grep -q '^DESIGN-SYSTEM-MANIFEST unlisted: 0 finding(s), report mode' "$log" \
       && grep -q 'Suite "MuesliTokenTiers" passed' "$log"; then
      leg=1
    fi
  fi
  report "$leg" "scratch/gate$n.log is bound to HEAD's app tree, passes with ${count:-no} tests at or above $MIN_TESTS, runs both new suites, prints the parity report and an empty unlisted report"
done

# 10. Screenshots: no picture changed, and the set is whole and nonblank.
leg=1
git diff --quiet "$BASE_COMMIT" HEAD -- app/assets/screenshots 2>/dev/null || leg=0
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
report "$leg" "no screenshot changed against $BASE_COMMIT, because no screen changed, and the set at HEAD is indexed and nonblank"

# 11. Packet docs.
leg=1
for f in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json \
         graph-metadata.json goal.md decision.md research/libraries.md research/component-reference.md research/architecture-analysis.md; do
  [ -s "$PKT/$f" ] || leg=0
done
[ -d "$PKT/research/references" ] && leg=0
grep -Eq '\.(png|jpe?g|webp)$' <<< "$(git ls-files "$PKT")" && leg=0
[ -n "$(git ls-files specs/system/context)" ] && leg=0
report "$leg" "packet docs are present, the research is kept, and no third-party image or downloaded library is tracked"

# 12. Operator rows.
manual="$SCRATCH/manual.md"
row() {
  if [ -s "$manual" ] && grep -Fq -- "- [x] $1" "$manual"; then
    say OK "$2"
  else
    say FAIL "$2 (operator: tick '$1' in scratch/manual.md after checking it)"
  fi
}
row "manual: template and Badge entry" "manual: the operator reads component-entry-template.md and the README Badge entry and accepts the five headings as the designer-owned spec"
row "manual: Figma import" "manual: once a Figma file exists, tokens.json imports as three variable collections with the colours, aliases and numbers intact"
row "VoiceOver: badge" "VoiceOver: in the installed app, a badge with a glyph, such as a Menu panel row's capability tag, reads its label and never its glyph, as the Badge entry states"
echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
