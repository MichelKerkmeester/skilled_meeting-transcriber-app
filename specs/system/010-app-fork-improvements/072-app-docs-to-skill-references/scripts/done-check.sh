#!/usr/bin/env bash
# Item check: the app docs exist as routed skill references and the repository
# records that outcome. Every content leg reads the landed commit, never the
# working tree, and every log carries a head line tied to that commit so an
# invented or reused log cannot pass. Each leg reads git objects, files or the
# evidence logs the work writes, so the whole check finishes inside a minute.
set -uo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)" || {
  echo "FAIL cannot resolve script directory"
  exit 1
}
packet="$(cd "$script_dir/.." && pwd)" || {
  echo "FAIL cannot resolve packet directory"
  exit 1
}

root="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "FAIL not inside a git repository"
  exit 1
}
cd "$root" || {
  echo "FAIL cannot enter repository root"
  exit 1
}

packet_rel="$(git -C "$packet" rev-parse --show-prefix 2>/dev/null || true)"
packet_rel="${packet_rel%/}"
scratch="$packet/scratch"
inv_rel="$packet_rel/inventory.md"
spec_rel="$packet_rel/spec.md"
BASE="f7f3560"
BASELINE_PACKAGE_FINDINGS=92
BASELINE_VIOLATIONS=0
fail=0

# The app layout is flattened before this work: packages and every other app
# folder sit directly under app/, never under an old native path.
APP="app"
PKG="app"
SOURCE_TEST_PATHS=(
  "$APP/muesli-native/sources"
  "$APP/muesli-native/tests"
  "$APP/muesli-native/Package.swift"
  "$APP/ai-elements-swift/sources"
  "$APP/ai-elements-swift/tests"
  "$APP/ai-elements-swift/Package.swift"
  "$APP/cotypist-input-method"
  "$APP/muesli-xcode"
  "$APP/scripts"
)
WORKTREE_PATHS=("${SOURCE_TEST_PATHS[@]}" "$APP/fork")

report() {
  if [ "$1" -eq 1 ]; then
    echo "OK $2"
  else
    echo "FAIL $2"
    fail=1
  fi
}

git_blob() {
  git show "$LANDED:$1" 2>/dev/null
}

# A log is only evidence for this change when its head line names a commit
# equal to the landed one or an ancestor with no change in between on this
# item's own changed paths, so a log from an earlier state cannot pass.
log_head_ok() {
  local log="$1" token sha tokens
  [ -n "$LANDED" ] || return 1
  [ -s "$log" ] || return 1
  [ "${#OWN_PATHS[@]}" -gt 0 ] || return 1
  tokens="$(grep -oE '(^|[[:space:]])head=[^[:space:]]+' "$log" 2>/dev/null | sed -E 's/^[[:space:]]+//' || true)"
  [ -n "$tokens" ] || return 1
  while IFS= read -r token; do
    [ -n "$token" ] || continue
    printf '%s\n' "$token" | grep -Eq '^head=[0-9a-f]{40}$' || return 1
    sha="${token#head=}"
    if [ "$sha" = "$LANDED" ]; then
      continue
    fi
    git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
    git diff --quiet "$sha" "$LANDED" -- "${OWN_PATHS[@]}" 2>/dev/null || return 1
  done <<< "$tokens"
  return 0
}

# Line and vocabulary retention proves a destination is the source note rather
# than a frontmatter stub; the mapping name is the provenance tie the spec keeps.
retention_py="$(cat <<'PY'
import collections
import os
import re
import sys

src = os.environ.get("SRC_BLOB", "")
dst = os.environ.get("DST_BLOB", "")
name = os.environ.get("SRC_NAME", "")

lines = dst.splitlines()
body = lines
if lines and lines[0].strip() == "---":
    for idx in range(1, len(lines)):
        if lines[idx].strip() == "---":
            body = lines[idx + 1:]
            break

src_nb = [line.strip() for line in src.splitlines() if line.strip()]
dst_nb = [line.strip() for line in body if line.strip()]
src_count = len(src_nb)
dst_count = len(dst_nb)
if src_count == 0 or dst_count == 0:
    sys.exit(1)

def norm(line):
    return " ".join(line.split())

src_lines = collections.Counter(norm(line) for line in src_nb)
dst_lines = collections.Counter(norm(line) for line in dst_nb)
matched = sum((src_lines & dst_lines).values())

src_words = collections.Counter(re.findall(r"[a-z0-9]+", src.lower()))
dst_words = collections.Counter(re.findall(r"[a-z0-9]+", " ".join(body).lower()))
word_total = sum(src_words.values())
word_cover = (sum((src_words & dst_words).values()) / word_total) if word_total else 0.0

