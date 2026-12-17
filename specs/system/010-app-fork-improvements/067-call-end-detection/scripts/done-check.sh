#!/usr/bin/env bash
# Exits 0 only when the call-end detection outcome is present in the landed
# commit and the recorded build, gate, render and record evidence is bound to
# that commit instead of to the working tree or worker-written prose.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || exit 1

PACKET="specs/system/010-app-fork-improvements/067-call-end-detection"
SCRATCH="$PACKET/scratch"
BASE_COMMIT="f7f3560"

# The layout is flattened before this check runs, so the app root and package
# root are both app; fail until the flattened package folder exists.
if [ -d "app/muesli-native" ]; then
  APP="app"
  PKG="app"
else
  echo "FAIL layout is not flattened yet: app/muesli-native is missing"
  exit 1
fi

SRC="$PKG/muesli-native/sources/muesli-native-app"
TESTS="$PKG/muesli-native/tests/muesli-tests"
CLI_SRC="$PKG/muesli-native/sources/muesli-cli/muesli-cli.swift"
SCREENS="$APP/assets/screenshots/screens"

ANCHOR_BASELINE=192
PLAYBOOK_BASELINE=0
CONVENTION_BASELINE=21
# Fallback pre-change gate counts, raised when the change records its own.
BASELINE_TESTS=2278
BASELINE_SUITES=208

APP_SOURCE_PATHS=("$PKG/muesli-native/sources" "$PKG/muesli-native/tests")
CLEAN_PATHS=("$PKG/muesli-native/sources" "$PKG/muesli-native/tests" "scripts/fork.sh")

# The evidence tree is the newest landed commit whose message carries the
# change Spec trailer; every code, test and log check resolves against it.
LANDED="$(git log origin/main --format=%H -1 --grep='^Spec: system/010-app-fork-improvements/067-call-end-detection$' 2>/dev/null || true)"

failed=0
leg() {
  local label="$1"
  local check="$2"
  local fail_label="${3:-$label}"
  if "$check"; then
    printf 'OK %s\n' "$label"
  else
    printf 'FAIL %s\n' "$fail_label"
    failed=1
  fi
}

landed_exists() {
  [ -n "$LANDED" ] || return 1
  git cat-file -e "$LANDED:$1" 2>/dev/null
}

landed_show() {
  [ -n "$LANDED" ] || return 1
  git show "$LANDED:$1" 2>/dev/null
}

landed_grep_regex() {
  local pattern="$1"
  shift
  [ -n "$LANDED" ] || return 1
  git grep -qE -e "$pattern" "$LANDED" -- "$@" 2>/dev/null
}

landed_grep_iregex() {
  local pattern="$1"
  shift
  [ -n "$LANDED" ] || return 1
  git grep -qEi -e "$pattern" "$LANDED" -- "$@" 2>/dev/null
}

landed_grep_fixed() {
  local pattern="$1"
  shift
  [ -n "$LANDED" ] || return 1
  git grep -qF -e "$pattern" "$LANDED" -- "$@" 2>/dev/null
}

landed_grep_ifixed() {
  local pattern="$1"
  shift
  [ -n "$LANDED" ] || return 1
  git grep -qFi -e "$pattern" "$LANDED" -- "$@" 2>/dev/null
}

suite_files_at_landed() {
  local suite="$1"
  [ -n "$LANDED" ] || return 1
  git grep -lE "^[[:space:]]*((public|internal|private|fileprivate|final|open)[[:space:]]+)*(struct|class|enum|actor)[[:space:]]+${suite}([^A-Za-z0-9_]|$)" "$LANDED" -- "$TESTS" 2>/dev/null || true
}

suite_passed() {
  local type="$1" log="$2" file blob display
  [ -s "$log" ] || return 1
  while IFS= read -r file; do
    [ -n "$file" ] || continue
    file="${file#*:}"
    blob="$(landed_show "$file")" || continue
    display="$(printf '%s\n' "$blob" | SUITE_TYPE="$type" perl -0777 -ne '
      my $type = $ENV{SUITE_TYPE};
      if (/(.*?)(?:struct|final\s+class|class|enum|actor)\s+\Q$type\E\b/s) {
        my $prefix = $1;
        my @names = ($prefix =~ /\@Suite\s*\(\s*"([^"]+)"/g);
        print $names[-1] if @names;
      }
    ' 2>/dev/null)"
    [[ -n "$display" ]] || display="$type"
    if grep -qF "Suite \"$display\" passed" "$log" 2>/dev/null; then
      return 0
    fi
    if grep -qF "Suite \"$type\" passed" "$log" 2>/dev/null; then
      return 0
    fi
  done < <(suite_files_at_landed "$type")
  return 1
}

# Parses Swift Testing declarations so a behaviour keyword must sit inside a
# named @Test function of the requested suite, not anywhere in the file.
TEST_PARSER="$(cat <<'PY'
import re
import sys

