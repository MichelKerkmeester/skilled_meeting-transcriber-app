#!/usr/bin/env bash
# Outcome check for the public history privacy scan. The generic landing check
# only proves the packet landed, validated, mirrored its summary and cited an
# alignment report; this check proves the scan outcome itself: the sanitized
# report shape and leak check, matching read-only before and after state, the
# secret, email, name, path, triage and decision records, the dated option
# answer, acceptance status and handoff. Every tracked packet document leg
# reads the packet's landed commit, the working tree must agree with
# origin/main on the packet paths, and the report's scope counts, ranges,
# commit ids, author and
# committer emails, commit counts and current-tree raw email and home-path
# findings are recomputed from git and checked directly, so the outcome does
# not rest only on prose the worker wrote. Evidence stays in the packet's
# ignored work folder so raw hits and the run-time blocklist never enter
# tracked files.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "FAIL not inside a git repository"
  exit 1
}
cd "$root" || exit 1

pkt="specs/system/010-app-fork-improvements/080-public-history-privacy-scan"
work="$pkt/scratch"
fail=0

say() {
  echo "$1 $2"
  [ "$1" = "FAIL" ] && fail=1
}

# The packet's landing commit on origin/main is the only source for the
# packet's own tracked documents, so an uncommitted working tree edit cannot
# satisfy any leg below.
SPEC_TRAILER='Spec: system/010-app-fork-improvements/080-public-history-privacy-scan'
LANDED="$(git log origin/main --format=%H --max-count=1 --grep="^${SPEC_TRAILER}\$" 2>/dev/null || true)"
if [ -n "$LANDED" ] && printf '%s\n' "$LANDED" | grep -Eq '^[0-9a-f]{40}$'; then
  say OK "landed commit ${LANDED:0:7} on origin/main carries this packet's Spec trailer"
else
  say FAIL "no commit on origin/main carries this packet's Spec trailer"
  exit 1
fi

tmp="$(mktemp -d "${TMPDIR:-/tmp}/privacy-scan-check.XXXXXX" 2>/dev/null)" || {
  echo "FAIL cannot create a temporary directory"
  exit 1
}
trap 'rm -rf "$tmp"' EXIT

landed_spec="$tmp/spec.md"
landed_acceptance="$tmp/acceptance-criteria.md"
git show "$LANDED:$pkt/spec.md" > "$landed_spec" 2>/dev/null || : > "$landed_spec"
git show "$LANDED:$pkt/acceptance-criteria.md" > "$landed_acceptance" 2>/dev/null || : > "$landed_acceptance"

# Worktree leg: the packet documents are read from the landed commit, and the
# working tree must agree with origin/main on them with no untracked copy.
PACKET_CODE_TEST_PATHS=(
  "$pkt/spec.md"
  "$pkt/plan.md"
  "$pkt/tasks.md"
  "$pkt/checklist.md"
  "$pkt/acceptance-criteria.md"
  "$pkt/implementation-summary.md"
  "$pkt/sanitized-report.md"
  "$pkt/decision-record.md"
)
if git diff --quiet origin/main -- "${PACKET_CODE_TEST_PATHS[@]}" 2>/dev/null \
  && [ -z "$(git ls-files --others --exclude-standard -- "${PACKET_CODE_TEST_PATHS[@]}" 2>/dev/null)" ]; then
  say OK "working tree matches origin/main on the packet paths with no untracked files there"
else
  say FAIL "working tree differs from origin/main on the packet paths or has untracked files there"
fi

# Work products live in the packet's ignored work folder; a tracked copy in the
# packet root is read from the landed commit, never from the working tree.
w_path() {
  local rel="$1" target
  if [ -e "$work/$rel" ]; then
    printf '%s\n' "$work/$rel"
    return
  fi
  if git cat-file -e "$LANDED:$pkt/$rel" 2>/dev/null; then
    target="$tmp/landed-${rel//\//__}"
    if [ ! -e "$target" ]; then
      git show "$LANDED:$pkt/$rel" > "$target" 2>/dev/null
    fi
    if [ -e "$target" ]; then
      printf '%s\n' "$target"
      return
    fi
  fi
  printf '\n'
}

some_has() {
  local pat="$1" f
  shift
  for f in "$@"; do
    [ -n "$f" ] && [ -f "$f" ] || continue
    grep -Eqi "$pat" "$f" && return 0
  done
  return 1
}

spec_facts_ok() {
  local f="$landed_spec"
  [ -s "$f" ] || return 1
  grep -Eqi 'public.*2026-12-02|2026-12-02.*public' "$f" || return 1
  grep -q 'aa87809' "$f" || return 1
  grep -q 'fad49d6' "$f" || return 1
  grep -q 'references/history-and-open-items.md' "$f" || return 1
  return 0
}

report_shape_ok() {
  local f="$1" n cat
  [ -n "$f" ] && [ -s "$f" ] || return 1
  for n in 1 2 3 4 5 6; do
    grep -Eq "^##[[:space:]]+$n[.):]?[[:space:]]" "$f" || return 1
  done
  for cat in secret email person meeting path asset; do
    grep -Eqi "$cat" "$f" || return 1
  done
  grep -Eqi 'count|total|hits' "$f" || return 1
  grep -Eq 'commit|[0-9a-f]{7,}' "$f" || return 1
  return 0
}

leak_check_ok() {
  local f="$1"
  [ -n "$f" ] && [ -s "$f" ] || return 1
  grep -Eqi 'zero|0 matches|no matches|0 hits|no hits' "$f" || return 1
  grep -Eqi 'blocklist' "$f" || return 1
  grep -Eqi 'email' "$f" || return 1
  grep -Eqi 'secret' "$f" || return 1
  grep -Eqi 'home|path' "$f" || return 1
  return 0
}

report="$(w_path sanitized-report.md)"
leak="$(w_path leak-check.txt)"
if spec_facts_ok && report_shape_ok "$report" && leak_check_ok "$leak"; then
  say OK "public-history facts, sanitized report shape and leak check"
else
  say FAIL "public-history facts, sanitized report shape or leak check missing"
fi

state_mentions_ok() {
  local f="$1"
  [ -n "$f" ] && [ -s "$f" ] || return 1
  grep -Eqi 'status' "$f" || return 1
  grep -Eqi 'rev-parse|head' "$f" || return 1
  grep -Eqi 'branch' "$f" || return 1
  grep -Eqi 'tag' "$f" || return 1
  grep -Eqi 'remote' "$f" || return 1
  grep -Eq '[0-9a-f]{7,}' "$f" || return 1
  return 0
}

