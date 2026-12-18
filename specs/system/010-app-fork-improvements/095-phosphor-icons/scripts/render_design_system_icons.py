#!/usr/bin/env python3
"""Regenerate the Icons section of app/design-system/muesli-design-system.html from mapping.tsv.

The block lives between the icons:start and icons:end comments. Rerun after the mapping changes.
Usage: render_design_system_icons.py <mapping.tsv> <design-system.html> <phosphor upstream dir>
"""
import csv
import re
import sys
from pathlib import Path

mapping, html_path, upstream = sys.argv[1:4]
rows = list(csv.DictReader(open(mapping), delimiter="\t"))
html = Path(html_path).read_text()


def specimen(name, weight, size=20):
    if weight == "regular":
        path = Path(upstream) / "regular" / f"{name}.svg"
    else:
        path = Path(upstream) / weight / f"{name}-{weight}.svg"
    svg = path.read_text()
    match = re.search(r'<path[^>]*d="([^"]+)"', svg)
    if not match:
        raise SystemExit(f"no path in {path}")
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 256 256" aria-hidden="true" '
            f'style="display:inline-block;vertical-align:middle"><path fill="currentColor" d="{match.group(1)}"/></svg>')


specimens = "".join(
    f'<span style="display:inline-flex;flex-direction:column;align-items:center;gap:6px;font-size:11px;color:var(--text-secondary)">'
    f'{specimen(name, weight, 24)}<span>{name} · {weight}</span></span>'
    for name, weight in [
        ("magnifying-glass", "bold"), ("folder-simple", "bold"), ("microphone", "bold"),
        ("check", "bold"), ("check", "fill"), ("check", "regular"),
        ("play", "fill"), ("waveform", "bold"), ("gear-six", "bold"), ("x", "bold"),
    ]
)

mapping_rows = []
for row in rows:
    if row["source"] not in ("sf-symbol", "lucide-aiicon"):
        continue
    source = "SF Symbol" if row["source"] == "sf-symbol" else "Lucide"
    phosphor = row["phosphor_name"] or "none"
    weight = row["weight"] or "none"
    note = row["notes"].replace("&", "&amp;").replace("<", "&lt;")
    name = row["current_name"].replace("&", "&amp;").replace("<", "&lt;")
    mapping_rows.append(
        f'<tr><td>{source}</td><td><code>{name}</code></td><td><code>{phosphor}</code></td>'
        f'<td>{weight}</td><td>{row["changeable"]}</td><td>{note}</td></tr>'
    )

block = f'''<!-- icons:start -->
  <h3 id="icons">Phosphor icons</h3>
  <p class="section-desc">Skilled Transcriber draws every changeable glyph as a Phosphor vector (Phosphor Icons 2.1.1, a pinned <code>@phosphor-icons/core</code> subset). A Phosphor frame is 1.2 times the SF point size it replaces. Bold is the default line weight, Fill marks a state glyph and Regular is kept for display sizes of 24 points and up.</p>
  <div class="component-preview" style="display:flex;gap:18px;align-items:flex-end;flex-wrap:wrap">{specimens}</div>
  <table>
    <tr><th>Role</th><th>Value</th><th>Use</th></tr>
    <tr><td><code>glyphSmall</code></td><td>14</td><td>Menus, actions panel, list rows, badges</td></tr>
    <tr><td><code>glyphMedium</code></td><td>16</td><td>Sidebar, toolbar buttons, fields</td></tr>
    <tr><td><code>glyphLarge</code></td><td>20</td><td>Headers, chat header, sheet titles</td></tr>
    <tr><td><code>glyphDisplay</code></td><td>32</td><td>Empty states</td></tr>
    <tr><td><code>glyphWeightLine</code></td><td>Bold</td><td>Default line glyph</td></tr>
    <tr><td><code>glyphWeightState</code></td><td>Fill</td><td>Active or selected state glyph</td></tr>
    <tr><td><code>glyphWeightDisplay</code></td><td>Regular</td><td><code>glyphDisplay</code> only, 24 points and up</td></tr>
  </table>
  <p style="font-size:13px;color:var(--text-secondary);margin:12px 0">Names stored as SF symbols (meeting template icons, chat skill icons, <code>menu_bar_icon</code>) are translated on read through the table below with an SF Symbol fallback; stored data is never rewritten. The 17 weak matches compose the nearest glyph with a small badge that keeps the meaning. Custom marks (Vidshot, Time Turner, Quill) and system-owned art (app icon, status bar mark, App Shortcuts, <code>apple.logo</code>, other apps' icons, brand logos, native controls) stay as they are. A composed badge has a clear gap about one Bold stroke wide cut around it. The references, Untitled UI Buttons, Radix Accessible Icon and Phosphor Icons 2.1.1, are linked in the <a href="#icon">Icon</a> entry.</p>
  <table>
    <tr><th>Source</th><th>Current name</th><th>Phosphor glyph</th><th>Weight</th><th>Changeable</th><th>Notes</th></tr>
    {"".join(mapping_rows)}
  </table>
  <!-- icons:end -->'''

if "<!-- icons:start -->" in html:
    html = re.sub(r"<!-- icons:start -->.*?<!-- icons:end -->", lambda _: block, html, flags=re.S)
else:
    marker = "  <h3>Sidebar Navigation</h3>"
    if marker not in html:
        raise SystemExit("insertion marker not found in the design system HTML")
    html = html.replace(marker, block + "\n\n" + marker, 1)
Path(html_path).write_text(html)
print(f"Wrote the Icons section with {len(mapping_rows)} mapping rows")
