#!/usr/bin/env bash
# Outcome check for the private local sk-code mode: the mode files exist and
# are landed, their routing metadata and references are in place, and the
# shared wiring and trusted root expose the mode. Read-only and fast: no
# builds, gates or network.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "FAIL not inside a git repository"
  exit 1
}
cd "$root" || {
  echo "FAIL cannot enter repository root"
  exit 1
}

# The flattened layout places the packages directly under the app root, so
# every check below resolves through APP and PKG instead of a nested tree.
if [ -d "app/native" ]; then
  APP=app
  PKG=app
else
  echo "FAIL layout is not flattened yet: app/native is missing"
  exit 1
fi

SKILLED="${SKILLED_REPO:-/Users/michelkerkmeester/MEGA/Development/Skilled}"
if [ ! -d "$SKILLED/.skilled" ] && [ -L .skilled ]; then
  link_target="$(readlink .skilled 2>/dev/null || true)"
  candidate="$(dirname "$link_target" 2>/dev/null || true)"
  if [ -n "$candidate" ] && [ -d "$candidate/.skilled" ]; then
    SKILLED="$candidate"
  fi
fi

mode_rel="local-skills/local-skilled-transcriber"
mode="$root/$mode_rel"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
packet_rel="$(cd "$script_dir/.." && git rev-parse --show-prefix 2>/dev/null || true)"
packet_rel="${packet_rel%/}"
fail=0

report() {
  if [ "$1" -eq 1 ]; then
    echo "OK $2"
  else
    echo "FAIL $2"
    fail=1
  fi
}

# The landed commit is the newest origin/main commit naming this item in its
# Spec trailer; every content leg below reads only blobs at that commit so an
# uncommitted working copy cannot stand in for landed work.
LANDED=""
if git rev-parse --verify --quiet origin/main >/dev/null 2>&1; then
  LANDED="$(git log origin/main --format=%H \
    --grep='^Spec: system/010-app-fork-improvements/077-sk-code-transcriber-local-mode$' \
    -n 1 2>/dev/null | sed -n '1p')"
fi
if [ -n "$LANDED" ] && printf '%s' "$LANDED" | grep -Eq '^[0-9a-f]{40}$' \
  && git cat-file -e "${LANDED}^{commit}" 2>/dev/null; then
  report 1 "landed commit ${LANDED:0:7} on origin/main carries the item Spec trailer"
else
  LANDED=""
  report 0 "no commit on origin/main carries the item Spec trailer"
fi

landed_exists() {
  [ -n "$LANDED" ] && [ -n "${1:-}" ] || return 1
  git cat-file -e "$LANDED:$1" 2>/dev/null
}

landed_show() {
  [ -n "$LANDED" ] && [ -n "${1:-}" ] || return 1
  git show "$LANDED:$1" 2>/dev/null
}

landed_tree_nonempty() {
  [ -n "$LANDED" ] || return 1
  [ -n "$(git ls-tree -r --name-only "$LANDED" -- "$1" 2>/dev/null || true)" ]
}

# Packages, design system, scripts and the fork command surface must all sit
# at their flattened paths in the landed tree before the mode's markers and
# references make sense.
leg=1
for pkg in transcriber-native ai-elements-swift cotypist-input-method xcode; do
  landed_tree_nonempty "$PKG/$pkg" || leg=0
done
landed_tree_nonempty "$APP/design-system" || leg=0
landed_tree_nonempty "$APP/scripts" || leg=0
landed_exists "$PKG/native/Package.swift" || leg=0
landed_exists "scripts/fork.sh" || leg=0
report "$leg" "post-move layout holds the four flattened packages, design-system, scripts and fork.sh at the landed commit"