# Normalize headings, labels and timestamps so only recorded state values are compared.
normalize_state() {
  sed -E \
    -e 's/20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]([T ][0-9:]+Z?)?/@DATE@/g' \
    -e 's/[0-9][0-9]?:[0-9][0-9]:[0-9][0-9]/@TIME@/g' \
    -e 's/[Bb]aseline/@STATE@/g' \
    -e 's/[Aa]fter[- ]state/@STATE@/g' \
    -e 's/[Bb]efore/@STATE@/g' \
    -e 's/[Aa]fter/@STATE@/g' \
    -e 's/[[:space:]]+$//' "$1" | grep -vE '^[[:space:]]*($|#)' | sort -u
}

state_values_match() {
  local fa fb rc=0
  fa="$(mktemp)" || return 1
  fb="$(mktemp)" || return 1
  normalize_state "$1" > "$fa"
  normalize_state "$2" > "$fb"
  if [ ! -s "$fa" ] || [ ! -s "$fb" ] || ! cmp -s "$fa" "$fb"; then
    rc=1
  fi
  rm -f "$fa" "$fb"
  return "$rc"
}

# No blocklist or raw hit file may exist in the repository's tracked or untracked set.
no_repo_blocklist_files() {
  local hits
  hits="$({
    git ls-files
    git status --porcelain --untracked-files=all 2>/dev/null | sed -E 's/^.{3}//'
  } | grep -Ei '(^|/)(blocklist|raw[-_]?(hits?|scan|output)|scan[-_]?raw)(/|\.|$)' || true)"
  [ -z "$hits" ]
}

baseline="$(w_path baseline.txt)"
after_state="$(w_path after-state.txt)"
if state_mentions_ok "$baseline" \
  && state_mentions_ok "$after_state" \
  && state_values_match "$baseline" "$after_state" \
  && no_repo_blocklist_files; then
  say OK "matching before and after git state and no blocklist or raw hit file in the repository"
else
  say FAIL "before and after git state missing or unequal, or a blocklist or raw hit path is present"
fi

tool_check_ok() {
  local f="$1"
  [ -n "$f" ] && [ -s "$f" ] || return 1
  grep -Eqi 'gitleaks|trufflehog' "$f" || return 1
  grep -Eqi 'clone|temporary|temp' "$f" || return 1
  grep -Eqi 'fake|synthetic|fixture' "$f" || return 1
  grep -Eqi 'secret' "$f" || return 1
  grep -Eqi 'found|detected|hit|reported|match' "$f" || return 1
  grep -Eqi 'read-only|read only' "$f" || return 1
  return 0
}

secrets_summary_ok() {
  local f="$1"
  [ -n "$f" ] && [ -s "$f" ] || return 1
  grep -Eqi 'exit' "$f" || return 1
  grep -Eqi 'rule' "$f" || return 1
  grep -Eqi 'count|total|hits' "$f" || return 1
  grep -Eq 'commit|[0-9a-f]{7,}' "$f" || return 1
  ! grep -Eq 'AKIA[0-9A-Z]{16}|ghp_[A-Za-z0-9]{20,}|-----BEGIN [A-Z ]*PRIVATE KEY-----' "$f" || return 1
  return 0
}

rotation_ok() {
  local f="$1"
  [ -n "$f" ] && [ -s "$f" ] || return 1
  grep -Eqi 'rotat' "$f" || return 1
  grep -Eqi 'no live|no secret|no hit|no rotation|not required|not needed|none|zero|0 live|rotated|complete|done|n/a' "$f" || return 1
  return 0
}

tool_check="$(w_path tool-check.txt)"
secrets_summary="$(w_path secrets-summary.txt)"
rotation="$(w_path rotation.txt)"
if tool_check_ok "$tool_check" \
  && secrets_summary_ok "$secrets_summary" \
  && rotation_ok "$rotation"; then
  say OK "secret scanner proof, secrets summary and rotation record"
else
  say FAIL "secret scanner proof, secrets summary or rotation record missing or incomplete"
fi

summary_ok() {
  local f="$1"
  [ -n "$f" ] && [ -s "$f" ] || return 1
  grep -Eqi 'count|total|hits' "$f" || return 1
  grep -Eqi 'commit|[0-9a-f]{7,}' "$f" || return 1
  grep -Eq '[0-9]' "$f" || return 1
  return 0
}

email_summary="$(w_path email-summary.txt)"
name_summary="$(w_path name-summary.txt)"
path_summary="$(w_path path-summary.txt)"
if [ -n "$email_summary" ] && [ -n "$name_summary" ] && [ -n "$path_summary" ] \
  && summary_ok "$email_summary" \
  && summary_ok "$name_summary" \
  && summary_ok "$path_summary" \
  && grep -Eqi 'muesli-cli' "$email_summary" "$name_summary" "$path_summary" \
  && grep -Eqi 'speakers people' "$email_summary" "$name_summary" "$path_summary" \
  && grep -Eqi 'meetings list' "$email_summary" "$name_summary" "$path_summary" \
  && grep -Eqi 'temp|tmpdir|outside' "$email_summary" "$name_summary" "$path_summary" \
  && grep -q 'aa87809' "$email_summary" "$name_summary" "$path_summary" \
  && grep -q 'fad49d6' "$email_summary" "$name_summary" "$path_summary" \
  && grep -q 'references/history-and-open-items.md' "$email_summary" "$name_summary" "$path_summary"; then
  say OK "email, name and path summaries with counts, commit ids, blocklist source and known leads"
else
  say FAIL "email, name or path summary missing counts, commit ids, blocklist source or known leads"
fi

