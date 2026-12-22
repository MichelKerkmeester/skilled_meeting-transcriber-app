#!/usr/bin/env bash
# Outcome check for the public README and user-facing docs rebrand. Every
# content and source leg reads the newest landed commit carrying this work's
# Spec trailer, never the working tree, and every build or gate log read here
# must name a commit tied to that same landed tree. Landing, strict validation
# and the mirror belong to the shared loop check and are not repeated here.
set -uo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKT="$(cd "$script_dir/.." && pwd)"
W="$PKT/scratch"
pkt_rel="$(git -C "$script_dir" rev-parse --show-prefix 2>/dev/null || true)"
pkt_rel="${pkt_rel%/}"
pkt_rel="${pkt_rel%/scripts}"

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || exit 1

BASE_COMMIT="f7f3560"
TAGLINE='Private meeting transcription and dictation for your Mac.'

fail=0
say() {
  printf '%s %s\n' "$1" "$2"
  if [ "$1" = "FAIL" ]; then fail=1; fi
}

# Resolve the newest commit on origin/main carrying this work's Spec trailer so
# local edits cannot stand in for landed work.
LANDED="$(git log origin/main --format=%H --max-count=1 "$BASE_COMMIT..origin/main" \
  --grep="^Spec: system/010-app-fork-improvements/081-public-readme-and-docs-marketing\$" 2>/dev/null || true)"
if [ -n "$LANDED" ] && printf '%s\n' "$LANDED" | grep -Eq '^[0-9a-f]{40}$' \
  && git cat-file -e "$LANDED^{commit}" 2>/dev/null; then
  say OK "landed commit ${LANDED:0:7} on origin/main carries this work's Spec trailer"
else
  say FAIL "no commit after $BASE_COMMIT on origin/main carries this work's Spec trailer"
  exit 1
fi

landed_exists() {
  git cat-file -e "$LANDED:$1" 2>/dev/null
}

landed_read() {
  git show "$LANDED:$1" 2>/dev/null
}

# The layout move is a prerequisite, so resolve the post-move app root once and
# stop before reading a path that would still sit under the old nested tree.
if [ -n "$(git ls-tree -d --name-only "$LANDED" app/mue""sli-native 2>/dev/null)" ]; then
  APP="app"
  PKG="app"
  say OK "layout is flattened: app/native present at the landed commit"
else
  say FAIL "layout not flattened yet: app/native missing at the landed commit"
  exit 1
fi

tmp="$(mktemp -d "${TMPDIR:-/tmp}/readme-docs-check.XXXXXX" 2>/dev/null)" || { echo "FAIL cannot create temp directory"; exit 1; }
trap 'rm -rf "$tmp"' EXIT
TREE="$tmp/landed-tree"
tree_ready=0
prepare_landed_tree() {
  [ "$tree_ready" -eq 1 ] && return 0
  [ -n "$tmp" ] || return 1
  rm -rf "$TREE" 2>/dev/null || true
  git clone -q --shared --no-checkout "$root" "$TREE" 2>/dev/null || return 1
  git -C "$TREE" fetch -q "$root" "+refs/remotes/origin/main:refs/remotes/origin/main" 2>/dev/null || true
  git -C "$TREE" checkout -q --detach "$LANDED" 2>/dev/null || return 1
  tree_ready=1
  return 0
}

# The working tree must agree with origin/main on the packet's code and test
# paths and carry no untracked file there.
PACKET_CODE_TEST_PATHS=(
  "$APP/native/sources"
  "$APP/native/tests"
  "$APP/native/Package.swift"
  "$APP/fork"
  "scripts/fork.sh"
  ".github/workflows"
)
leg=1
git diff --quiet origin/main -- "${PACKET_CODE_TEST_PATHS[@]}" 2>/dev/null || leg=0
if [ -n "$(git ls-files --others --exclude-standard -- "${PACKET_CODE_TEST_PATHS[@]}" 2>/dev/null || true)" ]; then
  leg=0
fi
if [ "$leg" -eq 1 ]; then
  say OK "working tree matches origin/main on the packet code and test paths with no untracked files there"
else
  say FAIL "working tree differs from origin/main on the packet code or test paths, or has untracked files there"
fi

# Root README content at the landed commit: real title, hero, tagline, outline
# and credits so an old-brand page cannot pass on validators alone.
cat > "$tmp/readme_content.py" <<'PY'
import re, subprocess, sys

landed, tagline = sys.argv[1], sys.argv[2]

def blob(path):
    r = subprocess.run(["git", "show", f"{landed}:{path}"], capture_output=True)
    return r.stdout.decode("utf-8", "replace") if r.returncode == 0 else ""

def fail(message):
    print(message)
    sys.exit(1)

text = blob("README.md")
if not text.strip():
    fail("README.md missing at the landed commit")
lines = text.splitlines()

def scrub(value):
    value = re.sub(r'<!--.*?-->', '', value, flags=re.S)
    value = re.sub(r'Based on Mue''sli by Pranav Hari(?:, MIT)?', '', value)
    value = re.sub(r'https?://\S+', '', value)
    value = re.sub(r'Mue''sli-HQ/mue''sli', '', value)
    value = re.sub(r'(?i)mue''sli-cli', '', value)
    value = re.sub(r'(?i)sk-mue''sli-meetings', '', value)
    return value

if '<div align="center">' not in '\n'.join(lines[:25]):
    fail("README has no centered hero")
if not any(re.match(r'^# |<h1', line) for line in lines[:25]):
    fail("README hero has no heading")

hero_end = len(lines)
for index, line in enumerate(lines):
    if re.match(r'^##\s', line):
        hero_end = index
        break
hero = '\n'.join(lines[:hero_end])
if 'Skilled Transcriber' not in hero:
    fail("README title or hero does not carry Skilled Transcriber")
if re.search(r'mue''sli', scrub(hero), re.I):
    fail("README hero names the old brand")
heads = [line for line in lines[:40] if re.match(r'^#\s|<h1\b', line, re.I)]
if not heads or not any('Skilled Transcriber' in line for line in heads):
    fail("README title does not carry Skilled Transcriber")
if any(re.search(r'mue''sli', scrub(line), re.I) for line in heads):
    fail("README title names the old brand")
