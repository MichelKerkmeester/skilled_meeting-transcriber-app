#!/usr/bin/env bash
# Outcome check for the public release and licensing work. The shared landing
# check proves the packet committed, validated, mirrored and cited an alignment
# report. These legs read the landed commit, tie build and gate logs to it,
# verify the licensing and notice surfaces, the About screen, its test and its
# renders, and resolve the release tag to a commit that still holds the
# licensing files and release notes. Read-only and fast: no builds, tests or
# gate runs, and the only network calls are the tag listings on origin.
set -uo pipefail

# Match against text through a here-string: under pipefail, grep -q closing the pipe
# early makes a printf feeding it fail on large text and turns a match into a miss.
in_text() { local text="$1"; shift; grep "$@" <<< "$text"; }

root="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "FAIL not inside a git repository"
  exit 1
}
cd "$root" || {
  echo "FAIL cannot enter repository root"
  exit 1
}

fail=0
say() {
  echo "$1 $2"
  if [ "$1" = "FAIL" ]; then fail=1; fi
}
report() {
  if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi
}

pkt="specs/system/010-app-fork-improvements/079-public-release-and-licensing"
SCRATCH="$pkt/scratch"
SPEC_TRAILER="Spec: system/010-app-fork-improvements/079-public-release-and-licensing"
BASE_COMMIT="f7f3560"

tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/release-licensing-check.XXXXXX" 2>/dev/null || true)"
cleanup() {
  if [ -n "$tmp_dir" ] && [ -d "$tmp_dir" ]; then
    rm -rf "$tmp_dir"
  fi
}
trap cleanup EXIT

# Landed commit: every code, test, notice and evidence leg below reads this
# commit rather than a working tree that could carry uncommitted edits.
LANDED="$(git log origin/main --format=%H --grep="^${SPEC_TRAILER}\$" -n 1 2>/dev/null || true)"
if [ -n "$LANDED" ] \
  && in_text "$LANDED" -Eq '^[0-9a-f]{40}$' \
  && git cat-file -e "$LANDED^{commit}" 2>/dev/null; then
  say OK "landed commit ${LANDED:0:7} on origin/main carries this packet's Spec trailer"
else
  say FAIL "no commit on origin/main carries this packet's Spec trailer"
  exit 1
fi

# Resolve the flattened app layout once so every check uses the post-move tree.
if [ -d app/muesli-native ]; then
  APP=app
  PKG=app
  say OK "app layout is flattened with packages under app/"
else
  say FAIL "layout is not flattened yet: app/muesli-native is missing"
  exit 1
fi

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
WORKTREE_PATHS=(
  "${SOURCE_TEST_PATHS[@]}"
  "$APP/fork"
  "scripts"
  "tests"
  ".github"
)
TESTS_DIR="$PKG/muesli-native/tests/muesli-tests"
TEST_ROOT="$PKG/muesli-native/tests"

rev_exists() { git cat-file -e "$1:$2" 2>/dev/null; }
rev_nonempty() {
  local n
  n="$(git cat-file -s "$1:$2" 2>/dev/null)" || return 1
  in_text "$n" -Eq '^[0-9]+$' || return 1
  [ "$n" -gt 0 ]
}
rev_blob() { git show "$1:$2" 2>/dev/null; }
rev_has() { grep -qF -- "$3" <<< "$(rev_blob "$1" "$2" 2>/dev/null)"; }
rev_has_i() { grep -qiF -- "$3" <<< "$(rev_blob "$1" "$2" 2>/dev/null)"; }
rev_has_rei() { grep -qiE -- "$3" <<< "$(rev_blob "$1" "$2" 2>/dev/null)"; }
landed_exists() { rev_exists "$LANDED" "$1"; }
landed_nonempty() { rev_nonempty "$LANDED" "$1"; }
landed_blob() { rev_blob "$LANDED" "$1"; }

# Working tree leg: no uncommitted or untracked edit may sit beside the landed
# code and tests that the other legs read from the commit.
leg=1
if ! git diff --quiet origin/main -- "${WORKTREE_PATHS[@]}" 2>/dev/null; then leg=0; fi
untracked="$(git ls-files --others --exclude-standard -- "${WORKTREE_PATHS[@]}" 2>/dev/null || true)"
if [ -n "$untracked" ]; then leg=0; fi
report "$leg" "working tree matches origin/main on the packet's code and test paths with no untracked files"

# Root license keeps our MIT and the upstream Muesli MIT notice; the app
# license stays the upstream copy rather than being overwritten.
license_layout_ok() {
  local rev="$1" lic app_lic up upstream=0 count
  rev_nonempty "$rev" "LICENSE" || return 1
  lic="$(rev_blob "$rev" "LICENSE")" || return 1
  in_text "$lic" -qF -- 'MIT License' || return 1
  in_text "$lic" -qF -- 'Copyright (c) 2026 Michel Kerkmeester' || return 1
  in_text "$lic" -qF -- 'Permission is hereby granted' || return 1
  if in_text "$lic" -qF -- 'Copyright (c) 2026 Pranav Hari'; then
    count="$(in_text "$lic" -cF -- 'Permission is hereby granted' || true)"
    if [ "${count:-0}" -ge 2 ]; then upstream=1; fi
  fi
  if [ "$upstream" -eq 0 ]; then
    if in_text "$lic" -qF -- 'LICENSE-UPSTREAM-MIT' && rev_nonempty "$rev" "LICENSE-UPSTREAM-MIT"; then
      up="$(rev_blob "$rev" "LICENSE-UPSTREAM-MIT")" || return 1
      in_text "$up" -qF -- 'MIT License' || return 1
      in_text "$up" -qF -- 'Copyright (c) 2026 Pranav Hari' || return 1
      in_text "$up" -qF -- 'Permission is hereby granted' || return 1
      upstream=1
    fi
  fi
  [ "$upstream" -eq 1 ] || return 1
  rev_nonempty "$rev" "$APP/LICENSE" || return 1
  app_lic="$(rev_blob "$rev" "$APP/LICENSE")" || return 1
  in_text "$app_lic" -qF -- 'MIT License' || return 1
  in_text "$app_lic" -qF -- 'Copyright (c) 2026 Pranav Hari' || return 1
  in_text "$app_lic" -qF -- 'Permission is hereby granted' || return 1
  if in_text "$app_lic" -qF -- 'Michel Kerkmeester'; then return 1; fi
  return 0
}
leg=1
license_layout_ok "$LANDED" || leg=0
report "$leg" "root LICENSE has our MIT and the upstream Muesli MIT notice; app/LICENSE keeps the upstream MIT copy"