suite = sys.argv[1]
pattern = sys.argv[2]
text = sys.stdin.read()


def match_brace(s, index):
    depth = 0
    j = index
    n = len(s)
    while j < n:
        c = s[j]
        if c == '"':
            if s.startswith('"""', j):
                j += 3
                while j < n and not s.startswith('"""', j):
                    if s[j] == '\\':
                        j += 2
                    else:
                        j += 1
                j += 3
                continue
            j += 1
            while j < n:
                if s[j] == '\\':
                    j += 2
                    continue
                if s[j] == '"':
                    j += 1
                    break
                j += 1
            continue
        if c == '/' and s.startswith('//', j):
            nl = s.find('\n', j)
            j = n if nl < 0 else nl
            continue
        if c == '/' and s.startswith('/*', j):
            end = s.find('*/', j + 2)
            j = n if end < 0 else end + 2
            continue
        if c == '{':
            depth += 1
        elif c == '}':
            depth -= 1
            if depth == 0:
                return j
        j += 1
    return n


types = []
type_re = re.compile(
    r'(?m)^[ \t]*(?:(?:public|internal|private|fileprivate|final|open)\s+)*'
    r'(struct|class|enum|actor)\s+([A-Za-z_][A-Za-z0-9_]*)'
)
for m in type_re.finditer(text):
    name = m.group(2)
    brace = text.find('{', m.end())
    if brace < 0:
        continue
    close = match_brace(text, brace)
    display = name
    before = text[:m.start()].rstrip().splitlines()
    for line in reversed(before[-10:]):
        stripped = line.strip()
        if stripped.startswith('@Suite'):
            dm = re.search(r'@Suite\s*\(\s*"([^"]+)"', stripped)
            if dm:
                display = dm.group(1)
            break
        if stripped == '' or stripped.startswith('@') or stripped.startswith('//'):
            continue
        break
    types.append((brace, close, name, display))


def enclosing_suite(position):
    best = None
    for brace, close, name, display in types:
        if brace < position < close:
            if best is None or brace > best[0]:
                best = (brace, name, display)
    if best is None:
        return ('', '')
    return (best[1], best[2])


for m in re.finditer(r'@Test\b', text):
    fm = re.search(r'\bfunc\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(', text[m.end():])
    if not fm:
        continue
    name = fm.group(1)
    func_start = m.end() + fm.start()
    brace = text.find('{', func_start)
    if brace < 0:
        continue
    close = match_brace(text, brace)
    annotation = text[m.start():func_start]
    body = text[brace:close + 1]
    sname, _ = enclosing_suite(m.start())
    if suite and sname != suite:
        continue
    haystack = name + "\n" + annotation + "\n" + body
    if re.search(pattern, haystack, re.I | re.S):
        sys.exit(0)
sys.exit(1)
PY
)"

suite_test_match() {
  local suite="$1" pattern="$2" file
  [ -n "$LANDED" ] || return 1
  while IFS= read -r file; do
    [ -n "$file" ] || continue
    file="${file#*:}"
    if landed_show "$file" | python3 -I -c "$TEST_PARSER" "$suite" "$pattern" >/dev/null 2>&1; then
      return 0
    fi
  done < <(suite_files_at_landed "$suite")
  return 1
}

required_behaviour() {
  local pattern="$1"
  shift
  local suite
  for suite in "$@"; do
    if suite_test_match "$suite" "$pattern"; then
      if suite_passed "$suite" "$SCRATCH/gate1.log" && suite_passed "$suite" "$SCRATCH/gate2.log"; then
        return 0
      fi
    fi
  done
  return 1
}

log_head_sha() {
  local log="$1" line
  [ -s "$log" ] || return 1
  line="$(grep -m1 -E '^head=[0-9a-f]{40}$' "$log" 2>/dev/null)" || return 1
  printf '%s\n' "${line#head=}"
}

sha_bound_to_landed() {
  local sha="$1"
  [ -n "$LANDED" ] || return 1
  [[ "$sha" =~ ^[0-9a-f]{40}$ ]] || return 1
  git cat-file -e "$sha^{commit}" 2>/dev/null || return 1
  if [ "$sha" = "$LANDED" ]; then
    return 0
  fi
  git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
  git diff --quiet "$sha" "$LANDED" -- "${APP_SOURCE_PATHS[@]}"
}