triage_ok() {
  local f="$1" border line
  [ -n "$f" ] && [ -s "$f" ] || return 1
  awk -F'\t' '
    function trim(s) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", s); return s }
    /^[[:space:]]*#/ || NF == 0 { next }
    NR == 1 {
      header = 0
      for (i = 1; i <= NF; i++) if (tolower($i) ~ /class|triage/) header = 1
      if (header) next
    }
    {
      ok = 0
      for (i = 1; i <= NF; i++) {
        c = tolower(trim($i))
        if (c == "private" || c == "harmless" || c == "operator review") ok = 1
      }
      if (!ok) bad = 1
      rows++
    }
    END { if (rows == 0 || bad) exit 1 }
  ' "$f" || return 1
  some_has 'example\.com' "$f" "$report" || return 1
  some_has 'github' "$f" "$report" || return 1
  some_has 'no[- ]?reply' "$f" "$report" || return 1
  border="$(awk -F'\t' '
    function trim(s) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", s); return s }
    /^[[:space:]]*#/ || NF == 0 { next }
    NR == 1 {
      header = 0
      for (i = 1; i <= NF; i++) if (tolower($i) ~ /class|triage/) header = 1
      if (header) next
    }
    tolower($0) ~ /borderline/ { print }
  ' "$f")"
  if [ -n "$border" ]; then
    while IFS= read -r line; do
      printf '%s\n' "$line" | grep -Eq 'Q5' || return 1
      printf '%s\n' "$line" | grep -Eq '20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]' || return 1
    done <<< "$border"
  fi
  return 0
}

triage="$(w_path triage.tsv)"
if triage_ok "$triage"; then
  say OK "triage classes every finding and borderline rows cite the dated answer"
else
  say FAIL "triage.tsv missing, rows lack one class, class rules missing or borderline rows undated"
fi

decision_brief_ok() {
  local f="$1"
  [ -n "$f" ] && [ -s "$f" ] || return 1
  grep -Eqi '\(a\)|option a' "$f" || return 1
  grep -Eqi 'accept' "$f" || return 1
  grep -Eqi '\(b\)|option b' "$f" || return 1
  grep -Eqi 'git filter-repo|BFG' "$f" || return 1
  grep -Eqi '\(c\)|option c' "$f" || return 1
  grep -Eqi 'archive' "$f" || return 1
  grep -Eqi 'fresh public repository|fresh repository' "$f" || return 1
  grep -Eqi 'Skilled Transcriber' "$f" || return 1
  grep -Eqi 'impact' "$f" || return 1
  grep -Eqi 'force[- ]push' "$f" || return 1
  grep -Eqi 'clone' "$f" || return 1
  grep -Eqi 'fork' "$f" || return 1
  grep -Eqi 'GitHub' "$f" || return 1
  grep -Eqi 'cached|cache' "$f" || return 1
  grep -Eqi 'support request|support ticket|GitHub support' "$f" || return 1
  grep -Eqi 'rollback' "$f" || return 1
  grep -Eqi 'verification|verify' "$f" || return 1
  grep -Eqi 'recommend.*(\(c\)|option c)|(\(c\)|option c).*recommend' "$f" || return 1
  grep -Eqi 'reason' "$f" || return 1
  grep -Eq 'DeepSeek' "$f" || return 1
  grep -Eqi 'operator' "$f" || return 1
  grep -Eqi 'AI Systems' "$f" || return 1
  grep -Eqi 'separate' "$f" || return 1
  return 0
}

section11="$(awk '/^##[[:space:]]+11\./{flag=1;next} flag && /^##[[:space:]]+[0-9]+\./{exit} flag{print}' "$landed_spec" 2>/dev/null)"

questions_present_ok() {
  local q
  [ -n "$section11" ] || return 1
  for q in 1 2 3 4 5 6 7 8 9; do
    printf '%s\n' "$section11" | grep -Eq "Q${q}([^0-9]|$)" || return 1
  done
  return 0
}

q5_line=""
find_q5_answer() {
  local line
  while IFS= read -r line; do
    printf '%s\n' "$line" | grep -Eq 'Q5([^0-9]|$)' || continue
    printf '%s\n' "$line" | grep -Eq '20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]' || continue
    if printf '%s\n' "$line" | grep -Eqi 'answer|decid|decision|chosen|chose|choice|recorded|selected|picked|go-ahead|go ahead'; then
      q5_line="$line"
      return 0
    fi
    if ! printf '%s\n' "$line" | grep -Eqi 'how are borderline findings classed'; then
      q5_line="$line"
      return 0
    fi
  done < <(printf '%s\n' "$section11")
  return 1
}

# An answer line records a dated choice of one option; a dated mention of the
# options without a recorded answer is not a decision.
dated_option_answer_line() {
  local line="$1"
  [ -n "$line" ] || return 1
  printf '%s\n' "$line" | grep -Eq '20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]' || return 1
  printf '%s\n' "$line" | grep -Eqi '\([abc]\)|option[[:space:]]+\(?[abc]\)?' || return 1
  printf '%s\n' "$line" | grep -Eqi 'answered|answer[[:space:]]*[:=|]|answer[[:space:]]*[:(]?[[:space:]]*(on[[:space:]]+)?20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]|decided|decision[[:space:]]*[:=|]|decision[[:space:]]*[:(]?[[:space:]]*(on[[:space:]]+)?20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]|chosen|chose|choice[[:space:]]*[:=|]|choice[[:space:]]*[:(]?[[:space:]]*(on[[:space:]]+)?20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]|recorded|selected|selects|picked|picks|confirmed|confirms|approved|approves|resolved|resolves|go-ahead|go ahead' || return 1
  return 0
}

q6_line=""
find_q6_answer() {
  local line pick
  while IFS= read -r line; do
    printf '%s\n' "$line" | grep -Eq '^[[:space:]]*[|*-]?[[:space:]]*Q6([^0-9]|$)' || continue
    dated_option_answer_line "$line" || continue
    pick="$(choice_from_line "$line")"
    case "$pick" in
      a|b|c) ;;
      *) continue ;;
    esac
    q6_line="$line"
    return 0
  done < <(printf '%s\n' "$section11")
  return 1
}

choice_from_line() {
  printf '%s\n' "$1" | awk '{
    orig = tolower($0)
    line = orig
    n = split("answer answered decided decision chosen chose choice recorded selected picked confirmed approved resolved go-ahead", words, " ")
    pos = 0
    for (i = 1; i <= n; i++) {
      p = index(line, words[i])
      if (p > 0 && (pos == 0 || p < pos)) pos = p
    }
    if (pos > 0) line = substr(line, pos)
    if (match(line, /\([abc]\)/)) { print substr(line, RSTART + 1, 1); exit }
    if (match(line, /option[ ]+\(?[abc]\)?/)) {
      s = substr(line, RSTART, RLENGTH)
      gsub(/[^abc]/, "", s)
      print substr(s, 1, 1)
      exit
    }
    if (pos > 0 && match(orig, /\([abc]\)/)) { print substr(orig, RSTART + 1, 1); exit }
    if (pos > 0 && match(orig, /option[ ]+\(?[abc]\)?/)) {
      s = substr(orig, RSTART, RLENGTH)
      gsub(/[^abc]/, "", s)
      print substr(s, 1, 1)
      exit
    }
  }'
}