mapping = False
if name:
    stem = name[:-3] if name.endswith(".md") else name
    mapping = name in dst or (bool(stem) and stem in dst)
th80 = (4 * src_count + 4) // 5
th50 = (src_count + 1) // 2
if matched >= th80:
    sys.exit(0)
if dst_count >= th80 and word_cover >= 0.25:
    sys.exit(0)
if mapping and dst_count >= th50 and word_cover >= 0.30:
    sys.exit(0)
sys.exit(1)
PY
)"

# Relative markdown links are resolved to repo-relative paths so git can test
# their existence in the landed tree; external URLs, anchors and code samples
# are not links.
link_py="$(cat <<'PY'
import os
import posixpath
import re
import sys
import urllib.parse

text = sys.stdin.read()
text = re.sub(r'```.*?```', '\n', text, flags=re.S)
text = re.sub(r'~~~.*?~~~', '\n', text, flags=re.S)
text = re.sub(r'`[^`\n]*`', ' ', text)
base = posixpath.dirname(os.environ.get("DEST_PATH", ""))

refs = []
for m in re.finditer(r'!?\[[^\]]*\]\(\s*([^)\s]+)(?:\s+"[^"]*")?\s*\)', text):
    refs.append(m.group(1))
for m in re.finditer(r'^\s*\[[^\]]+\]:\s+(\S+)', text, flags=re.M):
    refs.append(m.group(1))

for raw in refs:
    if not raw or raw.startswith('#'):
        continue
    if raw.startswith('//') or re.match(r'^[A-Za-z][A-Za-z0-9+.-]*:', raw):
        continue
    if any(ch in raw for ch in '<>{}*$'):
        continue
    target = raw.split('#', 1)[0].split('?', 1)[0].strip()
    if not target:
        continue
    try:
        target = urllib.parse.unquote(target)
    except Exception:
        pass
    if not target:
        continue
    if target.startswith('/'):
        path = posixpath.normpath(target.lstrip('/'))
    else:
        path = posixpath.normpath(posixpath.join(base, target))
    if path in ('', '.') or path == '..' or path.startswith('../') or path.startswith('/'):
        print('UNRESOLVED ' + raw)
    else:
        print(path)
PY
)"

# Render warnings start with render_; any one of them is a new finding past
# the zero-warning baseline.
render_check_py="$(cat <<'PY'
import json
import sys

try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(1)
if data.get("valid") is not True:
    sys.exit(1)
render_warnings = 0
for warning in data.get("warnings", []) or []:
    kind = warning.get("type", "") if isinstance(warning, dict) else str(warning)
    if str(kind).startswith("render_"):
        render_warnings += 1
if render_warnings > 0:
    sys.exit(1)
PY
)"

pkg_check_py="$(cat <<'PY'
import json
import sys

try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(1)
if data.get("valid") is not True:
    sys.exit(1)
limit = int(sys.argv[1])
warnings = data.get("warnings") or []
sys.exit(0 if len(warnings) <= limit else 1)
PY
)"

