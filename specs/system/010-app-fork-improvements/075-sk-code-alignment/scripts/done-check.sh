#!/usr/bin/env bash
# Item-specific done check: exits 0 only when Swift support has landed on the
# shared Skilled repository's origin/main and is recorded in the landed
# implementation summary. Content legs read landed git objects so an
# uncommitted edit, a local gitignored asset or an invented log cannot pass.
set -uo pipefail

SKILLED="${SKILLED_REPO:-/Users/michelkerkmeester/MEGA/Development/Skilled}"
QUALITY=".skilled/skills/sk-code/sk-code-quality"
PACKET="specs/system/010-app-fork-improvements/075-sk-code-alignment"
SURFACE_MAP=".skilled/commands/assets/local-skilled-alignment/surface-map.yaml"
BASE_COMMIT="f7f3560"

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || exit 1

fail=0
say() {
  printf '%s %s\n' "$1" "$2"
  if [ "$1" = "FAIL" ]; then fail=1; fi
}

tmp_dir=""
cleanup() {
  if [ -n "$tmp_dir" ] && [ -d "$tmp_dir" ]; then
    rm -rf "$tmp_dir"
  fi
}
trap cleanup EXIT

LANDED="$(git log origin/main --format=%H --max-count=1 "$BASE_COMMIT..origin/main" \
  --grep="^Spec: system/010-app-fork-improvements/075-sk-code-alignment\$" 2>/dev/null || true)"
if printf '%s\n' "$LANDED" | grep -Eq '^[0-9a-f]{40}$'; then
  say OK "landed commit ${LANDED:0:7} on origin/main carries this packet's Spec trailer"
else
  say FAIL "no commit after $BASE_COMMIT on origin/main carries this packet's Spec trailer"
  exit 1
fi

# The working tree must not carry edits beside the landed packet, so a local
# change cannot stand in for committed content.
leg=1
if ! git diff --quiet origin/main -- "$PACKET" 2>/dev/null; then
  leg=0
fi
if [ -n "$(git ls-files --others --exclude-standard -- "$PACKET" 2>/dev/null)" ]; then
  leg=0
fi
if [ "$leg" -eq 1 ]; then
  say OK "working tree matches origin/main on the packet code and test paths with no untracked files there"
else
  say FAIL "working tree differs from origin/main on the packet code and test paths or has untracked files there"
fi

syntax_blob=""
if syntax_blob="$(git -C "$SKILLED" show "origin/main:$QUALITY/assets/comment-syntax.json" 2>/dev/null)" \
  && printf '%s' "$syntax_blob" | python3 -c '
import json, sys
try:
    table = json.load(sys.stdin)
except Exception:
    sys.exit(1)
if not isinstance(table, dict):
    sys.exit(1)
languages = table.get("languages") or {}
families = table.get("families") or {}
spec = None
for name, entry in languages.items():
    if not isinstance(entry, dict):
        continue
    extensions = [str(item).lower() for item in entry.get("extensions", [])]
    if name.lower() == "swift" or ".swift" in extensions:
        spec = entry
        break
if spec is None:
    sys.exit(1)
family = families.get(spec.get("family"))
if not isinstance(family, dict):
    sys.exit(1)
if "//" not in (family.get("lineComment") or []):
    sys.exit(1)
block = family.get("blockComment")
if not (isinstance(block, list) and "/*" in block and "*/" in block):
    sys.exit(1)
if chr(34) * 3 not in (family.get("multilineStrings") or []):
    sys.exit(1)
blob = json.dumps(family).lower()
if "nest" not in blob or "raw" not in blob:
    sys.exit(1)
'; then
  say OK "Skilled origin/main comment syntax map covers Swift line and nested block comments, multi-line triple-quote strings and raw strings"
else
  say FAIL "Skilled origin/main comment syntax map lacks Swift line/nested block comments, multi-line triple-quote or raw strings"
fi

test_blob=""
if test_blob="$(git -C "$SKILLED" show "origin/main:$QUALITY/scripts/tests/check-comment-hygiene.test.sh" 2>/dev/null)" \
  && printf '%s' "$test_blob" | grep -qi 'swift' \
  && printf '%s' "$test_blob" | grep -Fq '#"' \
  && printf '%s' "$test_blob" | grep -Fq '"""'; then
  say OK "Skilled origin/main comment hygiene test ships Swift fixtures for raw and multi-line strings"
else
  say FAIL "Skilled origin/main comment hygiene test has no Swift fixtures for raw and multi-line strings"
fi

# The surface map belongs to a private local-* command that Skilled ignores on
# purpose and never publishes, so the shared checkout's copy is the only source
# that later alignment runs read. Git cannot prove it, so this leg reads that
# file and confirms git still ignores it, which keeps it off the public repo.
surface_map=""
if [ -f "$SKILLED/$SURFACE_MAP" ] \
  && git -C "$SKILLED" check-ignore -q "$SURFACE_MAP" 2>/dev/null \
  && [ -z "$(git -C "$SKILLED" ls-files -- "$SURFACE_MAP" 2>/dev/null)" ] \
  && surface_map="$(cat "$SKILLED/$SURFACE_MAP" 2>/dev/null)" \
  && globs="$(printf '%s\n' "$surface_map" | awk '/^code_globs:/{inside=1; next} inside && /^[^[:space:]]/{exit} inside{print}')" \
  && printf '%s\n' "$globs" | grep -F '**/*.swift' | grep -Eq '^[[:space:]]*-[[:space:]]'; then
  say OK "shared Skilled checkout's private command surface map code_globs includes **/*.swift and stays untracked"
