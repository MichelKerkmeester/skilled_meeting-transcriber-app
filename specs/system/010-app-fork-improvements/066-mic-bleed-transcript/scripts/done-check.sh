#!/usr/bin/env bash
# Outcome check for the microphone bleed repair that the generic landing check
# cannot see: filter and line cap wiring, echo reference alignment, settings
# and repair surfaces, records, evidence logs, diagnostics and the landing
# install record. Every code and test leg reads the landed commit rather than
# the working tree, and every build or gate log must carry a commit sha tied to
# that commit, so uncommitted edits or invented logs cannot satisfy a leg.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "FAIL not in a git repository"
  exit 1
}
cd "$root" || exit 1

PKT="specs/system/010-app-fork-improvements/066-mic-bleed-transcript"

fail=0
say() {
  printf '%s %s\n' "$1" "$2"
  [ "$1" = "FAIL" ] && fail=1
}

# The fork layout is flattened by an earlier item, so resolve from the
# flattened tree rather than assuming either old or new package nesting.
if [ -d "app/muesli-native" ]; then
  APP="app"
  PKG="app"
else
  say FAIL "layout is not flattened yet: app/muesli-native is missing"
  exit 1
fi

SRC="$PKG/muesli-native/sources/muesli-native-app"
CORE="$PKG/muesli-native/sources/muesli-core"
CLI="$PKG/muesli-native/sources/muesli-cli"
TESTS="$PKG/muesli-native/tests/muesli-tests"
CAT="$APP/feature-catalog/meeting-recording"
PLAY="$APP/manual-testing-playbook/meeting-recording"

g1="$PKT/scratch/gate1.log"
g2="$PKT/scratch/gate2.log"
build_log="$PKT/scratch/build.log"

# Resolve the newest landed commit carrying this packet's Spec trailer.
LANDED="$(git log --format=%H "f7f3560..origin/main" --grep="^Spec: system/010-app-fork-improvements/066-mic-bleed-transcript$" 2>/dev/null | head -n 1 || true)"
LANDED="${LANDED:-}"

if [ -n "$LANDED" ]; then
  say OK "landed commit ${LANDED:0:7} on origin/main"
else
  say FAIL "no landed commit with the packet Spec trailer on origin/main"
fi

# The previous loop item's landing commit bounds the paths this item owns; a
# log recorded at an older ancestor is stale when any of those paths moved.
PREV=""
if [ -n "$LANDED" ]; then
  PREV="$(git log "$LANDED" --format=%H -1 --grep='^Spec: system/010-app-fork-improvements/065-meetings-folders-navigation$' 2>/dev/null || true)"
  if [ -z "$PREV" ]; then
    PREV="$(git rev-parse -q --verify "$LANDED^" 2>/dev/null || true)"
  fi
fi
own_paths=()
if [ -n "$LANDED" ] && [ -n "$PREV" ]; then
  while IFS= read -r rel; do
    [ -n "$rel" ] && own_paths+=("$rel")
  done < <(git diff --name-only "$PREV" "$LANDED" 2>/dev/null || true)
fi
own_paths+=(
  "scripts/fork.sh"
  "$APP/feature-catalog"
  "$APP/manual-testing-playbook"
  "$APP/changelog"
  "$APP/ARCHITECTURE.md"
  "$APP/fork/markers.json"
  "$APP/fork/features.tsv"
  "$APP/fork/settings.json"
  "$PKT"
  "feature-catalog"
  "manual-testing-playbook"
  "changelog"
  "references"
  "references/user-guide.md"
  "SKILL.md"
  "ROUTER.md"
  "assets/config-snapshot"
)

# Packet code and test paths must match origin/main with no untracked files.
CLEAN_PATHS=("$SRC" "$CORE" "$CLI" "$TESTS" "scripts/fork.sh")
if git diff --quiet origin/main -- "${CLEAN_PATHS[@]}" 2>/dev/null &&
  [ -z "$(git ls-files --others --exclude-standard -- "${CLEAN_PATHS[@]}" 2>/dev/null)" ]; then
  say OK "working tree matches origin/main on packet code and test paths with no untracked files"
else
  say FAIL "working tree differs from origin/main or has untracked files on packet code and test paths"
fi