LANDED="$(git log origin/main --format=%H --grep="^Spec: ${packet_rel#specs/}\$" -n 1 2>/dev/null || true)"

# The previous loop item's landing commit bounds this item's own changed paths
# on origin/main; when it is absent the landed commit's parent is the bound.
PREV=""
if [ -n "$LANDED" ]; then
  PREV="$(git log origin/main --format=%H --grep='^Spec: system/010-app-fork-improvements/081-public-readme-and-docs-marketing$' -n 1 2>/dev/null || true)"
  if [ -z "$PREV" ] || ! git rev-parse --verify "${PREV}^{commit}" >/dev/null 2>&1; then
    PREV="$(git rev-parse --verify "${LANDED}^" 2>/dev/null || true)"
  fi
fi
OWN_PATHS=()
if [ -n "$PREV" ] && [ -n "$LANDED" ]; then
  while IFS= read -r own_path; do
    [ -n "$own_path" ] && OWN_PATHS+=("$own_path")
  done < <(git diff --name-only "$PREV" "$LANDED" 2>/dev/null || true)
fi
OWN_PATHS+=(
  "scripts/fork.sh"
  "references"
  "assets"
  "SKILL.md"
  "ROUTER.md"
  "README.md"
  "AGENTS.md"
  "USER-GUIDE.md"
  "changelog"
  "$APP/docs"
  "$APP/README.md"
  "$APP/ARCHITECTURE.md"
  "$APP/CONTRIBUTING.md"
  "$APP/AGENTS.md"
  "$APP/database-schema.md"
  "$APP/feature-catalog"
  "$APP/manual-testing-playbook"
  "$APP/changelog"
  "$APP/fork"
  "$APP/scripts"
  "$APP/muesli-native"
  "$APP/REVIEW.md"
)

# Layout leg: the flattened app tree must exist at the landed commit before any
# app path can mean what this check expects; the working tree is not evidence.
layout_ok=0
if [ -n "$LANDED" ] && git cat-file -e "$LANDED:$APP/muesli-native/Package.swift" 2>/dev/null; then
  layout_ok=1
fi
if [ "$layout_ok" -eq 1 ]; then
  echo "OK layout is flattened under app/"
else
  echo "FAIL layout is not flattened yet under app/"
  fail=1
fi

# Landed commit leg: every content leg below resolves blobs from this commit.
leg=1
if [ -z "$LANDED" ]; then
  leg=0
fi
if [ "$leg" -eq 1 ]; then
  report 1 "landed commit ${LANDED:0:7} on origin/main"
else
  report 0 "no landed commit on origin/main carries this packet's Spec trailer"
  exit 1
fi

# Working tree leg: no uncommitted code or test edit may sit beside the landed tree.
leg=1
if ! git diff --quiet origin/main -- "${WORKTREE_PATHS[@]}" 2>/dev/null; then
  leg=0
fi
untracked="$(git ls-files --others --exclude-standard -- "${WORKTREE_PATHS[@]}" 2>/dev/null || true)"
if [ -n "$untracked" ]; then
  leg=0
fi
report "$leg" "working tree matches origin/main on the packet's app code and test paths"

# Checkers run against an archive of the landed commit, never the working tree,
# so local or scratch files cannot change what they read.
extract_tmp=""
extract_root=""
extract_ok=0
render_live_ok=0
cleanup_extract() {
  if [ -n "$extract_tmp" ] && [ -d "$extract_tmp" ]; then
    rm -rf "$extract_tmp"
  fi
}
trap cleanup_extract EXIT

if [ -n "$LANDED" ]; then
  extract_tmp="$(mktemp -d "${TMPDIR:-/tmp}/q072-landed.XXXXXX" 2>/dev/null || true)"
  if [ -n "$extract_tmp" ]; then
    extract_root="$extract_tmp/sk-muesli-meetings"
    mkdir -p "$extract_root" 2>/dev/null || true
    if [ -d "$extract_root" ] && git archive "$LANDED" 2>/dev/null | tar -x -C "$extract_root" 2>/dev/null; then
      extract_ok=1
      rm -rf "$extract_root/specs" "$extract_root/.worktrees" 2>/dev/null || true
      rm -f "$extract_root/local-settings.json" "$extract_root/config.json" 2>/dev/null || true
      validate_script=".skilled/skills/sk-doc/shared/scripts/validate_document.py"
      if [ -f "$validate_script" ]; then
        render_live_ok=1
        render_files=0
        while IFS= read -r rel; do
          [ -n "$rel" ] || continue
          case "$rel" in
            references/app/*.md) ;;
            *) continue ;;
          esac
          render_files=$((render_files + 1))
          f="$extract_root/$rel"
          if [ ! -f "$f" ]; then
            render_live_ok=0
            continue
          fi
          vout="$(PYTHONDONTWRITEBYTECODE=1 python3 "$validate_script" "$f" --json 2>/dev/null)" || {
            render_live_ok=0
            continue
          }
          if ! printf '%s\n' "$vout" | python3 -c "$render_check_py" >/dev/null 2>&1; then
            render_live_ok=0
          fi
        done <<< "$(git ls-tree -r --name-only "$LANDED" -- references/app 2>/dev/null || true)"
        [ "$render_files" -eq 9 ] || render_live_ok=0
      fi
    fi
  fi
fi

spec_text="$(git_blob "$spec_rel")"
inv_text="$(git_blob "$inv_rel")"

# Leg 1: inventory totals and the item mapping describe the same survey.
leg=1
if [ -n "$inv_text" ] && [ -n "$spec_text" ]; then
  grep -Eq '^\| \*\*Rewrite scope\*\* \| \*\*695\*\* \|' <<< "$inv_text" || leg=0
  grep -Eq '^\| \*\*Total\*\* \| \| \| \*\*704\*\* \|' <<< "$inv_text" || leg=0
  grep -Eq 'Vendored or third-party trees \| 8 \|' <<< "$inv_text" || leg=0
  grep -Eq 'remaining docs keep.*\| 1 \|' <<< "$inv_text" || leg=0
  grep -q '21 plus 7 plus 46 plus 21 plus 544 plus 38 plus 27 is 704' <<< "$inv_text" || leg=0
  map_counts="$(printf '%s\n' "$spec_text" | awk '
    /^### Item Mapping/ { f=1; next }
    /^<!-- \/ANCHOR:scope -->/ { f=0 }
    f && /^\| `/ {
      n=split($0, a, "|")
      v=a[3]
      gsub(/^[ \t]+|[ \t]+$/, "", v)
      total++
      c[v]++
    }
    END { printf "%d %d %d %d %d", total+0, c["Reference"]+0, c["Asset"]+0, c["Keep"]+0, c["Delete"]+0 }
  ' 2>/dev/null)"
  [ "$map_counts" = "58 8 0 2 48" ] || leg=0
else
  leg=0
fi
report "$leg" "inventory and mapping totals (704 tracked, 695 rewrite, 58 rows: 8/0/2/48)"

# Leg 2: nine files under references/app, eight shaped references, an index
# that lists them, and a clean bound render log for the new and conformed files.
leg=1
ref_dir="references/app"
ref_list="$(git ls-tree -r --name-only "$LANDED" -- "$ref_dir" 2>/dev/null | LC_ALL=C sort || true)"
ref_count="$(printf '%s\n' "$ref_list" | grep -c . || true)"
if [ "$ref_count" = "9" ]; then
  if printf '%s\n' "$ref_list" | grep -qvE '^references/app/[A-Za-z0-9._-]+\.md$'; then
    leg=0
  fi
  ref_readme="$(git_blob "$ref_dir/README.md")"
  if [ -n "$ref_readme" ]; then
    nrefs=0
    while IFS= read -r rel; do
      [ -n "$rel" ] || continue
      b="${rel##*/}"
      [ "$b" = "README.md" ] && continue
      nrefs=$((nrefs + 1))
      printf '%s\n' "$b" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*\.md$' || leg=0
      content="$(git_blob "$rel")"
      [ -n "$content" ] || { leg=0; continue; }
      fm="$(printf '%s\n' "$content" | awk 'NR==1 { if ($0 != "---") exit; next } $0 == "---" { exit } { print }')"
      printf '%s\n' "$fm" | grep -q '^title: .\+' || leg=0
      printf '%s\n' "$fm" | grep -q '^description: .\+' || leg=0
      printf '%s\n' "$fm" | grep -q '^trigger_phrases:' || leg=0
      printf '%s\n' "$fm" | grep -q '^importance_tier:' || leg=0
      printf '%s\n' "$fm" | grep -q '^contextType:' || leg=0
      printf '%s\n' "$fm" | grep -Eq '^version: [0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' || leg=0
      printf '%s\n' "$ref_readme" | grep -qF "$b" || leg=0
    done <<< "$ref_list"
    [ "$nrefs" = "8" ] || leg=0
  else
    leg=0
  fi
  render="$scratch/render.log"
  if [ -s "$render" ] && log_head_ok "$render" && [ "$render_live_ok" -eq 1 ]; then
    :
  else
    leg=0
  fi
