#!/usr/bin/env bash
# Outcome check for the prerelease version renumber: proves the changelog line,
# skill anchor, index links, history record, app changelog and bundle version,
# document shape and recorded build and gate evidence are true at the landed
# commit. Landing, strict validation, mirroring and alignment citation belong to
# the shared landing check and are not repeated here.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "FAIL not inside a git repository"
  exit 1
}
cd "$root" || exit 1

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
pkt="$(cd "$script_dir" && git rev-parse --show-prefix 2>/dev/null || true)"
pkt="${pkt%/}"
pkt="${pkt%/scripts}"

BASE_COMMIT="f7f3560"

fail=0
say() {
  if [ "$1" = "OK" ]; then
    echo "OK $2"
  else
    echo "FAIL $2"
    fail=1
  fi
}

# Resolve the newest commit on origin/main carrying this work's Spec trailer so
# every code leg reads landed content rather than a working tree that could
# carry uncommitted edits.
LANDED="$(git log origin/main --format=%H --max-count=1 "$BASE_COMMIT..origin/main" \
  --grep="^Spec: system/010-app-fork-improvements/073-prerelease-version-renumber\$" 2>/dev/null)"
if [ -n "$LANDED" ] && grep -Eq '^[0-9a-f]{40}$' <<< "$LANDED"; then
  say OK "landed commit ${LANDED:0:7} on origin/main carries this work's Spec trailer"
else
  say FAIL "no commit after $BASE_COMMIT on origin/main carries this work's Spec trailer"
  exit 1
fi

# The pre-renumber tree is the parent of the earliest landed commit carrying
# this work's trailer that already holds v0 changelog entries, so entries
# other packets added between the loop base and this landing stay in the
# mapping and the history diff covers only this packet's commits.
packet_commits="$(git log --reverse --format=%H "$BASE_COMMIT..origin/main" \
  --grep="^Spec: system/010-app-fork-improvements/073-prerelease-version-renumber\$" 2>/dev/null)"
RENUMBER_BASE="$BASE_COMMIT"
while IFS= read -r packet_commit; do
  [ -z "$packet_commit" ] && continue
  if git ls-tree --name-only "$packet_commit" changelog/ 2>/dev/null | grep -Eq '^changelog/v0\.'; then
    if git rev-parse -q --verify "$packet_commit^" >/dev/null 2>&1; then
      RENUMBER_BASE="$(git rev-parse "$packet_commit^")"
      break
    fi
  fi
done <<< "$packet_commits"

landed_exists() {
  git cat-file -e "$LANDED:$1" 2>/dev/null
}

landed_read() {
  landed_exists "$1" || return 1
  git show "$LANDED:$1" 2>/dev/null
}

# The flattened layout puts each package directly under app/, so refuse to
# check retired nested paths before the move has landed.
if [ -n "$(git ls-tree -d --name-only "$LANDED" app/muesli-native 2>/dev/null)" ]; then
  APP="app"
  PKG="app"
  say OK "layout is flattened under app/ at the landed commit"
else
  say FAIL "layout is not flattened yet: app/muesli-native is missing at the landed commit"
  exit 1
fi

# The pre-renumber tree at RENUMBER_BASE is the source of truth for the
# prerelease entries, so every version it holds is renumbered in order and
# none may be dropped.
base_versions="$(git ls-tree --name-only "$RENUMBER_BASE" changelog/ 2>/dev/null \
  | sed -n 's|^changelog/v\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)\.md$|\1|p' \
  | sort -t. -k1,1n -k2,2n -k3,3n -k4,4n)"
old_versions=()
new_versions=()
entry_index=0
while IFS= read -r base_ver; do
  [ -z "$base_ver" ] && continue
  old_versions+=("$base_ver")
  new_versions+=("0.1.${entry_index}.0")
  entry_index=$((entry_index + 1))
done <<< "$base_versions"
n_entries="$entry_index"
if [ "$n_entries" -gt 0 ]; then
  first_old="${old_versions[0]}"
  last_old="${old_versions[$((n_entries - 1))]}"
  first_new="${new_versions[0]}"
  last_new="${new_versions[$((n_entries - 1))]}"
