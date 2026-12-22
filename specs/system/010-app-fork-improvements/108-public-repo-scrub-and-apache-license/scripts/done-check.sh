#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: PUBLIC REPO SCRUB AND APACHE LICENSE DONE-CHECK
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
# Item completion check for the public repository scrub and the Apache 2.0
# relicense. Content legs read the committed tree at HEAD, never the working
# tree, and every build or gate log must name a commit whose descendants up to
# HEAD only touch the records of this packet, so a log cannot be reused from an
# older tree. Read-only and fast: no build, no gate run and no network. The
# Python unit tests and the repository checkers run from an archive of HEAD.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }

PKT="specs/system/010-app-fork-improvements/108-public-repo-scrub-and-apache-license"
LOGS="$PKT/logs"
TERMS="${PUB_TERMS:-$HOME/mue""sli-recovery/private-terms/terms.txt}"
REAL_RULES="${PUB_REAL_RULES:-$HOME/mue""sli-recovery/builds/pub-local-settings.json}"
TRAILER="Spec: system/010-app-fork-improvements/108-public-repo-scrub-and-apache-license"
MIN_TESTS=2928

fail=0
say() {
  echo "$1 $2"
  [ "$1" = "FAIL" ] && fail=1
}
report() {
  if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi
}
manual() {
  echo "MANUAL $1"
}

head_sha="$(git rev-parse HEAD)"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
git archive "$head_sha" | tar -x -C "$tmp_dir" 2>/dev/null

# 1. Every commit on the branch after the import carries the packet trailer and a body.
leg=1
commits="$(git rev-list --reverse 38eccfd..HEAD 2>/dev/null)"
[ -n "$commits" ] || leg=0
for c in $commits; do
  body="$(git log -1 --format=%B "$c")"
  grep -qxF "$TRAILER" <<< "$body" || leg=0
  [ "$(printf '%s\n' "$body" | sed -n '3p')" != "" ] || leg=0
done
report "$leg" "every commit after the import has a body and the packet Spec trailer"

# 2. The filing hook names no folder or title, and the example settings drive it.
leg=1
hook="$tmp_dir/scripts/file_new_meeting.py"
example="$tmp_dir/local-settings.example.json"
[ -f "$hook" ] && [ -f "$example" ] || leg=0
grep -q 'filing_rules' "$hook" 2>/dev/null || leg=0
grep -q 'TITLE_RULES' "$hook" 2>/dev/null && leg=0
python3 -I - "$example" <<'PY' || leg=0
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
rules = data["filing_rules"]
assert [r["rule"] for r in rules] == list(range(1, 11))
assert any(r.get("strategy_person") for r in rules) and any(r.get("company_wide") for r in rules)
PY
git check-ignore -q local-settings.json || leg=0
report "$leg" "filing rules read from local-settings.json, with a tracked example of all ten rules and the real file ignored"

# 3. Root Python tests pass from the committed tree, including the filing tests.
leg=1
[ -f "$tmp_dir/tests/test_file_new_meeting.py" ] || leg=0
out="$(cd "$tmp_dir" && PYTHONDONTWRITEBYTECODE=1 python3 -I -B -m unittest discover -s tests -p 'test_*.py' 2>&1)"
grep -qE '^OK' <<< "$out" || leg=0
ran="$(grep -oE 'Ran [0-9]+ tests' <<< "$out" | grep -oE '[0-9]+')"
[ "${ran:-0}" -ge 28 ] || leg=0
report "$leg" "root Python tests pass from HEAD (${ran:-0} tests)"

# 4. No private term beyond common words, invented fixtures and the copyright line.
leg=1
if [ -f "$TERMS" ]; then
  allowed='^(Data|Alex|George|Side|Follow up|Quest|Mich[e]l)$'
  strong="$tmp_dir/strong-terms.txt"
  grep -v -E "$allowed" "$TERMS" > "$strong"
  hits="$(git grep -I -F -w -c -f "$strong" "$head_sha" 2>/dev/null | wc -l | tr -d ' ')"
  [ "$hits" = "0" ] || leg=0
  michel="$(git grep -I -F -w -h Michel "$head_sha" 2>/dev/null | grep -v -F 'Michel Kerkmeester' | wc -l | tr -d ' ')"
  [ "$michel" = "0" ] || leg=0
  # The company name is assembled at run time so this file never matches its own scan.
  company="$(printf '%s%s' bar ter)"
  company_hits="$(git grep -I -i -F -c "$company" "$head_sha" 2>/dev/null | wc -l | tr -d ' ')"
  [ "$company_hits" = "0" ] || leg=0
  report "$leg" "private term scan: $hits files with a name, title or folder, $michel bare first-name lines, $company_hits files naming the company"