at_landed() {
  [ -n "$LANDED" ] && git cat-file -e "$LANDED:$1" 2>/dev/null
}

has() {
  [ -n "$LANDED" ] && git grep -qF -e "$1" "$LANDED" -- "$2" 2>/dev/null
}

has_i() {
  [ -n "$LANDED" ] && git grep -qiF -e "$1" "$LANDED" -- "$2" 2>/dev/null
}

has_e() {
  [ -n "$LANDED" ] && git grep -qE -e "$1" "$LANDED" -- "$2" 2>/dev/null
}

has_ie() {
  [ -n "$LANDED" ] && git grep -qiE -e "$1" "$LANDED" -- "$2" 2>/dev/null
}

tree_has() {
  [ -n "$LANDED" ] && git grep -qF -e "$1" "$LANDED" -- "$2" 2>/dev/null
}

count_i() {
  local n
  n="$(git show "$LANDED:$2" 2>/dev/null | grep -ci -- "$1" 2>/dev/null)" || n=0
  printf '%s\n' "${n:-0}"
}

count_f() {
  local n
  n="$(git show "$LANDED:$2" 2>/dev/null | grep -cF -- "$1" 2>/dev/null)" || n=0
  printf '%s\n' "${n:-0}"
}

# Extract a suite's display name from the landed test file so the gate log
# lookup follows the name Swift Testing actually prints.
suite_name() {
  local file="$1" type="$2" blob="" name="" target=""
  [ -n "$LANDED" ] || return 1
  target="struct[[:space:]]+$type([^A-Za-z0-9_]|$)"
  git grep -qE -e "$target" "$LANDED" -- "$file" 2>/dev/null || return 1
  blob="$(git show "$LANDED:$file" 2>/dev/null)" || return 1
  [ -n "$blob" ] || return 1
  name="$(awk -v type="$type" -v target="$target" '
    /@Suite/ { suite = $0 }
    $0 ~ target {
      if (suite != "" && match(suite, /"[^"]*"/)) {
        print substr(suite, RSTART + 1, RLENGTH - 2)
        found = 1
        exit
      }
      print type
      found = 1
      exit
    }
    /struct[[:space:]]+/ { suite = "" }
    END { if (!found) exit 1 }
  ' <<< "$blob")" || return 1
  [ -n "$name" ] || return 1
  printf '%s\n' "$name"
}

suite_passed_both() {
  local file="$1" type="$2" name=""
  name="$(suite_name "$file" "$type")" || return 1
  gate_log_bound "$g1" || return 1
  gate_log_bound "$g2" || return 1
  grep -qF "Suite \"$name\" passed" "$g1" 2>/dev/null &&
    grep -qF "Suite \"$name\" passed" "$g2" 2>/dev/null
}

# A behavior test is satisfied only by a named test function in the landed
# file whose name or description names the behavior, plus its suite passing
# in both gate logs.
test_func() {
  local file="$1" re="$2" blob="" lines=""
  [ -n "$LANDED" ] || return 1
  blob="$(git show "$LANDED:$file" 2>/dev/null)" || return 1
  [ -n "$blob" ] || return 1
  lines="$(awk '
    /@Test/ { has_test = 1; desc = $0 }
    /func[[:space:]]+[A-Za-z0-9_]+/ {
      if (has_test) {
        line = $0
        if (match(line, /func[[:space:]]+[A-Za-z0-9_]+/)) {
          name = substr(line, RSTART, RLENGTH)
          sub(/^func[[:space:]]+/, "", name)
          print name " " desc
        }
      }
      has_test = 0
      desc = ""
    }
  ' <<< "$blob")"
  [ -n "$lines" ] || return 1
  grep -qiE -- "$re" <<< "$lines"
}

log_sha() {
  local log="$1" shas="" n=0
  [ -s "$log" ] || return 1
  shas="$(grep -E '(^|[[:space:]])head=[0-9a-f]{40}($|[[:space:]])' "$log" 2>/dev/null |
    grep -oE 'head=[0-9a-f]{40}' | cut -d= -f2 | sort -u || true)"
  n="$(printf '%s\n' "$shas" | grep -c . 2>/dev/null)" || n=0
  [ "${n:-0}" -eq 1 ] || return 1
  printf '%s\n' "$shas"
}