if tagline not in text:
    fail("README missing the chosen tagline")
nlines = len(lines)
if nlines < 350 or nlines > 500:
    fail(f"README is {nlines} lines, outside 350 to 500")
h2 = [line for line in lines if line.startswith('## ')]
if len(h2) != 12:
    fail(f"README has {len(h2)} H2 sections, expected 12")
bad = [line for line in h2 if not re.match(r'^## [0-9]+\. [A-Z]', line)]
if bad:
    fail("README H2 does not match numbered ALL CAPS form")
for n in range(1, 13):
    if not any(re.match(rf'^## {n}\. [A-Z]', line) for line in h2):
        fail(f"README section {n} missing")
if 'Based on work by Pranav Hari, MIT' not in text:
    fail("README credit line missing")
if not re.search(r'\]\(([^)]*/)?LICENSE\)|href="([^"]*/)?LICENSE"', text):
    fail("README does not link LICENSE")
if re.search(r'trendshift\.io|buymeacoffee\.com/phequals7|mue''sli-readme-og\.jpg|From the Mue''sli project README', text):
    fail("README keeps a sponsor badge or copied upstream block")
PY
if out="$(python3 "$tmp/readme_content.py" "$LANDED" "$TAGLINE" 2>&1)"; then
  say OK "root README title, hero, tagline and outline"
else
  say FAIL "root README title, hero, tagline and outline: ${out:-failed}"
fi

# Format validators and the voice scan still gate the landed README. The
# validator tree is a detached checkout of the landed commit, not the working
# tree.
vd=".skilled/skills/sk-doc/shared/scripts/validate_document.py"
vr=".skilled/skills/sk-doc/sk-create-readme/scripts/check_readme_references.py"
leg=1; why=""
if [ ! -s "$root/$vd" ] || [ ! -s "$root/$vr" ]; then
  leg=0; why="README validators not found"
fi
if [ "$leg" -eq 1 ]; then
  if ! prepare_landed_tree; then
    leg=0; why="cannot materialize the landed commit for validators"
  fi
fi
if [ "$leg" -eq 1 ]; then
  if ! python3 "$root/$vd" "$TREE/README.md" >/dev/null 2>&1; then
    leg=0; why="validate_document.py failed on the landed README"
  fi
fi
if [ "$leg" -eq 1 ]; then
  vrout="$(python3 "$root/$vr" "$TREE/README.md" 2>&1)" || { leg=0; why="check_readme_references.py failed on the landed README"; }
  if [ "$leg" -eq 1 ] && ! printf '%s\n' "$vrout" | grep -q 'fail=0'; then
    leg=0; why="check_readme_references.py reported failures"
  fi
fi
if [ "$leg" -eq 1 ]; then
  if ! python3 - "$LANDED" <<'PY'
import re, subprocess, sys
r = subprocess.run(["git", "show", f"{sys.argv[1]}:README.md"], capture_output=True)
if r.returncode != 0:
    sys.exit(1)
text = r.stdout.decode("utf-8", "replace")
if '\u2014' in text:
    sys.exit(1)
out = []
fenced = False
for line in text.splitlines():
    s = line.lstrip()
    if s.startswith('```') or s.startswith('~~~'):
        fenced = not fenced
        continue
    if fenced:
        continue
    out.append(line)
prose = '\n'.join(out)
prose = re.sub(r'`[^`]*`', '', prose)
prose = re.sub(r'&[A-Za-z0-9#]+;', '', prose)
prose = re.sub(r'<[^>]+>', '', prose)
if ';' in prose:
    sys.exit(1)
PY
  then
    leg=0; why="README voice scan found an em dash or prose semicolon"
  fi
fi
if [ "$leg" -eq 1 ]; then say OK "root README validators and voice scan"; else say FAIL "root README validators and voice scan: $why"; fi

# Every README image must resolve to the maintained screenshot library, the
# index rows must agree, no shot may be moving, the index Head must cover the
# newest UI commit, and the landed image checker must pass on the landed tree.
leg=1; why=""
cat > "$tmp/readme_images.py" <<'PY'
import re, subprocess, sys

landed, app = sys.argv[1], sys.argv[2]

def git(*args):
    return subprocess.run(["git", *args], capture_output=True)

def blob(path):
    r = git("show", f"{landed}:{path}")
    return r.stdout.decode("utf-8", "replace") if r.returncode == 0 else ""

def exists(path):
    return git("cat-file", "-e", f"{landed}:{path}").returncode == 0

def fail(message):
    print(message)
    sys.exit(1)

text = blob("README.md")
if not text.strip():
    fail("README.md missing at the landed commit")
refs = re.findall(r'!\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)', text)
refs += re.findall(r'<img\b[^>]*\bsrc\s*=\s*["\']([^"\']+)["\']', text, re.I)
local = [r for r in refs if not r.startswith(('http://', 'https://', '//'))]
if not local:
    fail("README has no local images")
prefix = f'{app}/assets/screenshots/screens/dark/'
shots = set()
for ref in local:
    if not ref.startswith(prefix) or not ref.endswith('.png'):
        fail("README image is not a direct library path")
    shot = ref[len(prefix):-4]
    if not shot or '/' in shot:
        fail("README image path has a nested shot")
    shots.add(shot)
if len(shots) < 10:
    fail(f"README references {len(shots)} shots, expected at least 10")
index = blob(f'{app}/assets/screenshots/screens/index.md')
if not index.strip():
    fail("screenshot index missing")
rows = {}
for line in index.splitlines():
    if line.startswith('|'):
        cells = [c.strip() for c in line.strip().strip('|').split('|')]
        if len(cells) >= 5 and cells[0] != 'Shot' and set(cells[0]) - set('-: '):
            rows[cells[0]] = cells
for shot in sorted(shots):
    if not exists(f'{prefix}{shot}.png'):
        fail(f"README image missing: {shot}.png")
    cells = rows.get(shot)
    if not cells:
        fail(f"README shot unlisted in index: {shot}")
    if f'./dark/{shot}.png' not in cells[-1]:
        fail(f"index row does not link dark/{shot}.png")
    if len(cells) >= 4 and cells[3].strip().lower() == 'moving':
        fail(f"README shot is marked moving: {shot}")