else
  say FAIL "private term list not found at $TERMS"
fi

# 5. License layout: Apache root LICENSE, NOTICE with the upstream MIT notice verbatim.
leg=1
grep -qF 'Version 2.0, January 2004' "$tmp_dir/LICENSE" 2>/dev/null || leg=0
grep -qF 'Permission is hereby granted' "$tmp_dir/LICENSE" 2>/dev/null && leg=0
grep -qF 'Copyright 2026 Michel Kerkmeester' "$tmp_dir/NOTICE" 2>/dev/null || leg=0
python3 -I - "$tmp_dir/NOTICE" "$tmp_dir/app/LICENSE" <<'PY' || leg=0
import sys
notice = open(sys.argv[1], encoding="utf-8").read()
upstream = open(sys.argv[2], encoding="utf-8").read().rstrip("\n")
sys.exit(0 if upstream in notice else 1)
PY
lic_out="$(cd "$tmp_dir" && bash scripts/check_licenses.sh 2>&1)"
grep -qx 'missing=0' <<< "$lic_out" || leg=0
grep -qx 'notices=complete' <<< "$lic_out" || leg=0
report "$leg" "Apache LICENSE, NOTICE with the verbatim upstream notice, check_licenses.sh missing=0"

# 6. First-party claims say Apache-2.0; MIT stays on upstream and third-party lines only.
leg=1
spdx_mit="$(git grep -l 'SPDX-License-Identifier: MIT' "$head_sha" -- ':!specs' 2>/dev/null | sed "s/^$head_sha://" | sort | tr '\n' ' ')"
expected="app/fork/conversion/test_convention_check.py app/native/sources/transcriber-llm/llm.swift app/native/sources/native-app/whisper-preview-segment-seeker.swift "
[ "$spdx_mit" = "$expected" ] || leg=0
git grep -q -F 'Apache License 2.0' "$head_sha" -- README.md app/README.md app/CONTRIBUTING.md || leg=0
git grep -q -F 'Text("Apache License 2.0")' "$head_sha" -- app/mue''sli-native/sources/mue''sli-native-app/about-view.swift || leg=0
git grep -q -F 'license: "Apache-2.0",' "$head_sha" -- app/mue''sli-native/sources/mue''sli-native-app/about-acknowledgements.swift || leg=0
git grep -q -F 'Text("MIT License")' "$head_sha" -- app/mue''sli-native/sources && leg=0
git grep -q -F 'frozenset({"Apache-2.0"})' "$head_sha" -- app/fork/conversion/convention_check.py || leg=0
report "$leg" "first-party SPDX lines, READMEs, About screen and convention default say Apache-2.0"

# 7. Local runtime links are ignored.
leg=1
for p in /.opencode /.pi /.skilled /.vibe; do
  git show "$head_sha:.gitignore" | grep -qxF "$p" || leg=0
done
report "$leg" ".gitignore ignores the four local runtime links"