gate_log_bound() {
  local sha=""
  sha="$(log_sha "$1" 2>/dev/null)" || return 1
  sha_bound_to_landed "$sha"
}

sha_bound_to_landed() {
  local sha="$1"
  [ -n "$LANDED" ] || return 1
  [ -n "$sha" ] || return 1
  printf '%s\n' "$sha" | grep -qE '^[0-9a-f]{40}$' || return 1
  git cat-file -e "$sha^{commit}" 2>/dev/null || return 1
  if [ "$sha" = "$LANDED" ]; then
    return 0
  fi
  git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
  [ "${#own_paths[@]}" -gt 0 ] || return 1
  git diff --quiet "$sha" "$LANDED" -- "${own_paths[@]}" 2>/dev/null || return 1
  return 0
}

gate_ok() {
  local log="$1" first="" head_line="" last="" sha="" exit_re='^gate exit=0 seconds=[0-9]+$'
  [ -s "$log" ] || return 1
  first="$(sed -n '1p' "$log" 2>/dev/null)"
  case "$first" in
    "root: "*) ;;
    *) return 1 ;;
  esac
  sha="$(log_sha "$log")" || return 1
  sha_bound_to_landed "$sha" || return 1
  last="$(tail -n 1 "$log" 2>/dev/null)"
  [[ "$last" =~ $exit_re ]] || return 1
  if grep -Eq '(Test|Suite) "[^"]*" failed|Test run with [0-9]+ tests.* failed|recorded an issue' "$log" 2>/dev/null; then
    return 1
  fi
  grep -qE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" 2>/dev/null || return 1
  return 0
}

parse_gate_log() {
  local log="$1" summary=""
  gate_ok "$log" || return 1
  summary="$(grep -oE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" 2>/dev/null | tail -n 1)"
  GT="$(printf '%s\n' "$summary" | sed -nE 's/.*with ([0-9]+) tests.*/\1/p')"
  GS="$(printf '%s\n' "$summary" | sed -nE 's/.*in ([0-9]+) suites passed.*/\1/p')"
  [ -n "$GT" ] && [ -n "$GS" ]
}

is_nonneg() {
  case "$1" in
    ''|*[!0-9]*) return 1 ;;
  esac
  return 0
}

parse_baseline() {
  local content="" lines="" tests="" suites="" bsha="" summary=""
  baseline_tests=""
  baseline_suites=""
  if [ -f "$PKT/scratch/baseline.txt" ]; then
    bsha="$(log_sha "$PKT/scratch/baseline.txt" 2>/dev/null || true)"
    if [ -z "$bsha" ] || ! sha_bound_to_landed "$bsha"; then
      return 0
    fi
    content="$(cat "$PKT/scratch/baseline.txt" 2>/dev/null || true)"
    tests="$(printf '%s\n' "$content" | grep -oE '([0-9]+[[:space:]]+tests|tests?[[:space:]=:]+[0-9]+)' 2>/dev/null | head -n 1 | grep -oE '[0-9]+' 2>/dev/null || true)"
    suites="$(printf '%s\n' "$content" | grep -oE '([0-9]+[[:space:]]+suites|suites?[[:space:]=:]+[0-9]+)' 2>/dev/null | head -n 1 | grep -oE '[0-9]+' 2>/dev/null || true)"
    baseline_tests="${tests:-}"
    baseline_suites="${suites:-}"
  fi
  if { [ -z "$baseline_tests" ] || [ -z "$baseline_suites" ]; } && [ -n "$LANDED" ]; then
    summary="$(git show "$LANDED:$PKT/implementation-summary.md" 2>/dev/null || true)"
    lines="$(printf '%s\n' "$summary" | grep -i 'baseline' 2>/dev/null || true)"
    if [ -z "$baseline_tests" ]; then
      baseline_tests="$(printf '%s\n' "$lines" | grep -oE '([0-9]+[[:space:]]+tests|tests?[[:space:]=:]+[0-9]+)' 2>/dev/null | head -n 1 | grep -oE '[0-9]+' 2>/dev/null || true)"
    fi
    if [ -z "$baseline_suites" ]; then
      baseline_suites="$(printf '%s\n' "$lines" | grep -oE '([0-9]+[[:space:]]+suites|suites?[[:space:]=:]+[0-9]+)' 2>/dev/null | head -n 1 | grep -oE '[0-9]+' 2>/dev/null || true)"
    fi
  fi
}