# The app NOTICE and every package-local license and notice keep the vendored
# Apache, MIT and model terms in place after the layout move.
notice_files_ok() {
  local rev="$1" f
  for f in \
    "$APP/NOTICE" \
    "$APP/muesli-native/sources/muesli-core/qwen3-asr/LICENSE-Apache-2.0" \
    "$APP/ai-elements-swift/LICENSE" \
    "$APP/ai-elements-swift/NOTICE" \
    "$APP/ai-elements-swift/licenses/AI-Elements-LICENSE" \
    "$APP/ai-elements-swift/licenses/Lucide-LICENSE" \
    "$APP/muesli-native/sources/gemma-audio-evaluation/LICENSE" \
    "$APP/muesli-native/sources/muesli-llm/LICENSE" \
    "$APP/muesli-native/sources/muesli-native-app/resources/licenses/MLX-Swift-MIT.txt" \
    "$APP/muesli-native/sources/muesli-native-app/resources/licenses/MLX-Swift-LM-MIT.txt" \
    "$APP/muesli-native/sources/muesli-native-app/resources/licenses/Swift-Transformers-Apache-2.0.txt" \
    "$APP/muesli-native/sources/muesli-native-app/resources/licenses/XGrammar-Apache-2.0.txt" \
    "$APP/muesli-native/sources/muesli-native-app/resources/licenses/XGrammar-NOTICE.txt" \
    "$APP/muesli-native/sources/muesli-native-app/resources/licenses/Phonon-2.5-CC-BY-4.0.txt" \
    "$APP/muesli-native/sources/muesli-native-app/resources/licenses/Phonon-2.5-NOTICE.txt" \
    "$APP/muesli-native/sources/muesli-native-app/resources/fonts/OFL.txt" \
    "$APP/muesli-native/sources/muesli-core/resources/ZIPFoundation-LICENSE.txt" \
    "$APP/muesli-native/sources/muesli-core/resources/med-asr/LICENSE.txt" \
    "$APP/muesli-native/sources/muesli-core/resources/med-asr/PROHIBITED_USE_POLICY.txt"
  do
    rev_nonempty "$rev" "$f" || return 1
  done
  rev_has "$rev" "$APP/NOTICE" 'FluidAudio' || return 1
  rev_has_i "$rev" "$APP/NOTICE" 'Apache License' || return 1
  rev_has "$rev" "$APP/NOTICE" 'AI Elements' || return 1
  rev_has "$rev" "$APP/NOTICE" 'SwiftTerm' || return 1
  rev_has "$rev" "$APP/NOTICE" 'Parakeet' || return 1
  rev_has "$rev" "$APP/muesli-native/sources/muesli-core/qwen3-asr/LICENSE-Apache-2.0" 'Apache License' || return 1
  rev_has "$rev" "$APP/muesli-native/sources/muesli-core/qwen3-asr/LICENSE-Apache-2.0" 'Version 2.0' || return 1
  rev_has "$rev" "$APP/ai-elements-swift/LICENSE" 'Apache License' || return 1
  rev_has "$rev" "$APP/ai-elements-swift/NOTICE" 'Vercel' || return 1
  rev_has "$rev" "$APP/ai-elements-swift/NOTICE" 'Lucide' || return 1
  rev_has "$rev" "$APP/ai-elements-swift/licenses/Lucide-LICENSE" 'ISC License' || return 1
  rev_has "$rev" "$APP/muesli-native/sources/gemma-audio-evaluation/LICENSE" 'Apache License' || return 1
  rev_has "$rev" "$APP/muesli-native/sources/gemma-audio-evaluation/LICENSE" 'Hugging Face' || return 1
  rev_has "$rev" "$APP/muesli-native/sources/muesli-llm/LICENSE" 'MIT License' || return 1
  rev_has "$rev" "$APP/muesli-native/sources/muesli-llm/LICENSE" 'eastriver' || return 1
  rev_has "$rev" "$APP/muesli-native/sources/muesli-native-app/resources/fonts/OFL.txt" 'SIL Open Font License' || return 1
  rev_has "$rev" "$APP/muesli-native/sources/muesli-core/resources/ZIPFoundation-LICENSE.txt" 'MIT License' || return 1
  rev_has_i "$rev" "$APP/muesli-native/sources/muesli-core/resources/med-asr/LICENSE.txt" 'HAI-DEF' || return 1
  return 0
}
leg=1
notice_files_ok "$LANDED" || leg=0
report "$leg" "app NOTICE and package license and notice files carry the vendored Apache, MIT and model terms"