history_intact_ok() {
  git cat-file -e 'aa87809^{commit}' 2>/dev/null || return 1
  git cat-file -e 'fad49d6^{commit}' 2>/dev/null || return 1
  return 0
}

brief="$(w_path decision-brief.md)"
if decision_brief_ok "$brief" \
  && questions_present_ok \
  && find_q5_answer \
  && find_q6_answer \
  && history_intact_ok; then
  say OK "decision brief, dated question answers with the option and unrewritten history"
else
  say FAIL "decision brief, dated question answers, recorded option or unrewritten history missing"
fi

# Git is the independent source for scope counts and commit ids, since a
# report cannot be verified by its own prose. Totals may reflect the snapshot
# base because the scan can run before the work lands, so both the base and the
# current tree are accepted while any other number fails.
base_commit="f7f3560"
if [ -n "$report" ] && [ -s "$report" ]; then
  PYTHONDONTWRITEBYTECODE=1 python3 - "$report" "$base_commit" "$LANDED" <<'PY'
import re
import subprocess
import sys

report_path, base, landed = sys.argv[1], sys.argv[2], sys.argv[3]


def git(*args):
    proc = subprocess.run(["git", *args], capture_output=True, text=True)
    return proc.returncode, proc.stdout.strip()


text = open(report_path, encoding="utf-8", errors="replace").read()
errors = []
scope_verified = 0

# The sanitized report must not carry a raw address, secret value or home path.
allowed_domains = {
    "example.com",
    "example.org",
    "example.net",
    "users.noreply.github.com",
    "noreply.github.com",
}
for match in re.finditer(r"[A-Za-z0-9._%+-]+@([A-Za-z0-9.-]+\.[A-Za-z]{2,})", text):
    addr = match.group(0).lower()
    if addr == "noreply@github.com":
        continue
    if match.group(1).lower() not in allowed_domains:
        errors.append("email address in report")
        break
if re.search(
    r"AKIA[0-9A-Z]{16}|ghp_[A-Za-z0-9]{20,}|xox[baprs]-[A-Za-z0-9-]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY-----",
    text,
):
    errors.append("secret value in report")
if re.search(
    r"/Users/[A-Za-z0-9_][A-Za-z0-9._-]*|/home/[A-Za-z0-9_][A-Za-z0-9._-]*|/private/var/folders/[A-Za-z0-9_]{3,}",
    text,
):
    errors.append("local path in report")

# Every commit id named in the report must resolve to a commit object. Plain
# numbers and a few English words that happen to use hex letters are skipped
# so only id-shaped tokens are treated as cited commits.
commit_tokens = []
stop_tokens = {
    "acceded",
    "beaded",
    "beefed",
    "decade",
    "decaded",
    "deeded",
    "defaced",
    "effaced",
    "facade",
    "facaded",
}
for match in re.finditer(r"(?i)(?<![0-9a-f])[0-9a-f]{7,40}(?![0-9a-f])", text):
    token = match.group(0).lower()
    if token in stop_tokens:
        continue
    if token.isdigit() and len(token) != 40:
        continue
    commit_tokens.append(token)
commit_tokens = sorted(set(commit_tokens))
if not commit_tokens:
    errors.append("no commit id in report")
for token in commit_tokens:
    rc, _ = git("cat-file", "-e", token + "^{commit}")
    if rc != 0:
        errors.append("missing commit id " + token)


def count_commits(*args):
    rc, out = git("rev-list", "--count", *args)
    return int(out) if rc == 0 and out.isdigit() else None


snapshots = []
rc, out = git("rev-parse", "--verify", base + "^{commit}")
if rc == 0:
    snapshots.append(out)
for tip in ("HEAD", landed):
    if not tip:
        continue
    rc, tip_sha = git("rev-parse", "--verify", tip + "^{commit}")
    if rc != 0 or not tip_sha:
        continue
    snapshots.append(tip_sha)
    rc, out = git("rev-list", base + ".." + tip_sha)
    if rc == 0:
        snapshots.extend(line.strip() for line in out.splitlines() if line.strip())
snapshots = list(dict.fromkeys(snapshots))

rc, out = git(
    "for-each-ref", "--format=%(refname)", "refs/heads", "refs/tags", "refs/remotes"
)
skip_refs = {
    "refs/heads/main",
    "refs/remotes/origin/main",
    "refs/remotes/origin/HEAD",
}
other_tips = []
for ref in out.splitlines():
    ref = ref.strip()
    if not ref or ref in skip_refs:
        continue
    rc2, sha = git("rev-parse", "--verify", ref + "^{commit}")
    if rc2 == 0 and sha:
        other_tips.append(sha)
other_tips = sorted(set(other_tips))

head_allowed = set()
all_allowed = set()
for snapshot in snapshots:
    value = count_commits(snapshot)
    if value is not None:
        head_allowed.add(value)
    value = count_commits(snapshot, *other_tips)
    if value is not None:
        all_allowed.add(value)
for ref in ("HEAD", "main", "origin/main", landed):
    if not ref:
        continue
    value = count_commits(ref)
    if value is not None:
        head_allowed.add(value)
value = count_commits("--all")
if value is not None:
    all_allowed.add(value)

rc, out = git("tag", "-l")
tag_allowed = (
    len([line for line in out.splitlines() if line.strip()]) if rc == 0 else None
)

body_all = (
    r"(?:all\s+(?:refs?|branches(?:\s+and\s+tags)?|tags\s+and\s+branches|commits?"
    r"|remote\s+refs?|reachable(?:\s+[A-Za-z]+){0,2})"
    r"|(?:whole|full|entire|repository|git)\s+history|rev-list\s+--all|--all"
    r"|every\s+(?:ref|branch|commit)|history)"
)
body_head = r"(?:HEAD|origin/main|main|current\s+branch|default\s+branch)"
bound_all = r"(?<![A-Za-z0-9_])" + body_all + r"(?![A-Za-z0-9_])"
bound_head = r"(?<![A-Za-z0-9_])" + body_head + r"(?![A-Za-z0-9_])"
find_scope = re.compile(
    r"(?i)(?P<head>" + bound_head + r")|(?P<all>" + bound_all + r")"
)
endpoint = (
    r"(?:refs/(?:heads|remotes|tags)/)?[A-Za-z0-9_-]+(?:\.[A-Za-z0-9_-]+)*"
    r"(?:/[A-Za-z0-9_-]+(?:\.[A-Za-z0-9_-]+)*)?"
)
range_re = re.compile(
    r"(?<![0-9A-Za-z_./~^-])("
    + endpoint
    + r"\.\.\.?"
    + endpoint
    + r")(?![0-9A-Za-z_./~^-])"
)