added_suites_passed() {
  local spec="" file="" type=""
  for spec in \
    "$TESTS/microphone-bleed-filter-tests.swift|MicrophoneBleedFilterTests" \
    "$TESTS/meeting-neural-aec-tests.swift|MeetingNeuralAecTests" \
    "$TESTS/meeting-transcript-repair-tests.swift|MeetingTranscriptRepairTests"; do
    file="${spec%%|*}"
    type="${spec##*|}"
    suite_passed_both "$file" "$type" || return 1
  done
  return 0
}

# 1. Bleed filter, shared sentence splitter, line cap and suites.
FT="$TESTS/microphone-bleed-filter-tests.swift"
RT="$TESTS/transcript-reconciler-tests.swift"
FM="$TESTS/transcript-formatter-tests.swift"
if at_landed "$SRC/microphone-bleed-filter.swift" &&
  has "BleedFilterConfiguration" "$SRC/microphone-bleed-filter.swift" &&
  has "BleedFilterResult" "$SRC/microphone-bleed-filter.swift" &&
  has "MicrophoneBleedFilter" "$SRC/microphone-bleed-filter.swift" &&
  has "preserveAll" "$SRC/microphone-bleed-filter.swift" &&
  has "minimumSentenceWords" "$SRC/microphone-bleed-filter.swift" &&
  has "0.75" "$SRC/microphone-bleed-filter.swift" &&
  has "0.6" "$SRC/microphone-bleed-filter.swift" &&
  has "droppedSentences" "$SRC/microphone-bleed-filter.swift" &&
  has "droppedWords" "$SRC/microphone-bleed-filter.swift" &&
  has "MicrophoneBleedFilter" "$SRC/transcript-reconciler.swift" &&
  has "bleedFilter" "$SRC/transcript-reconciler.swift" &&
  tree_has "bleed filter dropped" "$SRC" &&
  at_landed "$SRC/sentence-timeline.swift" &&
  has "SentenceTimeline" "$SRC/sentence-timeline.swift" &&
  has "SentenceTimeline" "$SRC/transcript-formatter.swift" &&
  has_e 'maxLineCharacters[[:space:]]*=[[:space:]]*600' "$SRC/transcript-formatter.swift" &&
  has_e 'maxLineSeconds[[:space:]]*=[[:space:]]*90' "$SRC/transcript-formatter.swift" &&
  at_landed "$FT" &&
  has "MicrophoneBleedFilterTests" "$FT" &&
  at_landed "$TESTS/microphone-bleed-filter-fixtures.swift" &&
  has "BleedFilterFixtures" "$TESTS/microphone-bleed-filter-fixtures.swift" &&
  has "measuredShape" "$TESTS/microphone-bleed-filter-fixtures.swift" &&
  has "keepsOverlappingMicTurn" "$RT" &&
  has "keepsSubstantiveMicInterruption" "$RT" &&
  has "keepsAmbiguousLongMicTurn" "$RT" &&
  has "passesThoughMicSegmentsWithoutBleedFiltering" "$FM" &&
  has "600" "$FM" &&
  has "90" "$FM" &&
  [ "$(count_f 'MicrophoneBleedFilterTests' scripts/fork.sh)" -ge 1 ] &&
  test_func "$FT" 'drop|echo|duplicate|identical' &&
  test_func "$FT" 'keep|local|unrelated|no.?shared|without.*(match|trigram)' &&
  test_func "$FT" 'backchannel|back.?channel|word.?floor|two.?word|short' &&
  test_func "$FT" 'mixed|half|partly|partial|only.*echo' &&
  test_func "$FT" 'window|far|away|distant|time' &&
  test_func "$FT" 'ratio|threshold|0\.59|0\.61|boundary' &&
  test_func "$FT" 'normal|punct|devanagari|combining|case' &&
  test_func "$FT" 'no.?overlap|without.*system|untouched|empty|zero' &&
  test_func "$FT" 'preserve' &&
  test_func "$RT" 'duplicate|bleed|echo|drop' &&
  test_func "$FM" '600|character.?cap|line.?cap|character limit' &&
  test_func "$FM" '90|duration|second.?cap|cap.*second' &&
  test_func "$FM" 'chain|40|three.?minute|3.?minute|long.*run|many.?segment' &&
  test_func "$FM" '1200|single.*segment|long.*segment|split.*sentence|sentence.*split' &&
  test_func "$FM" 'join|equals.*text|text.*equal|round.?trip' &&
  test_func "$FM" 'monoton|non.?decreasing|backwards|ordered.?start|start.*order' &&
  test_func "$FM" 'system.*(cap|600|90|limit)|(cap|600|90|limit).*system' &&
  suite_passed_both "$FT" "MicrophoneBleedFilterTests" &&
  suite_passed_both "$RT" "TranscriptReconcilerTests" &&
  suite_passed_both "$FM" "TranscriptFormatterTests"; then
  say OK "bleed filter, 600/90 line cap, fixture and suites present at landed commit"