# One top-level notice file must attribute upstream Muesli and every component
# the inventory names, with an Apache change statement and license pointers.
third_party_notices_ok() {
  local rev="$1" notice_text pat
  rev_nonempty "$rev" THIRD-PARTY-NOTICES || return 1
  notice_text="$(rev_blob "$rev" THIRD-PARTY-NOTICES)" || return 1
  while IFS= read -r pat; do
    [ -n "$pat" ] || continue
    in_text "$notice_text" -qiE -- "$pat" || return 1
  done <<'PATTERNS'
Muesli
Pranav Hari
(^|[^A-Za-z])MIT([^A-Za-z]|$)
FluidAudio
Qwen3
Apache
Version 2\.0|Apache-2\.0
AI Elements
Vercel
Lucide
Gemma
Hugging Face|HuggingFace
SwiftTerm
LLM\.swift|eastriver|obra
WhisperKit|argmax
Meeting[ -]?Transcriber|pasrom
ZIPFoundation
Argument[ -]?Parser|swift-argument-parser
Sparkle
dtln
LocalVQE
Parakeet
Phonon
MedASR
(^|[^A-Za-z])Inter([^A-Za-z]|$)|Inter Project
XGrammar
MLX
modif|change statement|4\(b\)
LICENSE
NOTICE
PATTERNS
  return 0
}
leg=1
third_party_notices_ok "$LANDED" || leg=0
report "$leg" "top-level THIRD-PARTY-NOTICES covers upstream Muesli, the vendored Apache components and the bundled third-party notices"

# About must credit app MIT and upstream Muesli by Pranav Hari, list the full
# third-party set with model terms, link our repository and drop upstream links.
about_ok() {
  local rev="$1" about_dir about about_text f base blob pat
  about_dir="$PKG/muesli-native/sources/muesli-native-app"
  about="$about_dir/about-view.swift"
  rev_nonempty "$rev" "$about" || return 1
  about_text="$(rev_blob "$rev" "$about")" || return 1
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    [ "$f" = "$about" ] && continue
    base="$(printf '%s' "${f##*/}" | tr '[:upper:]' '[:lower:]')"
    case "$base" in
      *acknowledg*|*licen*|*notice*|*credit*)
        blob="$(rev_blob "$rev" "$f" 2>/dev/null || true)"
        about_text="$about_text
$blob"
        ;;
    esac
  done < <(git ls-tree -r --name-only "$rev" -- "$about_dir" 2>/dev/null \
    | awk -v d="$about_dir/" 'index($0,d)==1 && substr($0,length(d)+1) !~ /\// {print}' \
    | LC_ALL=C sort)
  if ! in_text "$about_text" -qE '(^|[^A-Za-z])MIT([^A-Za-z]|$)'; then return 1; fi
  while IFS= read -r pat; do
    [ -n "$pat" ] || continue
    in_text "$about_text" -qiE -- "$pat" || return 1
  done <<'PATTERNS'
Muesli
Pranav Hari
FluidAudio
LocalVQE
WhisperKit
MLX
Hugging Face
XGrammar
Inter
AI Elements
Lucide
SwiftTerm
LLM\.swift|eastriver
Meeting[ -]?Transcriber|pasrom
ZIPFoundation
Argument[ -]?Parser|swift-argument-parser
Sparkle
dtln
MedASR
Phonon
Parakeet
THIRD-PARTY-NOTICES|Third[ -]?Party[ -]?Notices|ThirdPartyNotices|Permission is hereby granted|Apache License|Full [Nn]otices|All [Nn]otices|[Nn]otice [Vv]iew
PATTERNS
  in_text "$about_text" -qE 'https://github\.com/' || return 1
  if in_text "$about_text" -qiE 'Muesli-HQ/muesli|buymeacoffee\.com/phequals7|muesli\.works'; then return 1; fi
  return 0
}
leg=1
about_ok "$LANDED" || leg=0
report "$leg" "About screen Swift source credits app MIT, upstream Muesli by Pranav Hari, the complete third-party list and model terms with our repository link"

# Every tracked source file carries an SPDX header, the vendored Apache files
# carry Apache-2.0, the LLM wrapper keeps MIT, and no tracking id enters them.
leg=1
missing="$(git grep -L 'SPDX-License-Identifier:' "$LANDED" -- '*.swift' '*.sh' '*.py' '*.m' '*.h' '*.c' \
  ':(exclude)specs/**' ':(exclude)meeting-notes/**' \
  ':(exclude)**/Package.swift' ':(exclude)app/fork/conversion/testdata/**' 2>/dev/null || true)"
if [ -n "$missing" ]; then leg=0; fi
bad_spdx="$(git grep -nE 'SPDX-License-Identifier:.*(specs/|T[0-9]{3}|CHK-|0[0-9]{2}-)' "$LANDED" -- \
  '*.swift' '*.sh' '*.py' '*.m' '*.h' '*.c' \
  ':(exclude)specs/**' ':(exclude)meeting-notes/**' 2>/dev/null || true)"
if [ -n "$bad_spdx" ]; then leg=0; fi
for dir in \
  "$PKG/muesli-native/sources/muesli-core/qwen3-asr" \
  "$PKG/muesli-native/sources/gemma-audio-evaluation"
do
  files="$(git ls-tree -r --name-only "$LANDED" -- "$dir" 2>/dev/null | grep '\.swift$' || true)"
  if [ -z "$files" ]; then leg=0; fi
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    grep -qE 'SPDX-License-Identifier:[[:space:]]*Apache-2\.0([^A-Za-z0-9.-]|$)' <<< "$(rev_blob "$LANDED" "$f" 2>/dev/null)" || leg=0
  done <<< "$files"
