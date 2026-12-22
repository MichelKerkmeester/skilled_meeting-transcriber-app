#!/usr/bin/env bash
# Outcome check for this packet: proves the token-tier patch landed on origin/main,
# sits on top of the previous patch landing, carries its behaviour and ratchet
# changes, and has build, gate and render evidence bound to the landed commit,
# without rebuilding or retesting.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || exit 1

PACKET="specs/system/010-app-fork-improvements/061-component-library/001-token-tiers"
PKG="mue""sli-app/native/mue""sli-native"
APP="$PKG/sources/native-app"
TESTS="$PKG/tests/transcriber-tests"
SHOTS="mue""sli-app/assets/screenshots"
SCRATCH="$PACKET/scratch"
PALETTE="$APP/design-system/tokens/palette.swift"
THEME="$APP/design-system/tokens/theme.swift"
CONVENTION="$TESTS/ui-polish-convention-tests.swift"
BASELINE="$TESTS/design-system-baseline.tsv"
TOKEN_TESTS="$TESTS/token-tier-tests.swift"
PAGE_LAYOUT="$APP/page-layout.swift"
PACKAGE="$PKG/Package.swift"
BASELINE_TESTS=36
BASELINE_SUITES=4

fail=0
say() {
  if [ "$1" = "OK" ]; then
    echo "OK $2"
  else
    echo "FAIL $2"
    fail=1
  fi
}

SPEC_TRAILER="Spec: ${PACKET#specs/}"
LANDED="$(git log origin/main --format=%H --grep="^${SPEC_TRAILER}\$" 2>/dev/null | head -n 1 || true)"
if [ -n "$LANDED" ]; then
  say OK "landed commit ${LANDED:0:7} on origin/main carries this packet's Spec trailer"
else
  say FAIL "no commit on origin/main carries this packet's Spec trailer"
fi

# A log binds to the landed commit only by carrying its full commit sha; an
# ancestor is accepted only when no app source or test changed since then.
log_head_bound() {
  local log="$1" sha
  [ -n "${LANDED:-}" ] || return 1
  [ -s "$log" ] || return 1
  sha="$(grep -E '^head=[0-9a-fA-F]{40}$' "$log" 2>/dev/null | head -n 1 | sed 's/^head=//')"
  if [ -z "$sha" ]; then
    sha="$(grep -E '^head: [0-9a-fA-F]{40}$' "$log" 2>/dev/null | head -n 1 | sed 's/^head: //')"
  fi
  [ -n "$sha" ] || return 1
  sha="$(printf '%s' "$sha" | tr 'A-F' 'a-f')"
  if [ "$sha" = "$LANDED" ]; then
    return 0
  fi
  git cat-file -e "${sha}^{commit}" 2>/dev/null || return 1
  git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
  git diff --quiet "$sha" "$LANDED" -- "$APP" "$TESTS" "$PACKAGE" 2>/dev/null || return 1
  return 0
}

landed_has() {
  local path="$1" pattern="$2"
  [ -n "${LANDED:-}" ] || return 1
  git grep -qF -- "$pattern" "$LANDED" -- "$path" 2>/dev/null
}

landed_file_exists() {
  [ -n "${LANDED:-}" ] && git cat-file -e "$LANDED:$1" 2>/dev/null
}

landed_tree_grep() {
  local pattern="$1" path="$2"
  [ -n "${LANDED:-}" ] || return 1
  git grep -qF "$pattern" "$LANDED" -- "$path" 2>/dev/null
}

# The working tree must not carry unlanded edits or untracked files where the
# patch lives, so every landed read matches what is checked out.
WT_PATHS=("$APP" "$TESTS" "$PACKAGE")
wt_ok=1
if ! git rev-parse --verify --quiet origin/main >/dev/null 2>&1; then
  wt_ok=0
