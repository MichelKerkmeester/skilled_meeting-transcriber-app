#!/usr/bin/env bash
# Outcome check for the public history privacy scan, adapted to the fresh
# public history. The history this packet originally scanned is gone from
# every ref, so the check no longer looks for a landing commit on a remote
# and never reads origin/main. It proves what still matters on the fresh
# history: the pre-restart commits stay unreachable from every ref, the
# history root is the restart root, the commit header addresses stay public
# forms, the tracked tree at the checked ref carries no private term beyond
# the recorded and triaged findings, this packet's own files carry none at
# all, no blocklist or raw hit file lives in the repository, and the
# acceptance rows are closed. The blocklist is rebuilt at run time from the
# installed CLI into a temporary folder outside the repository and is never
# written to a tracked file. Findings are compared with subset semantics:
# a recomputed finding must be recorded and may not grow, so later cleaning
# passes and a new private term fails. Running with --record prints the
# machine record lines for the scanned tree instead of checking them, and
# takes the old commit ids to record as unreachable as arguments.
set -uo pipefail
export LC_ALL=C

root="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "FAIL not inside a git repository"
  exit 1
}
cd "$root" || exit 1

pkt="specs/system/010-app-fork-improvements/080-public-history-privacy-scan"
record_file="$pkt/fresh-tree-scan.md"
scan_ref="${SCAN_REF:-HEAD}"
mode="check"
unreachable_args=()
while [ $# -gt 0 ]; do
  case "$1" in
    --record) mode="record" ;;
    *) unreachable_args+=("$1") ;;
  esac
  shift
done

fail=0
say() {
  echo "$1 $2"
  [ "$1" = "FAIL" ] && fail=1
}

tmp="$(mktemp -d "${TMPDIR:-/tmp}/privacy-scan-check.XXXXXX" 2>/dev/null)" || {
  echo "FAIL cannot create a temporary directory"
  exit 1
}
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/tree"

# An address whose domain is a reserved fixture form, a public GitHub form
# or an image asset suffix such as the retina copy marker is not a private
# address. Everything else counts as a finding worth triage.
email_re='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
fixture_domain_re='^example\.(com|org|net)$|\.(test|invalid|example)$|^github\.com$|\.github\.com$|\.(png|jpe?g|gif|svg|webp|icns)$'
home_re='/Users/[A-Za-z0-9_][A-Za-z0-9._-]*|/home/[A-Za-z0-9_][A-Za-z0-9._-]*|/private/var/folders/[A-Za-z0-9_]{3,}'
secret_re='AKIA[0-9A-Z]{16}|ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|xox[baprs]-[A-Za-z0-9-]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|sk-[A-Za-z0-9]{20,}'

cli=""
for c in "/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli" "/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli"; do
  [ -x "$c" ] && cli="$c" && break
done

build_blocklist() {
  [ -n "$cli" ] || return 1
  python3 - "$cli" "$tmp/terms_all.txt" <<'PY'
import json, subprocess, sys
cli, out = sys.argv[1], sys.argv[2]
terms = set()
for args, field in ((['speakers', 'people'], 'displayName'), (['meetings', 'list'], 'title')):
    proc = subprocess.run([cli, *args], capture_output=True, text=True)
    if proc.returncode != 0:
        continue
    try:
        data = json.loads(proc.stdout).get('data', [])
    except Exception:
        continue
    for row in data:
        value = row.get(field)
        if isinstance(value, str):
            value = value.strip()
            if len(value) >= 3:
                terms.add(value)
with open(out, 'w') as fh:
    fh.write('\n'.join(sorted(terms)) + ('\n' if terms else ''))
PY
  chmod 600 "$tmp/terms_all.txt" 2>/dev/null
  grep -v '[[:space:]]' "$tmp/terms_all.txt" > "$tmp/terms_single.txt" 2>/dev/null || true
  grep '[[:space:]]' "$tmp/terms_all.txt" > "$tmp/terms_multi.txt" 2>/dev/null || true
  chmod 600 "$tmp/terms_single.txt" "$tmp/terms_multi.txt" 2>/dev/null
  return 0
}