done
files="$(git ls-tree -r --name-only "$LANDED" -- "$APP/ai-elements-swift/sources" 2>/dev/null | grep '\.swift$' || true)"
if [ -z "$files" ]; then leg=0; fi
while IFS= read -r f; do
  [ -n "$f" ] || continue
  if [ "${f##*/}" = "ai-icon.swift" ]; then
    grep -qE 'SPDX-License-Identifier:[[:space:]]*(Apache-2\.0|ISC|MIT)([^A-Za-z0-9.-]|$)' <<< "$(rev_blob "$LANDED" "$f" 2>/dev/null)" || leg=0
  else
    grep -qE 'SPDX-License-Identifier:[[:space:]]*Apache-2\.0([^A-Za-z0-9.-]|$)' <<< "$(rev_blob "$LANDED" "$f" 2>/dev/null)" || leg=0
  fi
done <<< "$files"
files="$(git ls-tree -r --name-only "$LANDED" -- "$PKG/muesli-native/sources/muesli-llm" 2>/dev/null | grep '\.swift$' || true)"
if [ -z "$files" ]; then leg=0; fi
while IFS= read -r f; do
  [ -n "$f" ] || continue
  grep -qE 'SPDX-License-Identifier:[[:space:]]*MIT([^A-Za-z0-9.-]|$)' <<< "$(rev_blob "$LANDED" "$f" 2>/dev/null)" || leg=0
done <<< "$files"
rev_has "$LANDED" "$PKG/muesli-native/sources/muesli-llm/LICENSE" 'eastriver' || leg=0
report "$leg" "tracked source files carry SPDX headers with Apache-2.0 on vendored Apache files, MIT on the LLM wrapper, and no tracking ids in those comments"

# A log is evidence for this change only when its head line names a commit
# equal to the landed one or an ancestor with no app source or test change
# between them, so a log from another tree or code state cannot be reused.
log_head_bound() {
  local log="$1" lines line sha
  [ -n "${LANDED:-}" ] && [ -s "$log" ] || return 1
  lines="$(grep -E '^head=' "$log" 2>/dev/null || true)"
  [ -n "$lines" ] || return 1
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    in_text "$line" -Eq '^head=[0-9a-f]{40}$' || return 1
    sha="${line#head=}"
    if [ "$sha" = "$LANDED" ]; then continue; fi
    git cat-file -e "$sha^{commit}" 2>/dev/null || return 1
    git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
    git diff --quiet "$sha" "$LANDED" -- "${SOURCE_TEST_PATHS[@]}" 2>/dev/null || return 1
  done <<< "$lines"
  return 0
}

resolve_log() {
  local name="$1" f
  for f in "$SCRATCH/$name" "$SCRATCH/land-logs/$name" "$SCRATCH/logs/$name" "$SCRATCH/tg-logs/$name"; do
    if [ -s "$f" ]; then printf '%s\n' "$f"; return 0; fi
  done
  f="$(find "$SCRATCH" -maxdepth 4 -type f -name "$name" 2>/dev/null | LC_ALL=C sort | sed -n '1p')"
  if [ -n "$f" ] && [ -s "$f" ]; then printf '%s\n' "$f"; return 0; fi
  return 1
}
build_log="$(resolve_log build.log || true)"
gate1_log="$(resolve_log gate1.log || true)"
gate2_log="$(resolve_log gate2.log || true)"

# Build log must hold the fork builder's exact verified-app ok line and a head
# line bound to the landed commit.
leg=1
if [ -z "$build_log" ] || ! log_head_bound "$build_log"; then leg=0; fi
if [ "$leg" -eq 1 ]; then
  grep -Eq '^ok[[:space:]]+[^:]+: signature, [^,]+, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$build_log" 2>/dev/null || leg=0
fi
report "$leg" "build log carries a head bound to the landed commit and the fork ok line"

# Baseline counts come from the packet records or the packet work folder; when
# none is recorded, positive matching totals still prove a real test run.
baseline_pair() {
  LANDED="$LANDED" PKT="$pkt" SCRATCH="$SCRATCH" python3 - <<'PY' 2>/dev/null
import os
import re
import subprocess
import sys

landed = os.environ.get("LANDED", "")
pkt = os.environ.get("PKT", "")
scratch = os.environ.get("SCRATCH", "")
sources = []
for name in ("baseline.txt", "gate-before.log", "gate-before.txt"):
    path = os.path.join(scratch, name)
    if os.path.isfile(path):
        try:
            sources.append(open(path, encoding="utf-8", errors="replace").read())
        except OSError:
            pass
for doc in (
    "implementation-summary.md",
    "plan.md",
    "spec.md",
    "tasks.md",
    "checklist.md",
    "acceptance-criteria.md",
    "goal.md",
):
    done = subprocess.run(
        ["git", "show", f"{landed}:{pkt}/{doc}"],
        capture_output=True,
        text=True,
    )
    if done.returncode == 0 and done.stdout.strip():
        sources.append(done.stdout)

pairs = []
for text in sources:
    for line in text.splitlines():
        if "baseline" not in line.lower():
            continue
        match = re.search(r"(\d+)\s+tests?\b.*?(\d+)\s+suites?\b", line, re.I)
        if match:
            pairs.append((int(match.group(1)), int(match.group(2))))
            continue
        mt = re.search(r"tests?\s*[=:]\s*(\d+)", line, re.I)
        ms = re.search(r"suites?\s*[=:]\s*(\d+)", line, re.I)
        if mt and ms:
            pairs.append((int(mt.group(1)), int(ms.group(1))))
if not pairs:
    for text in sources:
        match = re.search(r"(\d+)\s+tests?[^\n]*?(\d+)\s+suites?", text, re.I)
        if match:
            pairs.append((int(match.group(1)), int(match.group(2))))
            break
        mt = re.search(r"(?:baseline[_\s-]*)?tests?\s*[=:]\s*(\d+)", text, re.I)
        ms = re.search(r"(?:baseline[_\s-]*)?suites?\s*[=:]\s*(\d+)", text, re.I)
        if mt and ms:
            pairs.append((int(mt.group(1)), int(ms.group(1))))
            break
if pairs:
    tests, suites = pairs[0]
    print(f"{tests} {suites}")
    sys.exit(0)
sys.exit(1)
PY
}