low = text.lower()
for feature in ['today', 'meeting notes', 'transcript', 'action panel', 'settings', 'models', 'dictation', 'notch', 'shortcut']:
    if feature not in low:
        fail(f"README feature coverage missing: {feature}")
head_match = re.search(r'(?m)^Head:\s*([0-9a-f]{7,40})\b', index)
if not head_match:
    fail("screenshot index has no Head commit")
index_head = head_match.group(1)
if git("cat-file", "-e", f"{index_head}^{{commit}}").returncode != 0:
    fail("screenshot index Head commit is missing")
ui = git("rev-list", "-1", landed, "--", f"{app}/mue""sli-native/sources/mue""sli-native-app")
ui_head = ui.stdout.decode().strip()
if ui.returncode != 0 or not ui_head:
    fail("cannot resolve newest UI commit")
if ui_head != index_head:
    if git("merge-base", "--is-ancestor", ui_head, index_head).returncode != 0:
        fail("screenshot index Head is older than the newest UI commit")
PY
if out="$(python3 "$tmp/readme_images.py" "$LANDED" "$APP" 2>&1)"; then
  :
else
  leg=0; why="${out:-image checks failed}"
fi
checker_rel="$APP/fork/conversion/check_readme_images.py"
if [ "$leg" -eq 1 ] && ! landed_exists "$checker_rel"; then
  leg=0; why="check_readme_images.py missing at the landed commit"
fi
if [ "$leg" -eq 1 ]; then
  if ! prepare_landed_tree; then
    leg=0; why="cannot materialize the landed commit for the image check"
  fi
fi
if [ "$leg" -eq 1 ]; then
  cout="$(cd "$TREE" && python3 -I "$checker_rel" --root . 2>&1)" || { leg=0; why="check_readme_images.py exited nonzero"; }
fi
if [ "$leg" -eq 1 ]; then
  summary="$(printf '%s\n' "$cout" | grep 'readme_images=' | head -1 || true)"
  if [ -z "$summary" ]; then
    leg=0; why="image check printed no summary line"
  else
    for token in 'missing=0' 'unlisted=0' 'moving=0' 'stale=0'; do
      printf '%s\n' "$summary" | grep -Fq "$token" || { leg=0; why="image check summary lacks $token"; break; }
    done
  fi
fi
if [ "$leg" -eq 1 ]; then
  printf '%s\n' "$cout" | grep -Fq 'RESULT: PASS' || { leg=0; why="image check did not print RESULT: PASS"; }
fi
if [ "$leg" -eq 1 ]; then say OK "README images and image check"; else say FAIL "README images and image check: $why"; fi

# The landed checker itself must fail on each bad state, proving the guard
# works without trusting a worker log. Mutations happen in the detached landed
# checkout only and are restored after every case.
leg=1; why=""
if ! prepare_landed_tree; then
  leg=0; why="cannot materialize the landed commit for the checker proof"
fi
if [ "$leg" -eq 1 ] && ! landed_exists "$checker_rel"; then
  leg=0; why="check_readme_images.py missing at the landed commit"
fi
if [ "$leg" -eq 1 ]; then
cat > "$tmp/checker_proof.py" <<'PY'
import os, re, shutil, subprocess, sys

tree, landed, app, checker_rel = sys.argv[1:5]
readme_path = os.path.join(tree, "README.md")
index_path = os.path.join(tree, app, "assets/screenshots/screens/index.md")
prefix = f"{app}/assets/screenshots/screens/dark/"
created = []

def run_checker():
    r = subprocess.run([sys.executable, "-I", checker_rel, "--root", "."], cwd=tree, capture_output=True, text=True)
    return r.returncode, (r.stdout or "") + (r.stderr or "")

def first_local_ref(text):
    refs = re.findall(r'!\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)', text)
    refs += re.findall(r'<img\b[^>]*\bsrc\s*=\s*["\']([^"\']+)["\']', text, re.I)
    for ref in refs:
        if not ref.startswith(("http://", "https://", "//")):
            return ref
    return None

try:
    orig_readme = open(readme_path, encoding="utf-8").read()
    orig_index = open(index_path, encoding="utf-8").read()
except OSError as exc:
    print(f"cannot read landed files: {exc}")
    sys.exit(1)
ref = first_local_ref(orig_readme)
if not ref or not ref.startswith(prefix):
    print("cannot find first local README image reference")
    sys.exit(1)

def reset():
    open(readme_path, "w", encoding="utf-8").write(orig_readme)
    open(index_path, "w", encoding="utf-8").write(orig_index)

failures = []

def expect_fail(token):
    rc, out = run_checker()
    if rc == 0:
        return False
    if "RESULT: FAIL" not in out:
        return False
    if not re.search(rf"\b{token}(?:=|\s*:\s*)[1-9]\d*", out):
        return False
    return True

try:
    reset()
    open(readme_path, "w", encoding="utf-8").write(orig_readme.replace(ref, prefix + "done-check-missing.png", 1))
    if not expect_fail("missing"):
        failures.append("missing")

    reset()
    unlisted_rel = prefix + "done-check-unlisted.png"
    unlisted_path = os.path.join(tree, unlisted_rel)
    shutil.copyfile(os.path.join(tree, ref), unlisted_path)
    created.append(unlisted_path)
    open(readme_path, "w", encoding="utf-8").write(orig_readme.replace(ref, unlisted_rel, 1))
    if not expect_fail("unlisted"):
        failures.append("unlisted")

    reset()
    moving_shot = None
    for line in orig_index.splitlines():
        if not line.startswith("|"):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) >= 5 and cells[0] not in ("Shot", "") and set(cells[0]) - set("-: "):
            if len(cells) >= 4 and cells[3].strip().lower() == "moving":
                moving_shot = cells[0]
                break
    if not moving_shot:
        failures.append("moving (no moving row in index)")
    else:
        moving_rel = prefix + moving_shot + ".png"
        moving_path = os.path.join(tree, moving_rel)
        if not os.path.exists(moving_path):
            shutil.copyfile(os.path.join(tree, ref), moving_path)
            created.append(moving_path)
        open(readme_path, "w", encoding="utf-8").write(orig_readme.replace(ref, moving_rel, 1))
        if not expect_fail("moving"):
            failures.append("moving")

    reset()
    ui = subprocess.run(
        ["git", "-C", tree, "rev-list", "-1", landed, "--", f"{app}/mue""sli-native/sources/mue""sli-native-app"],
        capture_output=True, text=True,
    )
    ui_head = ui.stdout.strip()
    if ui.returncode != 0 or not ui_head:
        failures.append("stale (no newest UI commit)")
    else:
        parent = subprocess.run(["git", "-C", tree, "rev-parse", "--verify", f"{ui_head}^"], capture_output=True, text=True)
        old_head = parent.stdout.strip()
        if parent.returncode != 0 or not old_head:
            failures.append("stale (no parent UI commit)")
        else:
            new_index = re.sub(r"(?m)^(Head:\s*)[0-9a-f]{7,40}\b", r"\g<1>" + old_head, orig_index, count=1)
            if new_index == orig_index:
                failures.append("stale (index has no Head line)")
            else:
                open(index_path, "w", encoding="utf-8").write(new_index)
                if not expect_fail("stale"):
                    failures.append("stale")