else
  say FAIL "bleed filter, 600/90 line cap, fixture and suites present at landed commit"
fi

# 2. Echo reference anchoring, active processor delay and skew tests.
if has_e 'func feedSystemSamples\([^)]*startFrame' "$SRC/meeting-neural-aec.swift" &&
  has_e 'func processStreamingMic\([^)]*startFrame' "$SRC/meeting-neural-aec.swift" &&
  has "referenceDelaySamples" "$SRC/meeting-neural-aec.swift" &&
  ! has '"localvqe" ? 0' "$SRC/meeting-neural-aec.swift" &&
  has_e 'processStreamingMic\([^)]*startFrame' "$SRC/meeting-session.swift" &&
  has_e 'feedSystemSamples\([^)]*startFrame' "$SRC/meeting-session.swift" &&
  has "startFrame:" "$TESTS/meeting-neural-aec-tests.swift" &&
  has_ie 'late[^"]*tap|tap[^"]*late|tap[^"]*after the mic' "$TESTS/meeting-neural-aec-tests.swift" &&
  has_ie 'late[^"]*mic|mic[^"]*late|mic[^"]*after the tap' "$TESTS/meeting-neural-aec-tests.swift" &&
  has_i "dtln" "$TESTS/meeting-neural-aec-tests.swift" &&
  has_i "localvqe" "$TESTS/meeting-neural-aec-tests.swift" &&
  [ "$(count_f 'MeetingNeuralAec' scripts/fork.sh)" -eq 1 ] &&
  test_func "$TESTS/meeting-neural-aec-tests.swift" 'late.*tap|tap.*late|tap.*after' &&
  test_func "$TESTS/meeting-neural-aec-tests.swift" 'late.*mic|mic.*late|mic.*after' &&
  test_func "$TESTS/meeting-neural-aec-tests.swift" 'local.?vqe.*delay|delay.*local.?vqe|localvqe.*delay' &&
  test_func "$TESTS/meeting-neural-aec-tests.swift" 'dtln.*delay|delay.*dtln|dtln.*unchang' &&
  suite_passed_both "$TESTS/meeting-neural-aec-tests.swift" "MeetingNeuralAecTests"; then
  say OK "host-anchored echo reference, active delay and MeetingNeuralAec gated once at landed commit"
else
  say FAIL "host-anchored echo reference, active delay and MeetingNeuralAec gated once at landed commit"
fi

# 3. Filter settings readback and In person mic diarization default test.
if [ "$(count_i 'bleed' "$SRC/muesli-settings-definitions.swift")" -ge 2 ] &&
  has_i "bleed" "$SRC/models.swift" &&
  has_i "bleed" "$SRC/meeting-session.swift" &&
  has "0.8" "$TESTS/computer-use-settings-tests.swift" &&
  has_i "bleed" "$TESTS/computer-use-settings-tests.swift" &&
  has_i "diariz" "$TESTS/meeting-capture-mode-tests.swift" &&
  has "inPerson" "$TESTS/meeting-capture-mode-tests.swift" &&
  test_func "$TESTS/computer-use-settings-tests.swift" 'bleed|threshold|0\.8|ratio' &&
  test_func "$TESTS/meeting-capture-mode-tests.swift" 'in.?person.*diariz|diariz.*in.?person|mic.*diariz|diariz.*default|default.*diariz' &&
  suite_passed_both "$TESTS/computer-use-settings-tests.swift" "ComputerUseSettingsTests" &&
  suite_passed_both "$TESTS/meeting-capture-mode-tests.swift" "MeetingCaptureModeTests"; then
  say OK "filter settings read back through AppConfig and In person mic diarization case at landed commit"