# Two passing gate logs must share test and suite totals, sit at or above the
# recorded baseline, show zero failed tests and name every added suite as passed.
gate_counts() {
  local log="$1" line tests suites
  line="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" 2>/dev/null | tail -n 1 || true)"
  [ -n "$line" ] || return 1
  tests="$(printf '%s\n' "$line" | awk '{print $4}')"
  suites="$(printf '%s\n' "$line" | awk '{print $7}')"
  printf '%s %s\n' "$tests" "$suites"
}
gate_log_ok() {
  local log="$1" last
  [ -n "${LANDED:-}" ] && [ -n "$log" ] && [ -s "$log" ] || return 1
  log_head_bound "$log" || return 1
  last="$(tail -n 1 "$log" 2>/dev/null || true)"
  in_text "$last" -Eq '^gate exit=0 seconds=[0-9]+$' || return 1
  if grep -Eq '^gate exit=[1-9][0-9]* seconds=' "$log" 2>/dev/null; then return 1; fi
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" 2>/dev/null || return 1
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Test run with [0-9]+ tests.* failed|Suite "[^"]+" failed|Test "[^"]+" failed|recorded an issue|Test Case .* failed|Executed [0-9]+ tests, with [1-9][0-9]* failures|[1-9][0-9]* tests? failed|failing tests?: [1-9]' "$log" 2>/dev/null; then
    return 1
  fi
  return 0
}
suite_names_at() {
  local rev="$1"
  [ -n "$rev" ] || return 0
  git grep -h -E '@Suite[[:space:]]*\(' "$rev" -- "$TEST_ROOT" 2>/dev/null \
    | sed -nE 's/.*@Suite[[:space:]]*\([[:space:]]*"([^"]+)".*/\1/p' \
    | LC_ALL=C sort -u || true
}
earliest="$(git log origin/main --format=%H --grep="^${SPEC_TRAILER}\$" 2>/dev/null | tail -n 1 || true)"
PACKET_PARENT=""
if [ -n "$earliest" ]; then
  PACKET_PARENT="$(git rev-parse "${earliest}^" 2>/dev/null || true)"
fi
if [ -z "$PACKET_PARENT" ]; then PACKET_PARENT="$BASE_COMMIT"; fi

leg=1
if [ -z "$gate1_log" ] || [ -z "$gate2_log" ] || [ "$gate1_log" = "$gate2_log" ]; then leg=0; fi
if [ "$leg" -eq 1 ]; then
  gate_log_ok "$gate1_log" || leg=0
  gate_log_ok "$gate2_log" || leg=0
fi
if [ "$leg" -eq 1 ]; then
  c1="$(gate_counts "$gate1_log" || true)"
  c2="$(gate_counts "$gate2_log" || true)"
  [ -n "$c1" ] && [ "$c1" = "$c2" ] || leg=0
fi
if [ "$leg" -eq 1 ]; then
  tests="${c1%% *}"
  suites="${c1##* }"
  if [ -n "$tmp_dir" ] && [ -d "$tmp_dir" ]; then
    base_pair="$(baseline_pair || true)"
    base_tests=""
    base_suites=""
    if [ -n "$base_pair" ]; then
      base_tests="${base_pair%% *}"
      base_suites="${base_pair##* }"
    fi
    if [ -n "$base_tests" ] && [ -n "$base_suites" ]; then
      if [ "$tests" -lt "$base_tests" ] || [ "$suites" -lt "$base_suites" ]; then leg=0; fi
    else
      if [ "$tests" -le 0 ] || [ "$suites" -le 0 ]; then leg=0; fi
    fi
    if [ "$leg" -eq 1 ]; then
      landed_suites="$(suite_names_at "$LANDED")"
      parent_suites="$(suite_names_at "$PACKET_PARENT")"
      in_text "$parent_suites" . | LC_ALL=C sort -u > "$tmp_dir/parent-suites.txt" || true
      in_text "$landed_suites" . | LC_ALL=C sort -u > "$tmp_dir/landed-suites.txt" || true
      added_suites="$(comm -13 "$tmp_dir/parent-suites.txt" "$tmp_dir/landed-suites.txt" 2>/dev/null || true)"
      while IFS= read -r suite; do
        [ -n "$suite" ] || continue
        git grep -qF "@Suite(\"$suite\"" "$LANDED" -- "$TEST_ROOT" 2>/dev/null || leg=0
        grep -Fq "Suite \"$suite\" passed" "$gate1_log" 2>/dev/null || leg=0
        grep -Fq "Suite \"$suite\" passed" "$gate2_log" 2>/dev/null || leg=0
      done <<< "$added_suites"
    fi
  else
    leg=0
  fi