recorded_baseline() {
  local tests="$BASELINE_TESTS" suites="$BASELINE_SUITES" line n m blob
  if [ -s "$SCRATCH/baseline.txt" ]; then
    line="$(grep -E 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$SCRATCH/baseline.txt" 2>/dev/null | head -n 1)"
    if [ -z "$line" ]; then
      line="$(grep -iE 'tests?|suites?' "$SCRATCH/baseline.txt" 2>/dev/null | grep -iE 'baseline|test run' | head -n 1)"
    fi
    n="$(printf '%s\n' "$line" | grep -Eio '[0-9]+[[:space:]]+tests?' | head -n 1 | grep -Eo '[0-9]+')"
    if [ -z "$n" ]; then
      n="$(printf '%s\n' "$line" | grep -Eio 'tests?[[:space:]]*[=:][[:space:]]*[0-9]+' | head -n 1 | grep -Eo '[0-9]+')"
    fi
    m="$(printf '%s\n' "$line" | grep -Eio '[0-9]+[[:space:]]+suites?' | head -n 1 | grep -Eo '[0-9]+')"
    if [ -z "$m" ]; then
      m="$(printf '%s\n' "$line" | grep -Eio 'suites?[[:space:]]*[=:][[:space:]]*[0-9]+' | head -n 1 | grep -Eo '[0-9]+')"
    fi
    if [[ "$n" =~ ^[0-9]+$ ]]; then tests="$n"; fi
    if [[ "$m" =~ ^[0-9]+$ ]]; then suites="$m"; fi
  fi
  if [ "$tests" = "$BASELINE_TESTS" ] && [ "$suites" = "$BASELINE_SUITES" ]; then
    blob="$(landed_show "$PACKET/implementation-summary.md")" || blob=""
    line="$(printf '%s\n' "$blob" | grep -iE 'baseline' 2>/dev/null | grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' | head -n 1)"
    n="$(printf '%s\n' "$line" | grep -Eo 'with [0-9]+ tests' | head -n 1 | grep -Eo '[0-9]+')"
    m="$(printf '%s\n' "$line" | grep -Eo 'in [0-9]+ suites' | head -n 1 | grep -Eo '[0-9]+')"
    if [[ "$n" =~ ^[0-9]+$ ]]; then tests="$n"; fi
    if [[ "$m" =~ ^[0-9]+$ ]]; then suites="$m"; fi
  fi
  printf '%s %s\n' "$tests" "$suites"
}

gate_result_counts() {
  local log="$1" line
  line="$(grep -E 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" 2>/dev/null | tail -n 1)"
  [ -n "$line" ] || return 1
  printf '%s\n' "$line" | sed -E 's/.*Test run with ([0-9]+) tests in ([0-9]+) suites passed.*/\1 \2/'
}

REQUIRED_SUITES=(
  MeetingAutoStopPolicyTests
  MeetingCallEndPolicyTests
  MeetingCallBoundaryPolicyTests
  MeetingSilenceAutoStopTests
  MeetingSplitServiceTests
  MeetingNotificationControllerTests
  MuesliCLITests
)

FORK_SUITES=(
  MeetingAutoStopPolicyTests
  MeetingCallEndPolicyTests
  MeetingCallBoundaryPolicyTests
  MeetingSilenceAutoStopTests
  MeetingSplitServiceTests
)

leg_landed() {
  [ -n "$LANDED" ] || return 1
  git cat-file -e "$LANDED^{commit}" 2>/dev/null || return 1
  git log -1 --format=%B "$LANDED" 2>/dev/null | grep -qx 'Spec: system/010-app-fork-improvements/067-call-end-detection'
}

leg_clean_tree() {
  [ -n "$LANDED" ] || return 1
  git diff --quiet origin/main -- "${CLEAN_PATHS[@]}" || return 1
  local others
  others="$(git ls-files --others --exclude-standard -- "${CLEAN_PATHS[@]}" 2>/dev/null || true)"
  [ -z "$others" ]
}

leg_build() {
  local log="$SCRATCH/build.log" sha
  [ -s "$log" ] || return 1
  sha="$(log_head_sha "$log")" || return 1
  sha_bound_to_landed "$sha" || return 1
  grep -qE '^ok[[:space:]]+.*: signature, com\.muesli\.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$log"
}

gate_log_ok() {
  local log="$1" type sha
  [ -s "$log" ] || return 1
  # The gate may run in a landing clone; the head sha below binds the log to the tested code.
  grep -qE '^root: /' "$log" || return 1
  sha="$(log_head_sha "$log")" || return 1
  sha_bound_to_landed "$sha" || return 1
  tail -n 1 "$log" | grep -qxE 'gate exit=0 seconds=[0-9]+' || return 1
  grep -qE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" || return 1
  if grep -qE 'Test "[^"]+" failed|Suite "[^"]+" failed|Test run with [0-9]+ tests in [0-9]+ suites failed' "$log"; then
    return 1
  fi
  for type in "${REQUIRED_SUITES[@]}"; do
    suite_passed "$type" "$log" || return 1
  done
  return 0
}