# The mode scaffold has to be committed and landed, not left untracked or only
# described in planning text. Every required file is read from the landed tree
# so an untracked or uncommitted working copy cannot pass.
leg=1
for f in SKILL.md README.md graph-metadata.json \
  changelog/README.md changelog/v0.1.0.0.md \
  manual-testing-playbook/manual-testing-playbook.md \
  benchmark/README.md benchmark/reports/README.md \
  references/workflow-implement.md references/workflow-debug.md references/workflow-verify.md \
  references/swift/skilled-transcriber-swift.md \
  references/swiftui/design-system.md references/swiftui/components.md references/swiftui/settings-and-finite.md \
  references/testing/swift-testing.md references/testing/gate.md references/testing/screenshots.md \
  references/build-and-land.md references/privacy.md references/docs-alignment.md \
  references/python-and-shell.md references/app-internals.md references/debugging.md references/verification.md \
  assets/checklists/skilled-transcriber-debugging-checklist.md \
  assets/checklists/skilled-transcriber-verification-checklist.md; do
  landed_exists "$mode_rel/$f" || leg=0
  blob="$(landed_show "$mode_rel/$f" || true)"
  [ -n "$blob" ] || leg=0
done
templates="$(git ls-tree -r --name-only "$LANDED" -- "$mode_rel/assets/templates/" 2>/dev/null || true)"
[ -n "$templates" ] || leg=0
playbook_md="$(git ls-tree -r --name-only "$LANDED" -- "$mode_rel/manual-testing-playbook/" 2>/dev/null | grep -c '\.md$' || true)"
[ "${playbook_md:-0}" -ge 2 ] || leg=0
report "$leg" "local-skills mode scaffold, references and checklists exist at the landed commit"

# The frontmatter, version and routing block are the mode contract, so a bare
# folder or stub cannot pass.
leg=1
skill_md="$(landed_show "$mode_rel/SKILL.md" || true)"
if [ -n "$skill_md" ]; then
  fm="$(awk 'NR==1 && $0=="---" { f=1; next } f && $0=="---" { exit } f { print }' <<< "$skill_md")"
  grep -Eq '^name:[[:space:]]*local-skilled-transcriber[[:space:]]*$' <<< "$fm" || leg=0
  grep -Eqi '^description:.*transcriber' <<< "$fm" || leg=0
  tools="$(awk '/^allowed-tools:/ { sub(/^allowed-tools:[[:space:]]*/, ""); print; exit }' <<< "$fm")"
  for tool in Read Bash Grep Glob; do
    grep -q "$tool" <<< "$tools" || leg=0
  done
  if grep -Eq 'Write|Edit|Task' <<< "$tools"; then leg=0; fi
  skill_version="$(awk '/^version:[[:space:]]*/ { print $2; exit }' <<< "$fm")"
  latest_version="$(git ls-tree -r --name-only "$LANDED" -- "$mode_rel/changelog/" 2>/dev/null | sed 's|.*/||' | sed -n 's/^v\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)\.md$/\1/p' | sort -t. -k1,1n -k2,2n -k3,3n -k4,4n | tail -n 1)"
  [ -n "$skill_version" ] && [ -n "$latest_version" ] && [ "$skill_version" = "$latest_version" ] || leg=0
  grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' <<< "$skill_version" || leg=0
  [ -n "$(landed_show "$mode_rel/changelog/v0.1.0.0.md" || true)" ] || leg=0
  for token in 'SMART ROUTING' 'INTENT_SIGNALS' 'RESOURCE_MAP' 'IMPLEMENTATION' 'CODE_QUALITY' 'DEBUGGING' 'VERIFICATION' 'TESTING' 'BUILD_AND_LAND' 'UI_DESIGN_SYSTEM' 'SETTINGS' 'PRIVACY' 'DOCS_ALIGNMENT' 'LANGUAGE_STANDARDS'; do
    grep -qF -- "$token" <<< "$skill_md" || leg=0
  done
  for wf in implement debug verify; do
    wf_rel="references/workflow-$wf.md"
    if landed_exists "$mode_rel/$wf_rel"; then
      wf_mode="$(git ls-tree "$LANDED" -- "$mode_rel/$wf_rel" 2>/dev/null | awk '{print $1; exit}')"
      if [ "$wf_mode" = "120000" ]; then
        :
      else
        wf_content="$(landed_show "$mode_rel/$wf_rel" || true)"
        if ! grep -Eq "shared/references/workflow-|sk-code/shared|workflow-$wf" <<< "$wf_content"; then
          leg=0
        fi
      fi
    else
      leg=0
    fi
  done
else
  leg=0
fi
report "$leg" "SKILL.md names the mode, keeps a read-only contract, matches the newest changelog and carries the routing block and shared workflow pointers"