fi
report "$leg" "two gate logs carry bound head lines, exit 0 with zero failed tests, matching counts at or above the recorded baseline and every added suite passed"

# About behaviour test: the landed test file must carry a named test function
# for the acknowledgements behaviour and its suite must pass in both gate logs.
landed_tests_cover() {
  local rev="$1" path="$2"
  shift 2
  python3 - "$rev" "$path" "$@" <<'PY' 2>/dev/null
import re
import subprocess
import sys

rev, path = sys.argv[1], sys.argv[2]
patterns = sys.argv[3:]
try:
    text = subprocess.check_output(
        ["git", "show", f"{rev}:{path}"], stderr=subprocess.DEVNULL
    ).decode("utf-8", "replace")
except Exception:
    sys.exit(1)
lines = text.splitlines()
funcs = []
index = 0
while index < len(lines):
    if not re.match(r'^\s*@Test\b', lines[index]):
        index += 1
        continue
    cursor = index
    match = None
    while cursor < len(lines):
        match = re.search(r'\bfunc\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(', lines[cursor])
        if match:
            break
        cursor += 1
    if not match or cursor >= len(lines):
        index += 1
        continue
    name = match.group(1)
    indent = re.match(r'^(\s*)', lines[cursor]).group(1)
    end = cursor
    if '{' not in lines[cursor]:
        end = cursor + 1
        while end < len(lines) and '{' not in lines[end]:
            end += 1
    if end >= len(lines):
        index = cursor + 1
        continue
    close = re.compile(r'^' + re.escape(indent) + r'\}\s*(?://.*)?$')
    end += 1
    while end < len(lines) and not close.match(lines[end]):
        end += 1
    if end >= len(lines):
        end = len(lines) - 1
    span = '\n'.join(lines[index:end + 1])
    span = re.sub(r'/\*.*?\*/', ' ', span, flags=re.S)
    span = re.sub(r'//[^\n]*', ' ', span)
    funcs.append((name, span))
    index = end + 1
if not funcs:
    sys.exit(1)
for pattern in patterns:
    regex = re.compile(pattern, re.I)
    if not any(regex.search(name) or regex.search(span) for name, span in funcs):
        sys.exit(1)
sys.exit(0)
PY
}
leg=1
about_test_rel="$TESTS_DIR/about-acknowledgements-tests.swift"
if ! landed_nonempty "$about_test_rel"; then leg=0; fi
if [ "$leg" -eq 1 ]; then
  landed_tests_cover "$LANDED" "$about_test_rel" 'acknowledg|parity|notice|licen|credit' || leg=0