leg_gates() {
  local one="$SCRATCH/gate1.log" two="$SCRATCH/gate2.log" c1 c2 btests bsuites t s
  gate_log_ok "$one" || return 1
  gate_log_ok "$two" || return 1
  c1="$(gate_result_counts "$one")" || return 1
  c2="$(gate_result_counts "$two")" || return 1
  [ -n "$c1" ] && [ "$c1" = "$c2" ] || return 1
  read -r btests bsuites <<< "$(recorded_baseline)"
  read -r t s <<< "$c1"
  [[ "$t" =~ ^[0-9]+$ && "$s" =~ ^[0-9]+$ ]] || return 1
  [[ "$btests" =~ ^[0-9]+$ && "$bsuites" =~ ^[0-9]+$ ]] || return 1
  [ "$t" -ge "$btests" ] && [ "$s" -ge "$bsuites" ]
}

leg_filters_cases() {
  local fork_blob count pat suite_file
  local -a source_rows=(
    'slack.*desktop|desktop.*slack'
    'slack.*browser|browser.*slack'
    'meet.*browser|browser.*meet'
    'zoom.*app'
    'zoom.*web'
    'teams.*app'
    'teams.*web'
    'webex.*app'
    'webex.*web'
    'facetime'
    'other.*device|audio.*device|external.*device'
  )
  fork_blob="$(landed_show "scripts/fork.sh")" || return 1
  for suite in "${FORK_SUITES[@]}"; do
    [[ "$(printf '%s\n' "$fork_blob" | grep -c "$suite")" == "1" ]] || return 1
  done
  suite_file="$TESTS/meeting-call-end-policy-tests.swift"
  landed_exists "$suite_file" || return 1
  landed_grep_fixed 'MeetingCallEndPolicyTests' "$suite_file" || return 1
  count="$(landed_show "$suite_file" | grep -c '@Test' || true)"
  [ -n "$count" ] && [ "$count" -ge 11 ] || return 1
  for pat in "${source_rows[@]}"; do
    landed_grep_iregex "$pat" "$suite_file" || return 1
    suite_test_match MeetingCallEndPolicyTests "(?s)(?=.*(?:$pat))" || return 1
  done
}

