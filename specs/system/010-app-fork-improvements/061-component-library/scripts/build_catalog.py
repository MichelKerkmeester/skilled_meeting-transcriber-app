#!/usr/bin/env python3
"""Build the component index and contact sheets from a screenshot manifest.

Usage: build_catalog.py <repo-root> <screenshots-root> [<head-sha>]

Reads manifest.tsv written by ScreenshotReferenceRenderTests, groups every component gallery by
the tier its manifest entry names, writes app/assets/screenshots/components/index.md and the two
contact sheets (screens and components), and refreshes the Head line of the screens index.
"""
import json
import re
import sys
from pathlib import Path


def read_rows(index_path: Path) -> dict[str, list[str]]:
    rows: dict[str, list[str]] = {}
    if not index_path.is_file():
        return rows
    for line in index_path.read_text().splitlines():
        if not line.startswith("|"):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) < 5 or cells[0] in ("#", "Shot") or not cells[0].isdigit():
            continue
        rows[cells[1]] = cells
    return rows


def main() -> int:
    repo = Path(sys.argv[1]).resolve()
    shots = Path(sys.argv[2]).resolve()
    head = sys.argv[3] if len(sys.argv) > 3 else ""
    manifest_path = shots / "manifest.tsv"
    if not manifest_path.is_file():
        print(f"missing {manifest_path}")
        return 1
    manifest_rows = []
    for line in manifest_path.read_text().splitlines()[1:]:
        cells = line.split("\t")
        if len(cells) >= 8:
            manifest_rows.append(cells)
    components = json.loads((repo / "app/design-system/components.json").read_text())["components"]
    by_gallery: dict[str, dict] = {}
    for component in components:
        gallery = component.get("gallery")
        if gallery and gallery not in by_gallery:
            by_gallery[gallery] = component

    comp_dir = shots / "components"
    screen_dir = shots / "screens"
    comp_index = comp_dir / "index.md"
    old_rows = read_rows(comp_index)

    comp_shots = [r for r in manifest_rows if r[0] == "components" and r[2] == "dark"]
    screen_shots = [r for r in manifest_rows if r[0] == "screens" and r[2] == "dark"]
    # Include every png on disk even if an older manifest missed it.
    names = {r[1]: r for r in comp_shots}
    for png in sorted((comp_dir / "dark").glob("*.png")):
        names.setdefault(png.stem, ["components", png.stem, "dark", f"components/dark/{png.name}", "", "", "", ""])

    def tier_of(name: str) -> int:
        component = by_gallery.get(name)
        return component.get("tier", 1) if component else 1

    def component_of(name: str) -> str:
        component = by_gallery.get(name)
        return component["name"] if component else name

    def file_of(name: str) -> str:
        component = by_gallery.get(name)
        return f"`app/muesli-native/sources/muesli-native-app/{component['file']}`" if component and component.get("file") else ""

    tiers: dict[int, list[str]] = {1: [], 2: []}
    for name in sorted(names):
        tiers.setdefault(tier_of(name), []).append(name)

    lines = [
        "---",
        'title: "Skilled Transcriber component reference"',
        'description: "Every shared component of the Skilled Transcriber main window, grouped by tier, each with its source file, its states and its gallery picture, in the one Dark appearance."',
        "trigger_phrases:",
        '  - "Skilled Transcriber components"',
        '  - "Skilled Transcriber design system pictures"',
        "importance_tier: normal",
        "contextType: reference",
        "version: 1.1.0.0",
        "---",
        "",
        "# Component reference",
        "",
        f"Head: {head}" if head else "Head: current working tree",
        "tree: the working tree at that commit, drawn in the test host with the fixture harness",
        "app: Skilled Transcriber 0.1.1.0 (the fork), drawn at 100 percent zoom, 1x pixels",
        f"pictures: {len(names)} component galleries, grouped by tier and stored under `dark/`",
        "font: Inter, bundled with the app; Phosphor icons for glyphs",
        "",
        "Each picture is one gallery of a shared component: every variant, size and state the component takes, including the forced hover, pressed, focused, disabled and selected looks read through `MuesliForcedInteractionState`.",
        "",
        "The component manifest in `app/design-system/components.json` names each component, its tier, its variants and its doc page under `app/design-system/components/`.",
        "",
    ]
    for tier in sorted(tiers):
        lines.append(f"## Tier {tier}")
        lines.append("")
        lines.append("| # | Gallery | Component | File | Inputs | States | Roles | Picture |")
        lines.append("|---|---|---|---|---|---|---|---|")
        for index, name in enumerate(sorted(tiers[tier]), start=1):
            row = old_rows.get(name)
            state = (row[4] if row and len(row) >= 5 else "") or names[name][7] if len(names[name]) >= 8 else ""
            inputs = row[3] if row and len(row) >= 4 else "variants, sizes and forced states"
            roles = row[5] if row and len(row) >= 6 else "MuesliTheme semantic roles and component tokens"
            lines.append(
                f"| {index} | {name} | {component_of(name)} | {file_of(name)} | {inputs} | {state} | {roles} | [dark](./dark/{name}.png) |"
            )
        lines.append("")
    comp_index.write_text("\n".join(lines) + "\n")

    # Component contact sheet, grouped by tier.
    html = [
        "<!DOCTYPE html>",
        '<html lang="en">',
        "<head>",
        '<meta charset="utf-8">',
        '<title>Skilled Transcriber component galleries</title>',
        "<style>",
        "body{font-family:Inter,-apple-system,sans-serif;background:#0F0D0B;color:#FFFFFF;padding:24px}",
        "h1{font-size:24px;margin-bottom:8px}h2{font-size:16px;margin:28px 0 12px;color:#B4B4B5}",
        ".grid{display:flex;flex-wrap:wrap;gap:16px}.tile{width:320px;background:#181513;border:1px solid rgba(255,255,255,.19);border-radius:8px;padding:10px}",
        "img{max-width:100%;height:auto;display:block;border-radius:4px}.name{font-size:12px;font-weight:600;margin-bottom:6px}",
        "</style>",
        "</head>",
        "<body>",
        "<h1>Component galleries</h1>",
        f'<p>{len(names)} galleries grouped by tier. <a href="index.md">Index</a></p>',
    ]
    for tier in sorted(tiers):
        html.append(f"<h2>Tier {tier}</h2>")
        html.append('<div class="grid">')
        for name in sorted(tiers[tier]):
            html.append(f'<div class="tile"><div class="name">{component_of(name)} · {name}</div><img src="dark/{name}.png" alt="{name}"></div>')
        html.append("</div>")
    html.extend(["</body>", "</html>"])
    (comp_dir / "contact-sheet.html").write_text("\n".join(html) + "\n")

    # Screen contact sheet, screens only, so each picture appears once across both sheets.
    screen_names = sorted({r[1] for r in screen_shots})
    for png in sorted((screen_dir / "dark").glob("*.png")):
        if png.stem not in screen_names:
            screen_names.append(png.stem)
    screen_names = sorted(set(screen_names))
    shtml = [
        "<!DOCTYPE html>",
        '<html lang="en">',
        "<head>",
        '<meta charset="utf-8">',
        '<title>Skilled Transcriber screenshots</title>',
        "<style>",
        "body{font-family:Inter,-apple-system,sans-serif;background:#0F0D0B;color:#FFFFFF;padding:24px}",
        "h1{font-size:24px;margin-bottom:8px}.grid{display:flex;flex-wrap:wrap;gap:16px}",
        ".tile{width:300px;background:#181513;border:1px solid rgba(255,255,255,.19);border-radius:8px;padding:8px}",
        "img{max-width:100%;height:auto;display:block;border-radius:4px}.name{font-size:11px;margin-bottom:4px}",
        "</style>",
        "</head>",
        "<body>",
        "<h1>Screen captures</h1>",
        f'<p>{len(screen_names)} screen states. Component galleries are on the <a href="../components/contact-sheet.html">component contact sheet</a>.</p>',
        '<div class="grid">',
    ]
    for name in screen_names:
        shtml.append(f'<div class="tile"><div class="name">{name}</div><img src="dark/{name}.png" alt="{name}"></div>')
    shtml.extend(["</div>", "</body>", "</html>"])
    (screen_dir / "contact-sheet.html").write_text("\n".join(shtml) + "\n")

    # Refresh the screens index head and make sure every screen png is linked.
    screen_index = screen_dir / "index.md"
    if screen_index.is_file():
        text = screen_index.read_text()
        text = re.sub(r"(?m)^Head: .*$", f"Head: {head}" if head else "Head: current working tree", text, count=1)
        linked = {m.group(1) for m in re.finditer(r"\]\(\./dark/([^)]+)\.png\)", text)}
        states = {r[1]: r[7] if len(r) >= 8 else "" for r in screen_shots}
        missing_rows = [name for name in screen_names if name not in linked]
        if missing_rows:
            rows = []
            for name in missing_rows:
                state = states.get(name, name).replace("|", "/")
                rows.append(f"| {name} | {state} | see picture | - | [dark](./dark/{name}.png) |")
            text = text.rstrip() + "\n" + "\n".join(rows) + "\n"
        screen_index.write_text(text)
    print(f"components={len(names)} screens={len(screen_names)} head={head}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