# Re-derives the colleague first names the 2026-12-16 scan took from the
# lines the unreachable pre-restart commit removed and counts whole-word
# matches per file. The names stay in temporary files, only paths and counts
# are printed. A fresh clone without the unreachable object skips this leg.
compute_colleague_findings() {
  local tree="$1" old="aa878097fead6d77c0db4e9cabd1ef8dae6c6e91"
  git cat-file -e "$old^{commit}" 2>/dev/null || return 0
  git show --format= --unified=0 "$old" > "$tmp/colleague.diff" 2>/dev/null || return 0
  chmod 600 "$tmp/colleague.diff" 2>/dev/null
  python3 - "$tmp/colleague.diff" "$tree" <<'PY'
import os, re, sys
diff = open(sys.argv[1], encoding='utf-8', errors='ignore').read().splitlines()
tree = sys.argv[2]
removed = [l[1:] for l in diff if l.startswith('-') and not l.startswith('---')]
added = [l[1:] for l in diff if l.startswith('+') and not l.startswith('+++')]
added_words = set(w.lower() for l in added for w in re.findall(r"[A-Za-z][A-Za-z'’-]+", l))
names = set()
for line in removed:
    for m in re.finditer(r"\b([A-Z][a-z]{2,})\b(?!-)", line):
        w = m.group(1).lower()
        if w not in added_words:
            names.add(w)
if not names:
    sys.exit(0)
findings = []
for dp, dn, fn in os.walk(tree):
    for f in sorted(fn):
        p = os.path.join(dp, f)
        try:
            b = open(p, 'rb').read()
        except OSError:
            continue
        txt = b.decode('utf-8', 'ignore')
        total = 0
        for w in names:
            total += len(re.findall(r'(?<![A-Za-z])' + re.escape(w) + r'(?![A-Za-z])', txt, re.IGNORECASE))
        if total:
            findings.append((os.path.relpath(p, tree), total))
for rel, total in sorted(findings):
    print('FINDING colleague %s %d' % (rel, total))
PY
}

# Prints one FINDING line per file and class with its match count, then the
# tree wide totals. Only counts and repository relative paths are printed,
# never a matched value.
compute_findings() {
  local tree="$1" f rel n multi gl
  grep -raEl "$email_re" "$tree" 2>/dev/null | while IFS= read -r f; do
    rel="${f#"$tree"/}"
    n="$(grep -aEoh "$email_re" "$f" 2>/dev/null | tr 'A-Z' 'a-z' | sed -E 's/.*@//' | grep -Ev "$fixture_domain_re" | wc -l | tr -d ' ')"
    [ "$n" -gt 0 ] 2>/dev/null && echo "FINDING mailreview $rel $n"
  done
  grep -raEl "$home_re" "$tree" 2>/dev/null | while IFS= read -r f; do
    rel="${f#"$tree"/}"
    n="$(grep -aEoh "$home_re" "$f" 2>/dev/null | wc -l | tr -d ' ')"
    [ "$n" -gt 0 ] 2>/dev/null && echo "FINDING home $rel $n"
  done
  grep -raEl "$secret_re" "$tree" 2>/dev/null | while IFS= read -r f; do
    rel="${f#"$tree"/}"
    n="$(grep -aEoh "$secret_re" "$f" 2>/dev/null | wc -l | tr -d ' ')"
    [ "$n" -gt 0 ] 2>/dev/null && echo "FINDING secret $rel $n"
  done
  if [ -s "$tmp/terms_single.txt" ]; then
    grep -raFl -f "$tmp/terms_single.txt" "$tree" 2>/dev/null | while IFS= read -r f; do
      rel="${f#"$tree"/}"
      n="$(grep -aFo -f "$tmp/terms_single.txt" "$f" 2>/dev/null | wc -l | tr -d ' ')"
      [ "$n" -gt 0 ] 2>/dev/null && echo "FINDING block $rel $n"
    done
  fi
  compute_colleague_findings "$tree"
  multi=0
  if [ -s "$tmp/terms_multi.txt" ]; then
    multi="$(grep -raFo -f "$tmp/terms_multi.txt" "$tree" 2>/dev/null | wc -l | tr -d ' ')"
  fi
  echo "MULTIWORD_TOTAL $multi"
  gl=-1
  if command -v gitleaks >/dev/null 2>&1; then
    gitleaks detect --source "$tree" --no-banner --exit-code 0 --report-format json --report-path "$tmp/gitleaks.json" >/dev/null 2>&1
    gl="$(python3 - "$tmp/gitleaks.json" <<'PY'
import json, sys
try:
    print(len(json.load(open(sys.argv[1]))))
except Exception:
    print(-1)
PY
)"
  fi
  echo "GITLEAKS_TOTAL $gl"
}