leg_end_behavior() {
  local f post_file silence_file blob
  for f in meeting-call-end-policy-tests.swift meeting-auto-stop-policy-tests.swift meeting-notification-controller-tests.swift; do
    landed_exists "$TESTS/$f" || return 1
  done

  landed_exists "$SRC/meeting-end-signals.swift" || return 1
  landed_exists "$SRC/meeting-call-end-policy.swift" || return 1
  landed_grep_fixed 'MeetingEndSignals' "$SRC/meeting-end-signals.swift" || return 1
  landed_grep_fixed 'MeetingEndSignalReader' "$SRC/meeting-end-signals.swift" || return 1
  landed_grep_fixed 'inputReleased' "$SRC/meeting-end-signals.swift" || return 1
  landed_grep_fixed 'MeetingCallEndPolicy' "$SRC/meeting-call-end-policy.swift" || return 1
  landed_grep_fixed 'MeetingEndSourceClass' "$SRC/meeting-call-end-policy.swift" || return 1
  landed_grep_regex '\.reliable|case reliable' "$SRC/meeting-call-end-policy.swift" || return 1
  landed_grep_regex '\.corroborated|case corroborated' "$SRC/meeting-call-end-policy.swift" || return 1
  landed_grep_regex '\.unreliable|case unreliable' "$SRC/meeting-call-end-policy.swift" || return 1

  landed_grep_ifixed 'reliable' "$TESTS/meeting-call-end-policy-tests.swift" || return 1
  landed_grep_ifixed 'unreliable' "$TESTS/meeting-call-end-policy-tests.swift" || return 1
  landed_grep_iregex 'stale|positive' "$TESTS/meeting-call-end-policy-tests.swift" || return 1
  landed_grep_ifixed 'countdown' "$TESTS/meeting-notification-controller-tests.swift" || return 1
  landed_grep_ifixed 'undo' "$TESTS/meeting-notification-controller-tests.swift" || return 1
  landed_grep_iregex 'reliable|countdown|stop once|no prompt' "$TESTS/meeting-auto-stop-policy-tests.swift" || return 1

  landed_grep_fixed 'Keep recording' "$SRC" || return 1
  landed_grep_fixed 'Stop now' "$SRC" || return 1
  landed_grep_regex 'Call ended|Stopping in' "$SRC" || return 1
  post_file="$(git grep -lF 'Meeting stopped' "$LANDED" -- "$SRC" 2>/dev/null | head -n 1 | sed 's/^[^:]*://')"
  [ -n "$post_file" ] || return 1
  blob="$(landed_show "$post_file")" || return 1
  printf '%s\n' "$blob" | grep -qF 'Undo' || return 1

  landed_grep_fixed 'stop_now' "$SRC" "$TESTS" || return 1
  landed_grep_fixed 'call_end_grace_seconds' "$SRC" || return 1
  landed_grep_fixed 'call_end_countdown_seconds' "$SRC" || return 1
  landed_grep_fixed 'call_end_class_override' "$SRC" || return 1

  silence_file="$(git grep -lF 'MeetingSilenceAutoStopTests' "$LANDED" -- "$TESTS" 2>/dev/null | head -n 1 | sed 's/^[^:]*://')"
  [ -n "$silence_file" ] || return 1
  blob="$(landed_show "$silence_file")" || return 1
  printf '%s\n' "$blob" | grep -qiE 'quiet|silent|silence' || return 1
  printf '%s\n' "$blob" | grep -qiE 'threshold|timeout|duration|interval' || return 1
  printf '%s\n' "$blob" | grep -qiE 'both|microphone.*system|mic.*system' || return 1
  landed_grep_regex 'MeetingSilence|SilenceAutoStop|SilenceNet|SilenceMeter' "$SRC" || return 1

  required_behaviour '(?s)(?=.*releas)(?=.*grace)(?=.*(?:past|beyond|after|longer|over|exceed))' MeetingCallEndPolicyTests || return 1
  required_behaviour '(?s)(?=.*releas)(?=.*(?:short|under|below|before|less))(?=.*(?:does not|doesn.t|not end|no end|alive|remain|continu|no stop|stays))' MeetingCallEndPolicyTests || return 1
  required_behaviour '(?s)(?=.*live)(?=.*(?:cancel|discard|invalid|not end|no end|stays|alive|continu))' MeetingCallEndPolicyTests || return 1
  required_behaviour '(?s)(?=.*stale)(?=.*assertion)(?=.*releas)' MeetingCallEndPolicyTests || return 1
  required_behaviour '(?s)(?=.*stale)(?=.*(?:positive|sensor|attribution))(?=.*releas)' MeetingCallEndPolicyTests || return 1
  required_behaviour '(?s)(?=.*browser)(?=.*(?:mic|client))(?=.*releas)' MeetingCallEndPolicyTests || return 1
  required_behaviour '(?s)(?=.*(?:no tracked|not tracked|untracked|no mic|no client|without.*(?:mic|client)))(?=.*unreliable)' MeetingCallEndPolicyTests || return 1
  required_behaviour '(?s)(?=.*(?:recheck|refresh))(?=.*(?:enumerat|full))' MeetingCallEndPolicyTests || return 1
  required_behaviour '(?s)(?=.*(?:room|url))(?=.*(?:gone|lost|leav|clos))' MeetingCallEndPolicyTests || return 1

  required_behaviour '(?s)(?=.*(?:new.?meeting|newMeeting|split))(?=.*(?:huddle|slack|threshold|gap|session))' MeetingAutoStopPolicyTests || return 1
  required_behaviour '(?s)(?=.*(?:setting off|auto.?stop off|\boff\b|disabled|turned off|false))(?=.*(?:warn|notice|prompt))' MeetingAutoStopPolicyTests || return 1
  required_behaviour '(?s)(?=.*reliab)(?=.*(?:no prompt|without.*prompt|stop once|stops once|once))' MeetingAutoStopPolicyTests MeetingNotificationControllerTests || return 1

  required_behaviour '(?s)(?=.*countdown)(?=.*(?:live|count|tick|second|keep))' MeetingNotificationControllerTests || return 1
  required_behaviour '(?s)(?=.*keep)(?=.*(?:cancel|does not stop|stop))' MeetingNotificationControllerTests MeetingSilenceAutoStopTests || return 1
  required_behaviour '(?s)(?=.*stop.?now)(?=.*stop)' MeetingNotificationControllerTests || return 1
  required_behaviour '(?s)(?=.*undo)(?=.*(?:post|after|stop))' MeetingNotificationControllerTests || return 1
  required_behaviour '(?s)(?=.*undo)(?=.*(?:never|before.*stop|after.*stop|delay|timestamp|order))' MeetingNotificationControllerTests || return 1

  required_behaviour '(?s)(?=.*both)(?=.*(?:quiet|silent|silence))(?=.*(?:threshold|past|stop|after))' MeetingSilenceAutoStopTests || return 1
  required_behaviour '(?s)(?=.*(?:one|single|only))(?=.*(?:quiet|silent|silence))(?=.*(?:does not|not stop|no stop|stays|alive|continu))' MeetingSilenceAutoStopTests || return 1
  required_behaviour '(?s)(?=.*paus)' MeetingSilenceAutoStopTests || return 1
  required_behaviour '(?s)(?=.*resum)' MeetingSilenceAutoStopTests || return 1
  required_behaviour '(?s)(?=.*(?:call_end_grace_seconds|callEndGrace))' AppConfigTests ComputerUseSettingsTests || return 1
  required_behaviour '(?s)(?=.*(?:call_end_countdown_seconds|callEndCountdown))' AppConfigTests ComputerUseSettingsTests || return 1
  required_behaviour '(?s)(?=.*(?:call_end_class_override|callEndClass))' AppConfigTests ComputerUseSettingsTests || return 1
  return 0
}