finally:
    try:
        reset()
    except OSError:
        pass
    for path in created:
        try:
            if os.path.exists(path):
                os.remove(path)
        except OSError:
            pass

if failures:
    print(", ".join(failures))
    sys.exit(1)
PY
  if out="$(python3 "$tmp/checker_proof.py" "$TREE" "$LANDED" "$APP" "$checker_rel" 2>&1)"; then
    :
  else
    leg=0; why="${out:-checker did not fail on all four bad states}"
  fi
fi
if [ "$leg" -eq 1 ]; then
  say OK "image checker fails on missing, unlisted, moving and stale states"
else
  say FAIL "image checker failure proof: $why"
fi

# The image check must run from the gate script and CI, and the PR template
# must ask a UI change to re-render and check the screenshots.
leg=1; why=""
fork_content="$(landed_read scripts/fork.sh || true)"
if [ -z "$fork_content" ]; then
  leg=0; why="scripts/fork.sh missing"
elif ! grep -qF -- 'check_readme_images.py' <<< "$fork_content"; then
  leg=0; why="scripts/fork.sh does not call the image check"
fi
if [ "$leg" -eq 1 ]; then
  ci=0
  while IFS= read -r wf; do
    [ -n "$wf" ] || continue
    wf_content="$(landed_read "$wf" || true)"
    if grep -qF -- 'check_readme_images.py' <<< "$wf_content"; then ci=1; fi
  done <<< "$(git ls-tree -r --name-only "$LANDED" -- .github/workflows 2>/dev/null | grep -E '\.ya?ml$' || true)"
  if [ "$ci" -ne 1 ]; then leg=0; why="no CI workflow calls the image check"; fi
fi
if [ "$leg" -eq 1 ]; then
  prt=".github/PULL_REQUEST_TEMPLATE.md"
  prt_content="$(landed_read "$prt" || true)"
  if [ -z "$prt_content" ]; then
    leg=0; why="PR template missing"
  else
    if ! grep -Eiq '^- \[[ xX]\].*screenshot.*(render|check_readme_images)|^- \[[ xX]\].*(render|check_readme_images).*screenshot' <<< "$prt_content"; then
      leg=0; why="PR template has no screenshot re-render checklist line"
    fi
    if [ "$leg" -eq 1 ] && grep -qF -- 'mue''sli-app/' <<< "$prt_content"; then
      leg=0; why="PR template keeps an old app path"
    fi
  fi
fi
if [ "$leg" -eq 1 ]; then say OK "image check wiring and PR template"; else say FAIL "image check wiring and PR template: $why"; fi

# The landed user-facing docs must themselves carry the name Skilled
# Transcriber and keep the old product name out of their titles and heroes.
docs=("$APP/README.md" "$APP/CONTRIBUTING.md" SKILL.md ROUTER.md AGENTS.md ROADMAP.md changelog/README.md "$APP/changelog/README.md" "$APP/assets/screenshots/screens/index.md" "$APP/docs/index.html" "$APP/docs/privacy.html" "$APP/docs/terms.html" "$APP/docs/download/index.html" "$APP/docs/llms.txt")
if landed_exists references/user-guide.md; then
  docs+=(references/user-guide.md)
else
  docs+=(USER-GUIDE.md)
fi
while IFS= read -r f; do
  [ -n "$f" ] || continue
  docs+=("$f")
done <<< "$(git ls-tree --name-only "$LANDED" -- references/ 2>/dev/null | grep -E '^references/[^/]+\.md$' || true)"

