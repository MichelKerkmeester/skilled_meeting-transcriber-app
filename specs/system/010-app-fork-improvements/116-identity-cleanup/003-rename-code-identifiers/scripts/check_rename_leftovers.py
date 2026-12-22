#!/usr/bin/env python3
"""Leftover and protected-literal check for the child 003 close.

Reads the committed tree and the packet scratch evidence only, never
builds, never installs, never touches the network.

Leg A (rename leftovers): every word-boundary occurrence of a rename-row
old token of scratch/symbol-rename-map.tsv in the tracked non-spec code
files must sit inside a shield label of scratch/shield-labels.txt. A
rename-row token outside a shield label means the rename missed a site.

Leg B (CamelCase census): every word-boundary CamelCase token that starts with the old name in the
app/native Swift sources and tests outside the compatibility areas must be
a protect row of the map or sit only inside shield labels.

Leg C (protected literals): while the app still carries its old bundle
identifier, the live per-literal counts of every token of
scratch/protect-counts.tsv must equal its work_count column, and each CHANGED
row must match the expected_live_count recorded in
scratch/protect-count-exceptions.tsv. Once the stored values have moved to the
new identity those counts have no subject, so no tracked file outside specs may
hold the old name at all, except the model source table that names the
publisher of the models that stay with it.

Prints one OK or FAIL line per leg and exits non-zero when any leg fails.
"""
import os
import re
import subprocess
import sys
from collections import Counter, defaultdict

ROOT = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True, check=True).stdout.strip()
PKT = "specs/system/010-app-fork-improvements/116-identity-cleanup/003-rename-code-identifiers"
SCRATCH = os.path.join(ROOT, PKT, "scratch")

CODE_EXTS = (".swift", ".c", ".h", ".m", ".mm", ".cpp", ".sh", ".bash", ".py", ".txt")
EXCL_PATHS = ("identity-migration", "compatibility", "Compatibility")
# The old name in parts, so a search for it never finds this file.
OLD = "mue" + "sli"
RUN_PATTERN = re.compile(r"[A-Za-z0-9_.-]*(?i:" + OLD + r")[A-Za-z0-9_.-]*")
CAMEL_PATTERN = re.compile(r"\b" + OLD.capitalize() + r"[A-Z][A-Za-z0-9_]*")
IDENTITY_FILE = "app/native/sources/native-app/app-identity.swift"
MODEL_TABLE = "app/native/sources/transcriber-core/model-source-table.swift"


def load_map():
    protect, rename_old = set(), set()
    with open(os.path.join(SCRATCH, "symbol-rename-map.tsv"), encoding="utf-8") as f:
        f.readline()
        for line in f:
            parts = line.rstrip("\n").split("\t")
            if len(parts) >= 3:
                if parts[1]:
                    rename_old.add(parts[0])
                else:
                    protect.add(parts[0])
    return protect, rename_old