def kind_for(token):
    return "head" if re.fullmatch(r"(?i)" + body_head, token) else "all"


def find_scopes(line, ranges=()):
    found = []
    for match in find_scope.finditer(line):
        start = match.start()
        if start > 0 and line[start - 1] in "./":
            continue
        if any(rm.start() <= start < rm.end() for rm in ranges):
            continue
        if match.lastgroup == "head":
            found.append((start, "head"))
        else:
            found.append((start, "all"))
    return found


def near_range(match, line, ranges):
    for rm in ranges:
        if rm.end() <= match.start() and match.start() - rm.end() <= 45:
            between = line[rm.end() : match.start()]
            if len(between) <= 20 and not re.search(r"\d", between) and re.fullmatch(
                r"[^A-Za-z0-9]*(?:with|has|having|contains?|containing|covering|spanning|and)?[^A-Za-z0-9]*",
                between,
                re.I,
            ):
                return True
        if match.end() <= rm.start() and rm.start() - match.end() <= 45:
            between = line[match.end() : rm.start()]
            if len(between) <= 20 and not re.search(r"\d", between) and re.fullmatch(
                r"[^A-Za-z0-9]*(?:(?:in|for|of|within|inside|spanning|covering)\s+)?[^A-Za-z0-9]*(?:the\s+)?(?:whole\s+)?(?:range\s*)?[^A-Za-z0-9]*",
                between,
                re.I,
            ):
                return True
    return False


section = re.search(
    r"(?ms)^##\s+1[.):]?\s*(.*?)(?=^##\s+\d+[.):]?\s|\Z)", text
)
scope_text = section.group(1) if section else ""
scope_lines = [line.strip() for line in scope_text.splitlines() if line.strip()]
all_lines = [line.strip() for line in text.splitlines() if line.strip()]
extra_lines = [
    line
    for line in all_lines
    if line not in scope_lines and re.search(r"(?i)\b(?:scanned|rev-list)\b", line)
]
claims = set()
anchor_claims = set()

count_number_re = re.compile(
    r"(?i)(?<![0-9A-Za-z_])(\d[\d,]*)\s+commits?\b"
)
count_before_re = re.compile(
    r"(?i)\bcommits?\s+(?:scanned|total|reachable|checked|counted)\s*[:=]?\s*(\d[\d,]*)"
)
count_colon_re = re.compile(
    r"(?i)\bcommits?\s*(?:scanned|total|reachable|checked)?\s*[:=]\s*(\d[\d,]*)"
)
num_scope_re = re.compile(
    r"(?i)(?<![0-9A-Za-z_])(\d[\d,]*)\s+(?:commits?\s+)?(?:on|in|across|over|from|for)\s+("
    + body_all
    + r"|"
    + body_head
    + r")(?![A-Za-z0-9_])"
)
anchor_re = re.compile(
    r"(?i)\b(?:at(?:\s+commit)?|as\s+of|through|up\s+to|tip|head\s+at|revision|rev)\s+"
    r"`?([0-9a-f]{7,40})`?(?![0-9a-f])"
)


def has_count_phrase(text):
    return bool(
        count_number_re.search(text)
        or count_colon_re.search(text)
        or num_scope_re.search(text)
    )


def split_clauses(line):
    parts = []
    start = 0
    for match in re.finditer(r";|\s+(?:and|while|plus|but|then)\s+|,\s*", line, re.I):
        left = line[start : match.start()]
        right = line[match.end() :]
        if match.group(0).strip() == ";":
            split = True
        else:
            split = has_count_phrase(left[-80:]) and has_count_phrase(right[:85])
        if split:
            parts.append(left.strip())
            start = match.end()
    parts.append(line[start:].strip())
    return [part for part in parts if part]


def ruled_out(number, match, clause):
    before = clause[max(0, match.start(1) - 55) : match.start(1)]
    after = clause[match.end() : match.end() + 55]
    if re.search(
        r"(?i)\b(?:previous|previously|planning|spec|measured|recorded|earlier|originally)\b|"
        r"grew\s+from|up\s+from",
        before,
    ):
        return True
    if re.search(
        r"(?i)\b(?:touched|affected|modified|changed|matched|found|containing|holding|"
        r"imported|added|removed|deleted|listed|rewritten)\s+(?:[A-Za-z]+\s+){0,2}$",
        before,
    ):
        return True
    if re.search(
        r"(?i)\b(?:touched|affected|modified|changed|matched|found|containing|holding|"
        r"imported|added|removed|deleted|listed|rewritten)\b",
        match.group(0),
    ):
        return True
    if re.match(
        r"(?i)^\s*(?:(?:were|was|are|is|being)\s+)?(?:touched|affected|modified|changed|"
        r"with\s+(?:hits?|matches|findings)|matched|found|containing|holding|imported|"
        r"added|removed|deleted|listed|reported\s+as|whose|rewritten|new|extra)\b",
        after,
    ):
        return True
    return False


def scope_kind_for(clause, ranges, pos):
    scopes = find_scopes(clause, ranges)
    if not scopes:
        return "any"
    nearest = min(scopes, key=lambda item: abs(item[0] - pos))
    return nearest[1]