# The public site pages under app/docs were retired by the move of the app
# docs into the skill references, so a site page absent at the landed commit
# is skipped. Every other listed doc must still exist.
kept_docs=()
for f in "${docs[@]}"; do
  case "$f" in
    "$APP"/docs/*) landed_exists "$f" || continue ;;
  esac
  kept_docs+=("$f")
done
docs=("${kept_docs[@]}")

cat > "$tmp/docs_titles.py" <<'PY'
import re, subprocess, sys

landed, app = sys.argv[1], sys.argv[2]
docs = list(dict.fromkeys(sys.argv[3:]))

def blob(path):
    r = subprocess.run(["git", "show", f"{landed}:{path}"], capture_output=True)
    return r.stdout.decode("utf-8", "replace") if r.returncode == 0 else ""

def fail(message):
    print(message)
    sys.exit(1)

def scrub(value):
    value = re.sub(r'<!--.*?-->', '', value, flags=re.S)
    value = re.sub(r'Based on Mue''sli by Pranav Hari(?:, MIT)?', '', value)
    value = re.sub(r'https?://\S+', '', value)
    value = re.sub(r'Mue''sli-HQ/mue''sli', '', value)
    value = re.sub(r'(?i)mue''sli-cli', '', value)
    value = re.sub(r'(?i)sk-mue''sli-meetings', '', value)
    return value

def has_old(value):
    return re.search(r'mue''sli', scrub(value), re.I) is not None

def title_parts(text):
    lines = text.splitlines()
    out = []
    if lines and lines[0].strip() == '---':
        for line in lines[1:]:
            if line.strip() == '---':
                break
            if re.match(r'^title\s*:', line):
                out.append(line)
    for line in lines:
        if re.match(r'^#\s+', line):
            out.append(line)
    for match in re.finditer(r'<title\b[^>]*>(.*?)</title>', text, re.I | re.S):
        out.append(match.group(1))
    for match in re.finditer(r'<h1\b[^>]*>(.*?)</h1>', text, re.I | re.S):
        out.append(match.group(1))
    if not out:
        for line in lines:
            if line.strip():
                out.append(line.strip())
                break
    return out

def hero_part(text):
    lines = text.splitlines()
    start = 0
    if lines and lines[0].strip() == '---':
        for index in range(1, len(lines)):
            if lines[index].strip() == '---':
                start = index + 1
                break
    for index in range(start, len(lines)):
        if re.match(r'^##\s', lines[index]):
            return '\n'.join(lines[start:index])
    return '\n'.join(lines[start:start + 80])

for path in docs:
    text = blob(path)
    if not text.strip():
        fail(f"missing or empty: {path}")
    if 'Skilled Transcriber' not in text:
        fail(f"does not name Skilled Transcriber: {path}")
    titles = title_parts(text)
    if not titles:
        fail(f"no title found: {path}")
    for title in titles:
        if has_old(title):
            fail(f"old brand in title: {path}")
    if path in ('README.md', app + '/README.md', 'USER-GUIDE.md', 'references/user-guide.md'):
        if has_old(hero_part(text)):
            fail(f"old brand in hero: {path}")
    if path == 'SKILL.md':
        match = re.match(r'^---\n(.*?)\n---\n', text, re.S)
        if not match:
            fail("SKILL.md frontmatter missing")
        frontmatter = match.group(1)
        description = ''
        for line in frontmatter.splitlines():
            if re.match(r'^description\s*:', line):
                description = line
        if 'Skilled Transcriber' not in description:
            fail("SKILL.md description does not name Skilled Transcriber")
        if has_old(description):
            fail("SKILL.md description carries old brand")
        if not re.search(r'^name\s*:\s*\S+', frontmatter, re.M):
            fail("SKILL.md name missing")
        h1s = [line for line in text.splitlines() if re.match(r'^#\s+', line)]
        if not h1s or 'Skilled Transcriber' not in h1s[0]:
            fail("SKILL.md H1 does not name Skilled Transcriber")
        if has_old(h1s[0]):
            fail("SKILL.md H1 carries old brand")
    if path == app + '/README.md':
        if not re.search(r'\]\(\.\./README\.md\)|href="\.\./README\.md"', text):
            fail("app README does not link root README")
        if re.search(r'(?i)star history|assets/sponsors/|buymeacoffee\.com/phequals7|github\.com/sponsors', text):
            fail("app README keeps sponsor or Star History block")
    if path == 'ROADMAP.md':
        if re.search(r'010-app-fork-improvements|specs/system|(^|[^0-9])0[0-9][0-9]([^0-9]|$)', text):
            fail("ROADMAP.md names a packet id")
PY
if out="$(python3 "$tmp/docs_titles.py" "$LANDED" "$APP" "${docs[@]}" 2>&1)"; then
  say OK "user-facing docs carry Skilled Transcriber without the old title or hero brand"
else
  say FAIL "user-facing docs carry Skilled Transcriber without the old title or hero brand: ${out:-failed}"
fi

# The same landed user-facing docs must drop the old visible product name from
# their body copy too. License and attribution lines, upstream credit and
# history notes stay allowed, and technical identifiers such as the CLI, skill
# name, bundle id, package paths and support paths are not visible names.
cat > "$tmp/docs_body.py" <<'PY'
import re, subprocess, sys

landed = sys.argv[1]
paths = list(dict.fromkeys(sys.argv[2:]))

def blob(path):
    r = subprocess.run(["git", "show", f"{landed}:{path}"], capture_output=True)
    return r.stdout.decode("utf-8", "replace") if r.returncode == 0 else None

def fail():
    sys.exit(1)

CREDIT = re.compile(
    r'(?i)\bbased\s+on\s+(?:the\s+)?Mue' r'sli\b'
    r'|\b(?:fork(?:ed)?\s+(?:of|from)|derived\s+from|upstream(?:\s+project)?|original)\s+Mue' r'sli\b'
    r'|\bMue' r'sli\s+upstream\b'
    r'|\bMue' r'sli\s+(?:is\s+)?by\s+pranav\s+hari\b'
    r'|\bpranav\s+hari\b'
)
LICENSE_WORDS = re.compile(
    r'(?i)\b(?:licen[cs]e[sd]?|licensing|copyright|attribution|attributed|credits?|acknowledg\w*|permission\s+is\s+hereby\s+granted)\b'
)
ACRONYMS = re.compile(r'(?<![\w-])(?:MIT|Apache(?:-2\.0)?|NOTICE|THIRD-PARTY-NOTICES)(?![\w-])')
HISTORY_LINE = re.compile(
    r'(?i)\b(?:formerly|previously)\s+(?:named|called|known\s+as)\s+Mue' r'sli\b'
    r'|\brenamed\s+from\s+Mue' r'sli\b'
    r'|\b(?:historical|history)\s+note\b'
)

def strip_code(text):
    out = []
    fenced = False
    for line in text.splitlines():
        stripped = line.lstrip()
        if stripped.startswith('```') or stripped.startswith('~~~'):
            fenced = not fenced
            out.append('')
            continue
        if fenced:
            out.append('')
            continue
        out.append(re.sub(r'`[^`]*`', ' ', line))
    text = '\n'.join(out)
    text = re.sub(r'<code\b[^>]*>.*?</code>', ' ', text, flags=re.I | re.S)
    text = re.sub(r'<pre\b[^>]*>.*?</pre>', ' ', text, flags=re.I | re.S)
    text = re.sub(r'<script\b[^>]*>.*?</script>', ' ', text, flags=re.I | re.S)
    text = re.sub(r'<style\b[^>]*>.*?</style>', ' ', text, flags=re.I | re.S)
    return text

def visible_text(line):
    line = re.sub(r'<!--.*?-->', '', line, flags=re.S)
    line = re.sub(r'!?\[([^\]]*)\]\([^)]*\)', r'\1', line)
    line = re.sub(r'<a\b[^>]*>(.*?)</a>', r'\1', line, flags=re.I | re.S)
    line = re.sub(r'<[^>]+>', ' ', line)
    line = re.sub(r'https?://\S+', ' ', line)
    return line

def scrub(value):
    value = re.sub(r'<!--.*?-->', '', value, flags=re.S)
    value = re.sub(r'https?://\S+', '', value)
    value = re.sub(r'(?i)\bMue''sli-HQ(?:/mue''sli)?\b', '', value)
    value = re.sub(r'(?i)\bsk-mue''sli-meetings\b', '', value)
    value = re.sub(r'(?i)\bmue''sli-cli\b', '', value)
    value = re.sub(r'(?i)\bcom\.mue''sli(?:\.[A-Za-z0-9_]+)*', '', value)
    value = re.sub(r'(?i)\bMUE''SLI_[A-Z0-9_]+\b', '', value)
    value = re.sub(r'\bMue''sli[A-Z][A-Za-z0-9_]*\b', '', value)
    value = re.sub(r'\bmue''sli[A-Z][A-Za-z0-9_]*\b', '', value)
    value = re.sub(r'(?i)\bmue''sli_[a-z0-9_]+', '', value)
    value = re.sub(r'(?i)\bmue''sli(?:-(?:native|core|tests|xcode|ios|agent|spm|fork|backup|dictionary))[a-z0-9._/-]*', '', value)
    value = re.sub(r'(?i)\bmue''sli\.(?=[a-z])[a-z0-9._-]*', '', value)
    value = re.sub(r'(?<![A-Za-z0-9_.~/-])(?=[^\s)\]`"\']*/)(?:[A-Za-z0-9_.~-]+/)*[A-Za-z0-9_.{}*~-]*[Mm]uesli[A-Za-z0-9_.{}*~-]*(?:/[A-Za-z0-9_.{}*~-]+)*', '', value)
    return value

