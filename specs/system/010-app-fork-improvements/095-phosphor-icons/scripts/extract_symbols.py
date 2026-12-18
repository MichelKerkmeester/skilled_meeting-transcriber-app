#!/usr/bin/env python3
"""Collect every string literal in the app's Swift sources that could name an SF Symbol."""
import json, os, re, sys
root = sys.argv[1]
dirs = ["muesli-native/sources", "ai-elements-swift/sources"]
lit = re.compile(r'"([a-z][a-z0-9]*(?:\.[a-z0-9]+)*)"')
out = []
for d in dirs:
    for dp, _, fs in os.walk(os.path.join(root, d)):
        for f in fs:
            if not f.endswith(".swift"):
                continue
            p = os.path.join(dp, f)
            rel = os.path.relpath(p, root)
            with open(p, encoding="utf-8") as fh:
                for n, line in enumerate(fh, 1):
                    s = line.strip()
                    if s.startswith("//"):
                        continue
                    for m in lit.finditer(line):
                        out.append({"name": m.group(1), "file": rel, "line": n, "text": s[:200]})
json.dump(out, sys.stdout)