else
  leg=0
fi
report "$leg" "references/app holds eight formatted references, an index and clean render validation at the landed commit"

# Destination leg: each moved note keeps the source note's body and its relative
# links resolve in the landed tree, so a frontmatter stub or broken link fails.
leg=1
pairs="$(printf '%s\n' "$spec_text" | awk '
  /^### Item Mapping/ { f=1; next }
  /^<!-- \/ANCHOR:scope -->/ { f=0 }
  f && /^\| `/ {
    n=split($0, a, "|")
    v=a[3]; src=a[2]; tgt=a[4]
    gsub(/^[ \t]+|[ \t]+$/, "", v)
    gsub(/^[ \t]+|[ \t]+$/, "", src)
    gsub(/^[ \t]+|[ \t]+$/, "", tgt)
    gsub(/^`|`$/, "", src)
    gsub(/^`|`$/, "", tgt)
    if (v == "Reference") print src "\t" tgt
  }
' 2>/dev/null)"
pair_count=0
while IFS= read -r line; do
  [ -n "$line" ] && pair_count=$((pair_count + 1))
done <<< "$pairs"
[ "$pair_count" = "8" ] || leg=0
while IFS=$'\t' read -r src tgt; do
  [ -n "$src" ] || continue
  src_rel="muesli-app/docs/$src"
  if ! git cat-file -e "$BASE:$src_rel" 2>/dev/null; then
    leg=0
    continue
  fi
  if ! git cat-file -e "$LANDED:$tgt" 2>/dev/null; then
    leg=0
    continue
  fi
  src_text="$(git show "$BASE:$src_rel" 2>/dev/null || true)"
  dst_text="$(git_blob "$tgt")"
  if ! SRC_BLOB="$src_text" DST_BLOB="$dst_text" SRC_NAME="$src" python3 -c "$retention_py" 2>/dev/null; then
    leg=0
  fi
done <<< "$pairs"

while IFS= read -r rel; do
  [ -n "$rel" ] || continue
  dst_text="$(git_blob "$rel")"
  if [ -z "$dst_text" ]; then
    leg=0
    continue
  fi
  targets="$(printf '%s\n' "$dst_text" | DEST_PATH="$rel" python3 -c "$link_py" 2>/dev/null || true)"
  while IFS= read -r target; do
    [ -n "$target" ] || continue
    case "$target" in
      "UNRESOLVED "*) leg=0 ;;
      *) git cat-file -e "$LANDED:$target" 2>/dev/null || leg=0 ;;
    esac
  done <<< "$targets"
done <<< "$ref_list"
report "$leg" "moved references keep their source body and every relative link resolves at the landed commit"

# Leg 3: the router maps app questions to the index, a recap still maps to its
# own reference, and the skill routing block stays inside its size limits.
leg=1
router_text="$(git_blob ROUTER.md)"
skill_text="$(git_blob SKILL.md)"
if [ -n "$router_text" ] && [ -n "$skill_text" ]; then
  app_intent="$(printf '%s\n' "$router_text" | grep -E '^[[:space:]]*"APP"[[:space:]]*:[[:space:]]*\{' | head -1 || true)"
  [ -n "$app_intent" ] || leg=0
  printf '%s\n' "$app_intent" | grep -Eqi 'keychain|api key|api keys' || leg=0
  if printf '%s\n' "$app_intent" | grep -Eqi 'recap'; then leg=0; fi
  printf '%s\n' "$router_text" | grep -Eq '^[[:space:]]*"APP"[[:space:]]*:[[:space:]]*\["references/app/README\.md"\]' || leg=0
  printf '%s\n' "$router_text" | grep -Eq '^- \*\*`APP`\*\*:' || leg=0
  recap_intent="$(printf '%s\n' "$router_text" | grep -E '^[[:space:]]*"RECAP"[[:space:]]*:[[:space:]]*\{' | head -1 || true)"
  printf '%s\n' "$recap_intent" | grep -q 'daily recap' || leg=0
  printf '%s\n' "$router_text" | grep -Eq '^[[:space:]]*"RECAP"[[:space:]]*:[[:space:]]*\["references/recaps-and-actions\.md"\]' || leg=0
  printf '%s\n' "$router_text" | grep -Eq '^[[:space:]]*("DEFAULT_RESOURCE"[[:space:]]*:|DEFAULT_RESOURCE[[:space:]]*=)[[:space:]]*"references/system-map\.md"' || leg=0
  other_app="$(printf '%s\n' "$router_text" | grep -E '^[[:space:]]*"(STATUS|RECAP|ACTIONS|FILING|NOTES_TEMPLATES|DATABASE|IMPROVE|RESUMMARIZE|CLI|HISTORY)"[[:space:]]*:[[:space:]]*\[.*references/app' || true)"
  [ -z "$other_app" ] || leg=0
  smart="$(printf '%s\n' "$skill_text" | awk '/^## 2\. SMART ROUTING/{f=1;next} /^## /{if(f) exit} f{print}')"
  smart_lines="$(printf '%s\n' "$smart" | awk 'NF{n++} END{print n+0}')"
  smart_words="$(printf '%s\n' "$smart" | awk '{w+=NF} END{print w+0}')"
  [ "$smart_lines" -gt 0 ] && [ "$smart_lines" -le 12 ] || leg=0
  [ "$smart_words" -le 180 ] || leg=0
  printf '%s\n' "$smart" | grep -q 'references/app/README\.md' || leg=0
else
  leg=0
fi
report "$leg" "ROUTER loads references/app/README.md for app questions only and SMART ROUTING stays within limits"

# Leg 4: app/docs keeps only the two untouched files, the deleted paths are
# gone from the landed tree, and the retargeted links resolve.
leg=1
if git cat-file -e "$LANDED:$APP/docs" 2>/dev/null; then
  tracked_docs="$(git ls-tree -r --name-only "$LANDED" -- "$APP/docs" 2>/dev/null | LC_ALL=C sort || true)"
  expected_docs="$(printf '%s\n' "$APP/docs/dictation-recovery-dev-testing.md" "$APP/docs/models/cleanup-models.json" | LC_ALL=C sort)"
  [ "$tracked_docs" = "$expected_docs" ] || leg=0
  for keep in "$APP/docs/dictation-recovery-dev-testing.md" "$APP/docs/models/cleanup-models.json"; do
    git cat-file -e "$LANDED:$keep" 2>/dev/null || leg=0
  done
  if git rev-parse --verify "$LANDED^" >/dev/null 2>&1; then
    git diff --quiet "$LANDED^" "$LANDED" -- \
      "$APP/docs/dictation-recovery-dev-testing.md" \
      "$APP/docs/models/cleanup-models.json" 2>/dev/null || leg=0
  else
    leg=0
  fi
  del_count=0
  while IFS= read -r src; do
    [ -n "$src" ] || continue
    del_count=$((del_count + 1))
    if git cat-file -e "$LANDED:$APP/docs/$src" 2>/dev/null; then
      leg=0
    fi
  done < <(printf '%s\n' "$spec_text" | awk '
    /^### Item Mapping/ { f=1; next }
    /^<!-- \/ANCHOR:scope -->/ { f=0 }
    f && /^\| `/ {
      n=split($0, a, "|")
      v=a[3]; src=a[2]
      gsub(/^[ \t]+|[ \t]+$/, "", v)
      gsub(/^[ \t]+|[ \t]+$/, "", src)
      gsub(/^`|`$/, "", src)
      if (v == "Delete") print src
    }
  ' 2>/dev/null)
  [ "$del_count" = "48" ] || leg=0
  db_text="$(git_blob "$APP/database-schema.md")"
  readme_text="$(git_blob "$APP/README.md")"
  arch_text="$(git_blob "$APP/ARCHITECTURE.md")"
  agents_text="$(git_blob "$APP/AGENTS.md")"
  grep -qF '(../references/app/credential-storage.md' <<< "$db_text" || leg=0
  grep -qF '(../references/app/medasr.md' <<< "$db_text" || leg=0
  grep -qF '(../references/app/meeting-chat-architecture.md' <<< "$db_text" || leg=0
  if grep -qF '(docs/visual-memory.md' <<< "$db_text"; then leg=0; fi
  grep -qF '(../references/app/meeting-screen-recording.md' <<< "$readme_text" || leg=0
  grep -qF '(../references/app/medasr.md' <<< "$readme_text" || leg=0
  if grep -qF '(docs/feedback-capture.md' <<< "$readme_text"; then leg=0; fi
  if grep -qF '(docs/visual-memory.md' <<< "$readme_text"; then leg=0; fi
  if grep -qF '(docs/meeting-chat-architecture.md' <<< "$arch_text"; then leg=0; fi
  if grep -qF '(docs/meeting-chat-architecture.md' <<< "$agents_text"; then leg=0; fi
  chat_text="$(git_blob "references/app/meeting-chat-architecture.md")"
  if [ -n "$chat_text" ]; then
    grep -qF "](../../$APP/database-schema.md" <<< "$chat_text" || leg=0
    if grep -qF '](../database-schema.md' <<< "$chat_text"; then leg=0; fi
  else
    leg=0
  fi
