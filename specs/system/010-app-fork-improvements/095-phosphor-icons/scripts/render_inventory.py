#!/usr/bin/env python3
"""Render the per-surface icon tables of research/inventory.md from the classified literals and AIIcon uses."""
import collections, json, re, sys
classified, aiicon_uses = sys.argv[1:3]
SURFACES = [
 ("App Shortcuts (system-owned)", r"mue" r"sli-app-shortcuts"),
 ("Sidebar and navigation", r"sidebar|meetings-column|dashboard-"),
 ("Meetings list and Today", r"meetings-(view|list|today)|meeting-list-item|today-finished|stats-header|activity-|meeting-join|meeting-now|meeting-preparation"),
 ("Meeting page and player", r"meeting-(detail|notes|media|recording-player|capture|participants|speaker|dropped|screen-source)|transcript-|live-transcript|floating-meeting"),
 ("Chat and AI elements", r"chat|ai-|quill-assistant"),
 ("Recording indicators, notch and menu bar", r"notch|floating-indicator|recording-|menu-bar|status-bar|notification|feedback-capture"),
 ("Search panel", r"search"),
 ("Dictations and Dictionary", r"dictation|dictionary"),
 ("People", r"people|person-"),
 ("Templates and prompts", r"template|cleanup-prompts|transcriber-history-skill"),
 ("Models", r"models"),
 ("Settings, onboarding and permissions", r"settings|onboarding|permission|calendar-integration|cotypist|shortcuts|iphone-bridge|granola|feature-tour|target-application"),
 ("Time Turner, Insights and Terminal", r"time-turner|insights|agent-terminal|local-storage|visual-memory"),
 ("Shared components and other", r"."),
]
def surface(f):
    base = f.split("/")[-1]
    for name, pat in SURFACES:
        if re.search(pat, base): return name
rows = [(k["name"], k["file"].split("/sources/")[-1], k["line"], "SF") for k in json.load(open(classified))["kept"]]
for l in open(aiicon_uses):
    f, n, c = l.strip().split(":")
    rows.append(("AIIcon ." + c, f.split("/sources/")[-1], int(n), "Lucide"))
by = collections.defaultdict(lambda: collections.defaultdict(list))
for name, f, n, kind in rows: by[surface(f)][name].append(f"{f}:{n}")
out = []
for s, _ in SURFACES:
    if s not in by: continue
    g = by[s]
    out.append(f"### {s}\n\n{sum(len(v) for v in g.values())} uses of {len(g)} names.\n\n| Icon | Uses | References |\n| --- | --- | --- |")
    for name in sorted(g, key=lambda x: (-len(g[x]), x)):
        refs = sorted(g[name], key=lambda r: (r.rsplit(":", 1)[0], int(r.rsplit(":", 1)[1])))
        out.append(f"| `{name}` | {len(refs)} | " + ", ".join(f"`{r.replace('native-app/', '')}`" for r in refs) + " |")
    out.append("")
print("\n".join(out))