else
  first_old=""
  last_old=""
  first_new=""
  last_new=""
fi

landed_changelog_list="$(git ls-tree --name-only "$LANDED" changelog/ 2>/dev/null \
  | sed -n 's|^changelog/||p' | LC_ALL=C sort)"

# Leg 1: the changelog folder holds every prerelease entry derived from the
# base tree, and each entry differs from its old version only in the title,
# both identity phrases and version key, leaving the body unchanged.
leg=1
[ "$n_entries" -gt 0 ] || leg=0
expected_list="$({ printf '%s\n' README.md; for nv in "${new_versions[@]}"; do printf 'v%s.md\n' "$nv"; done; } | LC_ALL=C sort)"
[ -n "$landed_changelog_list" ] && [ "$landed_changelog_list" = "$expected_list" ] || leg=0
if grep -Eq '^v1\.' <<< "$landed_changelog_list"; then leg=0; fi
i=0
while [ "$i" -lt "$n_entries" ]; do
  old="${old_versions[$i]}"
  new="${new_versions[$i]}"
  old_ref="changelog/v${old}.md"
  new_file="changelog/v${new}.md"
  new_re="${new//./\\.}"
  if ! landed_exists "$new_file" || ! git cat-file -e "$RENUMBER_BASE:$old_ref" 2>/dev/null; then
    leg=0
  elif ! git show "$RENUMBER_BASE:$old_ref" 2>/dev/null | cmp -s - <(git show "$LANDED:$new_file" 2>/dev/null | sed -E \
      -e "s|^title: \"sk-muesli-meetings v${new_re}\"\$|title: \"sk-muesli-meetings v${old}\"|" \
      -e "s|^  - \"sk-muesli-meetings v${new_re}\"\$|  - \"sk-muesli-meetings v${old}\"|" \
      -e "s|^  - \"sk-muesli-meetings ${new_re}\"\$|  - \"sk-muesli-meetings ${old}\"|" \
      -e "s|^version: ${new_re}\$|version: ${old}|"); then
    leg=0
  fi
  i=$((i + 1))
done
if [ "$leg" -eq 1 ]; then
  say OK "every prerelease changelog entry present at the landed commit with only title, identity phrases and version changed"
else
  say FAIL "changelog folder listing, removed old entries or entry field edits do not match the renumber at the landed commit"
fi

# Leg 2: the skill edition sits on line five at the highest changelog version,
# and every changelog version key equals its filename.
leg=1
[ "$n_entries" -gt 0 ] || leg=0
[ -n "$last_new" ] || leg=0
if landed_exists SKILL.md; then
  skill_content="$(landed_read SKILL.md || true)"
  skill_line="$(grep -n '^version:' <<< "$skill_content" 2>/dev/null || true)"
  [ "$skill_line" = "5:version: $last_new" ] || leg=0
else
  leg=0
fi
highest="$(grep -E '^v[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+\.md$' <<< "$landed_changelog_list" \
  | sed -n 's/^v\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)\.md$/\1/p' \
  | sort -t. -k1,1n -k2,2n -k3,3n -k4,4n | tail -n 1)"
skill_ver="$(printf '%s\n' "$skill_line" | sed -n 's/^[0-9][0-9]*:version: //p')"
[ -n "$highest" ] && [ "$highest" = "$last_new" ] || leg=0
[ -n "$skill_ver" ] && [ "$skill_ver" = "$highest" ] || leg=0
entry_count=0
while IFS= read -r base; do
  [ -z "$base" ] && continue
  case "$base" in
    v*.md) ;;
    *) continue ;;
  esac
  entry_count=$((entry_count + 1))
  file_ver="${base#v}"
  file_ver="${file_ver%.md}"
  key="$(landed_read "changelog/$base" 2>/dev/null | grep '^version:' || true)"
  [ "$key" = "version: $file_ver" ] || leg=0