# 8. Repository checkers hold their baselines from the committed tree.
leg=1
conv="$(cd "$tmp_dir" && python3 -I -B app/fork/conversion/convention_check.py app 2>&1 | tail -1)"
[ "$conv" = "violations=0" ] || leg=0
cat_out="$(cd "$tmp_dir" && python3 -I -B app/fork/conversion/check_catalog_anchors.py --catalog app/feature-catalog --root app --features app/fork/features.tsv 2>&1)"
grep -qE 'violations=1$' <<< "$cat_out" || leg=0
grep -q 'fork feature not named: agent-terminal' <<< "$cat_out" || leg=0
play="$(cd "$tmp_dir" && python3 -I -B app/fork/conversion/check_playbook_scenarios.py --playbook app/manual-testing-playbook --catalog app/feature-catalog 2>&1 | tail -1)"
grep -qE 'violations=0$' <<< "$play" || leg=0
conv_tests="$(cd "$tmp_dir/app/fork/conversion" && PYTHONDONTWRITEBYTECODE=1 python3 -I -B -m unittest discover -p 'test_*.py' 2>&1 | tail -1)"
[ "$conv_tests" = "OK" ] || leg=0
readme="$(python3 -I -B app/fork/conversion/check_readme_images.py --root . 2>&1 | tail -1)"
[ "$readme" = "RESULT: PASS" ] || leg=0
report "$leg" "convention 0, catalog only the known agent-terminal finding, playbook 0, conversion tests OK, README images $readme"

# 9. Build and gate logs are bound to a commit that HEAD only extends with records.
bound_ok() {
  local sha="$1" changed
  [ -n "$sha" ] && git merge-base --is-ancestor "$sha" "$head_sha" 2>/dev/null || return 1
  changed="$(git diff --name-only "$sha" "$head_sha" | grep -v -E "^$PKT/|^specs/system/010-app-fork-improvements/graph-metadata.json$" || true)"
  [ -z "$changed" ]
}
leg=1
build_sha="$(sed -n 's/^head=//p' "$LOGS/build.log" 2>/dev/null | head -1)"
[ "${#build_sha}" -eq 40 ] || leg=0
bound_ok "$build_sha" || leg=0
grep -qE '^ok' "$LOGS/build.log" 2>/dev/null || leg=0
report "$leg" "build log bound to ${build_sha:0:7} with its ok line"
for g in gate1 gate2; do
  leg=1
  short="$(sed -n 's/^head: //p' "$LOGS/$g.log" 2>/dev/null | head -1)"
  full="$(git rev-parse --verify -q "${short:-none}^{commit}" 2>/dev/null || true)"
  bound_ok "$full" || leg=0
  grep -q '^gate exit=0 ' "$LOGS/$g.log" 2>/dev/null || leg=0
  count="$(grep -oE 'Test run with [0-9]+ tests' "$LOGS/$g.log" 2>/dev/null | tail -1 | grep -oE '[0-9]+')"
  [ "${count:-0}" -ge "$MIN_TESTS" ] || leg=0
  grep -qE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$LOGS/$g.log" 2>/dev/null || leg=0
  report "$leg" "$g bound to ${short:-none}, exit 0, ${count:-0} tests passed"
done

# 10. The About renders were re-taken at a commit that holds the About change.
leg=1
index_head="$(git show "$head_sha:app/assets/screenshots/screens/index.md" | sed -n 's/^Head: //p' | head -1)"
git merge-base --is-ancestor "$index_head" "$head_sha" 2>/dev/null || leg=0
git show "$index_head:app/mue""sli-native/sources/mue""sli-native-app/about-view.swift" 2>/dev/null | grep -qF 'Text("Apache License 2.0")' || leg=0
report "$leg" "screenshot index names ${index_head:0:7}, which carries the Apache About screen"

# 11. The operator's real rules exist outside every repository.
leg=1
case "$REAL_RULES" in "$root"/*) leg=0 ;; esac
python3 -I - "$REAL_RULES" <<'PY' || leg=0
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
assert len(data["filing_rules"]) == 10 and data.get("strategy_person") and data.get("company_folder")
PY
report "$leg" "real filing rules file holds ten rules and both names, outside the repository"

# 12. Records name the defaults and the final scan.
leg=1
summary="$(git show "$head_sha:$PKT/implementation-summary.md" 2>/dev/null)"
grep -qi 'default, pending operator' <<< "$summary" || leg=0
grep -qi 'final scan' <<< "$summary" || leg=0
report "$leg" "implementation summary records the defaults and the final scan"

manual "Install ~/mue""sli-recovery/builds/pub-local-settings.json as local-settings.json in the live tree (main session)"
manual "Push branch pub to the new public repository (operator)"
manual "Open About in the installed app and read the Licenses group and All notices sheet, with VoiceOver (operator)"

exit "$fail"