leg_boundary() {
  local policy="$SRC/meeting-call-boundary-policy.swift"
  local testsf="$TESTS/meeting-call-boundary-policy-tests.swift"
  landed_exists "$policy" || return 1
  landed_exists "$testsf" || return 1
  landed_grep_fixed 'MeetingCallBoundaryPolicy' "$policy" || return 1
  landed_grep_regex 'mergeFloor|splitThreshold' "$policy" || return 1
  landed_grep_regex 'newMeeting|split' "$policy" || return 1
  landed_grep_fixed 'MeetingCallBoundaryPolicyTests' "$testsf" || return 1
  landed_grep_iregex 'three|huddle' "$testsf" || return 1
  landed_grep_ifixed 'merge' "$testsf" || return 1
  landed_grep_ifixed 'transcri' "$testsf" || return 1
  landed_grep_iregex 'fail(ed|ure)?.*stop|stop.*fail|failed' "$testsf" || return 1
  landed_grep_iregex 'running|no new|no row' "$testsf" || return 1
  landed_grep_fixed 'MeetingCallBoundaryPolicy' "$SRC/muesli-controller.swift" || landed_grep_fixed 'MeetingCallBoundaryPolicy' "$SRC/meeting-monitor.swift" || return 1

  required_behaviour '(?s)(?=.*merge)(?=.*(?:floor|under|below|short|gap))' MeetingCallBoundaryPolicyTests || return 1
  required_behaviour '(?s)(?=.*(?:new.?meeting|newMeeting|split))(?=.*(?:threshold|over|above|60|huddle))' MeetingCallBoundaryPolicyTests || return 1
  required_behaviour '(?s)(?=.*(?:three|3))(?=.*(?:huddle|meeting))(?=.*(?:transcri|finish|first))' MeetingCallBoundaryPolicyTests || return 1
  required_behaviour '(?s)(?=.*fail)(?=.*stop)(?=.*(?:old|running|no new|no row|keep|remain))' MeetingCallBoundaryPolicyTests || return 1
  required_behaviour '(?s)(?=.*(?:between|gap))(?=.*(?:floor|threshold))' MeetingCallBoundaryPolicyTests || return 1
  required_behaviour '(?s)(?=.*platform)(?=.*(?:switch|change|gap))' MeetingCallBoundaryPolicyTests || return 1
  return 0
}

leg_split() {
  local service="$SRC/meeting-split-service.swift"
  local scanner="$SRC/meeting-silence-scanner.swift"
  local testsf="$TESTS/meeting-split-service-tests.swift"
  local clitests="$TESTS/muesli-cli-tests.swift"
  landed_exists "$service" || return 1
  landed_exists "$scanner" || return 1
  landed_exists "$testsf" || return 1
  landed_exists "$clitests" || return 1
  landed_exists "$CLI_SRC" || return 1
  landed_grep_fixed 'MeetingSplitService' "$service" || return 1
  landed_grep_fixed 'MeetingSilenceScanner' "$scanner" || return 1
  landed_grep_fixed 'MeetingSplitServiceTests' "$testsf" || return 1
  landed_grep_iregex 'dry.?run' "$testsf" || return 1
  if ! landed_grep_ifixed 'backup' "$service" && ! landed_grep_ifixed 'backup' "$testsf"; then return 1; fi
  if ! landed_grep_iregex '\.m4a|original' "$service" && ! landed_grep_iregex '\.m4a|original' "$testsf"; then return 1; fi
  if ! landed_grep_ifixed 'rejoin' "$testsf" && ! landed_grep_ifixed 'rejoin' "$service"; then return 1; fi
  landed_grep_iregex 'no.?op|second apply|idempotent' "$testsf" || return 1
  landed_grep_iregex 'cut|boundary' "$testsf" || return 1
  if ! landed_grep_ifixed 'refus' "$testsf" && ! landed_grep_ifixed 'refus' "$service"; then return 1; fi
  if ! landed_grep_ifixed 'fix' "$testsf" && ! landed_grep_ifixed 'fix' "$service"; then return 1; fi
  landed_grep_ifixed 'split' "$clitests" || return 1
  landed_grep_fixed '--apply' "$clitests" || return 1
  landed_grep_fixed 'meetings split' "$CLI_SRC" || return 1
  landed_grep_regex 'MeetingsSplitCommand|commandName: "split"' "$CLI_SRC" || return 1
  landed_grep_fixed '--apply' "$CLI_SRC" || return 1
  landed_grep_iregex 'detect[-]?silence' "$CLI_SRC" || return 1
  landed_grep_regex 'meetings signals|MeetingsSignalsCommand|commandName: "signals"' "$CLI_SRC" || return 1
  landed_grep_regex 'follow-log|followLog' "$CLI_SRC" || return 1
  landed_grep_fixed 'MeetingSplitService' "$SRC/muesli-controller.swift" || landed_grep_fixed 'MeetingSplitService' "$SRC/meeting-detail-chrome.swift" || return 1

  required_behaviour '(?s)(?=.*dry)(?=.*(?:nothing|no write|writes? nothing|unchanged|equal|same|appl))' MeetingSplitServiceTests || return 1
  required_behaviour '(?s)(?=.*appl)(?=.*backup)' MeetingSplitServiceTests || return 1
  required_behaviour '(?s)(?=.*(?:original|\.m4a))(?=.*(?:exist|kept|remain|still|preserv))' MeetingSplitServiceTests || return 1
  required_behaviour '(?s)(?=.*(?:rejoin|re-join|join))' MeetingSplitServiceTests || return 1
  required_behaviour '(?s)(?=.*(?:no.?op|second|idempot|twice))' MeetingSplitServiceTests || return 1
  required_behaviour '(?s)(?=.*(?:cut|boundary))(?=.*(?:later|next|second|exact|line))' MeetingSplitServiceTests || return 1
  required_behaviour '(?s)(?=.*(?:refus|reject|throw|invalid|error))(?=.*(?:live|recording.*status|status.*recording|in progress))' MeetingSplitServiceTests || return 1
  required_behaviour '(?s)(?=.*(?:refus|reject|throw|invalid|error))(?=.*missing)' MeetingSplitServiceTests || return 1
  required_behaviour '(?s)(?=.*(?:refus|reject|throw|invalid|error))(?=.*(?:one.?line|single.?line|one line))' MeetingSplitServiceTests || return 1
  required_behaviour '(?s)(?=.*(?:refus|reject|throw|invalid|error))(?=.*(?:unsafe|under.*60|short.*segment|leaves? under|force))' MeetingSplitServiceTests || return 1
  required_behaviour '(?s)(?=.*split)(?=.*(?:dry|apply|refus|error))' MuesliCLITests || return 1
  required_behaviour '(?s)(?=.*signals)(?=.*(?:watch|follow|json|mic|system|bundle|group))' MuesliCLITests || return 1
  return 0
}