else
  git diff --quiet origin/main -- "${WT_PATHS[@]}" 2>/dev/null || wt_ok=0
  [ -z "$(git ls-files --others --exclude-standard -- "${WT_PATHS[@]}" 2>/dev/null)" ] || wt_ok=0
fi
if [ "$wt_ok" -eq 1 ]; then
  say OK "working tree matches origin/main on the code and test paths with no untracked files"
else
  say FAIL "working tree differs from origin/main on the code and test paths or has untracked files there"
fi

# The patch was rebased onto the landing that landed before it, and its tier
# changes exist in the landed commit rather than only in the worktree.
PREV_TRAILER="Spec: system/010-app-fork-improvements/059-ui-ux-improvement-loop"
PREV_LANDED="$(git log origin/main --format=%H --grep="^${PREV_TRAILER}\$" 2>/dev/null | head -n 1 || true)"
rebase_ok=1
if [ -z "${LANDED:-}" ] || [ -z "$PREV_LANDED" ]; then
  rebase_ok=0
else
  git merge-base --is-ancestor "$PREV_LANDED" "$LANDED" 2>/dev/null || rebase_ok=0
  [ "$PREV_LANDED" != "$LANDED" ] || rebase_ok=0
  landed_has "$PALETTE" 'enum TranscriberPalette' || rebase_ok=0
  landed_has "$PALETTE" 'static let warmVoidHex = 0x0B0908' || rebase_ok=0
  landed_has "$THEME" 'static let backgroundDeepHex = TranscriberPalette.warmVoidHex' || rebase_ok=0
  if landed_file_exists "$APP/theme.swift"; then rebase_ok=0; fi
  landed_has "$PAGE_LAYOUT" 'struct PageTitle: View' || rebase_ok=0
  landed_has "$PAGE_LAYOUT" 'struct PageHeader<Trailing: View>: View' || rebase_ok=0
  landed_has "$TOKEN_TESTS" 'struct TranscriberTokenTierTests' || rebase_ok=0
  landed_has "$TOKEN_TESTS" 'func everyHexRoleNamesAPrimitive()' || rebase_ok=0
  landed_has "$CONVENTION" 'subpathsOfDirectory' || rebase_ok=0
  if landed_has "$CONVENTION" 'contentsOfDirectory'; then rebase_ok=0; fi
  landed_has "$PACKAGE" '"design-system-baseline.tsv"' || rebase_ok=0
fi
if [ "$rebase_ok" -eq 1 ]; then
  say OK "landed commit descends from the previous landing and carries the token-tier changes"
else
  say FAIL "landed commit does not descend from the previous landing or lacks the token-tier changes"
fi

# A raw hex literal outside the palette would mean the primitive tier was never split.
hex_ok=1
[ -n "${LANDED:-}" ] || hex_ok=0
if [ "$hex_ok" -eq 1 ]; then
  landed_has "$PALETTE" 'enum TranscriberPalette' || hex_ok=0
  hex_files="$(git grep -l 'Hex = 0x' "$LANDED" -- "$APP" 2>/dev/null | sed "s#^$LANDED:##" || true)"
  [ "$hex_files" = "$PALETTE" ] || hex_ok=0
fi
if [ "$hex_ok" -eq 1 ]; then
  say OK "raw hex literals live only in the palette at the landed commit"
else
  say FAIL "raw hex literals live only in the palette at the landed commit"
fi

# The semantic tier must keep every public role after the move into its token folder.
theme_ok=1
[ -n "${LANDED:-}" ] || theme_ok=0
if [ "$theme_ok" -eq 1 ]; then
  landed_file_exists "$THEME" || theme_ok=0
  if landed_file_exists "$APP/theme.swift"; then theme_ok=0; fi
  for role in \
    'func paneTitle()' \
    'var controlHeight: CGFloat' \
    'var compactControlHeight: CGFloat' \
    'var hairline: CGFloat' \
    'var iconSmall: CGFloat' \
    'var iconMedium: CGFloat' \
    'var iconLarge: CGFloat'; do
    landed_has "$THEME" "$role" || theme_ok=0
  done