# The advisor and hub read the mode's surface block and family, while the
# shared hub registry keeps the private-skill contract and stays untouched.
leg=1
meta="$(landed_show "$mode_rel/graph-metadata.json" || true)"
if [ -n "$meta" ]; then
  if ! python3 -I -c '
import json, sys
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(1)
if not isinstance(d, dict):
    sys.exit(1)
if d.get("schema_version") != 2 or d.get("skill_id") != "local-skilled-transcriber":
    sys.exit(1)
if d.get("family") != "sk-code":
    sys.exit(1)
category = d.get("category")
if not isinstance(category, str) or not category.strip():
    sys.exit(1)
sd = d.get("surface_detection")
if not isinstance(sd, dict):
    sys.exit(1)
if str(sd.get("label", "")).upper() != "TRANSCRIBER" or sd.get("role") != "specific":
    sys.exit(1)
pm = sd.get("pathMarkers")
cm = sd.get("contentMarkers")
fm = sd.get("fileMarkers")
if not isinstance(pm, list) or any(not isinstance(x, str) for x in pm):
    sys.exit(1)
if not isinstance(cm, list) or any(not isinstance(x, str) for x in cm):
    sys.exit(1)
if not {"app/", "native/", "ai-elements-swift/", "cotypist-input-method/", "xcode/", "scripts/fork.sh"}.issubset(set(pm)):
    sys.exit(1)
if not {"TranscriberTheme", "transcriberSettingDefinitions", "transcriber-cli", "TEST_FILTERS"}.issubset(set(cm)):
    sys.exit(1)
if fm is not None and (not isinstance(fm, list) or any(not isinstance(x, str) for x in fm)):
    sys.exit(1)
markers = list(pm) + list(cm) + (list(fm) if isinstance(fm, list) else [])
if any(".swift" in x.lower() for x in markers):
    sys.exit(1)
edges = d.get("edges")
if not isinstance(edges, dict):
    sys.exit(1)
siblings = edges.get("siblings")
if not isinstance(siblings, list) or not siblings:
    sys.exit(1)
if not any((isinstance(x, dict) and x.get("target") == "sk-code") or x == "sk-code" for x in siblings):
    sys.exit(1)
if not isinstance(d.get("domains"), list) or not d.get("domains"):
    sys.exit(1)
if not isinstance(d.get("intent_signals"), list) or not d.get("intent_signals"):
    sys.exit(1)
' <<< "$meta"; then
    leg=0
  fi
else
  leg=0
fi
registry="$(git -C "$SKILLED" show "origin/main:.skilled/skills/sk-code/mode-registry.json" 2>/dev/null || true)"
stack="$(git -C "$SKILLED" show "origin/main:.skilled/skills/sk-code/shared/references/stack-detection.md" 2>/dev/null || true)"
ignore_rule="$(git -C "$SKILLED" show "origin/main:.gitignore" 2>/dev/null || true)"
hub_skill="$(git -C "$SKILLED" show "origin/main:.skilled/skills/sk-code/SKILL.md" 2>/dev/null || true)"
if [ -z "$registry" ] || ! grep -qF -- 'always specific' <<< "$registry"; then leg=0; fi
if [ -z "$stack" ] || ! grep -qF -- 'surface_detection' <<< "$stack"; then leg=0; fi
if [ -z "$stack" ] || ! grep -qF -- 'Declaring an External Surface' <<< "$stack"; then leg=0; fi
if [ -z "$ignore_rule" ] || ! grep -qF -- '/.skilled/skills/local-*' <<< "$ignore_rule"; then leg=0; fi
if [ -z "$hub_skill" ] || grep -qi 'local-skilled-transcriber' <<< "$hub_skill"; then leg=0; fi
report "$leg" "graph metadata registers the TRANSCRIBER surface with sk-code and the shared registry keeps the private-skill contract unchanged"