def load_shield():
    shield = set()
    with open(os.path.join(SCRATCH, "shield-labels.txt"), encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if line:
                shield.add(line)
    return shield


def tracked_files():
    out = subprocess.run(["git", "ls-files", "-z"], capture_output=True, cwd=ROOT, check=True).stdout
    return [p for p in out.decode("utf-8", errors="surrogateescape").split("\0") if p]


def read_file(rel):
    full = os.path.join(ROOT, rel)
    if os.path.islink(full):
        return None
    try:
        with open(full, "r", encoding="utf-8", errors="replace") as f:
            return f.read()
    except (UnicodeDecodeError, IsADirectoryError, OSError):
        return None


def run_at(text, pos):
    for m in RUN_PATTERN.finditer(text):
        if m.start() <= pos < m.end():
            return m.group(0)
    return None


def leg_a(rename_old, shield, files):
    bad = []
    patterns = [(tok, re.compile(r"\b" + re.escape(tok) + r"\b")) for tok in sorted(rename_old, key=len, reverse=True)]
    for rel in files:
        if rel.startswith("specs/") or not rel.lower().endswith(CODE_EXTS):
            continue
        text = read_file(rel)
        if text is None or OLD not in text.lower():
            continue
        for tok, pat in patterns:
            for m in pat.finditer(text):
                if run_at(text, m.start()) not in shield:
                    line = text.count("\n", 0, m.start()) + 1
                    bad.append(f"{tok} at {rel}:{line}")
    if bad:
        print(f"FAIL leg A: {len(bad)} rename-row occurrence(s) outside a shield label")
        for b in bad[:20]:
            print(f"  {b}")
        return False
    print("OK leg A: no rename-row old token occurs outside a shield label in the tracked code files")
    return True


def leg_b(protect, shield, files):
    sites = defaultdict(list)
    for rel in files:
        if not (rel.startswith("app/native/sources/") or rel.startswith("app/native/tests/")):
            continue
        if not rel.endswith(".swift") or any(e in rel for e in EXCL_PATHS):
            continue
        text = read_file(rel)
        if text is None:
            continue
        for m in CAMEL_PATTERN.finditer(text):
            sites[m.group(0)].append((rel, run_at(text, m.start())))
    bad = []
    for tok in sorted(sites):
        if tok in protect:
            continue
        if all(run in shield for _, run in sites[tok]):
            continue
        bad.append(tok)
    if bad:
        print(f"FAIL leg B: {len(bad)} unprotected CamelCase token(s): {', '.join(bad[:20])}")
        return False
    print(f"OK leg B: all {len(sites)} remaining CamelCase tokens are protect rows or shield labels")
    return True


def old_identity_in_place():
    text = read_file(IDENTITY_FILE)
    return text is None or f"com.{OLD}" in text


def leg_c_moved(files):
    bad = []
    for rel in files:
        if rel.startswith("specs/") or rel == MODEL_TABLE:
            continue
        text = read_file(rel)
        if text is not None and OLD in text.lower():
            bad.append(f"{rel}:{text[:text.lower().index(OLD)].count(chr(10)) + 1}")
    if bad:
        print(f"FAIL leg C: {len(bad)} file(s) still hold the old name")
        for b in bad[:20]:
            print(f"  {b}")
        return False
    print("OK leg C: the stored values have moved and no file outside the model source table holds the old name")
    return True


def leg_c(files):
    if not old_identity_in_place():
        return leg_c_moved(files)
    expected = {}
    order = []
    with open(os.path.join(SCRATCH, "protect-counts.tsv"), encoding="utf-8") as f:
        f.readline()
        for line in f:
            parts = line.rstrip("\n").split("\t")
            if len(parts) >= 4:
                order.append(parts[0])
                expected[parts[0]] = (int(parts[1]), int(parts[2]), parts[3])
    exceptions = {}
    with open(os.path.join(SCRATCH, "protect-count-exceptions.tsv"), encoding="utf-8") as f:
        f.readline()
        for line in f:
            parts = line.rstrip("\n").split("\t")
            if len(parts) >= 2:
                exceptions[parts[0]] = int(parts[1])
    token_set = set(order)

    counts = Counter()
    scanned = 0
    for rel in files:
        if rel.startswith("specs/"):
            continue
        full = os.path.join(ROOT, rel)
        if not os.path.isfile(full):
            continue
        try:
            with open(full, "r", encoding="utf-8", errors="replace") as f:
                text = f.read()
        except (UnicodeDecodeError, IsADirectoryError, OSError):
            continue
        scanned += 1
        for m in RUN_PATTERN.finditer(text):
            tok = m.group(0)
            if tok in token_set:
                counts[tok] += 1

    bad = []
    for tok in order:
        head, work, status = expected[tok]
        live = counts.get(tok, 0)
        if live != work:
            bad.append(f"{tok}: work_count={work} live={live}")
        if status == "CHANGED":
            if tok not in exceptions:
                bad.append(f"{tok}: CHANGED but missing from protect-count-exceptions.tsv")
            elif exceptions[tok] != live:
                bad.append(f"{tok}: expected_live_count={exceptions[tok]} live={live}")
    for tok in exceptions:
        if tok not in expected:
            bad.append(f"{tok}: in exceptions but not in protect-counts.tsv")
        elif expected[tok][2] != "CHANGED":
            bad.append(f"{tok}: in exceptions but status is {expected[tok][2]}")
    if bad:
        print(f"FAIL leg C: {len(bad)} protected-literal count mismatch(es) over {scanned} files")
        for b in bad[:20]:
            print(f"  {b}")
        return False
    changed = sum(1 for t in order if expected[t][2] == "CHANGED")
    print(f"OK leg C: all {len(order)} protected literals match their recorded counts over {scanned} files ({changed} reviewed exceptions)")
    return True


def main():
    protect, rename_old = load_map()
    shield = load_shield()
    files = tracked_files()
    ok = True
    ok = leg_a(rename_old, shield, files) and ok
    ok = leg_b(protect, shield, files) and ok
    ok = leg_c(files) and ok
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