fi
if [ "$theme_ok" -eq 1 ]; then
  say OK "theme moved into the token folder and names every missing role at the landed commit"
else
  say FAIL "theme moved into the token folder and names every missing role at the landed commit"
fi

# A subfolder offender is only caught when the reader walks subpaths and no probe was left behind.
conv_ok=1
[ -n "${LANDED:-}" ] || conv_ok=0
if [ "$conv_ok" -eq 1 ]; then
  landed_has "$CONVENTION" 'subpathsOfDirectory' || conv_ok=0
  if landed_has "$CONVENTION" 'contentsOfDirectory'; then conv_ok=0; fi
  if landed_file_exists "$APP/design-system/tokens/ratchet-probe.swift"; then conv_ok=0; fi
fi
if [ "$conv_ok" -eq 1 ]; then
  say OK "convention reader walks subfolders and no planted probe remains at the landed commit"
else
  say FAIL "convention reader walks subfolders and no planted probe remains at the landed commit"
fi

# The ratchet baseline must cover each rule family and total the recorded starting count.
base_ok=1
baseline_text=""
if [ -n "${LANDED:-}" ] && baseline_text="$(git show "$LANDED:$BASELINE" 2>/dev/null)" && [ -n "$baseline_text" ]; then
  if ! printf '%s\n' "$baseline_text" | awk -F '\t' '
    /^#/ || $1 == "rule" { next }
    NF >= 3 {
      if ($1 != "font" && $1 != "radius" && $1 != "padding" && $1 != "spacing" && $1 != "color") bad = 1
      if ($3 !~ /^[0-9]+$/) bad = 1
      seen[$1] = 1
      total += $3
    }
    END {
      if (bad) exit 1
      split("font radius padding spacing color", rules, " ")
      for (i = 1; i <= 5; i++) if (!(rules[i] in seen)) exit 1
      if (total != 1308) exit 1
      exit 0
    }'; then
    base_ok=0
  fi
else
  base_ok=0
fi
if [ "$base_ok" -eq 1 ]; then
  say OK "ratchet baseline at the landed commit covers the five rules and totals 1308"
else
  say FAIL "ratchet baseline at the landed commit covers the five rules and totals 1308"
fi

# Distinctive symbols added by the ready patch prove it was applied rather than only committed.
patch_ok=1
[ -n "${LANDED:-}" ] || patch_ok=0
[ -s "$SCRATCH/token-tiers.patch" ] || patch_ok=0
if [ "$patch_ok" -eq 1 ]; then
  landed_has "$PALETTE" 'static let warmVoidHex = 0x0B0908' || patch_ok=0
  landed_has "$THEME" 'static let backgroundDeepHex = TranscriberPalette.warmVoidHex' || patch_ok=0
  landed_has "$PAGE_LAYOUT" 'struct PageTitle: View' || patch_ok=0
  landed_has "$PAGE_LAYOUT" 'struct PageHeader<Trailing: View>: View' || patch_ok=0
  landed_has "$TOKEN_TESTS" 'struct TranscriberTokenTierTests' || patch_ok=0
  landed_has "$TOKEN_TESTS" 'everyHexRoleNamesAPrimitive' || patch_ok=0
  landed_has "$PACKAGE" '"design-system-baseline.tsv"' || patch_ok=0
fi
if [ "$patch_ok" -eq 1 ]; then
  say OK "ready patch code is present at the landed commit"
else
  say FAIL "ready patch code is present at the landed commit"
fi