else
  say FAIL "filter settings read back through AppConfig and In person mic diarization case at landed commit"
fi

# 4. Repair service, CLI command, compare-and-swap store write and tests.
RTEST="$TESTS/meeting-transcript-repair-tests.swift"
if at_landed "$SRC/meeting-transcript-repair.swift" &&
  has "applied" "$SRC/meeting-transcript-repair.swift" &&
  has "backup" "$SRC/meeting-transcript-repair.swift" &&
  has_ie '60|percent' "$SRC/meeting-transcript-repair.swift" &&
  has_ie 'force' "$SRC/meeting-transcript-repair.swift" &&
  has "updateRawTranscript" "$SRC/meeting-transcript-repair.swift" &&
  has_ie 'recording' "$SRC/meeting-transcript-repair.swift" &&
  has_ie 'dry' "$SRC/meeting-transcript-repair.swift" &&
  has "repair-transcript" "$CLI/muesli-cli.swift" &&
  has "--dry-run" "$CLI/muesli-cli.swift" &&
  has "--apply" "$CLI/muesli-cli.swift" &&
  has "--force" "$CLI/muesli-cli.swift" &&
  has_e 'func updateRawTranscript\([^)]*expected' "$CORE/dictation-store.swift" &&
  at_landed "$RTEST" &&
  has "MeetingTranscriptRepairTests" "$RTEST" &&
  has_ie "dry" "$RTEST" &&
  has_ie 'second apply|no-op|noop' "$RTEST" &&
  has_ie 'missing.*recording|recording.*missing' "$RTEST" &&
  has_ie '60|percent' "$RTEST" &&
  has_ie "force" "$RTEST" &&
  has_ie "stale" "$RTEST" &&
  has "backup" "$RTEST" &&
  has "repair-transcript" "$TESTS/muesli-cli-tests.swift" &&
  [ "$(count_f 'MeetingTranscriptRepairTests' scripts/fork.sh)" -ge 1 ] &&
  test_func "$RTEST" 'dry' &&
  test_func "$RTEST" 'apply|backup|undo' &&
  test_func "$RTEST" 'second|no.?op|noop' &&
  test_func "$RTEST" 'missing.*recording|recording.*missing' &&
  test_func "$RTEST" '60|percent|threshold|guard' &&
  test_func "$RTEST" 'force' &&
  test_func "$RTEST" 'stale|compare|swap' &&
  test_func "$RTEST" 'in.?person|mic.?only|filter.?mode' &&
  test_func "$TESTS/muesli-cli-tests.swift" 'repair' &&
  suite_passed_both "$RTEST" "MeetingTranscriptRepairTests" &&
  suite_passed_both "$TESTS/muesli-cli-tests.swift" "MuesliCLITests"; then
  say OK "repair service, CLI, compare-and-swap and refusal tests present at landed commit"
else
  say FAIL "repair service, CLI, compare-and-swap and refusal tests present at landed commit"
fi

# 5. Dated voice-processing verdict, default-off flag and Repair transcript item.
if has_i "voice processing" "$CAT/echo-cancellation.md" &&
  has_e '20[0-9]{2}-[0-9]{2}-[0-9]{2}' "$CAT/echo-cancellation.md" &&
  has_i "verdict" "$CAT/echo-cancellation.md" &&
  has_ie '(before|baseline)[^.]*[0-9]+' "$CAT/echo-cancellation.md" &&
  has_ie '(after|with the flag)[^.]*[0-9]+' "$CAT/echo-cancellation.md" &&
  has "usesVoiceProcessing" "$SRC/streaming-mic-recorder.swift" &&
  has_e 'usesVoiceProcessing[^=]*=[[:space:]]*false' "$SRC/streaming-mic-recorder.swift" &&
  has "setVoiceProcessingEnabled" "$SRC/streaming-mic-recorder.swift" &&
  has_i "repair transcript" "$SRC/meeting-detail-view.swift" &&
  has "MeetingTranscriptRepair" "$SRC/meeting-detail-view.swift" &&
  has_ie 'kept[^"]*(mic|dropped)' "$SRC/meeting-detail-view.swift" &&
  has "meetingRetranscriptions" "$SRC/meeting-detail-view.swift" &&
  at_landed "$SRC/meeting-transcript-repair.swift" &&
  ! has_e 'resummarize|MeetingSummaryClient' "$SRC/meeting-transcript-repair.swift"; then
  say OK "dated echo verdict, default-off voice flag and Repair transcript item at landed commit"