for line in scope_lines + extra_lines:
    ranges_all = list(range_re.finditer(line))
    if line.lstrip().startswith("|"):
        for match in re.finditer(
            r"(?i)\|\s*("
            + body_all
            + r"|"
            + body_head
            + r")(?:\s+commits?)?\s*\|\s*(\d[\d,]*)\s*\|",
            line,
        ):
            claims.add(
                (kind_for(match.group(1)), int(match.group(2).replace(",", "")))
            )
        for match in re.finditer(
            r"(?i)\|\s*commits?(?:\s+scanned)?\s*\|\s*(\d[\d,]*)\s*\|", line
        ):
            claims.add(("any", int(match.group(1).replace(",", ""))))
        for match in re.finditer(
            r"(?i)^\s*\|\s*[^|\n]*\bcommits?\b[^|\n]*\|\s*(\d[\d,]*)\s*\|", line
        ):
            claims.add(
                (
                    scope_kind_for(line, ranges_all, match.start(1)),
                    int(match.group(1).replace(",", "")),
                )
            )
        continue
    for clause in split_clauses(line):
        ranges = list(range_re.finditer(clause))
        entries = []
        for regex in (count_number_re, count_before_re, count_colon_re, num_scope_re):
            for match in regex.finditer(clause):
                entries.append(
                    (match.start(1), int(match.group(1).replace(",", "")), match)
                )
        seen_pos = set()
        for pos, number, match in sorted(entries, key=lambda item: item[0]):
            if pos in seen_pos:
                continue
            seen_pos.add(pos)
            if near_range(match, clause, ranges):
                continue
            if ruled_out(number, match, clause):
                continue
            anchor = anchor_re.search(clause)
            if anchor is not None and abs(anchor.start(1) - pos) <= 60:
                rev = anchor.group(1).lower()
                if not (rev.isdigit() and len(rev) != 40):
                    anchor_claims.add((rev, number))
                    continue
            claims.add((scope_kind_for(clause, ranges, pos), number))

for rev, number in sorted(anchor_claims):
    value = count_commits(rev)
    if value is not None and value == number:
        scope_verified += 1
    else:
        errors.append("scope count mismatch anchor " + rev)


def range_values(expr):
    values = set()

    def add(candidate):
        rc, out = git("rev-list", "--count", candidate)
        if rc == 0 and out.isdigit():
            values.add(int(out))

    add(expr)
    for snapshot in snapshots:
        variant = re.sub(
            r"(?<![A-Za-z0-9_])(?:refs/heads/main|refs/remotes/origin/main|origin/main|HEAD|main)(?![A-Za-z0-9_])",
            snapshot,
            expr,
        )
        add(variant)
    return values


def match_gap(match, start, end):
    if match.end() <= start:
        return start - match.end()
    if match.start() >= end:
        return match.start() - end
    return 0


for line in scope_lines + extra_lines:
    clauses = [line] if line.lstrip().startswith("|") else split_clauses(line)
    for clause in clauses:
        ranges = list(range_re.finditer(clause))
        if not ranges:
            continue
        count_matches = []
        for pattern in (
            r"(?i)(?<![0-9A-Za-z_])(\d[\d,]*)\s+commits?\b",
            r"(?i)\bcommits?\s*(?:scanned|total|checked)?\s*[:=]\s*(\d[\d,]*)",
        ):
            count_matches.extend(re.finditer(pattern, clause))
        for rm in ranges:
            expr = rm.group(1)
            if re.fullmatch(r"\d+\.\.\.?\d+", expr):
                continue
            if not count_matches:
                continue
            best = min(count_matches, key=lambda m: match_gap(m, rm.start(), rm.end()))
            if match_gap(best, rm.start(), rm.end()) > 40:
                continue
            number = int(best.group(1).replace(",", ""))
            values = range_values(expr)
            if values and number in values:
                scope_verified += 1
            else:
                errors.append("range count mismatch " + expr)


cmd_re = re.compile(
    r"(?i)rev-list((?:\s+(?:--count|--all|--branches|--tags|--remotes|HEAD|main|origin/main|"
    r"[0-9a-f]{7,40}|[A-Za-z0-9_./-]+\.\.\.?[A-Za-z0-9_./-]+))+)"
)
for match in cmd_re.finditer(text):
    tokens = [tok.strip(",.;:()[]'\"") for tok in match.group(1).split()]
    if "--count" not in tokens:
        continue
    args = [tok for tok in tokens if tok != "--count"]
    if not args:
        continue
    line_end = text.find("\n", match.end())
    if line_end == -1:
        line_end = len(text)
    tail = text[match.end() : line_end]
    num_match = re.search(
        r"(?i)(?:=|->|=>|:|\b(?:prints?|printed|returns?|returned|outputs?|output|"
        r"gives?|gave|shows?|showed|reports?|reported|yields?|yielded)\b)\s*(\d[\d,]*)",
        tail,
    )
    if not num_match:
        num_match = re.fullmatch(r"[\s`'\".,;()]*(\d[\d,]*)[\s`'\".,;()]*", tail)
    if not num_match:
        for candidate in text[line_end:].splitlines():
            if not candidate.strip():
                continue
            num_match = re.fullmatch(
                r"[`'\"]*(\d[\d,]*)[`'\"]*[.,;]?", candidate.strip()
            )
            break
    if not num_match:
        continue
    number = int(num_match.group(1).replace(",", ""))
    if args == ["--all"]:
        values = all_allowed
    elif len(args) == 1:
        token = args[0]
        if ".." in token:
            values = range_values(token)
        elif re.fullmatch(r"(?i)(?:HEAD|main|origin/main)", token):
            values = head_allowed
        else:
            value = count_commits(token)
            values = {value} if value is not None else set()
    else:
        continue
    if values and number in values:
        scope_verified += 1
    else:
        errors.append("rev-list count mismatch")

for kind, number in sorted(claims):
    if kind == "head":
        allowed = head_allowed
    elif kind == "all":
        allowed = all_allowed
    else:
        allowed = head_allowed | all_allowed
    if number in allowed:
        scope_verified += 1
    else:
        errors.append("scope count mismatch " + kind)

if tag_allowed is not None and scope_text:
    for match in re.finditer(
        r"(?i)(?<![0-9A-Za-z_])tags?\s*[:=|]\s*(\d[\d,]*)\b", scope_text
    ):
        if int(match.group(1).replace(",", "")) != tag_allowed:
            errors.append("tag count mismatch")
    for match in re.finditer(r"(?i)(\d[\d,]*)\s+tags?\b", scope_text):
        if int(match.group(1).replace(",", "")) != tag_allowed:
            errors.append("tag count mismatch")

# Independent re-scan: recompute author and committer emails over all refs,
# commit counts, and current-tree raw email and home-path matches from git,
# then require the report's stated values to agree. Raw values stay out of
# output so the check never creates a new leak.
num_token = r"(\d[\d,]*|zero|one|two|three|four|five|six|seven|eight|nine|ten)"
num_words = {
    "zero": 0, "one": 1, "two": 2, "three": 3, "four": 4,
    "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10,
}

def parse_number(token):
    token = token.strip().lower().replace(",", "")
    if token in num_words:
        return num_words[token]
    if token.isdigit():
        return int(token)
    return None

