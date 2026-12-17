#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# MODULE: Check Readme Images
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
"""Check the README screenshots against the fixture-only screenshot library.

Usage: python3 -I check_readme_images.py --root <folder>
Output: Finding rows, a readme_images summary line and RESULT: PASS or RESULT: FAIL.
"""
from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
from pathlib import Path
from typing import Optional, Sequence

_MARKDOWN_IMAGE_RE = re.compile(r'!\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)')
_HTML_IMAGE_RE = re.compile(r'<img\b[^>]*\bsrc\s*=\s*["\']([^"\']+)["\']', re.IGNORECASE)
_INDEX_ROW_HEADER = "Shot"
_HEAD_RE = re.compile(r"(?m)^Head:\s*([0-9a-f]{7,40})\b")
_LIBRARY_PREFIX = "app/assets/screenshots/screens/dark/"
_UI_PATH = "app/muesli-native/sources/muesli-native-app"


def _read_text(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def _image_refs(text: str) -> list[str]:
    refs = _MARKDOWN_IMAGE_RE.findall(text)
    refs.extend(_HTML_IMAGE_RE.findall(text))
    return refs


def _is_local(ref: str) -> bool:
    return not ref.startswith(("http://", "https://", "//", "data:", "#"))


def _index_rows(text: str) -> dict[str, list[str]]:
    rows: dict[str, list[str]] = {}
    for line in text.splitlines():
        if not line.startswith("|"):
            continue
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
        if len(cells) < 5 or cells[0] == _INDEX_ROW_HEADER:
            continue
        if not (set(cells[0]) - set("-: ")):
            continue
        rows[cells[0]] = cells
    return rows


def _git(root: Path, *args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["git", "-C", str(root), *args],
        capture_output=True,
        text=True,
    )


def _is_stale(root: Path, head: Optional[str]) -> bool:
    if not head:
        return True
    exists = _git(root, "cat-file", "-e", f"{head}^{{commit}}")
    if exists.returncode != 0:
        return True
    newest = _git(root, "rev-list", "-1", "HEAD", "--", _UI_PATH)
    ui_head = newest.stdout.strip()
    if newest.returncode != 0 or not ui_head:
        return True
    if ui_head == head:
        return False
    ancestor = _git(root, "merge-base", "--is-ancestor", ui_head, head)
    return ancestor.returncode != 0


def _normalize(root: Path, document: Path, ref: str) -> str:
    raw = ref.split("#", 1)[0].split("?", 1)[0]
    target = Path(raw)
    if target.is_absolute():
        resolved = Path(os.path.normpath(str(target)))
    else:
        resolved = Path(os.path.normpath(str(document.parent / target)))
    try:
        relative = resolved.relative_to(root)
        return relative.as_posix()
    except ValueError:
        return os.path.relpath(str(resolved), str(root)).replace(os.sep, "/")


def main(argv: Optional[Sequence[str]] = None) -> int:
    parser = argparse.ArgumentParser(description="Check README images against the screenshot library.")
    parser.add_argument("--root", default=".", help="Repository root folder.")
    args = parser.parse_args(argv)
    root = Path(args.root).resolve()

    documents = [root / "README.md"]
    app_readme = root / "app" / "README.md"
    if app_readme.is_file():
        documents.append(app_readme)

    index_path = root / "app" / "assets" / "screenshots" / "screens" / "index.md"
    index_text = _read_text(index_path)
    rows = _index_rows(index_text)
    head_match = _HEAD_RE.search(index_text)

    missing: list[str] = []
    unlisted: list[str] = []
    moving: list[str] = []
    total = 0

    for document in documents:
        if not document.is_file():
            if document == root / "README.md":
                missing.append("README.md")
            continue
        for ref in _image_refs(_read_text(document)):
            if not _is_local(ref):
                continue
            total += 1
            relative = _normalize(root, document, ref)
            if not (root / relative).is_file():
                missing.append(relative)
                continue
            if not relative.startswith(_LIBRARY_PREFIX) or not relative.endswith(".png"):
                unlisted.append(relative)
                continue
            shot = relative[len(_LIBRARY_PREFIX):-4]
            if not shot or "/" in shot:
                unlisted.append(relative)
                continue
            row = rows.get(shot)
            if not row or f"./dark/{shot}.png" not in row[-1]:
                unlisted.append(relative)
                continue
            if len(row) >= 4 and row[3].strip().lower() == "moving":
                moving.append(relative)

    stale = _is_stale(root, head_match.group(1) if head_match else None)

    for label, values in (("missing", missing), ("unlisted", unlisted), ("moving", moving)):
        for value in values:
            print(f"{label}: {value}")
    if stale:
        print("stale: index Head is older than the newest UI commit")

    print(
        f"readme_images={total} missing={len(missing)} unlisted={len(unlisted)} "
        f"moving={len(moving)} stale={1 if stale else 0}"
    )
    ok = not (missing or unlisted or moving or stale)
    print("RESULT: PASS" if ok else "RESULT: FAIL")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