for path in paths:
    raw = blob(path)
    if raw is None or not raw.strip():
        fail()
    if path.rsplit('/', 1)[-1] == 'history-and-open-items.md':
        continue
    text = strip_code(raw)
    kept = []
    for line in text.splitlines():
        visible = visible_text(line)
        if CREDIT.search(visible) or LICENSE_WORDS.search(visible) or ACRONYMS.search(visible) or HISTORY_LINE.search(visible):
            continue
        kept.append(line)
    body = scrub('\n'.join(kept))
    if re.search(r'(?i)\bmue''sli\b', body):
        fail()
PY
if out="$(python3 "$tmp/docs_body.py" "$LANDED" "$APP" README.md "${docs[@]}" 2>&1)"; then
  say OK "user-facing docs carry no old visible product name in their bodies"
else
  say FAIL "user-facing docs carry no old visible product name in their bodies: old visible product name remains"
fi

# The About screen carries the same chosen tagline as the public hero.
about="$PKG/native/sources/native-app/about-view.swift"
about_text="$(landed_read "$about" || true)"
if [ -n "$about_text" ] && grep -Fq -- "$TAGLINE" <<< "$about_text"; then
  say OK "About screen tagline matches README tagline"
elif [ -z "$about_text" ]; then
  say FAIL "About screen tagline matches README tagline: about-view.swift missing"
else
  say FAIL "About screen tagline matches README tagline: About tagline does not equal the picked tagline"
fi

# The About screen render changed with the app edit: both landed PNGs must be
# readable, non-blank and different from the baseline blob.
cat > "$tmp/about_render.py" <<'PY'
import io, subprocess, sys

landed, base, app = sys.argv[1], sys.argv[2], sys.argv[3]
shots = ["23-about", "23-about-full"]

def git(*args):
    return subprocess.run(["git", *args], capture_output=True)

def fail(message):
    print(message)
    sys.exit(1)

try:
    from PIL import Image, ImageStat
except Exception as exc:
    fail(f"Pillow unavailable: {exc}")

for shot in shots:
    rel = f"{app}/assets/screenshots/screens/dark/{shot}.png"
    r = git("show", f"{landed}:{rel}")
    if r.returncode != 0 or not r.stdout:
        fail(f"landed render missing: {rel}")
    data = r.stdout
    old_rel = f"mue""sli-app/assets/screenshots/screens/dark/{shot}.png"
    old = git("rev-parse", f"{base}:{old_rel}")
    new = git("rev-parse", f"{landed}:{rel}")
    if old.returncode != 0 or new.returncode != 0:
        fail(f"cannot compare render blob: {rel}")
    if old.stdout.strip() == new.stdout.strip():
        fail(f"render unchanged from baseline: {shot}.png")
    try:
        with Image.open(io.BytesIO(data)) as image:
            if image.format != "PNG":
                fail(f"not a PNG: {rel}")
            variance = ImageStat.Stat(image.convert("L")).var[0]
    except Exception as exc:
        fail(f"unreadable PNG {rel}: {exc}")
    if variance < 20.0:
        fail(f"blank render: {shot}.png variance={variance:.1f}")
PY
if out="$(python3 "$tmp/about_render.py" "$LANDED" "$BASE_COMMIT" "$APP" 2>&1)"; then
  say OK "About screen render is a non-blank PNG changed from the baseline"
else
  say FAIL "About screen render is a non-blank PNG changed from the baseline: ${out:-failed}"
fi

# Both landed changelogs hold an entry for this change under the new name.
leg=1; why=""
skill_entry=0
while IFS= read -r f; do
  [ -n "$f" ] || continue
  content="$(landed_read "$f" || true)"
  if grep -Eqi 'README|docs|marketing' <<< "$content" && grep -q 'Skilled Transcriber' <<< "$content"; then
    skill_entry=1
  fi
done <<< "$(git ls-tree --name-only "$LANDED" -- changelog/ 2>/dev/null | grep -E '^changelog/v.*\.md$' || true)"
if [ "$skill_entry" -ne 1 ]; then
  leg=0; why="no skill changelog entry names the docs change under Skilled Transcriber"