fi
if [ "$leg" -eq 1 ]; then
  about_suites="$(git grep -h -E '@Suite[[:space:]]*\(' "$LANDED" -- "$about_test_rel" 2>/dev/null \
    | sed -nE 's/.*@Suite[[:space:]]*\([[:space:]]*"([^"]+)".*/\1/p' \
    | LC_ALL=C sort -u || true)"
  if [ -z "$about_suites" ]; then
    about_suites="$(landed_blob "$about_test_rel" 2>/dev/null \
      | sed -nE 's/.*(struct|final class|class)[[:space:]]+([A-Za-z0-9_]*[Tt]ests).*/\2/p' \
      | LC_ALL=C sort -u || true)"
  fi
  if [ -z "$about_suites" ]; then leg=0; fi
  while IFS= read -r suite; do
    [ -n "$suite" ] || continue
    git grep -qF "$suite" "$LANDED" -- "$TEST_ROOT" 2>/dev/null || leg=0
    grep -Fq "Suite \"$suite\" passed" "$gate1_log" 2>/dev/null || leg=0
    grep -Fq "Suite \"$suite\" passed" "$gate2_log" 2>/dev/null || leg=0
  done <<< "$about_suites"
fi
report "$leg" "About acknowledgements test has a named test function at the landed commit and its suite passed in both gate logs"

# Render evidence: the About render pages must exist as real non-blank PNGs,
# at the landed commit or in a recorded render folder, and differ from the base
# blob because the screen changed. Prose notes alone are never evidence.
leg=1
if [ -z "$tmp_dir" ] || [ ! -d "$tmp_dir" ]; then
  leg=0
else
  if ! LANDED="$LANDED" BASE="$BASE_COMMIT" ROOT="$root" PKT="$pkt" SCRATCH="$SCRATCH" TMP="$tmp_dir" python3 - <<'PY' 2>/dev/null
import io
import os
import re
import subprocess
import sys

landed = os.environ["LANDED"]
base = os.environ["BASE"]
root = os.environ["ROOT"]
pkt = os.environ["PKT"]
scratch = os.environ["SCRATCH"]
tmp = os.environ["TMP"]
shots = ("23-about", "23-about-full")
rel_dir = "app/assets/screenshots/screens/dark"
forbidden = ("Library/Application Support/Muesli", "meeting-notes/", "local-settings.json", "config.json")

try:
    from PIL import Image, ImageStat
except Exception:
    sys.exit(1)


def git(*args):
    return subprocess.run(["git", *args], capture_output=True)


def show(ref, path):
    result = git("show", f"{ref}:{path}")
    return result.stdout if result.returncode == 0 else None


def base_blob(rel):
    candidates = [rel]
    if rel.startswith("app/"):
        candidates.append("muesli-app/" + rel[4:])
    for path in candidates:
        data = show(base, path)
        if data is not None:
            return data
    tree = git("ls-tree", "-r", "--name-only", base)
    if tree.returncode == 0:
        name = os.path.basename(rel)
        for path in tree.stdout.decode("utf-8", "replace").splitlines():
            if path.endswith("/screens/dark/" + name):
                data = show(base, path)
                if data is not None:
                    return data
    return None


def variance(data):
    with Image.open(io.BytesIO(data)) as image:
        if image.format != "PNG":
            raise ValueError("not png")
        return ImageStat.Stat(image.convert("L")).var[0]


sources = []
landed_ok = True
for shot in shots:
    rel = f"{rel_dir}/{shot}.png"
    data = show(landed, rel)
    if data is None:
        landed_ok = False
        break
    sources.append((shot, rel, "landed", data))
if not landed_ok:
    sources = []
    texts = []
    summary = show(landed, f"{pkt}/implementation-summary.md")
    if summary is not None:
        texts.append(summary.decode("utf-8", "replace"))
    work_summary = os.path.join(root, pkt, "implementation-summary.md")
    if os.path.isfile(work_summary):
        try:
            texts.append(open(work_summary, encoding="utf-8", errors="replace").read())
        except OSError:
            pass
    if os.path.isdir(scratch):
        for dirpath, dirnames, filenames in os.walk(scratch):
            rel_depth = os.path.relpath(dirpath, scratch).count(os.sep)
            if rel_depth >= 4:
                dirnames[:] = []
            for filename in filenames:
                if not filename.endswith((".log", ".txt", ".md")):
                    continue
                path = os.path.join(dirpath, filename)
                try:
                    if os.path.getsize(path) <= 2_000_000:
                        texts.append(open(path, encoding="utf-8", errors="replace").read())
                except OSError:
                    pass
    candidate_dirs = []
    seen = set()

    def add_dir(path):
        if not path:
            return
        if any(token in path for token in forbidden):
            return
        try:
            real = os.path.realpath(path)
        except OSError:
            return
        if os.path.isdir(real) and real not in seen:
            seen.add(real)
            candidate_dirs.append(real)

    for text in texts:
        for line in text.splitlines():
            match = re.search(r"wrote\s+\d+\s+pictures\s+to\s+(\S+)", line)
            tokens = []
            if match:
                tokens.append(match.group(1))
            tokens.extend(re.findall(r"[A-Za-z0-9_./~-]+", line))
            for raw in tokens:
                token = raw.strip("`\"'(),;:[]{}")
                if not token:
                    continue
                if not ("render" in token.lower() or "/" in token or token.endswith(".png")):
                    continue
                if any(part in token for part in forbidden):
                    continue
                if os.path.isabs(token):
                    if os.path.isdir(token):
                        add_dir(token)
                    elif os.path.isfile(token):
                        add_dir(os.path.dirname(token))
                    continue
                for base_dir in (root, os.path.join(root, pkt), scratch):
                    path = os.path.join(base_dir, token)
                    if os.path.isdir(path):
                        add_dir(path)
                    elif os.path.isfile(path):
                        add_dir(os.path.dirname(path))
    for name in ("renders", "render", "about-render", "screens", "dark"):
        add_dir(os.path.join(scratch, name))
    if os.path.isdir(scratch):
        for dirpath, dirnames, filenames in os.walk(scratch):
            depth = os.path.relpath(dirpath, scratch).count(os.sep)
            if depth >= 4:
                dirnames[:] = []
            if "render" in os.path.basename(dirpath).lower():
                add_dir(dirpath)
    found = None
    for directory in candidate_dirs:
        found_paths = {}
        for shot in shots:
            name = f"{shot}.png"
            for sub in ("", "dark", "screens/dark", f"{rel_dir}"):
                candidate = os.path.join(directory, sub, name)
                if os.path.isfile(candidate):
                    found_paths[shot] = candidate
                    break
        if len(found_paths) == len(shots):
            found = found_paths
            break
    if found is None:
        for directory in candidate_dirs:
            found_paths = {}
            for dirpath, dirnames, filenames in os.walk(directory):
                depth = os.path.relpath(dirpath, directory).count(os.sep)
                if depth >= 5:
                    dirnames[:] = []
                for shot in shots:
                    if f"{shot}.png" in filenames:
                        found_paths.setdefault(shot, os.path.join(dirpath, f"{shot}.png"))
            if len(found_paths) == len(shots):
                found = found_paths
                break
    if found is None:
        sys.exit(1)
    for shot in shots:
        path = found[shot]
        if any(token in path for token in forbidden):
            sys.exit(1)
        try:
            data = open(path, "rb").read()
        except OSError:
            sys.exit(1)
        sources.append((shot, f"{rel_dir}/{shot}.png", "folder", data))

for shot, rel, source, data in sources:
    old = base_blob(rel)
    if old is not None and old == data:
        sys.exit(1)
    try:
        value = variance(data)
    except Exception:
        sys.exit(1)
    if value < 20.0:
        sys.exit(1)
sys.exit(0)
PY
  then
    leg=0
  fi
fi
report "$leg" "About render pages are non-blank PNGs changed from the base blob at the landed commit or in a recorded render folder"

# Public release tag: resolve the tag's peeled target and require it to be the
# landed commit or a later origin/main commit that still holds the licensing
# files. The tag name follows the app version read from the landed builder.
origin_url="$(git remote get-url origin 2>/dev/null || true)"
tags=""
tag=""
tag_target=""
leg=1
if [ -z "$origin_url" ]; then leg=0; fi
case "$origin_url" in
  *Muesli-HQ/muesli*) leg=0 ;;
  *github.com*) ;;
  *) leg=0 ;;