else
  say FAIL "shared Skilled checkout's private command surface map lacks **/*.swift in code_globs, or is tracked"
fi

# Running the landed checker on a bad and a clean Swift fixture proves Swift is
# actually recognized and a forbidden id is caught, not just described.
leg=1
tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/comment-checker-proof.XXXXXX" 2>/dev/null || true)"
if [ -z "$tmp_dir" ] || [ ! -d "$tmp_dir" ]; then
  leg=0
else
  mkdir -p "$tmp_dir/skill/scripts/lib/comment_hygiene" "$tmp_dir/skill/assets" 2>/dev/null || leg=0
  if ! git -C "$SKILLED" show "origin/main:$QUALITY/scripts/check-comment-hygiene.sh" > "$tmp_dir/skill/scripts/check-comment-hygiene.sh" 2>/dev/null; then
    leg=0
  fi
  if ! git -C "$SKILLED" show "origin/main:$QUALITY/assets/comment-syntax.json" > "$tmp_dir/skill/assets/comment-syntax.json" 2>/dev/null; then
    leg=0
  fi
  modules="$(git -C "$SKILLED" ls-tree -r --name-only origin/main -- "$QUALITY/scripts/lib/comment_hygiene" 2>/dev/null || true)"
  if [ -z "$modules" ]; then
    leg=0
  fi
  while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    sub="${rel#$QUALITY/}"
    if ! mkdir -p "$tmp_dir/skill/$(dirname "$sub")" 2>/dev/null; then
      leg=0
      continue
    fi
    if ! git -C "$SKILLED" show "origin/main:$rel" > "$tmp_dir/skill/$sub" 2>/dev/null; then
      leg=0
    fi
  done <<< "$modules"
  printf '%s\n' '// T123 stale task reference' 'let value = 1' > "$tmp_dir/bad.swift"
  printf '%s\n' '// Keeps the fixture stable.' 'let value = 1' > "$tmp_dir/clean.swift"
  if [ "$leg" -eq 1 ]; then
    python3 "$tmp_dir/skill/scripts/check-comment-hygiene.sh" "$tmp_dir/bad.swift" >/dev/null 2>&1
    rc_bad=$?
    python3 "$tmp_dir/skill/scripts/check-comment-hygiene.sh" "$tmp_dir/clean.swift" >/dev/null 2>&1
    rc_clean=$?
    if [ "$rc_bad" -eq 0 ] || [ "$rc_clean" -ne 0 ]; then
      leg=0
    fi
  fi
fi
if [ "$leg" -eq 1 ]; then
  say OK "Skilled origin/main comment-hygiene checker flags a forbidden id in a Swift comment and passes a clean Swift fixture"
else
  say FAIL "Skilled origin/main comment-hygiene checker failed the bad or clean Swift fixture proof"
fi

skill_md=""
version=""
if skill_md="$(git -C "$SKILLED" show "origin/main:$QUALITY/SKILL.md" 2>/dev/null)" \
  && version="$(printf '%s\n' "$skill_md" | awk '/^version:[[:space:]]*/{print $2; exit}')" \
  && [ "$version" = "1.13.22.0" ] \
  && git -C "$SKILLED" show "origin/main:$QUALITY/changelog/v$version.md" 2>/dev/null | grep -qi 'swift'; then
  say OK "Skilled origin/main sk-code-quality is bumped to 1.13.22.0 with a Swift changelog entry"
else
  say FAIL "Skilled origin/main sk-code-quality lacks the 1.13.22.0 patch bump or its Swift changelog entry"
fi

shared_status=""
if shared_status="$(git -C "$SKILLED" status --porcelain -- "$QUALITY" 2>/dev/null)" \
  && [ -z "$shared_status" ]; then
  say OK "shared Skilled checkout has no uncommitted changes under sk-code-quality"
else
  say FAIL "shared Skilled checkout has uncommitted changes under sk-code-quality"
fi

summary="$(git show "$LANDED:$PACKET/implementation-summary.md" 2>/dev/null || true)"
if [ -n "$summary" ] \
  && printf '%s\n' "$summary" | grep -qi 'swift' \
  && printf '%s\n' "$summary" | grep -Fq 'comment-syntax.json' \
  && { printf '%s\n' "$summary" | grep -Fq 'surface-map.yaml' || printf '%s\n' "$summary" | grep -Fq 'code_globs' || printf '%s\n' "$summary" | grep -Fq '**/*.swift'; }; then
  say OK "landed implementation summary records the Swift comment-syntax map and alignment surface-map work"
else
  say FAIL "landed implementation summary does not record Swift coverage of the comment-syntax map and alignment surface map"
fi

exit "$fail"