# Counts the commit header addresses of the checked history and how many of
# them sit outside the public forms. Addresses themselves are never printed.
history_email_scan() {
  local total nonfix
  total="$(git log --format='%ae%n%ce' HEAD 2>/dev/null | awk 'NF' | wc -l | tr -d ' ')"
  nonfix="$(git log --format='%ae%n%ce' HEAD 2>/dev/null | tr 'A-Z' 'a-z' | sed -E 's/.*@//' | grep -Ev "$fixture_domain_re" | awk 'NF' | wc -l | tr -d ' ')"
  echo "HISTORY_EMAIL_TOTAL $total"
  echo "HISTORY_EMAIL_NONFIXTURE $nonfix"
}

if [ "$mode" = "record" ]; then
  build_blocklist || {
    echo "FAIL cannot build the blocklist from the installed CLI"
    exit 1
  }
  git archive "$scan_ref" | tar -x -C "$tmp/tree" || {
    echo "FAIL cannot archive $scan_ref"
    exit 1
  }
  echo "SCAN-RECORD-BEGIN"
  echo "SCAN_TREE $(git rev-parse "$scan_ref^{tree}" 2>/dev/null)"
  echo "SCAN_REF_NAME $scan_ref"
  echo "TRACKED_FILES $(find "$tmp/tree" -type f | wc -l | tr -d ' ')"
  echo "TERMS_TOTAL $(wc -l < "$tmp/terms_all.txt" | tr -d ' ')"
  echo "TERMS_SINGLE $(wc -l < "$tmp/terms_single.txt" | tr -d ' ')"
  echo "TERMS_MULTI $(wc -l < "$tmp/terms_multi.txt" | tr -d ' ')"
  git rev-list --max-parents=0 HEAD 2>/dev/null | while IFS= read -r s; do
    echo "HISTORY_ROOT $s"
  done
  for s in ${unreachable_args+"${unreachable_args[@]}"}; do
    echo "UNREACHABLE $s"
  done
  history_email_scan
  compute_findings "$tmp/tree"
  echo "SCAN-RECORD-END"
  exit 0
fi

# The packet documents must exist at the checked ref.
docs="spec.md plan.md tasks.md checklist.md acceptance-criteria.md goal.md decision-record.md implementation-summary.md description.json graph-metadata.json fresh-tree-scan.md scripts/done-check.sh"
missing=""
for d in $docs; do
  git cat-file -e "$scan_ref:$pkt/$d" 2>/dev/null || missing="$missing $d"
done
if [ -z "$missing" ]; then
  say OK "all packet documents are present at $scan_ref"
else
  say FAIL "packet documents missing at $scan_ref:$missing"
fi