# Each behaviour the patch adds has a named test function in the landed test
# files, and its suite is named as passed in both gate logs.
behav_ok=1
[ -n "${LANDED:-}" ] || behav_ok=0
if [ "$behav_ok" -eq 1 ]; then
  landed_tree_grep '@Suite("TranscriberTokenTiers"' "$TESTS" || behav_ok=0
  landed_tree_grep 'struct TranscriberTokenTierTests' "$TESTS" || behav_ok=0
  for fn in everyHexRoleNamesAPrimitive everyColorRoleResolvesToAPrimitive newRolesNameTheAuditSizes; do
    landed_tree_grep "func $fn()" "$TESTS" || behav_ok=0
  done
  for log in "$SCRATCH/gate1.log" "$SCRATCH/gate2.log"; do
    if [ ! -s "$log" ] || ! grep -qF 'Suite "TranscriberTokenTiers" passed' "$log" 2>/dev/null; then
      behav_ok=0
    fi
  done
fi
if [ "$behav_ok" -eq 1 ]; then
  say OK "added behaviour tests exist at the landed commit and their suite passed in both gate logs"
else
  say FAIL "added behaviour tests or their passing suite lines are missing"
fi

# The build log must hold the fork builder's exact verified-app ok line and be bound to the landed commit.
BUILD_LOG="$SCRATCH/build.log"
ok_pattern='^ok    .*/stage/Mue''sli\.app: signature, com\.(skilled\.transcriber|[a-z]+\.app), no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$'
if [ -n "${LANDED:-}" ] && [ -s "$BUILD_LOG" ] \
  && grep -qE -- "$ok_pattern" "$BUILD_LOG" 2>/dev/null \
  && log_head_bound "$BUILD_LOG"; then
  say OK "build log holds the fork.sh ok line and a head bound to the landed commit"
else
  say FAIL "build log holds the fork.sh ok line and a head bound to the landed commit"
fi

gate_log_ok() {
  local log="$1" last line tests suites
  [ -n "${LANDED:-}" ] || return 1
  [ -s "$log" ] || return 1
  last="$(tail -n 1 "$log" 2>/dev/null)"
  [[ "$last" =~ ^gate\ exit=0\ seconds=[0-9]+$ ]] || return 1
  if grep -qE 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed|Test Case .* failed|Executed [0-9]+ tests, with [1-9][0-9]* failures' "$log" 2>/dev/null; then
    return 1
  fi
  log_head_bound "$log" || return 1
  line="$(grep -oE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" 2>/dev/null | tail -n 1)"
  [ -n "$line" ] || return 1
  tests="$(printf '%s\n' "$line" | sed -nE 's/^Test run with ([0-9]+) tests in ([0-9]+) suites passed$/\1/p')"
  suites="$(printf '%s\n' "$line" | sed -nE 's/^Test run with ([0-9]+) tests in ([0-9]+) suites passed$/\2/p')"
  [ -n "$tests" ] && [ -n "$suites" ] || return 1
  [ "$tests" -ge "$BASELINE_TESTS" ] && [ "$suites" -ge "$BASELINE_SUITES" ] || return 1
  grep -qF 'Suite "TranscriberTokenTiers" passed' "$log" 2>/dev/null || return 1
  return 0
}

# Both gate runs must end with the runner's own success line, carry no failures,
# meet the recorded baseline and list the added suite as passed on a bound head.
for n in 1 2; do
  log="$SCRATCH/gate$n.log"
  if gate_log_ok "$log"; then
    say OK "gate run $n passed with zero failures, counts at or above baseline and the added suite passed"
  else
    say FAIL "gate run $n passed with zero failures, counts at or above baseline and the added suite passed"
  fi
done

gate_totals() {
  local log="$1" line
  [ -s "$log" ] || return 1
  line="$(grep -oE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" 2>/dev/null | tail -n 1)"
  [ -n "$line" ] || return 1
  printf '%s\n' "$line"
}

t1="$(gate_totals "$SCRATCH/gate1.log" || true)"
t2="$(gate_totals "$SCRATCH/gate2.log" || true)"
if [ -n "$t1" ] && [ "$t1" = "$t2" ]; then
  say OK "both gate runs report the same total test and suite count"