done <<< "$landed_changelog_list"
[ "$entry_count" -gt 0 ] || leg=0
if [ "$leg" -eq 1 ]; then
  say OK "SKILL.md line 5 equals the highest filename and every landed entry version key matches"
else
  say FAIL "SKILL.md version, highest changelog filename or landed entry version keys do not match"
fi

# Leg 3: the changelog index names a v0.1 example file, lists every existing
# entry in ascending order, keeps folder links resolving and the root README
# changelog links still resolve.
leg=1
[ "$n_entries" -gt 0 ] || leg=0
index="changelog/README.md"
if landed_exists "$index"; then
  index_content="$(landed_read "$index" || true)"
  example="$(grep -oE '`v0\.1\.[0-9]+\.[0-9]+\.md`' <<< "$index_content" | head -n 1 | tr -d '`')"
  if [ -z "$example" ] || ! landed_exists "changelog/$example"; then leg=0; fi
  if grep -qE '`v1\.[0-9]' <<< "$index_content"; then leg=0; fi
  rows="$(grep -E '^\|[[:space:]]*\[`v[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+\.md`\]\(\./v[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+\.md\)' <<< "$index_content" 2>/dev/null || true)"
  i=0
  while IFS= read -r row; do
    [ -z "$row" ] && continue
    info="$(printf '%s\n' "$row" | sed -nE 's/^\|[[:space:]]*\[`([^`]+)`\]\(\.\/([^)]+)\).*/\1 \2/p')"
    name="${info%% *}"
    target="${info#* }"
    if [ "$i" -lt "$n_entries" ]; then
      want="v${new_versions[$i]}.md"
      [ "$name" = "$want" ] && [ "$target" = "$want" ] || leg=0
      landed_exists "changelog/$name" || leg=0
    else
      leg=0
    fi
    i=$((i + 1))
  done <<< "$rows"
  [ "$i" -eq "$n_entries" ] || leg=0
else
  leg=0