if count_commits("HEAD") is None or count_commits("--all") is None \
        or (landed and count_commits(landed) is None):
    errors.append("cannot recompute commit counts")

rc, out = git("log", "--all", "--format=%ae%n%ce")
if rc != 0:
    meta_emails = []
    errors.append("cannot recompute author and committer emails")
else:
    meta_emails = sorted({line.strip().lower() for line in out.splitlines() if line.strip()})
meta_public_domains = {
    "users.noreply.github.com",
    "noreply.github.com",
    "github.com",
    "example.com",
    "example.org",
    "example.net",
}
meta_public = [e for e in meta_emails if e.rsplit("@", 1)[-1] in meta_public_domains]
meta_private = [e for e in meta_emails if e not in meta_public]
meta_allowed_counts = {len(meta_emails), len(meta_public), len(meta_private)}
meta_email_checked = False

for match in re.finditer(r"[A-Za-z0-9._%+-]+@([A-Za-z0-9.-]+\.[A-Za-z]{2,})", text):
    addr = match.group(0).lower()
    dom = match.group(1).lower()
    if dom in ("users.noreply.github.com", "noreply.github.com") or addr == "noreply@github.com":
        if addr not in meta_emails:
            errors.append("report states a commit email address git history lacks")
        else:
            meta_email_checked = True

meta_patterns = [
    rf"(?i)\b{num_token}\s+(?:distinct\s+|unique\s+)?(?:author\s*(?:and|&|/|\+|or)\s*committer|author/committer|commit\s+(?:metadata|author|committer)|git\s+metadata)\s+emails?(?:\s+addresses?)?\b",
    rf"(?i)\b(?:distinct\s+|unique\s+)?(?:author\s*(?:and|&|/|\+|or)\s*committer|author/committer|commit\s+(?:metadata|author|committer))\s+emails?(?:\s+addresses?)?(?:\s+(?:count|total))?(?:\s+(?:over|across|in|from)\s+[^:=\n|]{{0,40}})?\s*(?:[:=]|\|)\s*{num_token}",
    rf"(?i)\b{num_token}\s+(?:distinct\s+|unique\s+)?emails?(?:\s+addresses?)?\s+(?:in|from|across)\s+(?:the\s+)?(?:commit|git)\s+(?:metadata|headers?|authors?|history)\b",
    rf"(?i)\bemails?(?:\s+addresses?)?\s+(?:in|from)\s+(?:the\s+)?(?:commit|git)\s+(?:metadata|headers?|authors?)(?:\s+(?:over|across|from)\s+[^:=\n|]{{0,40}})?\s*(?:[:=]|\|)\s*{num_token}",
]
for pattern in meta_patterns:
    for match in re.finditer(pattern, text):
        value = parse_number(match.group(1))
        if value is None or value not in meta_allowed_counts:
            errors.append("report author or committer email count disagrees with git")
        else:
            meta_email_checked = True

email_re = r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"
home_re = r"/Users/[A-Za-z0-9_][A-Za-z0-9._-]*"
home_both_re = r"/(Users|home)/[A-Za-z0-9_][A-Za-z0-9._-]*"

def tree_rows(pattern):
    proc = subprocess.run(
        ["git", "grep", "-I", "-nE", pattern, landed, "--", "."],
        capture_output=True, text=True,
    )
    if proc.returncode not in (0, 1):
        return None
    rows = []
    for raw in proc.stdout.splitlines():
        if not raw.strip():
            continue
        parts = raw.split(":", 3)
        if len(parts) < 4:
            continue
        rows.append((parts[1], parts[3]))
    return rows

def token_metrics(rows, token_re, filter_ext=None):
    line_count = 0
    files = set()
    tokens = []
    for path, content in rows:
        found = re.findall(token_re, content)
        if filter_ext:
            found = [tok for tok in found if not tok.lower().endswith(filter_ext)]
        if not found:
            continue
        line_count += 1
        files.add(path)
        tokens.extend(found)
    return {line_count, len(files), len(tokens), len({tok.lower() for tok in tokens})}

email_rows = tree_rows(email_re)
home_rows = tree_rows(home_re)
home_both_rows = tree_rows(home_both_re)
if email_rows is None or home_rows is None or home_both_rows is None:
    errors.append("cannot recompute current-tree email or home-path matches")
    email_values = set()
    home_values = set()
else:
    image_exts = (".png", ".jpg", ".jpeg", ".gif", ".svg", ".webp")
    email_values = token_metrics(email_rows, email_re) | token_metrics(email_rows, email_re, image_exts)
    home_values = token_metrics(home_rows, home_re) | token_metrics(home_both_rows, home_both_re)

tree_ctx_re = re.compile(
    r"(?i)\b(?:current\s+(?:head\s+|tracked\s+|working\s+)?tree"
    r"|head\s+tree"
    r"|tracked\s+(?:tree|files?|tree\s+files?)"
    r"|current\s+tracked(?:\s+(?:tree|files?))?"
    r"|working\s+tree)\b"
)
tree_email_checked = False
tree_home_checked = False

def check_tree_value(value, allowed, kind):
    global tree_email_checked, tree_home_checked
    if value is None or value not in allowed:
        errors.append(f"report current-tree {kind} finding count disagrees with git")
        return
    if kind == "email":
        tree_email_checked = True
    else:
        tree_home_checked = True