else
  leg=0
fi
report "$leg" "app/docs keeps the two byte-identical files, the 48 deletions are absent and the links resolve"

# Leg 5: fork tooling is untouched and the landing paths exist in the landed tree.
leg=1
if git cat-file -e "$LANDED:$APP/fork" 2>/dev/null; then
  if git rev-parse --verify "$LANDED^" >/dev/null 2>&1; then
    changed_fork="$(git diff --name-only "$LANDED^" "$LANDED" -- "$APP/fork" 2>/dev/null)" || leg=0
    if [ -n "${changed_fork:-}" ]; then
      while IFS= read -r changed; do
        [ -n "$changed" ] || continue
        case "$changed" in
          *.md) ;;
          *) leg=0 ;;
        esac
      done <<< "$changed_fork"
    fi
  else
    leg=0
  fi
  upstream_text="$(git_blob "$APP/fork/UPSTREAM.json")"
  if [ -n "$upstream_text" ] && grep -q '"remove"' <<< "$upstream_text"; then
    leg=0
  fi
else
  leg=0
fi
for p in SKILL.md ROUTER.md references/README.md references/system-map.md README.md \
  "$APP/README.md" "$APP/ARCHITECTURE.md" "$APP/CONTRIBUTING.md" "$APP/database-schema.md" "$APP/AGENTS.md"; do
  git cat-file -e "$LANDED:$p" 2>/dev/null || leg=0