# The references at the landed commit must carry the real domain rules so the
# mode is usable evidence rather than a list of empty files.
leg=1
check_file() {
  local rel="$1" pattern="$2" content
  content="$(landed_show "$mode_rel/$rel" || true)"
  if [ -z "$content" ] || ! grep -Eqi -- "$pattern" <<< "$content"; then
    leg=0
  fi
}
check_file README.md 'local-skilled-transcriber|transcriber'
check_file references/swift/skilled-transcriber-swift.md 'MODULE:'
check_file references/swift/skilled-transcriber-swift.md 'MARK:'
check_file references/swift/skilled-transcriber-swift.md 'sk-code-skilled'
check_file references/swiftui/design-system.md 'TranscriberTheme'
check_file references/swiftui/design-system.md 'rem([^a-zA-Z]|$)'
check_file references/swiftui/components.md 'TranscriberSettingControl|SettingsRow|token'
check_file references/swiftui/settings-and-finite.md 'TranscriberSettingControl|SettingsPresentationCatalog|transcriberSettingDefinitions'
check_file references/testing/gate.md 'TEST_FILTERS'
check_file references/testing/gate.md 'gate\.sh'
check_file references/testing/screenshots.md 'TRANSCRIBER_SCREENSHOT_RENDER'
check_file references/testing/screenshots.md 'CFFIXED_USER_HOME'
check_file references/testing/swift-testing.md '@Test|swift-testing|#expect'
check_file references/build-and-land.md 'fork\.sh'
check_file references/build-and-land.md 'LocalVQE'
check_file references/build-and-land.md 'install'
check_file references/privacy.md 'meeting-notes'
check_file references/privacy.md 'local-settings\.json'
check_file references/privacy.md 'config\.json'
check_file references/privacy.md 'fixture'
check_file references/docs-alignment.md 'DOCS'
check_file references/docs-alignment.md '0\.1\.0\.0'
check_file references/docs-alignment.md 'check_catalog_anchors|check_playbook_scenarios'
check_file references/python-and-shell.md 'sk-code-skilled'
check_file references/python-and-shell.md 'shellcheck'
check_file references/app-internals.md 'sqlite|Ask Meetings|gemma'
check_file references/debugging.md 'gate'
check_file references/debugging.md 'transcriber-cli'
check_file references/verification.md 'gate'
check_file references/verification.md 'checker|checklist|screenshot'
check_file changelog/v0.1.0.0.md 'Skilled Transcriber|local-skilled-transcriber'
report "$leg" "reference set covers Swift, SwiftUI, testing, build and land, privacy, docs, scripts, internals, debugging and verification"

# The repository's own docs at the landed commit must point at the mode so
# sessions find it instead of a duplicate or an untouched app contract.
leg=1
app_agents="$(landed_show "$APP/AGENTS.md" || true)"
if [ -n "$app_agents" ] && grep -qF -- 'local-skilled-transcriber' <<< "$app_agents"; then :; else leg=0; fi
system_map="$(landed_show "references/system-map.md" || true)"
if [ -n "$system_map" ] && grep -qF -- 'local-skilled-transcriber' <<< "$system_map"; then :; else leg=0; fi
history_doc="$(landed_show "references/history-and-open-items.md" || true)"
history_rows="$(grep -E '^\| 20[0-9]{2}-[0-9]{2}-[0-9]{2} \|' <<< "$history_doc" 2>/dev/null || true)"
if [ -z "$history_rows" ] || ! grep -Eqi 'local-skilled-transcriber|local (sk-code )?mode|sk-code local|sk-code (local )?mode' <<< "$history_rows"; then
  leg=0
fi
report "$leg" "app docs pointer, system map and dated history line record the local mode at the landed commit"

# Landed also means the required paths hold no untracked or uncommitted changes,
# so a dirty working copy cannot hide edits or extras behind a pushed copy.
leg=1
for p in "$mode_rel" "$APP/AGENTS.md" references/system-map.md references/history-and-open-items.md; do
  if ! porcelain="$(git status --porcelain --untracked-files=all -- "$p" 2>/dev/null)"; then
    leg=0
  elif [ -n "$porcelain" ]; then
    leg=0
  fi
done
skilled_paths=(.skilled/skills/sk-code/mode-registry.json .skilled/skills/sk-code/shared/references/stack-detection.md .gitignore .skilled/skills/sk-code/SKILL.md)
if ! skilled_porcelain="$(git -C "$SKILLED" status --porcelain --untracked-files=all -- "${skilled_paths[@]}" 2>/dev/null)"; then
  leg=0
elif [ -n "$skilled_porcelain" ]; then
  leg=0