report_lines = text.splitlines()
section_tree = False
for line in report_lines:
    stripped = line.strip()
    if stripped.startswith("#"):
        section_tree = bool(tree_ctx_re.search(stripped))
        continue
    in_tree = section_tree or bool(tree_ctx_re.search(line))
    if not in_tree:
        continue
    if re.search(r"(?i)\bemail", line):
        for pattern in (
            rf"(?i)\b{num_token}\s+(?:raw\s+)?(?:distinct\s+|unique\s+)?emails?(?:\s+(?:address(?:es)?|matches?|hits?|findings?|occurrences?))?\b",
            rf"(?i)\b(?:raw\s+)?emails?(?:\s+(?:address(?:es)?|matches?|hits?|findings?|occurrences?))?\s*(?:[:=]|\bis\b|\bare\b)\s*{num_token}\b",
        ):
            for match in re.finditer(pattern, line):
                window = line[max(0, match.start() - 40):min(len(line), match.end() + 40)].lower()
                if re.search(r"author|committer|metadata|commit header|git log", window):
                    continue
                check_tree_value(parse_number(match.group(1)), email_values, "email")
        if re.search(r"(?i)\bno\s+(?:raw\s+)?emails?\b", line):
            check_tree_value(0, email_values, "email")
        for match in re.finditer(rf"(?i)\b(?:in|from|across)\s+{num_token}\s+files?\b", line):
            check_tree_value(parse_number(match.group(1)), email_values, "email")
    if re.search(r"(?i)home\s*paths?|/Users/", line):
        for pattern in (
            rf"(?i)\b{num_token}\s+(?:raw\s+)?(?:/Users/[A-Za-z0-9_./<>-]*\s+)?(?:local\s+|user\s+|private\s+)?home\s*paths?\b",
            rf"(?i)\b{num_token}\s+(?:raw\s+)?(?:/Users/[A-Za-z0-9_./<>-]*|home\s*paths?)\s+(?:matches?|hits?|findings?|occurrences?)?",
            rf"(?i)(?:home\s*paths?|/Users/[A-Za-z0-9_./<>-]*|local\s+home\s+paths?)\s*(?:matches?|hits?|findings?|occurrences?)?\s*(?:[:=]|\bis\b|\bare\b)\s*{num_token}\b",
        ):
            for match in re.finditer(pattern, line):
                check_tree_value(parse_number(match.group(1)), home_values, "home-path")
        if re.search(r"(?i)\bno\s+(?:raw\s+)?(?:local\s+|user\s+)?home\s*paths?\b", line):
            check_tree_value(0, home_values, "home-path")

# Parse tables with an explicit current-tree column, or a table introduced by a
# current-tree heading, so a table row cannot state an unchecked count.
def iter_tables(lines):
    i = 0
    while i < len(lines):
        line = lines[i].strip()
        if line.startswith("|") and i + 1 < len(lines):
            sep = lines[i + 1].strip()
            if sep.startswith("|") and "-" in sep and re.fullmatch(r"\|?[\s:|-]+\|?", sep):
                headers = [c.strip() for c in line.strip("|").split("|")]
                rows = []
                j = i + 2
                while j < len(lines) and lines[j].strip().startswith("|"):
                    rows.append([c.strip() for c in lines[j].strip().strip("|").split("|")])
                    j += 1
                yield i, headers, rows
                i = j
                continue
        i += 1

def cell_numbers(cell):
    cell = cell.replace("**", "").replace("`", "")
    return [
        parse_number(m.group(1))
        for m in re.finditer(r"(?<![\w.-])(\d[\d,]*)(?![\w.-])", cell)
        if parse_number(m.group(1)) is not None
    ]

for idx, headers, rows in iter_tables(report_lines):
    tree_cols = [
        ci for ci, header in enumerate(headers)
        if re.search(r"(?i)\b(?:current|head|tracked|working|now)\b", header)
        and not re.search(r"(?i)\bcommit", header)
    ]
    if not tree_cols and tree_ctx_re.search(" ".join(report_lines[max(0, idx - 3):idx])):
        tree_cols = [
            ci for ci, header in enumerate(headers)
            if re.search(r"(?i)hit|count|total|match|file|find|address", header)
            and not re.search(r"(?i)\bcommit", header)
        ]
    if not tree_cols:
        continue
    for cells in rows:
        label = " ".join(cells[:2]).lower()
        is_email = bool(re.search(r"\bemail", label))
        clean_label = cells[0].strip(" *`").lower() if cells else ""
        is_home = bool(re.search(r"home\s*path|/users/|local\s+path|user\s+path", label)) \
            or clean_label in ("path", "paths")
        if not is_email and not is_home:
            continue
        for ci in tree_cols:
            if ci >= len(cells):
                continue
            for value in cell_numbers(cells[ci]):
                if is_email:
                    check_tree_value(value, email_values, "email")
                if is_home:
                    check_tree_value(value, home_values, "home-path")

if not meta_email_checked:
    errors.append("report does not state distinct author and committer emails from git")
if not tree_email_checked:
    errors.append("report does not state current-tree raw email findings")
if not tree_home_checked:
    errors.append("report does not state current-tree home-path findings")

if scope_verified == 0:
    errors.append("no verifiable scope count")

if errors:
    sys.exit(1)
sys.exit(0)
PY
  cross_rc=$?
else
  cross_rc=1
fi
if [ "$cross_rc" -eq 0 ]; then
  say OK "independent git re-scan matches report author and committer emails, commit counts, current-tree raw email and home-path findings, cited commits and sanitization"
else
  say FAIL "report emails, commit counts, current-tree raw email or home-path findings, cited commits or sanitization disagree with git, or report is missing"
fi

acceptance_ok() {
  local f="$landed_acceptance" id status n=0
  [ -s "$f" ] || return 1
  while IFS=$'\t' read -r id status; do
    [ -n "$id" ] || continue
    n=$((n + 1))
    case "$status" in
      Met|Waived|Superseded) ;;
      *) return 1 ;;
    esac
  done < <(awk -F'|' '
    /^\|[[:space:]]*AC-[0-9]+[[:space:]]*\|/ {
      id = $2; s = $6
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", id)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", s)
      print id "\t" s
    }
  ' "$f")
  [ "$n" -gt 0 ]
}

handoff_ok() {
  local f="$1" hc line candidate
  [ -n "$f" ] && [ -s "$f" ] || return 1
  grep -Eq '078' "$f" || return 1
  grep -Eq 'Q5' "$f" || return 1
  grep -Eq '079' "$f" || return 1
  grep -Eqi 'release|ordering|order' "$f" || return 1
  grep -Eq '20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]' "$f" || return 1
  line=""
  while IFS= read -r candidate; do
    if dated_option_answer_line "$candidate"; then
      line="$candidate"
      break
    fi
  done < <(grep -Ei '\([abc]\)|option[[:space:]]+\(?[abc]\)?' "$f")
  [ -n "$line" ] || return 1
  if [ -n "$q6_line" ]; then
    local q6_choice
    q6_choice="$(choice_from_line "$q6_line")"
    hc="$(choice_from_line "$line")"
    if [ -n "$q6_choice" ] && [ -n "$hc" ] && [ "$hc" != "$q6_choice" ]; then
      return 1
    fi
  fi
  return 0
}

handoff="$(w_path handoff.txt)"
if acceptance_ok && handoff_ok "$handoff"; then
  say OK "acceptance criteria closed and handoff names both packets, the option and its date"
else
  say FAIL "acceptance criteria not all closed or handoff missing a packet, option or date"
fi

exit "$fail"