done
report "$leg" "fork tooling is unchanged and the landing paths exist"

# Leg 6: the package, checker, changelog and render checks run against the
# landed extract and hold the recorded baselines; the recorded logs must also
# carry a head line bound to the landed commit.
leg=1
pkg="$scratch/package-check.log"
checkers="$scratch/checkers.log"
render="$scratch/render.log"
render1e="$scratch/render-1e.log"
if [ -s "$pkg" ] && [ -s "$checkers" ] && [ -s "$render" ] && [ -s "$render1e" ] \
  && log_head_ok "$pkg" && log_head_ok "$checkers" \
  && log_head_ok "$render" && log_head_ok "$render1e"; then
  :
else
  leg=0
fi
if [ "$render_live_ok" -eq 1 ]; then
  :
else
  leg=0
fi

pkg_script=".skilled/skills/sk-doc/sk-create-skill/scripts/package_skill.py"
if [ "$extract_ok" -eq 1 ] && [ -f "$pkg_script" ]; then
  pkg_out="$(PYTHONDONTWRITEBYTECODE=1 python3 "$pkg_script" "$extract_root" --check --json 2>/dev/null)"
  pkg_rc=$?
  if [ "$pkg_rc" -ne 0 ] \
    || ! printf '%s\n' "$pkg_out" | python3 -c "$pkg_check_py" "$BASELINE_PACKAGE_FINDINGS" >/dev/null 2>&1; then
    leg=0
  fi