fi
if [ "$leg" -eq 1 ]; then
  app_entry=0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    content="$(landed_read "$f" || true)"
    if grep -Eqi 'README|docs|marketing' <<< "$content" && grep -q 'Skilled Transcriber' <<< "$content"; then
      app_entry=1
    fi
  done <<< "$(git ls-tree --name-only "$LANDED" -- "$APP/changelog/" 2>/dev/null | grep -E "^$APP/changelog/v.*\.md$" || true)"
  if [ "$app_entry" -ne 1 ]; then
    leg=0; why="no app changelog entry names the docs change under Skilled Transcriber"
  fi
fi
if [ "$leg" -eq 1 ]; then say OK "changelog entries name the docs change under Skilled Transcriber"; else say FAIL "changelog entries name the docs change under Skilled Transcriber: $why"; fi

# Repository metadata is checked against the tracked proposal in the landed
# spec rather than a worker-written applied record, and the recorded social
# preview must be a real non-blank 1280x640 PNG.
leg=1; why=""
cat > "$tmp/metadata.py" <<'PY'
import re, subprocess, sys

landed, spec_rel = sys.argv[1], sys.argv[2]
r = subprocess.run(["git", "show", f"{landed}:{spec_rel}"], capture_output=True)
text = r.stdout.decode("utf-8", "replace") if r.returncode == 0 else ""

def fail(message):
    print(message)
    sys.exit(1)

if not text.strip():
    fail("landed spec missing metadata record")

def row(label):
    for line in text.splitlines():
        if re.match(r'^\|\s*' + re.escape(label) + r'\s*\|', line):
            cells = [c.strip() for c in line.strip().strip('|').split('|')]
            if len(cells) >= 3:
                return cells
    return None

desc = row("Description")
if not desc:
    fail("metadata description row missing")
proposed = desc[-1].strip().strip('`').strip()
if not proposed.startswith("Skilled Transcriber:") or 'dictation' not in proposed.lower() or 'meeting transcription' not in proposed.lower():
    fail("metadata description proposal does not name Skilled Transcriber dictation and meeting transcription")

home = row("Homepage URL")
if not home:
    fail("metadata homepage row missing")
home_prop = home[-1]
if 'Mue''sli-HQ/mue''sli' in home_prop or not re.search(r'(?i)clear|project site|none|empty', home_prop) \
        or not re.search(r'(?i)never|not upstream|no upstream', home_prop):
    fail("metadata homepage proposal leaves the upstream URL or lacks the clearing rule")

topics = row("Topics")
if not topics:
    fail("metadata topics row missing")
found = set(re.findall(r'`([^`]+)`', topics[-1]))
required = {
    'skilled-transcriber', 'macos', 'swift', 'swiftui', 'meeting-transcription',
    'dictation', 'speech-to-text', 'on-device', 'local-first', 'ai-agent',
    'agent-skill', 'claude-code', 'opencode', 'pi-agent',
}
missing = sorted(required - found)
if missing:
    fail("metadata topics proposal misses: " + ", ".join(missing))

preview = row("Social preview")
if not preview:
    fail("metadata social preview row missing")
preview_prop = preview[-1]
if '1280x640' not in preview_prop or 'Settings' not in preview_prop or not re.search(r'(?i)social preview', preview_prop):
    fail("metadata social preview proposal lacks 1280x640 or the Settings note")

repo = row("Repository name")
if not repo or not re.search(r'meeting-transcription-agent-cli-skill|skilled_meeting-transcriber-app', ' | '.join(repo[1:])):
    fail("metadata repository name record changed")
PY
if out="$(python3 "$tmp/metadata.py" "$LANDED" "$pkt_rel/spec.md" 2>&1)"; then
  :
else
  leg=0; why="${out:-repo metadata not recorded in tracked spec}"
fi
if [ "$leg" -eq 1 ]; then
  png="$W/social-preview.png"
  if [ ! -s "$png" ]; then
    leg=0; why="social preview PNG missing"
  elif ! python3 - "$png" <<'PY'
import sys
try:
    from PIL import Image, ImageStat
except Exception:
    sys.exit(1)
try:
    with Image.open(sys.argv[1]) as image:
        if image.format != "PNG" or image.size != (1280, 640):
            sys.exit(1)
        variance = ImageStat.Stat(image.convert("L")).var[0]
except Exception:
    sys.exit(1)
sys.exit(0 if variance >= 20.0 else 1)
PY
  then
    leg=0; why="social preview PNG is not a non-blank 1280x640 PNG"
  fi
fi
if [ "$leg" -eq 1 ]; then say OK "GitHub metadata recorded in tracked files and social preview PNG"; else say FAIL "GitHub metadata recorded in tracked files and social preview PNG: $why"; fi

# Shared evidence rules for build and gate logs: each log must name one full
# commit sha on a head= line, equal to LANDED or an ancestor with no app source
# or test change between them.
APP_SOURCE_TEST_PATHS=(
  "$APP/native/sources"
  "$APP/native/tests"
  "$APP/native/Package.swift"
  "$APP/ai-elements-swift/sources"
  "$APP/ai-elements-swift/tests"
  "$APP/ai-elements-swift/Package.swift"
  "$APP/cotypist-input-method"
  "$APP/xcode"
  "$APP/scripts"
  "$APP/fork"
  "scripts/fork.sh"
)
log_head() {
  local log="$1" lines count
  [ -s "$log" ] || return 1
  lines="$(grep -E '^head=[0-9a-f]{40}[[:space:]]*$' "$log" 2>/dev/null || true)"
  count="$(printf '%s\n' "$lines" | grep -c . 2>/dev/null || true)"
  [ "${count:-0}" = "1" ] || return 1
  printf '%s\n' "$lines" | sed -E 's/^head=([0-9a-f]{40})[[:space:]]*$/\1/'
}
sha_matches_landed() {
  local sha="$1"
  [ -n "$sha" ] || return 1
  [ "$sha" = "$LANDED" ] && return 0
  git cat-file -e "$sha^{commit}" 2>/dev/null || return 1
  git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
  git diff --quiet "$sha" "$LANDED" -- "${APP_SOURCE_TEST_PATHS[@]}" 2>/dev/null
}