esac
if [ "$leg" -eq 1 ]; then
  tags="$(timeout 20 git ls-remote --tags origin 2>/dev/null)"
  tag_rc=$?
  if [ "$tag_rc" -ne 0 ] || [ -z "$tags" ]; then leg=0; fi
fi
if [ "$leg" -eq 1 ]; then
  version=""
  build_script="$APP/scripts/build_native_app.sh"
  if rev_nonempty "$LANDED" "$build_script"; then
    version="$(rev_blob "$LANDED" "$build_script" 2>/dev/null \
      | sed -n 's/^DEFAULT_APP_VERSION="\([^"]*\)".*/\1/p' \
      | sed -n '1p')"
    version="${version#v}"
  fi
  if [ -n "$version" ]; then
    if awk '{print $2}' <<< "$tags" | grep -Fxq "refs/tags/v${version}"; then
      tag="v${version}"
    elif awk '{print $2}' <<< "$tags" | grep -Fxq "refs/tags/${version}"; then
      tag="${version}"
    else
      leg=0
    fi
  else
    if awk '{print $2}' <<< "$tags" | grep -Eq '^refs/tags/v?0\.8\.6(\^\{\})?$'; then leg=0; fi
    tag="$(printf '%s\n' "$tags" | awk '{print $2}' \
      | grep -E '^refs/tags/v?[0-9]+\.[0-9]+\.[0-9]+(\.[0-9]+)?$' \
      | sed 's|^refs/tags/||' | LC_ALL=C sort | tail -n 1 || true)"
    if [ -z "$tag" ]; then leg=0; fi
  fi
fi
tag_target_of() {
  local name="$1" ref t
  ref="refs/tags/$name"
  t="$(printf '%s\n' "$tags" | awk -v want="${ref}^{}" '$2==want && !done {print $1; done=1}')"
  if [ -z "$t" ]; then
    t="$(printf '%s\n' "$tags" | awk -v want="$ref" '$2==want && !done {print $1; done=1}')"
  fi
  printf '%s\n' "$t"
}
if [ "$leg" -eq 1 ]; then
  tag_target="$(tag_target_of "$tag")"
  if [ -z "$tag_target" ]; then leg=0; fi
fi
if [ "$leg" -eq 1 ]; then
  if ! in_text "$tag_target" -Eq '^[0-9a-f]{40}$'; then leg=0; fi
fi
if [ "$leg" -eq 1 ]; then
  if ! git cat-file -e "$tag_target^{commit}" 2>/dev/null; then leg=0; fi
fi
if [ "$leg" -eq 1 ]; then
  if [ "$tag_target" != "$LANDED" ]; then
    if ! git merge-base --is-ancestor "$LANDED" "$tag_target" 2>/dev/null; then leg=0; fi
    if ! git merge-base --is-ancestor "$tag_target" origin/main 2>/dev/null; then leg=0; fi
  fi
fi
if [ "$leg" -eq 1 ]; then
  license_layout_ok "$tag_target" || leg=0
  notice_files_ok "$tag_target" || leg=0
  third_party_notices_ok "$tag_target" || leg=0
fi
report "$leg" "public origin carries release tag '${tag:-unknown}' whose target is the landed commit or a later origin/main commit that still holds the licensing files"

# Release notes: the packet names docs/release-notes, so the tag target must
# carry a non-empty release notes file crediting upstream Muesli MIT and
# linking LICENSE and THIRD-PARTY-NOTICES.
leg=1
if [ -z "$tag_target" ]; then leg=0; fi
if [ "$leg" -eq 1 ]; then
  notes_files="$(git ls-tree -r --name-only "$tag_target" -- docs/release-notes 2>/dev/null || true)"
  notes_ok=0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    rev_nonempty "$tag_target" "$f" || continue
    notes_text="$(rev_blob "$tag_target" "$f" 2>/dev/null || true)"
    if in_text "$notes_text" -qiE 'muesli' \
      && in_text "$notes_text" -qiE 'MIT' \
      && in_text "$notes_text" -qiE 'LICENSE' \
      && in_text "$notes_text" -qiE 'THIRD-PARTY-NOTICES|THIRD PARTY NOTICES'; then
      notes_ok=1
      break
    fi
  done <<< "$notes_files"
  if [ "$notes_ok" -ne 1 ]; then leg=0; fi
fi
report "$leg" "release notes named by the packet exist at the tag target with upstream Muesli MIT credit and LICENSE and THIRD-PARTY-NOTICES links"

# Packet closure stays the single leg that reads packet closure documents,
# resolved from the landed commit rather than the working tree.
leg=1
for doc in goal.md spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md; do
  landed_nonempty "$pkt/$doc" || leg=0
done
if [ "$leg" -eq 1 ]; then
  ac="$(landed_blob "$pkt/acceptance-criteria.md" 2>/dev/null || true)"
  if in_text "$ac" -q '| Unmet |'; then leg=0; fi
  in_text "$ac" -q '\*\*Closeable:\*\* Yes' || leg=0
  tasks_text="$(landed_blob "$pkt/tasks.md" 2>/dev/null || true)"
  checklist_text="$(landed_blob "$pkt/checklist.md" 2>/dev/null || true)"
  if in_text "$tasks_text" -q '^- \[ \]'; then leg=0; fi
  if in_text "$checklist_text" -q '^- \[ \]'; then leg=0; fi
fi
report "$leg" "packet documents exist at the landed commit and record closed acceptance, tasks and checklist"

exit "$fail"