else
  leg=0
fi

shape_script=".skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py"
shape_files=()
if [ "$extract_ok" -eq 1 ]; then
  while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    case "$rel" in
      changelog/*.md) ;;
      *) continue ;;
    esac
    f="$extract_root/$rel"
    if [ -f "$f" ]; then
      shape_files+=("$f")
    else
      leg=0
    fi
  done <<< "$(git ls-tree -r --name-only "$LANDED" -- changelog 2>/dev/null || true)"
fi
if [ "${#shape_files[@]}" -gt 0 ] && [ -f "$shape_script" ]; then
  shape_out="$(PYTHONDONTWRITEBYTECODE=1 python3 "$shape_script" "${shape_files[@]}" 2>/dev/null)"
  shape_rc=$?
  pass_count="$(printf '%s\n' "$shape_out" | grep -c '^PASS ' || true)"
  fail_count="$(printf '%s\n' "$shape_out" | grep -Eo 'fail=[0-9]+' | tail -n 1 | cut -d= -f2 || true)"
  [ "$shape_rc" -eq 0 ] || leg=0
  [ -n "$fail_count" ] && [ "$fail_count" -le "$BASELINE_VIOLATIONS" ] || leg=0
  [ "$pass_count" -eq "${#shape_files[@]}" ] || leg=0
  if printf '%s\n' "$shape_out" | grep -q '^FAIL '; then leg=0; fi
else
  leg=0
fi

if [ "$extract_ok" -eq 1 ] && [ -d "$extract_root/$APP" ]; then
  land_app="$extract_root/$APP"
  cat_script="$land_app/fork/conversion/check_catalog_anchors.py"
  play_script="$land_app/fork/conversion/check_playbook_scenarios.py"
  conv_script="$land_app/fork/conversion/convention_check.py"
  if [ -f "$cat_script" ] && [ -f "$play_script" ] && [ -f "$conv_script" ]; then
    cat_out="$(PYTHONDONTWRITEBYTECODE=1 python3 -I -B "$cat_script" --catalog "$land_app/feature-catalog" --root "$land_app" 2>/dev/null || true)"
    cat_line="$(printf '%s\n' "$cat_out" | grep -Eo 'entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+' | tail -n 1 || true)"
    cat_v="${cat_line##*violations=}"
    play_out="$(PYTHONDONTWRITEBYTECODE=1 python3 -I -B "$play_script" --playbook "$land_app/manual-testing-playbook" --catalog "$land_app/feature-catalog" 2>/dev/null || true)"
    play_line="$(printf '%s\n' "$play_out" | grep -Eo 'scenarios=[0-9]+ entries=[0-9]+ violations=[0-9]+' | tail -n 1 || true)"
    play_v="${play_line##*violations=}"
    conv_out="$(PYTHONDONTWRITEBYTECODE=1 python3 -I -B "$conv_script" "$land_app" 2>/dev/null || true)"
    conv_v="$(printf '%s\n' "$conv_out" | grep -Eo '^violations=[0-9]+' | tail -n 1 | cut -d= -f2 || true)"
    if [ -n "$cat_line" ] && [ -n "$cat_v" ] && [ "$cat_v" -le "$BASELINE_VIOLATIONS" ] \
      && [ -n "$play_line" ] && [ -n "$play_v" ] && [ "$play_v" -le "$BASELINE_VIOLATIONS" ] \
      && [ -n "$conv_v" ] && [ "$conv_v" -le "$BASELINE_VIOLATIONS" ]; then
      :
    else
      leg=0
    fi
  else
    leg=0
  fi
else
  leg=0
fi
report "$leg" "package, checker, changelog and render validation pass at the landed commit and the logs are bound to it"

# Leg 7: the templated documents hold their numbered section shapes and the
# keep rows name the loader or path that holds each file in place.
leg=1
arch_text="$(git_blob "$APP/ARCHITECTURE.md")"
if [ -n "$arch_text" ]; then
  expected_arch="$(printf '%s\n' \
    '## 1. OVERVIEW' \
    '## 2. PACKAGE TOPOLOGY' \
    '## 3. CANONICAL FLOWS' \
    '## 4. RUNTIME SUBSYSTEMS' \
    '## 5. HOOK AND PLUGIN INTEGRATION' \
    '## 6. ENFORCEMENT AND VERIFICATION' \
    '## 7. DECISION RECORDS' \
    '## 8. RELATED')"
  actual_arch="$(printf '%s\n' "$arch_text" | grep '^## ' || true)"
  [ "$actual_arch" = "$expected_arch" ] || leg=0
else
  leg=0
fi
for page in README.md "$APP/README.md"; do
  page_text="$(git_blob "$page")"
  if [ -n "$page_text" ]; then
    printf '%s\n' "$page_text" | awk '
      /^## / {
        h2++
        if ($0 !~ /^## [1-9][0-9]*\. [A-Z]/) bad=1
        n=substr($0,4)+0
        if (n != h2) bad=1
      }
      END { exit(bad || h2 < 4) }
    ' || leg=0
  else
    leg=0
  fi
done
contrib_text="$(git_blob "$APP/CONTRIBUTING.md")"
if [ -n "$contrib_text" ]; then
  expected_contrib="$(printf '%s\n' \
    '## 1. OVERVIEW' \
    '## 2. DEVELOPMENT SETUP' \
    '## 3. CODE STYLE' \
    '## 4. COMMIT MESSAGES' \
    '## 5. PULL REQUESTS' \
    '## 6. WHAT TO CONTRIBUTE' \
    '## 7. QUESTIONS AND SECURITY' \
    '## 8. LICENSE')"
  actual_contrib="$(printf '%s\n' "$contrib_text" | grep '^## ' || true)"
  [ "$actual_contrib" = "$expected_contrib" ] || leg=0
else
  leg=0
fi
code_readmes=()
while IFS= read -r p; do
  [ -n "$p" ] && code_readmes+=("$p")
done < <({
  printf '%s\n' \
    .github/workflows/README.md \
    scripts/README.md \
    "$APP/scripts/README.md" \
    "$APP/scripts/fixtures/README.md" \
    "$APP/scripts/indic_mel_parity/README.md" \
    "$APP/fork/README.md" \
    "$APP/fork/conversion/README.md"
  git ls-tree -r --name-only "$LANDED" -- "$PKG/muesli-native" 2>/dev/null | grep -E '/README\.md$' || true
} | sort -u)
[ "${#code_readmes[@]}" -eq 23 ] || leg=0
if [ "${#code_readmes[@]}" -gt 0 ]; then
  for p in "${code_readmes[@]}"; do
    content="$(git_blob "$p")"
    if [ -n "$content" ]; then
      printf '%s\n' "$content" | awk '
        /^## / {
          h2++
          if ($0 !~ /^## [1-9]\. [A-Z]/) bad=1
          n=substr($0,4)+0
          if (n != h2) bad=1
        }
        END { exit(bad || h2 == 0 || h2 > 9) }
      ' || leg=0
    else
      leg=0
    fi
  done
fi
if [ -n "$inv_text" ]; then
  grep -Eq '`AGENTS\.md`.*runtime loads' <<< "$inv_text" || leg=0
  grep -q 'PULL_REQUEST_TEMPLATE\.md' <<< "$inv_text" || leg=0
  git cat-file -e "$LANDED:.github/PULL_REQUEST_TEMPLATE.md" 2>/dev/null || leg=0
  grep -q 'resources/skills/\*/SKILL\.md' <<< "$inv_text" || leg=0
  skill_count="$(git ls-tree -r --name-only "$LANDED" -- "$PKG/muesli-native" 2>/dev/null | grep -Ec '/resources/skills/[^/]+/SKILL\.md$' || true)"
  [ "$skill_count" = "5" ] || leg=0
  grep -q 'design-system/styles/mapping\.md' <<< "$inv_text" || leg=0
  git cat-file -e "$LANDED:$APP/design-system/styles/mapping.md" 2>/dev/null || leg=0
else
  leg=0
fi
report "$leg" "templated section shapes and keep rows name their loader or path"

exit "$fail"
