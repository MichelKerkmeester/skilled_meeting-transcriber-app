#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# MODULE: Check Notice Lines
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
"""Check who the copyright lines credit and that the notices point at things that exist.

A rename can put this product's name on the work of somebody else, and a move can leave a notice
pointing at an empty place. Both pass a check that only looks for the presence of a name.

Usage: check_notice_lines.py --root PATH
Output: one line per fault, then "notice_faults=<n>". Exit 0 without a fault, 1 with one.
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

PRODUCT = "Skilled Transcriber"
OWNER = "Michel Kerkmeester"
NOTICES = "THIRD-PARTY-NOTICES"
APPENDIX = "## Appendix"
RESOURCES = "app/native/sources/native-app"
ABOUT = f"{RESOURCES}/about-acknowledgements.swift"
AI_ELEMENTS = f"{RESOURCES}/resources/licenses/AI-Elements-NOTICE.txt"
AI_ELEMENTS_AUTHOR = "Pranav Hari"
# Entries of our own work, the only ones that may name the owner of this repository.
OWN_ENTRIES = ("our own code", f"- **{PRODUCT}", "- **Root skill assets")
COPYRIGHT = re.compile(r"(?:copyright|\(c\)|©)", re.IGNORECASE)
PATHS = re.compile(r"(?<![\w./@-])((?:app|scripts|specs|references|assets|resources|changelog|feature-catalog|"
                   r"manual-testing-playbook|sk-[a-z]+--[a-z-]+)/[^\s`|;,)]*|(?:SKILL|ROUTER|USER-GUIDE)\.md)")
LINE_REFERENCE = re.compile(r"\blines?\s+\d+(?:\s*-\s*\d+)?")


def entries(text: str) -> list[tuple[int, str]]:
    """Split a notices text into paragraphs, list entries and table rows with their first line."""
    found: list[tuple[int, str]] = []
    for number, line in enumerate(text.splitlines(), 1):
        if not line.strip() or line.startswith(("- ", "|", "#")) or not found or not found[-1][1]:
            found.append((number, line.strip()))
        else:
            found[-1] = (found[-1][0], found[-1][1] + " " + line.strip())
    return [(number, entry) for number, entry in found if entry]


def owner_faults(name: str, text: str, own: tuple[str, ...]) -> list[str]:
    """Name each copyright line that credits this product for work that is not marked as its own."""
    faults = []
    for number, entry in entries(text):
        if not COPYRIGHT.search(entry):
            continue
        if re.search(rf"{PRODUCT} (?:contributors|authors)", entry):
            faults.append(f"{name}:{number}: a copyright line credits {PRODUCT} contributors")
        elif OWNER in entry and not any(mark.lower() in entry.lower() for mark in own):
            faults.append(f"{name}:{number}: a third-party entry credits {OWNER}")
    return faults


def path_faults(root: Path, text: str) -> list[str]:
    """Name each path of the notices that is gone, and each line number, which drifts unseen."""
    faults = []
    for number, line in enumerate(text.split(APPENDIX)[0].splitlines(), 1):
        for found in PATHS.findall(line):
            path = found.rstrip(".:")
            bases = [root, root / RESOURCES]
            if not any(any(base.glob(path)) if "*" in path else (base / path).exists() for base in bases):
                faults.append(f"{NOTICES}:{number}: {path} does not exist")
        if LINE_REFERENCE.search(line):
            faults.append(f"{NOTICES}:{number}: name the section, not a line number")
    return faults


def about_faults(root: Path, text: str) -> list[str]:
    """Check the acknowledgements the app shows: who they credit and which notice they open."""
    faults = []
    for block in text.split("AboutAcknowledgement(")[1:]:
        entry = re.search(r'id: "([^"]*)"', block)
        credit = re.search(r'copyright: "([^"]*)"', block)
        notice = re.search(r'noticePath: "([^"]*)"', block)
        identity = entry.group(1) if entry else "unknown"
        if credit and (f"{PRODUCT} contributors" in credit.group(1)
                       or (OWNER in credit.group(1) and f'name: "{PRODUCT}"' not in block and "AppIdentity.displayName" not in block)):
            faults.append(f"{ABOUT}: entry {identity} credits this product")
        if notice and not any((base / notice.group(1)).exists() for base in (root / "app", root)):
            faults.append(f"{ABOUT}: entry {identity} opens {notice.group(1)}, which does not exist")
    return faults


def check(root: Path) -> list[str]:
    """Return every fault of the notice files below a repository root."""
    faults = []
    notices = (root / NOTICES).read_text(encoding="utf-8")
    faults += owner_faults(NOTICES, notices, OWN_ENTRIES)
    faults += path_faults(root, notices)
    # The files that carry the notices of others never name the owner in a copyright line.
    others = [root / "app/NOTICE", *sorted((root / RESOURCES / "resources/licenses").glob("*"))]
    for path in others:
        if path.is_file():
            faults += owner_faults(str(path.relative_to(root)), path.read_text(encoding="utf-8", errors="replace"), ())
    elements = root / AI_ELEMENTS
    if elements.is_file() and not re.search(rf"^Copyright.*{AI_ELEMENTS_AUTHOR}", elements.read_text(encoding="utf-8"), re.MULTILINE):
        faults.append(f"{AI_ELEMENTS}: no copyright line names {AI_ELEMENTS_AUTHOR}")
    about = root / ABOUT
    if about.is_file():
        faults += about_faults(root, about.read_text(encoding="utf-8"))
    return faults


def main() -> int:
    """Print the faults and their count."""
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--root", type=Path, required=True)
    faults = check(parser.parse_args().root.resolve())
    for fault in faults:
        print(fault)
    print(f"notice_faults={len(faults)}")
    return 1 if faults else 0


if __name__ == "__main__":
    sys.exit(main())