fi
report "$leg" "required mode files, docs pointers and shared skill files have no untracked or uncommitted changes"

# Discovery needs the shared skills link, its ignore rule, runtime reach and
# the trusted root that lets the advisor follow the link.
leg=1
shared_link="$SKILLED/.skilled/skills/local-skilled-transcriber"
mode_real="$(cd -P "$mode" 2>/dev/null && pwd -P || true)"
if [ -L "$shared_link" ] && [ -d "$shared_link" ]; then
  link_real="$(cd -P "$shared_link" 2>/dev/null && pwd -P || true)"
  [ -n "$mode_real" ] && [ "$link_real" = "$mode_real" ] || leg=0
else
  leg=0
fi
[ -f "$shared_link/SKILL.md" ] || leg=0
git -C "$SKILLED" check-ignore -q -- ".skilled/skills/local-skilled-transcriber" 2>/dev/null || leg=0
[ -z "$(git -C "$SKILLED" status --porcelain -- ".skilled/skills/local-skilled-transcriber" 2>/dev/null || true)" ] || leg=0
[ -f "$root/.skilled/skills/local-skilled-transcriber/SKILL.md" ] || leg=0
for rt in .opencode .pi .claude; do
  if [ -e "$root/$rt" ]; then
    [ -e "$root/$rt/skills/local-skilled-transcriber/SKILL.md" ] || leg=0
  fi
done
want_local="$(cd -P "$root/local-skills" 2>/dev/null && pwd -P || true)"
roots_value_has_want() {
  local value="$1" entry resolved
  value="$(printf '%s' "$value" | sed "s|\${HOME}|$HOME|g; s|\$HOME|$HOME|g")"
  while IFS= read -r entry; do
    entry="${entry//\"/}"
    entry="${entry//\'/}"
    entry="${entry#"${entry%%[![:space:]]*}"}"
    entry="${entry%"${entry##*[![:space:]]}"}"
    [ -n "$entry" ] || continue
    case "$entry" in
      "~"|"~/"*) entry="$HOME${entry#\~}" ;;
      /*) ;;
      *) continue ;;
    esac
    resolved="$(cd -P "$entry" 2>/dev/null && pwd -P || true)"
    if [ -n "$resolved" ] && [ -n "$want_local" ] && [ "$resolved" = "$want_local" ]; then
      return 0
    fi
  done <<< "$(printf '%s' "$value" | tr ':' '\n')"
  return 1
}
trusted_ok=0
if [ -n "$want_local" ] && roots_value_has_want "${SPECKIT_PRIVATE_SKILL_ROOTS:-}"; then
  trusted_ok=1
fi
for rc in "$HOME/.zshrc" "$HOME/.zprofile" "$HOME/.zshenv"; do
  [ "$trusted_ok" -eq 1 ] && break
  [ -f "$rc" ] || continue
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    if roots_value_has_want "${line#*=}"; then
      trusted_ok=1
      break
    fi
  done < <(grep -E '^[[:space:]]*(export[[:space:]]+)?SPECKIT_PRIVATE_SKILL_ROOTS=' "$rc" 2>/dev/null || true)
done
[ "$trusted_ok" -eq 1 ] || leg=0
report "$leg" "shared skills link, gitignore, runtime visibility and trusted root wire the mode"

# Closure records must agree the mode landed before the packet can be done;
# both are read from the landed commit so a working-tree edit cannot close it.
leg=1
ac="$(landed_show "$packet_rel/acceptance-criteria.md" || true)"
summary="$(landed_show "$packet_rel/implementation-summary.md" || true)"
if [ -n "$ac" ]; then
  statuses="$(awk -F'|' '/^\|[[:space:]]*AC-[0-9]+[[:space:]]*\|/ { s=$6; gsub(/^[[:space:]]+|[[:space:]]+$/, "", s); print s }' <<< "$ac")"
  if [ -z "$statuses" ] || grep -Eqv '^(Met|Waived|Superseded)$' <<< "$statuses"; then
    leg=0
  fi
else
  leg=0
fi
if [ -z "$summary" ] || ! grep -qF -- 'local-skilled-transcriber' <<< "$summary"; then leg=0; fi
report "$leg" "packet acceptance is closed and the implementation summary records the mode at the landed commit"

exit "$fail"
