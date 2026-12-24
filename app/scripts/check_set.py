#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# MODULE: Check Screenshot Set
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
"""Check a screenshot set: every linked picture exists, every PNG is linked, the contact
sheet shows as many pictures as there are files, every table row has the cells its header has,
and no picture is blank.

Usage: python3 app/scripts/check_set.py app/assets/screenshots   (Pillow lives in the user site, so not -I)
Exit 0 when every check holds, 1 otherwise.
"""
import re
import sys
from pathlib import Path

from PIL import Image, ImageStat

VARIANCE_FLOOR = 20.0  # A flat, blank picture sits below this luminance variance.


def png_luma_variance(path: Path) -> float:
    """Luminance variance of the picture, from Pillow's grayscale statistics."""
    with Image.open(path) as image:
        return ImageStat.Stat(image.convert("L")).var[0]


def ragged_rows(text: str) -> list[str]:
    """Table rows whose cell count differs from their header's. Markdown drops the extra cells."""
    found = []
    header = None
    for number, line in enumerate(text.splitlines(), 1):
        if not line.startswith("|"):
            header = None
            continue
        cells = len(re.findall(r"(?<!\\)\|", line))
        if header is None:
            header = cells
        elif cells != header:
            found.append(f"line {number}: {cells - 1} cells under {header - 1}")
    return found


def main() -> int:
    root = Path(sys.argv[1])
    pngs = {p.relative_to(root).as_posix() for p in root.rglob("*.png")}
    linked = set()
    missing = []
    ragged = []
    for index in sorted(root.rglob("index.md")):
        ragged += [f"{index.relative_to(root)} {row}" for row in ragged_rows(index.read_text())]
        for target in re.findall(r"\]\(\./([^)]+\.png)\)", index.read_text()):
            rel = (index.parent.relative_to(root) / target).as_posix()
            linked.add(rel)
            if rel not in pngs:
                missing.append(f"{index.relative_to(root)} -> {target}")
    unlinked = sorted(pngs - linked)
    sheet_count = 0
    sheet_missing = []
    for sheet in sorted(root.rglob("contact-sheet.html")):
        for src in re.findall(r'<img src="([^"]+)"', sheet.read_text()):
            sheet_count += 1
            rel = (sheet.parent / src).resolve().relative_to(root.resolve()).as_posix()
            if rel not in pngs:
                sheet_missing.append(src)
    blank = []
    lowest = None
    for rel in sorted(pngs):
        variance = png_luma_variance(root / rel)
        if lowest is None or variance < lowest[0]:
            lowest = (variance, rel)
        if variance < VARIANCE_FLOOR:
            blank.append(f"{rel} variance={variance:.1f}")
    print(f"pngs={len(pngs)} linked={len(linked)} missing_links={len(missing)} unlinked={len(unlinked)}")
    print(f"contact_sheet_images={sheet_count} contact_sheet_missing={len(sheet_missing)}")
    print(f"blank={len(blank)} floor={VARIANCE_FLOOR} lowest={lowest[0]:.1f} ({lowest[1]})" if lowest else "blank=0")
    print(f"ragged_rows={len(ragged)}")
    for line in ragged + missing + [f"unlinked {u}" for u in unlinked] + [f"sheet-missing {s}" for s in sheet_missing] + blank:
        print("  " + line)
    ok = not ragged and not missing and not unlinked and not sheet_missing and not blank and sheet_count == len(pngs)
    print("RESULT: " + ("PASS" if ok else "FAIL"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