fi
while IFS= read -r base; do
  [ -z "$base" ] && continue
  case "$base" in
    *.md) ;;
    *) continue ;;
  esac
  doc_content="$(landed_read "changelog/$base" || true)"
  links="$(grep -oE '\]\([^)]+\)' <<< "$doc_content" 2>/dev/null | sed -E 's/^\]\(//; s/\)$//' || true)"
  while IFS= read -r link; do
    [ -z "$link" ] && continue
    case "$link" in
      http://*|https://*|mailto:*|\#*) continue ;;
    esac
    target="${link%%#*}"
    [ -n "$target" ] || continue
    case "$target" in
      /*) continue ;;
    esac
    norm="$(python3 -c 'import posixpath,sys; p=posixpath.normpath(sys.argv[1]); print("" if p == ".." or p.startswith("../") else p)' "changelog/$target" 2>/dev/null)"
    if [ -z "$norm" ] || ! landed_exists "$norm"; then leg=0; fi
  done <<< "$links"
done <<< "$landed_changelog_list"
if landed_exists README.md; then
  readme_content="$(landed_read README.md || true)"
  for target in changelog "$APP/changelog"; do
    grep -qE "\]\(${target}/?\)" <<< "$readme_content" || leg=0
    landed_exists "$target" || leg=0
    if grep -E "\]\(${target}/?\)" <<< "$readme_content" 2>/dev/null | grep -Eq 'v[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+'; then
      leg=0
    fi
  done
else
  leg=0
fi
if [ "$leg" -eq 1 ]; then
  say OK "changelog index example, ascending existing rows, folder links and root changelog links resolve at the landed commit"
else
  say FAIL "changelog index example, ascending rows, link targets or root changelog links are broken at the landed commit"
fi

# Leg 4: the history adds exactly one dated renumber row naming the mapping and
# both old changelog numbers without changing an earlier row, and the
# per-document version fields outside the changelog keep their values.
leg=1
[ "$n_entries" -gt 0 ] || leg=0
hist="references/history-and-open-items.md"
if landed_exists "$hist" && git cat-file -e "$RENUMBER_BASE:$hist" 2>/dev/null; then
  diff_out="$(git diff --no-color -U0 "$RENUMBER_BASE" "$LANDED" -- "$hist" 2>/dev/null)"
  removed="$(printf '%s\n' "$diff_out" | awk '/^--- /{next} /^-/{print}')"
  [ -z "$removed" ] || leg=0
  added_rows="$(printf '%s\n' "$diff_out" | awk '/^\+\+\+ /{next} /^\+/{print}')"
  matches=0
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    row="${line#+}"
    printf '%s\n' "$row" | grep -Eq '^\| 20[0-9][0-9]-[0-9][0-9]-[0-9][0-9] \|' || continue
    if printf '%s\n' "$row" | grep -qF -- "$first_new" \
      && printf '%s\n' "$row" | grep -qF -- "$last_new" \
      && printf '%s\n' "$row" | grep -qF -- "$first_old" \
      && printf '%s\n' "$row" | grep -qF -- "$last_old" \
      && printf '%s\n' "$row" | grep -qF -- '0.8.6'; then
      matches=$((matches + 1))
    fi
  done <<< "$added_rows"
  [ "$matches" -eq 1 ] || leg=0
else
  leg=0
fi
if git cat-file -e "$BASE_COMMIT:ROUTER.md" 2>/dev/null; then
  base_files="$(git grep -l '^version:' "$BASE_COMMIT" -- ROUTER.md references feature-catalog manual-testing-playbook 2>/dev/null | sed "s|^$BASE_COMMIT:||")"
  [ -n "$base_files" ] || leg=0
  while IFS= read -r rel; do
    [ -z "$rel" ] && continue
    base_v="$(git show "$BASE_COMMIT:$rel" 2>/dev/null | grep -m1 '^version:' || true)"
    landed_v="$(git show "$LANDED:$rel" 2>/dev/null | grep -m1 '^version:' || true)"
    [ -n "$base_v" ] && [ "$landed_v" = "$base_v" ] || leg=0
  done <<< "$base_files"
else
  leg=0
fi
if [ "$leg" -eq 1 ]; then
  say OK "history adds one dated renumber row with mapping and old numbers while per-document versions stay unchanged at the landed commit"
else
  say FAIL "history renumber row, earlier history rows or landed per-document version fields do not match"
fi

# Leg 5: the app changelog is on its prerelease line under the new name with
# the upstream base noted once in its README, and the app bundle version reads
# the newest app release, 0.1.1.0, with About, status and diagnostics reading it
# back.
leg=1
app_cl="$APP/changelog"
if landed_exists "$app_cl/v0.1.0.0.md"; then
  app_entry="$(landed_read "$app_cl/v0.1.0.0.md" || true)"
  grep -q 'Skilled Transcriber' <<< "$app_entry" || leg=0
  grep -q '0\.1\.0\.0' <<< "$app_entry" || leg=0
  if grep -q '0\.8\.6' <<< "$app_entry"; then leg=0; fi
else
  leg=0
fi
if landed_exists "$app_cl/v0.8.6-fork.1.md"; then leg=0; fi
if landed_exists "$app_cl/v0.8.6-fork.2.md"; then leg=0; fi
landed_exists "$app_cl/v0.1.1.0.md" || leg=0
if landed_exists "$app_cl/README.md"; then
  app_readme="$(landed_read "$app_cl/README.md" || true)"
  grep -q 'v0\.8\.6' <<< "$app_readme" || leg=0
  cnt="$(grep -oE '0\.8\.6' <<< "$app_readme" | wc -l | tr -d ' ')"
  [ "$cnt" = "1" ] || leg=0
  grep -q 'Skilled Transcriber' <<< "$app_readme" || leg=0
  grep -q 'v0\.1\.0\.0' <<< "$app_readme" || leg=0
  grep -qE '\[`v0\.1\.0\.0\.md`\]\(\./v0\.1\.0\.0\.md\)' <<< "$app_readme" || leg=0
  grep -qE '\[`v0\.1\.1\.0\.md`\]\(\./v0\.1\.1\.0\.md\)' <<< "$app_readme" || leg=0
  if grep -qE 'v0\.8\.6-fork\.[0-9]' <<< "$app_readme"; then leg=0; fi
else
  leg=0
fi
build="$APP/scripts/build_native_app.sh"
if landed_exists "$build"; then
  build_content="$(landed_read "$build" || true)"
  grep -q '^DEFAULT_APP_VERSION="0\.1\.1\.0"$' <<< "$build_content" || leg=0
  grep -qE '^APP_VERSION=.*DEFAULT_APP_VERSION' <<< "$build_content" || leg=0
  grep -q '^APP_BUNDLE_VERSION=' <<< "$build_content" || leg=0
  grep -q '^APP_SHORT_VERSION=' <<< "$build_content" || leg=0
  grep -qF '<string>$APP_BUNDLE_VERSION</string>' <<< "$build_content" || leg=0
  grep -qF '<string>$APP_SHORT_VERSION</string>' <<< "$build_content" || leg=0
else
  leg=0
fi
while IFS= read -r plist; do
  [ -z "$plist" ] && continue
  plist_content="$(landed_read "$plist" || true)"
  grep -qF '<string>0.1.1.0</string>' <<< "$plist_content" || leg=0
done <<< "$(git ls-tree -r --name-only "$LANDED" -- "$APP" 2>/dev/null | grep -E '(^|/)Info\.plist$' || true)"
while IFS='|' read -r file pat; do
  [ -z "$file" ] && continue
  if ! landed_exists "$file"; then
    leg=0
  elif ! grep -qF -- "$pat" <<< "$(landed_read "$file" || true)"; then
    leg=0
  fi
done <<READERS
$PKG/muesli-native/sources/muesli-native-app/about-view.swift|CFBundleShortVersionString
$PKG/muesli-native/sources/muesli-native-app/app-identity.swift|CFBundleShortVersionString
$PKG/muesli-native/sources/muesli-native-app/diagnostic-incident.swift|CFBundleShortVersionString
$PKG/muesli-native/sources/muesli-native-app/diagnostic-incident.swift|CFBundleVersion
$PKG/muesli-native/sources/muesli-native-app/muesli-icloud-sync-engine.swift|CFBundleShortVersionString
scripts/status.sh|CFBundleShortVersionString
READERS
if [ "$leg" -eq 1 ]; then
  say OK "app changelog at v0.1.0.0 under Skilled Transcriber, upstream v0.8.6 noted once, and bundle 0.1.1.0 read by About, status and diagnostics at the landed commit"
else
  say FAIL "app changelog files, upstream base note, bundle default 0.1.1.0 or its readers are missing at the landed commit"
fi

# Leg 6: every changelog entry passes the shape checker, document validator and
# voice scan, keeps the four-part version shape, and no old 1.x number remains
# in the changelog folder or SKILL.md. The landed entries are materialized so
# the checkers read the landed content, never an uncommitted working copy.
leg=1
nfiles=0
while IFS= read -r base; do
  [ -z "$base" ] && continue
  case "$base" in
    *.md) ;;
    *) leg=0; continue ;;
  esac
  nfiles=$((nfiles + 1))
  if [ "$base" != "README.md" ]; then
    grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+\.md$' <<< "$base" || leg=0
    val="$(landed_read "changelog/$base" 2>/dev/null | grep '^version:' | sed -n 's/^version: //p' || true)"
    grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' <<< "$val" || leg=0
    [ "v${val}.md" = "$base" ] || leg=0
  fi
done <<< "$landed_changelog_list"
landed_exists SKILL.md || leg=0
tmp="$(mktemp -d "${TMPDIR:-/tmp}/changelog-landed.XXXXXX" 2>/dev/null)" || tmp=""
if [ -n "$tmp" ]; then
  trap 'rm -rf "$tmp"' EXIT
  mkdir -p "$tmp/changelog" || leg=0
  landed_files=()
  while IFS= read -r base; do
    [ -z "$base" ] && continue
    case "$base" in
      *.md) ;;
      *) continue ;;
    esac
    if git show "$LANDED:changelog/$base" > "$tmp/changelog/$base" 2>/dev/null; then
      landed_files+=("$tmp/changelog/$base")
    else
      leg=0
    fi
  done <<< "$landed_changelog_list"
  if landed_exists README.md; then
    landed_read README.md > "$tmp/README.md" 2>/dev/null || true
  fi
  shape_script=".skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py"
  if [ -f "$shape_script" ] && [ "$nfiles" -gt 0 ] && [ "${#landed_files[@]}" -gt 0 ]; then
    shape_out="$(python3 "$shape_script" "${landed_files[@]}" 2>&1)"
    shape_rc=$?
    [ "$shape_rc" -eq 0 ] || leg=0
    grep -Eq '^SUMMARY .* fail=0$' <<< "$shape_out" || leg=0
    pass_count="$(grep -c '^PASS ' <<< "$shape_out" || true)"
    [ "$pass_count" -eq "$nfiles" ] || leg=0
    if grep -q '^FAIL ' <<< "$shape_out"; then leg=0; fi
  else
    leg=0
  fi
  validate_script=".skilled/skills/sk-doc/shared/scripts/validate_document.py"
  if [ -f "$validate_script" ]; then
    for f in "${landed_files[@]}"; do
      [ -f "$f" ] || { leg=0; continue; }
      if [ "$(basename "$f")" = "README.md" ]; then dtype="readme"; else dtype="changelog"; fi
      vout="$(python3 "$validate_script" --type "$dtype" "$f" 2>&1)"
      vrc=$?
      [ "$vrc" -eq 0 ] || leg=0
      grep -q 'VALID:' <<< "$vout" || leg=0
      # The renumber must leave each body byte-identical, so an issue the old
      # entry already carried is allowed. Anything beyond that count fails.
      allowed=0
      fbase="$(basename "$f")"
      j=0
      while [ "$j" -lt "$n_entries" ]; do
        if [ "v${new_versions[$j]}.md" = "$fbase" ]; then
          mkdir -p "$tmp/base"
          bfile="$tmp/base/v${old_versions[$j]}.md"
          if git show "$RENUMBER_BASE:changelog/v${old_versions[$j]}.md" > "$bfile" 2>/dev/null; then
            bout="$(python3 "$validate_script" --type "$dtype" "$bfile" 2>&1)"
            allowed="$(sed -n 's/^Total issues: \([0-9][0-9]*\)$/\1/p' <<< "$bout" | tail -n 1)"
            allowed="${allowed:-0}"
          fi
          break
        fi
        j=$((j + 1))
      done
      issues="$(sed -n 's/^Total issues: \([0-9][0-9]*\)$/\1/p' <<< "$vout" | tail -n 1)"
      [ -n "$issues" ] && [ "$issues" -le "$allowed" ] || leg=0
    done
  else
    leg=0
  fi
  hvr_script=".skilled/skills/sk-doc/sk-create-with-human-voice/scripts/hvr_scan.py"
  if [ -f "$hvr_script" ]; then
    for f in "${landed_files[@]}"; do
      [ -f "$f" ] || { leg=0; continue; }
      hout="$(python3 "$hvr_script" "$f" 2>&1)"
      hrc=$?
      [ "$hrc" -eq 0 ] || leg=0
      grep -Eq 'hard blockers:[[:space:]]+0$' <<< "$hout" || leg=0
      if grep -Eq 'hard blockers:[[:space:]]+[1-9]' <<< "$hout"; then leg=0; fi
    done
  else
    leg=0
  fi
else
  leg=0
fi
if git grep -nE '1\.1\.[0-9]\.0|1\.0\.0\.0' "$LANDED" -- changelog SKILL.md >/dev/null 2>&1; then leg=0; fi
if [ "$leg" -eq 1 ]; then
  say OK "landed changelog shape, document validation, voice scan, four-part versions and old version grep are clean"
else
  say FAIL "landed changelog shape, document validation, voice scan, four-part versions or old version grep failed"
fi

# Leg 7: the working tree matches origin/main on the packet's code and test
# paths and carries no untracked file there, so local edits cannot stand in for
# landed content.
leg=1
PACKET_CODE_TEST_PATHS=(
  "$APP/muesli-native/sources"
  "$APP/muesli-native/tests"
  "$APP/scripts"
  "scripts/status.sh"
)
if git diff --quiet origin/main -- "${PACKET_CODE_TEST_PATHS[@]}" 2>/dev/null; then
  if [ -n "$(git ls-files --others --exclude-standard -- "${PACKET_CODE_TEST_PATHS[@]}" 2>/dev/null)" ]; then leg=0; fi
else
  leg=0
fi
if [ "$leg" -eq 1 ]; then
  say OK "working tree matches origin/main on the packet code and test paths with no untracked files there"
else
  say FAIL "working tree differs from origin/main on the packet code and test paths or has untracked files there"
fi

# Leg 8: the landed diff over the touched paths has no email address or secret
# key pattern.
leg=1
privacy_paths="changelog SKILL.md references/history-and-open-items.md $APP/changelog $APP/scripts/build_native_app.sh README.md references/system-map.md references/cli-capabilities.md manual-testing-playbook/manual-testing-playbook.md scripts/status.sh $PKG/muesli-native/sources/muesli-native-app/about-view.swift $PKG/muesli-native/sources/muesli-native-app/app-identity.swift $PKG/muesli-native/sources/muesli-native-app/diagnostic-incident.swift $PKG/muesli-native/sources/muesli-native-app/muesli-icloud-sync-engine.swift"
diff_added="$(git diff --no-color -U0 "$BASE_COMMIT" "$LANDED" -- $privacy_paths 2>/dev/null | awk '/^\+\+\+ /{next} /^\+/{print}')"
if printf '%s\n' "$diff_added" | grep -Eq '[A-Za-z0-9._%+-]+@[A-Za-z][A-Za-z0-9-]*(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}'; then leg=0; fi
if printf '%s\n' "$diff_added" | grep -Eq 'AKIA[0-9A-Z]{16}|ghp_[A-Za-z0-9]{20,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|sk-[A-Za-z0-9]{20,}'; then leg=0; fi
if [ "$leg" -eq 1 ]; then
  say OK "landed diff over the touched paths carries no email address or key pattern"
else
  say FAIL "landed diff over the touched paths carries an email address or key pattern"
fi

# Shared evidence rules for the build and gate logs. Every log must name the
# commit it ran against, and a log commit may be LANDED or an ancestor with no
# app source or test change between them, so a log cannot be reused across
# different code.
APP_SOURCE_TEST_PATHS=(
  "$APP/muesli-native/sources"
  "$APP/muesli-native/tests"
  "$APP/scripts"
  "$APP/muesli-native/Package.swift"
)
log_head() {
  local log="$1"
  grep -E '^head=[0-9a-f]{40}$' "$log" 2>/dev/null | head -n 1 | sed 's/^head=//'
}
sha_matches_landed() {
  local sha="$1"
  [ -n "$sha" ] || return 1
  if [ "$sha" = "$LANDED" ]; then
    return 0
  fi
  git cat-file -e "$sha^{commit}" 2>/dev/null || return 1
  git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
  git diff --quiet "$sha" "$LANDED" -- "${APP_SOURCE_TEST_PATHS[@]}" 2>/dev/null
}
find_baseline_pair() {
  local f out
  for f in "$pkt/scratch/baseline.txt" "$pkt/implementation-summary.md" \
    "$pkt/plan.md" "$pkt/spec.md" "$pkt/tasks.md" \
    "$pkt/acceptance-criteria.md" "$pkt/checklist.md"; do
    [ -s "$f" ] || continue
    out="$(grep -iE 'baseline' "$f" 2>/dev/null | grep -Eo '[0-9]+ tests in [0-9]+ suites' | head -n 1 || true)"
    if [ -z "$out" ] && [ "$f" = "$pkt/scratch/baseline.txt" ]; then
      out="$(grep -Eo '[0-9]+ tests in [0-9]+ suites' "$f" 2>/dev/null | head -n 1 || true)"
    fi
    if [ -n "$out" ]; then
      printf '%s\n' "$out"
      return 0
    fi
  done
  return 1
}

# Leg 9: the build log carries a bound commit sha line and the fork builder's
# verification line.
leg=1
build_log="$pkt/scratch/build.log"
if [ -s "$build_log" ]; then
  build_sha="$(log_head "$build_log")"
  if [ -z "$build_sha" ] || ! sha_matches_landed "$build_sha"; then leg=0; fi
  grep -Eq '^ok    .+: signature, com\.muesli\.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$build_log" || leg=0
else
  leg=0
fi
if [ "$leg" -eq 1 ]; then
  say OK "build log carries a bound commit sha line and the fork builder ok line"
else
  say FAIL "build log is missing, unbound to the landed commit, or lacks the fork builder ok line"
fi

# Leg 10: both gate logs are bound to the landed commit, exit 0 with zero
# failed tests and matching test and suite counts at or above the recorded
# baseline, and any suite this work adds exists in the landed tests and is
# listed as passed in both runs.
leg=1
gate1_log="$pkt/scratch/gate1.log"
gate2_log="$pkt/scratch/gate2.log"
gate_log_ok() {
  local log="$1" sha
  [ -s "$log" ] || return 1
  grep -Eq '^root: ' "$log" || return 1
  sha="$(log_head "$log")"
  [ -n "$sha" ] && sha_matches_landed "$sha" || return 1
  tail -n 1 "$log" | grep -Eq '^gate exit=0 seconds=[0-9]+$' || return 1
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" || return 1
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed' "$log"; then
    return 1
  fi
  return 0
}
gate_counts() {
  grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$1" 2>/dev/null \
    | tail -n 1 | awk '{ print $4, $7 }'
}
gate_log_ok "$gate1_log" || leg=0
gate_log_ok "$gate2_log" || leg=0
if [ "$leg" -eq 1 ]; then
  c1="$(gate_counts "$gate1_log")"
  c2="$(gate_counts "$gate2_log")"
  [ -n "$c1" ] && [ "$c1" = "$c2" ] || leg=0
  if [ "$leg" -eq 1 ]; then
    tests="${c1%% *}"
    suites="${c1##* }"
    base_pair="$(find_baseline_pair || true)"
    if [ -n "$base_pair" ]; then
      btests="$(awk '{print $1}' <<< "$base_pair")"
      bsuites="$(awk '{print $3}' <<< "$base_pair")"
      if [ -z "$btests" ] || [ -z "$bsuites" ] \
        || [ "$tests" -lt "$btests" ] || [ "$suites" -lt "$bsuites" ]; then
        leg=0
      fi
    elif [ "$tests" -le 0 ] || [ "$suites" -le 0 ]; then
      leg=0
    fi
  fi
fi
# This renumber adds one file-reading test suite; its display name is bound to
# the landed tests and to both passing gate logs.
ADDED_SUITES=("App release version")
if [ "${#ADDED_SUITES[@]}" -gt 0 ]; then
  for suite in "${ADDED_SUITES[@]}"; do
    if ! git grep -nF -- "$suite" "$LANDED" -- "$PKG/muesli-native/tests" >/dev/null 2>&1; then leg=0; fi
    if [ -s "$gate1_log" ] && ! grep -qF "Suite \"$suite\" passed" "$gate1_log"; then leg=0; fi
    if [ -s "$gate2_log" ] && ! grep -qF "Suite \"$suite\" passed" "$gate2_log"; then leg=0; fi
  done
fi
if [ "$leg" -eq 1 ]; then
  say OK "two gate logs pass on bound commits with matching counts at or above baseline and zero failed tests"
else
  say FAIL "gate logs are missing, unbound to the landed commit, fail, or mismatch counts against the baseline"
fi

exit "$fail"