PNG_VARIANCE="$(cat <<'PY'
import io
import sys
from PIL import Image, ImageStat

data = sys.stdin.buffer.read()
if not data:
    sys.exit(1)
try:
    image = Image.open(io.BytesIO(data))
    if image.format != "PNG":
        sys.exit(1)
    gray = image.convert("L")
    if ImageStat.Stat(gray).var[0] < 20:
        sys.exit(1)
except Exception:
    sys.exit(1)
PY
)"

leg_render_evidence() {
  local ac ac_status idx head_sha links link rel png landed_blob base_blob count redrawn=0
  ac="$(landed_show "$PACKET/acceptance-criteria.md")" || return 1
  ac_status="$(printf '%s\n' "$ac" | awk -F'|' '/^\| AC-023 \|/{s=$6; gsub(/^[ \t]+|[ \t]+$/, "", s); print s; exit}')"
  [ "$ac_status" = "Waived" ] || return 1
  idx="$(landed_show "$SCREENS/index.md")" || return 1
  [ -n "$idx" ] || return 1
  head_sha="$(printf '%s\n' "$idx" | grep -m1 -E '^Head: [0-9a-f]{40}$' | sed 's/^Head: //')"
  [[ "$head_sha" =~ ^[0-9a-f]{40}$ ]] || return 1
  git cat-file -e "$head_sha^{commit}" 2>/dev/null || return 1
  git merge-base --is-ancestor "$head_sha" "$LANDED" 2>/dev/null || return 1
  links="$(printf '%s\n' "$idx" | grep -oE '\./dark/[^)]+\.png' | sort -u)"
  count="$(printf '%s\n' "$links" | grep -c '\.png$')"
  [ "$count" -ge 141 ] || return 1
  while IFS= read -r link; do
    [ -n "$link" ] || continue
    rel="${link#./}"
    png="$SCREENS/$rel"
    landed_exists "$png" || return 1
    landed_blob="$(git rev-parse "$LANDED:$png" 2>/dev/null)" || return 1
    base_blob="$(git rev-parse -q --verify "$BASE_COMMIT:$png" 2>/dev/null || true)"
    if [ -z "$base_blob" ]; then
      base_blob="$(git rev-parse -q --verify "$BASE_COMMIT:muesli-app/assets/screenshots/screens/$rel" 2>/dev/null || true)"
    fi
    if [ -n "$base_blob" ] && [ "$base_blob" != "$landed_blob" ]; then
      redrawn=$((redrawn + 1))
    fi
    landed_show "$png" | python3 -c "$PNG_VARIANCE" >/dev/null 2>&1 || return 1
  done <<< "$links"
  [ "$redrawn" -ge 4 ] || return 1
  return 0
}

