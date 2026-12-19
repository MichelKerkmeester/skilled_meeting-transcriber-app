#!/usr/bin/env python3
"""Count raw layout and colour literals in the app sources, independently of the hand-kept baseline.

It reads the rule patterns and exempt prefixes from the Swift convention test itself, so the scan and
the test cannot drift apart, then prints `raw=<n>` over every main-window Swift file.
Usage: python3 raw-literal-scan.py <repo-root>
"""
import re
import subprocess
import sys
from pathlib import Path

RULES = ("font", "radius", "padding", "spacing", "color")


def main() -> int:
    root = Path(sys.argv[1])
    files = subprocess.run(["git", "-C", str(root), "ls-files"], capture_output=True, text=True, check=True).stdout.split()
    test = next(f for f in files if f.endswith("design-system-convention-tests.swift"))
    text = (root / test).read_text()
    rules = {m[0]: (re.compile(m[1]), re.compile(m[2]) if m[2] else None)
             for m in re.findall(r'Rule\(name: "(\w+)", pattern: #"(.*?)"#, zeroPattern: (?:#"(.*?)"#|nil)\)', text)}
    missing = [r for r in RULES if r not in rules]
    if missing:
        print(f"rules not found in the test: {missing}")
        return 2
    exempt = re.findall(r'"([^"]+)"', text.split("static let exemptPrefixes", 1)[1].split("= [", 1)[1].split("]", 1)[0])
    # The scanned folder is the app target, wherever the identity cleanup moves it.
    target = next(Path(f).parent for f in files if f.endswith("/design-system/atoms/" + Path(f).name) and "/sources/" in f).parent.parent
    total = 0
    for f in files:
        p = Path(f)
        if p.suffix != ".swift" or not f.startswith(str(target) + "/") or f.startswith(str(target / "design-system") + "/"):
            continue
        if any(p.name.startswith(e) for e in exempt):
            continue
        for line in (root / f).read_text().split("\n"):
            for name in RULES:
                pat, zero = rules[name]
                if pat.search(line) and not (zero and zero.search(line)):
                    total += 1
    print(f"raw={total}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