else
  say FAIL "dated echo verdict, default-off voice flag and Repair transcript item at landed commit"
fi

# 6. Build log carries a commit sha tied to the landed commit and the ok line.
build_sha="$(log_sha "$build_log")" || build_sha=""
if [ -n "$build_sha" ] &&
  sha_bound_to_landed "$build_sha" &&
  grep -qE '^ok    [^:]+: signature, com\.muesli\.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$build_log" 2>/dev/null; then
  say OK "build log bound to landed commit with the fork ok line"
else
  say FAIL "build log missing, unbound to the landed commit or lacking the fork ok line"
fi

# 7. Two gate logs bound to the landed commit with matching counts at or above
# the recorded baseline and every added suite passed.
gate_good=0
if parse_gate_log "$g1"; then
  t1="$GT"
  s1="$GS"
  if parse_gate_log "$g2"; then
    t2="$GT"
    s2="$GS"
    parse_baseline
    if [ "$t1" -eq "$t2" ] &&
      [ "$s1" -eq "$s2" ] &&
      [ -n "$baseline_tests" ] &&
      [ "$t1" -ge "$baseline_tests" ] &&
      { [ -z "$baseline_suites" ] || [ "$s1" -ge "$baseline_suites" ]; } &&
      added_suites_passed; then
      gate_good=1
    fi
  fi
fi
if [ "$gate_good" -eq 1 ]; then
  say OK "two gate logs bound to landed commit, zero failed, matching counts at or above baseline, added suites passed"
else
  say FAIL "gate logs missing, unbound, failed tests, count mismatch, below baseline or added suite not passed"
fi

# 8. Catalog, playbook and checker baselines run on the landed app extract,
# with the previous landing as the baseline and diagnostics source at LANDED.
leg8_landed=0
leg8_base=0
cat_out=""
play_out=""
base_cat_out=""
base_play_out=""
if [ -n "$LANDED" ]; then
  tmp_land="$(mktemp -d "${TMPDIR:-/tmp}/muesli-bleed-check.XXXXXX" 2>/dev/null || true)"
  if [ -n "$tmp_land" ] &&
    git archive "$LANDED" -- "$APP" 2>/dev/null | tar -x -C "$tmp_land" 2>/dev/null; then
    leg8_landed=1
    land_app="$tmp_land/$APP"
    cat_out="$(python3 -I "$land_app/fork/conversion/check_catalog_anchors.py" --catalog "$land_app/feature-catalog" --root "$land_app" --features "$land_app/fork/features.tsv" 2>&1 || true)"
    play_out="$(python3 -I "$land_app/fork/conversion/check_playbook_scenarios.py" --playbook "$land_app/manual-testing-playbook" --catalog "$land_app/feature-catalog" 2>&1 || true)"
  fi
  [ -n "$tmp_land" ] && rm -rf "$tmp_land"
  if [ -n "$PREV" ]; then
    tmp_base="$(mktemp -d "${TMPDIR:-/tmp}/muesli-bleed-base.XXXXXX" 2>/dev/null || true)"
    if [ -n "$tmp_base" ] &&
      git archive "$PREV" -- "$APP" 2>/dev/null | tar -x -C "$tmp_base" 2>/dev/null; then
      leg8_base=1
      base_app="$tmp_base/$APP"
      base_cat_out="$(python3 -I "$base_app/fork/conversion/check_catalog_anchors.py" --catalog "$base_app/feature-catalog" --root "$base_app" --features "$base_app/fork/features.tsv" 2>&1 || true)"
      base_play_out="$(python3 -I "$base_app/fork/conversion/check_playbook_scenarios.py" --playbook "$base_app/manual-testing-playbook" --catalog "$base_app/feature-catalog" 2>&1 || true)"
    fi
    [ -n "$tmp_base" ] && rm -rf "$tmp_base"
  fi
