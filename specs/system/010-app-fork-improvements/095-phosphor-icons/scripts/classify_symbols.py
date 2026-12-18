#!/usr/bin/env python3
"""Keep the literal occurrences that are SF Symbol uses, by name shape and nearby context."""
import json, re, sys, os
lits = json.load(open(sys.argv[1])); valid = set(open(sys.argv[2]).read().split()); root = sys.argv[3]
kw = re.compile(r'systemName|systemImage|systemSymbolName|[sS]ymbol|[iI]con|glyph|Glyph|Image\(|image:')
decl = re.compile(r'^\s*(?:@\w+\s+)*(?:(?:private|fileprivate|public|internal|static|nonisolated|override)\s+)*(?:var|func|let|case)\s+(\w+)')
cache = {}
def lines(f):
    if f not in cache: cache[f] = open(os.path.join(root, f), encoding="utf-8").read().split("\n")
    return cache[f]
kept, dropped = [], []
for o in lits:
    if o["name"] not in valid: continue
    why = None
    if "." in o["name"]: why = "dotted"
    elif kw.search(o["text"]): why = "line"
    else:
        L = lines(o["file"])
        for i in range(o["line"] - 2, max(-1, o["line"] - 40), -1):
            m = decl.match(L[i])
            if m and not L[i].lstrip().startswith("case"):
                if re.search(r'[sS]ymbol|[iI]con|[gG]lyph|[iI]mage', m.group(1)): why = "decl:" + m.group(1)
                break
    t = o["text"]; q = '"' + o["name"] + '"'
    if re.search(r'(?:\bid|title|name|commandName|stage|kind|glyph):\s*' + re.escape(q), t): why = None
    if o["file"].endswith("computer-use-executor.swift"): why = None
    if "KeyCap(glyph:" in t or "glyphs.append" in t or o["file"].endswith("shortcuts-table-layout.swift"): why = None
    if re.search(r'case \d+: return "', t): why = None
    if not why and ("hoverButton(" in t or o["file"].endswith("local-storage-usage-view.swift") and t.startswith("(.")
                    or o["file"].endswith("menu-bar-icon-renderer.swift") and t.startswith("(\"")
                    or re.search(r'\?\s*"[a-z0-9.]+\.[a-z0-9.]+"\s*:\s*' + re.escape(q) + '|' + re.escape(q) + r'\s*:\s*"[a-z0-9]+\.[a-z0-9.]+"', t)):
        why = "context"
    if o["file"].endswith("computer-use-executor.swift"): why = None
    (kept if why else dropped).append(dict(o, why=why))
json.dump({"kept": kept, "dropped": dropped}, open(sys.argv[4], "w"), indent=1)
print(len(kept), len({k['name'] for k in kept}), len(dropped))