# The scan record is the single source for the recorded findings.
if git cat-file -e "$scan_ref:$record_file" 2>/dev/null; then
  git show "$scan_ref:$record_file" > "$tmp/record.md" 2>/dev/null
  awk '/^SCAN-RECORD-BEGIN$/{f=1;next} /^SCAN-RECORD-END$/{f=0} f' "$tmp/record.md" > "$tmp/record.txt"
  if grep -q '^HISTORY_ROOT ' "$tmp/record.txt" && grep -q '^MULTIWORD_TOTAL ' "$tmp/record.txt" && grep -q '^GITLEAKS_TOTAL ' "$tmp/record.txt"; then
    say OK "scan record present at $scan_ref with history root and totals"
  else
    say FAIL "scan record at $scan_ref lacks history root or totals"
  fi
else
  say FAIL "scan record $record_file is absent at $scan_ref"
  echo "RESULT: FAIL"
  exit 1
fi

# The fresh history proof: the root is the restart root and the pre-restart
# commits stay unreachable from every ref.
git rev-list --max-parents=0 HEAD 2>/dev/null | sort > "$tmp/roots_now.txt"
grep '^HISTORY_ROOT ' "$tmp/record.txt" | awk '{print $2}' | sort > "$tmp/roots_recorded.txt"
if [ -s "$tmp/roots_recorded.txt" ] && diff -q "$tmp/roots_now.txt" "$tmp/roots_recorded.txt" >/dev/null 2>&1; then
  say OK "history root matches the recorded restart root"
else
  say FAIL "history root differs from the recorded restart root"
fi
while IFS= read -r s; do
  [ -n "$s" ] || continue
  if git rev-list --all 2>/dev/null | grep -qx "$s"; then
    say FAIL "pre-restart commit ${s:0:7} is reachable from a ref"
  else
    say OK "pre-restart commit ${s:0:7} is unreachable from every ref"
  fi
done < <(grep '^UNREACHABLE ' "$tmp/record.txt" | awk '{print $2}')

# Recompute every class over an archive copy of the checked ref and compare
# with the recorded triage under subset semantics.
if ! build_blocklist; then
  say FAIL "cannot rebuild the blocklist from the installed CLI"
  echo "RESULT: FAIL"
  exit 1
fi
if ! git archive "$scan_ref" | tar -x -C "$tmp/tree"; then
  say FAIL "cannot archive $scan_ref"
  echo "RESULT: FAIL"
  exit 1
fi
compute_findings "$tmp/tree" > "$tmp/recomputed.txt"
history_email_scan > "$tmp/history_emails.txt"

cat > "$tmp/compare.py" <<'PY'
import sys

def load(path):
    findings = {}
    totals = {}
    for line in open(path):
        line = line.rstrip('\n')
        if line.startswith('FINDING '):
            parts = line.split(' ')
            findings[(parts[1], parts[2])] = int(parts[3])
        elif line.startswith('MULTIWORD_TOTAL '):
            totals['MULTIWORD_TOTAL'] = int(line.split()[1])
        elif line.startswith('GITLEAKS_TOTAL '):
            totals['GITLEAKS_TOTAL'] = int(line.split()[1])
        elif line.startswith('HISTORY_EMAIL_NONFIXTURE '):
            totals['HISTORY_EMAIL_NONFIXTURE'] = int(line.split()[1])
    return findings, totals

rec_f, rec_t = load(sys.argv[1])
new_f, new_t = load(sys.argv[2])
_, head_t = load(sys.argv[3])
problems = []
for key in sorted(new_f):
    cls, path = key
    n = new_f[key]
    if key not in rec_f:
        problems.append('NEW %s %s' % (cls, path))
    elif n > rec_f[key]:
        problems.append('GROWN %s %s %d > %d' % (cls, path, n, rec_f[key]))
for name in ('MULTIWORD_TOTAL', 'GITLEAKS_TOTAL'):
    if name in new_t and name in rec_t and new_t[name] > rec_t[name]:
        problems.append('GROWN %s %d > %d' % (name, new_t[name], rec_t[name]))
if new_t.get('GITLEAKS_TOTAL', -1) < 0:
    problems.append('GITLEAKS_MISSING')