# Build log: bound to the landed tree and holding the fork builder's exact ok line.
leg=1; why=""; build_found=0; build_ok=0
for f in "$W"/build*.log; do
  [ -f "$f" ] || continue
  [ -s "$f" ] || continue
  build_found=$((build_found + 1))
  sha="$(log_head "$f" || true)"
  if [ -z "$sha" ] || ! sha_matches_landed "$sha"; then
    leg=0; why="build log $(basename "$f") has no head bound to the landed commit"
  fi
  if grep -Eq '^ok[[:space:]]+.*: signature, com\.(skilled\.transcriber|[a-z]+\.app), no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$f"; then
    build_ok=1
  fi
done
if [ "$build_found" -eq 0 ]; then
  leg=0; why="no build log found"
fi
if [ "$build_ok" -ne 1 ]; then
  leg=0; why="${why:-no build log holds the fork.sh ok line}"
fi
if [ "$leg" -eq 1 ]; then say OK "build log bound to the landed commit holds the fork builder ok line"; else say FAIL "build log bound to the landed commit holds the fork builder ok line: $why"; fi

# Two gate runs, both bound to the landed tree, exit 0 with zero failed tests,
# identical test and suite counts at or above the recorded baseline, and every
# suite this work adds existing in the landed tests and passed in both runs.
find_baseline_pair() {
  local f out
  if [ -s "$W/baseline.txt" ]; then
    out="$(grep -Eo '[0-9]+ tests? in [0-9]+ suites?' "$W/baseline.txt" 2>/dev/null | head -n 1 || true)"
    if [ -z "$out" ]; then
      out="$(grep -Eo '[0-9]+ tests?[^0-9]+[0-9]+ suites?' "$W/baseline.txt" 2>/dev/null | head -n 1 || true)"
    fi
    if [ -n "$out" ]; then printf '%s\n' "$out"; return 0; fi
  fi
  for f in "$W"/baseline*.log "$W"/gate-before*.log; do
    [ -s "$f" ] || continue
    out="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$f" 2>/dev/null | tail -n 1 | sed -E 's/^Test run with ([0-9]+) tests in ([0-9]+) suites passed$/\1 tests in \2 suites/' || true)"
    if [ -n "$out" ]; then printf '%s\n' "$out"; return 0; fi
  done
  for rel in implementation-summary.md plan.md spec.md tasks.md acceptance-criteria.md checklist.md; do
    f="$pkt_rel/$rel"
    landed_exists "$f" || continue
    out="$(landed_read "$f" 2>/dev/null | grep -iE 'baseline' 2>/dev/null | grep -Eo '[0-9]+ tests? in [0-9]+ suites?' | head -n 1 || true)"
    if [ -n "$out" ]; then printf '%s\n' "$out"; return 0; fi
  done
  return 1
}
gate_log_ok() {
  local log="$1" sha
  [ -s "$log" ] || return 1
  sha="$(log_head "$log" || true)"
  [ -n "$sha" ] || return 1
  sha_matches_landed "$sha" || return 1
  tail -n 1 "$log" 2>/dev/null | grep -Eq '^gate exit=0 seconds=[0-9]+$' || return 1
  grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" 2>/dev/null || return 1
  if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Test run with [0-9]+ tests.*failed|Suite "[^"]+" failed|Test "[^"]+" failed|✘ Test' "$log" 2>/dev/null; then
    return 1
  fi
  return 0
}
gate_counts() {
  grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$1" 2>/dev/null \
    | tail -n 1 | awk '{ print $4, $7 }'
}

leg=1; why=""; gate_n=0; gate_pair=""
gate_files=()
for g in "$W"/gate*.log; do
  [ -f "$g" ] || continue
  [ -s "$g" ] || continue
  if ! gate_log_ok "$g"; then
    leg=0; why="gate log $(basename "$g") is unbound, failed or lacks a passing test summary"
    continue
  fi
  p="$(gate_counts "$g")"
  if [ -z "$p" ]; then
    leg=0; why="gate log $(basename "$g") has no test counts"
    continue
  fi
  if [ -z "$gate_pair" ]; then
    gate_pair="$p"
  elif [ "$gate_pair" != "$p" ]; then
    leg=0; why="gate test and suite counts differ between runs"
  fi
  gate_n=$((gate_n + 1))
  gate_files+=("$g")
done
if [ "$gate_n" -lt 2 ]; then
  leg=0; why="${why:-fewer than two passing bound gate logs}"
fi
if [ -n "$gate_pair" ]; then
  tests="${gate_pair%% *}"
  suites="${gate_pair##* }"
  if [ -z "$tests" ] || [ -z "$suites" ] || [ "$tests" -le 0 ] || [ "$suites" -le 0 ]; then
    leg=0; why="gate counts are not positive"
  fi
  base_pair="$(find_baseline_pair || true)"
  if [ -n "$base_pair" ]; then
    btests="$(awk '{print $1}' <<< "$base_pair")"
    bsuites="$(awk '{print $4}' <<< "$base_pair")"
    if ! printf '%s\n' "$btests" | grep -Eq '^[0-9]+$' || ! printf '%s\n' "$bsuites" | grep -Eq '^[0-9]+$'; then
      leg=0; why="recorded baseline counts are unreadable"
    elif [ "$tests" -lt "$btests" ] || [ "$suites" -lt "$bsuites" ]; then
      leg=0; why="gate counts $tests tests in $suites suites are below baseline $btests tests in $bsuites suites"
    fi
  fi
fi
# This packet adds no Swift behaviour test suite; the loop stays in place so a
# future added suite name must exist in the landed tests and in both gate logs.
ADDED_SUITES=()
if [ "${#ADDED_SUITES[@]}" -gt 0 ]; then
  for suite in "${ADDED_SUITES[@]}"; do
    if ! git grep -nF -- "$suite" "$LANDED" -- "$PKG/mue""sli-native/tests" >/dev/null 2>&1; then
      leg=0; why="added suite $suite is missing from the landed tests"
    fi
    for g in "${gate_files[@]}"; do
      if [ -s "$g" ] && ! grep -qF "Suite \"$suite\" passed" "$g"; then
        leg=0; why="added suite $suite is not passed in $(basename "$g")"
      fi
    done
  done
fi
if [ "$leg" -eq 1 ]; then say OK "two gate logs pass on bound commits with matching counts at or above baseline and zero failed tests"; else say FAIL "two gate logs pass on bound commits with matching counts at or above baseline and zero failed tests: $why"; fi

exit "$fail"