fi
cat_summary="${cat_out##*$'\n'}"
play_summary="${play_out##*$'\n'}"
cat_v="$(printf '%s\n' "$cat_summary" | grep -Eo 'violations=[0-9]+' | tail -n 1 | cut -d= -f2 || true)"
play_v="$(printf '%s\n' "$play_summary" | grep -Eo 'violations=[0-9]+' | tail -n 1 | cut -d= -f2 || true)"
base_cat_summary="${base_cat_out##*$'\n'}"
base_play_summary="${base_play_out##*$'\n'}"
base_cat_v="$(printf '%s\n' "$base_cat_summary" | grep -Eo 'violations=[0-9]+' | tail -n 1 | cut -d= -f2 || true)"
base_play_v="$(printf '%s\n' "$base_play_summary" | grep -Eo 'violations=[0-9]+' | tail -n 1 | cut -d= -f2 || true)"
if [ "$leg8_landed" -eq 1 ] &&
  [ "$leg8_base" -eq 1 ] &&
  at_landed "$CAT/microphone-bleed-filter.md" &&
  at_landed "$PLAY/bleed-filter.md" &&
  grep -qE '^entries=[0-9]+ anchors=[0-9]+ violations=[0-9]+$' <<< "$cat_summary" &&
  grep -qE '^scenarios=[0-9]+ entries=[0-9]+ violations=[0-9]+$' <<< "$play_summary" &&
  is_nonneg "$cat_v" &&
  is_nonneg "$play_v" &&
  is_nonneg "$base_cat_v" &&
  is_nonneg "$base_play_v" &&
  [ "$cat_v" -le "$base_cat_v" ] &&
  [ "$play_v" -le "$base_play_v" ] &&
  [ "$play_v" -eq 0 ] &&
  ! grep -qE '^(meeting-recording/microphone-bleed-filter\.md|meeting-recording/echo-cancellation\.md):' <<< "$cat_out" &&
  has_i "bleed" "$SRC/meeting-session-diagnostics.swift" &&
  has_i "bleed" "$SRC/meeting-session.swift" &&
  has "missingReferenceFrames" "$SRC/meeting-session-diagnostics.swift" &&
  has "aec: neuralAec.diagnosticsSnapshot" "$SRC/meeting-session.swift"; then
  say OK "catalog, playbook, checker baselines and diagnostics source at landed commit"
else
  say FAIL "catalog, playbook, checker baselines or diagnostics source missing at landed commit"
fi

# 9. Single own landing commit (one that names only this packet, so the shared
# batch integration and records commits with several Spec trailers do not count)
# and recorded hidden install after no-recording check.
landed_count="$(git log --format=%H "f7f3560..origin/main" --grep="^Spec: system/010-app-fork-improvements/066-mic-bleed-transcript$" 2>/dev/null | while IFS= read -r c; do
  [ -n "$c" ] || continue
  n="$(git show -s --format=%B "$c" 2>/dev/null | grep -c '^Spec: ' 2>/dev/null)" || n=0
  [ "${n:-0}" -eq 1 ] && printf '%s\n' "$c"
done | wc -l | tr -d ' ')"
summary_text=""
if at_landed "$PKT/implementation-summary.md"; then
  summary_text="$(git show "$LANDED:$PKT/implementation-summary.md" 2>/dev/null || true)"
fi
if [ "$landed_count" -eq 1 ] &&
  [ -n "$summary_text" ] &&
  grep -qiE 'installed hidden|hidden install|hidden with' <<< "$summary_text" &&
  grep -qiE 'nothing recording|no-recording|no recording' <<< "$summary_text" &&
  grep -qi "muesli-cli" <<< "$summary_text"; then
  say OK "single landing commit and hidden install recorded after no-recording check"
else
  say FAIL "single landing commit and hidden install recorded after no-recording check"
fi

exit "$fail"