leg_records() {
  local ac rows bad doc cl found=0 blob out count tmp ok=1
  ac="$(landed_show "$PACKET/acceptance-criteria.md")" || return 1
  [ -n "$ac" ] || return 1
  rows="$(printf '%s\n' "$ac" | grep -c '^| AC-[0-9]')" || return 1
  [ "$rows" -ge 25 ] || return 1
  bad="$(printf '%s\n' "$ac" | awk -F'|' '/^\| AC-[0-9]/{s=$6; gsub(/^[ \t]+|[ \t]+$/, "", s); print s}' | grep -vxE 'Met|Waived|Superseded')"
  [ -z "$bad" ] || return 1

  for doc in \
    "$APP/feature-catalog/meeting-detection/call-end-detection.md" \
    "$APP/feature-catalog/meetings-library/split-recording.md" \
    "$APP/manual-testing-playbook/meetings-library/split-recording.md"; do
    landed_exists "$doc" || return 1
  done
  landed_exists "$APP/changelog/v0.1.1.0.md" && found=1
  if [ "$found" = 0 ]; then
    while IFS= read -r cl; do
      [ -n "$cl" ] || continue
      case "$cl" in */README.md) continue ;; esac
      blob="$(landed_show "$cl")" || continue
      if printf '%s\n' "$blob" | grep -qiE 'call[-_ ]?end|split[-_ ]?recording'; then
        found=1
        break
      fi
    done < <(git ls-tree -r --name-only "$LANDED" -- "$APP/changelog" 2>/dev/null | grep '\.md$' || true)
  fi
  [ "$found" = 1 ] || return 1
  landed_grep_iregex 'reliable|countdown|silence|class' "$APP/feature-catalog/meeting-detection/auto-stop-meeting.md" || return 1
  landed_grep_iregex 'call[-_ ]?end|split[-_ ]?recording' "$APP/fork/features.tsv" || return 1
  landed_grep_iregex 'call[-_ ]?end|split[-_ ]?recording' "$APP/fork/markers.json" || return 1
  landed_grep_fixed 'meetings signals' references/cli-capabilities.md || return 1
  landed_grep_fixed 'meetings split' references/cli-capabilities.md || return 1

  tmp="$(mktemp -d "${TMPDIR:-/tmp}/muesli-check.XXXXXX")" || return 1
  if git archive "$LANDED" -- "$APP" | tar -x -C "$tmp"; then
    out="$(python3 -I "$tmp/$APP/fork/conversion/check_catalog_anchors.py" --catalog "$tmp/$APP/feature-catalog" --root "$tmp/$APP" --features "$tmp/$APP/fork/features.tsv" 2>/dev/null | tail -n 1)" || true
    count="$(printf '%s\n' "$out" | grep -Eo 'violations=[0-9]+' | tail -n 1 | cut -d= -f2 || true)"
    if ! [[ "$count" =~ ^[0-9]+$ ]] || [ "$count" -gt "$ANCHOR_BASELINE" ]; then ok=0; fi

    out="$(python3 -I "$tmp/$APP/fork/conversion/check_playbook_scenarios.py" --playbook "$tmp/$APP/manual-testing-playbook" --catalog "$tmp/$APP/feature-catalog" 2>/dev/null | tail -n 1)" || true
    count="$(printf '%s\n' "$out" | grep -Eo 'violations=[0-9]+' | tail -n 1 | cut -d= -f2 || true)"
    if ! [[ "$count" =~ ^[0-9]+$ ]] || [ "$count" -gt "$PLAYBOOK_BASELINE" ]; then ok=0; fi

    out="$(python3 -I "$tmp/$APP/fork/conversion/convention_check.py" "$tmp/$APP/muesli-native/sources" 2>/dev/null | tail -n 1)" || true
    count="$(printf '%s\n' "$out" | grep -Eo 'violations=[0-9]+' | tail -n 1 | cut -d= -f2 || true)"
    if ! [[ "$count" =~ ^[0-9]+$ ]] || [ "$count" -gt "$CONVENTION_BASELINE" ]; then ok=0; fi
  else
    ok=0
  fi
  rm -rf "$tmp"
  [ "$ok" = 1 ]
}

leg "a commit on origin/main carries the Spec trailer" leg_landed
leg "the working tree matches origin/main on the code and test paths" leg_clean_tree
leg "build log carries a bound commit sha and the fork.sh ok line" leg_build
leg "both gate logs carry a bound sha, exit 0 and the same required suites and counts" leg_gates
leg "fork.sh lists the five suites once and the policy suite names eleven source cases" leg_filters_cases
leg "end policy, stop behavior, silence net and named behavior tests are present" leg_end_behavior
leg "boundary policy and named tests cover split, merge and failed handoff" leg_boundary
leg "split service, CLI and named tests cover dry run, apply, no-op, boundary line and refusals" leg_split
leg "render PNGs are landed, non-blank and changed from the base blob" leg_render_evidence
leg "acceptance rows are terminal, checkers hold baseline and records exist" leg_records

exit "$failed"