if 'HISTORY_EMAIL_NONFIXTURE' in head_t and 'HISTORY_EMAIL_NONFIXTURE' in rec_t:
    if head_t['HISTORY_EMAIL_NONFIXTURE'] > rec_t['HISTORY_EMAIL_NONFIXTURE']:
        problems.append('GROWN HISTORY_EMAIL_NONFIXTURE %d > %d' % (head_t['HISTORY_EMAIL_NONFIXTURE'], rec_t['HISTORY_EMAIL_NONFIXTURE']))
for p in problems:
    print(p)
sys.exit(1 if problems else 0)
PY

if python3 "$tmp/compare.py" "$tmp/record.txt" "$tmp/recomputed.txt" "$tmp/history_emails.txt" > "$tmp/compare.txt"; then
  say OK "recomputed findings stay within the recorded triage"
else
  say FAIL "recomputed findings disagree with the recorded triage"
  sed 's/^/  /' "$tmp/compare.txt"
fi

# This packet's own files carry no finding in any class.
pk_hits="$(awk -v p="$pkt/" '$1=="FINDING" && index($3, p)==1 {print $2" "$3}' "$tmp/recomputed.txt")"
if [ -z "$pk_hits" ]; then
  say OK "no finding class touches this packet's own files"
else
  say FAIL "this packet's own files carry findings"
  echo "$pk_hits"
fi

# No blocklist or raw hit file lives in the repository.
suspect="$( { git ls-files; git ls-files --others --exclude-standard; } | grep -iE 'blocklist|raw.?hits?|terms\.txt|hit.?list' || true )"
if [ -z "$suspect" ]; then
  say OK "no blocklist or raw hit file in the repository"
else
  say FAIL "a blocklist or raw hit file is present in the repository"
  echo "$suspect"
fi

# Every acceptance row is closed and each waiver names a recorded ADR.
git show "$scan_ref:$pkt/acceptance-criteria.md" > "$tmp/ac.md" 2>/dev/null || : > "$tmp/ac.md"
git show "$scan_ref:$pkt/decision-record.md" > "$tmp/dr.md" 2>/dev/null || : > "$tmp/dr.md"
cat > "$tmp/ac_check.py" <<'PY'
import re, sys
lines = open(sys.argv[1]).read().splitlines()
dr = open(sys.argv[2]).read()
rows = [l for l in lines if re.match(r'^\| AC-\d+', l)]
problems = []
if not rows:
    problems.append('NO_AC_ROWS')
for l in rows:
    parts = [p.strip() for p in l.split('|')]
    acid = parts[1]
    status = parts[5] if len(parts) > 5 else ''
    waiver = parts[6] if len(parts) > 6 else ''
    if status not in ('Met', 'Waived', 'Superseded'):
        problems.append('%s has status %s' % (acid, status or 'empty'))
    elif status in ('Waived', 'Superseded'):
        m = re.search(r'ADR-\d+', waiver)
        if not m:
            problems.append('%s is %s without an ADR' % (acid, status))
        elif m.group(0) not in dr:
            problems.append('%s cites a missing %s' % (acid, m.group(0)))
for p in problems:
    print(p)
sys.exit(1 if problems else 0)
PY
if python3 "$tmp/ac_check.py" "$tmp/ac.md" "$tmp/dr.md" > "$tmp/ac_out.txt"; then
  say OK "every acceptance row is closed and each waiver names a recorded ADR"
else
  say FAIL "acceptance rows are not all closed or cite a missing ADR"
  sed 's/^/  /' "$tmp/ac_out.txt"
fi

# The working tree agrees with the checked ref on the packet paths.
if git diff --quiet "$scan_ref" -- "$pkt" 2>/dev/null && [ -z "$(git ls-files --others --exclude-standard -- "$pkt" 2>/dev/null)" ]; then
  say OK "working tree agrees with $scan_ref on the packet paths"
else
  say FAIL "working tree differs from $scan_ref on the packet paths or has untracked files there"
fi

if [ "$fail" -eq 0 ]; then
  echo "RESULT: PASS"
else
  echo "RESULT: FAIL"
fi
exit "$fail"