else
  say FAIL "gate runs do not report the same total test and suite count"
fi

# The render checker output must report no unapproved picture and carry a head
# bound to the landed commit; prose notes alone never satisfy it.
render_log_ok=0
if [ -n "${LANDED:-}" ] && [ -d "$SCRATCH" ]; then
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    if grep -qE '(^|[[:space:]])pictures=[0-9]+ differing=[0-9]+ known_moving=[0-9]+ unapproved=0([[:space:]]|$)' "$f" 2>/dev/null \
      && log_head_bound "$f"; then
      render_log_ok=1
      break
    fi
  done < <(find "$SCRATCH" -maxdepth 1 -type f ! -name 'token-tiers.patch' 2>/dev/null)
fi
if [ "$render_log_ok" -eq 1 ]; then
  say OK "render checker output reports unapproved=0 with a head bound to the landed commit"
else
  say FAIL "render checker output reports unapproved=0 with a head bound to the landed commit"
fi

# No screen changes in this packet, so the landed reference pictures must simply
# be real non-blank PNGs; a screen the landing commit changes must move off its base blob.
render_png_ok=1
[ -n "${LANDED:-}" ] || render_png_ok=0
png_count=0
if [ "$render_png_ok" -eq 1 ]; then
  png_count="$(git ls-tree -r --name-only "$LANDED" -- "$SHOTS" 2>/dev/null | grep -c '\.png$' || true)"
  [ "${png_count:-0}" -ge 143 ] || render_png_ok=0
fi
if [ "$render_png_ok" -eq 1 ]; then
  if ! LANDED="$LANDED" SHOTS="$SHOTS" python3 - <<'PY'
import io
import os
import subprocess
import sys

from PIL import Image

landed = os.environ["LANDED"]
shots = os.environ["SHOTS"]
paths = subprocess.check_output(
    ["git", "ls-tree", "-r", "--name-only", landed, "--", shots],
    text=True,
).splitlines()
files = [path for path in paths if path.endswith(".png")]
if not files:
    sys.exit(1)
proc = subprocess.Popen(
    ["git", "cat-file", "--batch"],
    stdin=subprocess.PIPE,
    stdout=subprocess.PIPE,
)
for path in files:
    proc.stdin.write(f"{landed}:{path}\n".encode())
    proc.stdin.flush()
    header = proc.stdout.readline().decode().split()
    if len(header) < 3 or header[1] != "blob":
        sys.exit(1)
    size = int(header[2])
    data = proc.stdout.read(size)
    proc.stdout.read(1)
    try:
        image = Image.open(io.BytesIO(data)).convert("L")
    except Exception:
        sys.exit(1)
    histogram = image.histogram()
    total = sum(histogram)
    if total == 0:
        sys.exit(1)
    mean = sum(i * count for i, count in enumerate(histogram)) / total
    variance = sum((i - mean) ** 2 * count for i, count in enumerate(histogram)) / total
    if variance < 20:
        sys.exit(1)
proc.stdin.close()
proc.wait()
PY
  then
    render_png_ok=0
  fi
fi
if [ "$render_png_ok" -eq 1 ]; then
  while IFS= read -r changed; do
    [ -n "$changed" ] || continue
    new_blob="$(git rev-parse "$LANDED:$changed" 2>/dev/null || true)"
    old_blob="$(git rev-parse "f7f3560:$changed" 2>/dev/null || true)"
    [ -n "$new_blob" ] && [ "$new_blob" != "$old_blob" ] || render_png_ok=0
  done < <(git diff --name-only "$LANDED^" "$LANDED" -- "$SHOTS" 2>/dev/null | grep '\.png$' || true)
fi
if [ "$render_png_ok" -eq 1 ]; then
  say OK "landed reference PNGs are non-blank and any changed screen differs from the base blob"
else
  say FAIL "landed reference PNGs are missing, blank or unchanged on a changed screen"
fi

exit "$fail"
