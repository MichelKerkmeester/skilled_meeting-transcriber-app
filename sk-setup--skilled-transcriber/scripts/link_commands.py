#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# MODULE: COMMAND LINKER
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0

"""
Link the commands in commands/transcriber/ into the folder an agent CLI reads.

Usage: python3 -I link_commands.py --runtime claude|opencode|pi [--target DIR]
       python3 -I link_commands.py --check [--target DIR]
Output: one line per link, starting with ok, linked, note or FAIL. --check changes nothing
        and calls a runtime without links a note. Exit 0, or 1 on any FAIL. An existing
        file is never replaced.
"""

import argparse
import os
import sys
from pathlib import Path
from typing import Dict, List, Tuple

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "commands" / "transcriber"
FOLDERS = {"claude": ".claude/commands", "opencode": ".opencode/commands", "pi": ".pi/prompts"}


def wanted_links(runtime: str, target: Path) -> Dict[Path, Path]:
    """Map each link path to the command file or folder it points at.

    Args:
        runtime: A key of FOLDERS.
        target: The folder the agent starts in.

    Returns:
        One folder link, or one link per command for Pi, which reads no subfolders.
    """
    folder = target / FOLDERS[runtime]
    if runtime == "pi":
        return {folder / f"transcriber-{source.name}": source for source in sorted(SOURCE.glob("*.md"))}
    return {folder / "transcriber": SOURCE}


def process(runtime: str, target: Path, check: bool) -> List[Tuple[str, str]]:
    """Check or create the links of one runtime and return the findings."""
    folder = target / FOLDERS[runtime]
    # A commands folder that links elsewhere belongs to another repository, so a link made there would land in it.
    if folder.resolve() != target.resolve() / FOLDERS[runtime]:
        return [("note" if check else "FAIL", f"{runtime}: {FOLDERS[runtime]} links to another folder, left alone")]
    links = wanted_links(runtime, target)
    if check and not any(os.path.lexists(link) for link in links):
        return [("note", f"{runtime}: no commands linked in {FOLDERS[runtime]}")]
    found = []
    for link, source in links.items():
        name = f"{runtime}: {link.relative_to(target)}"
        if link.exists() and link.resolve() == source.resolve():
            found.append(("ok", name))
        elif os.path.lexists(link):
            found.append(("FAIL", f"{name} exists and is something else"))
        elif check:
            found.append(("FAIL", f"{name} is missing"))
        else:
            folder.mkdir(parents=True, exist_ok=True)
            link.symlink_to(os.path.relpath(source, folder.resolve()))
            found.append(("linked", name))
    return found


def main() -> int:
    """Run the chosen mode and return the exit status."""
    parser = argparse.ArgumentParser(description="Link the Skilled Transcriber commands into an agent CLI.")
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--runtime", choices=sorted(FOLDERS))
    mode.add_argument("--check", action="store_true")
    parser.add_argument("--target", type=Path, default=ROOT)
    args = parser.parse_args()
    if not args.target.is_dir():
        print(f"FAIL  {args.target} is not a folder", file=sys.stderr)
        return 1
    found = []
    for runtime in FOLDERS if args.check else [args.runtime]:
        found += process(runtime, args.target, args.check)
    for kind, text in found:
        print(f"{kind:<8}{text}")
    return int(any(kind == "FAIL" for kind, _ in found))


if __name__ == "__main__":
    sys.exit(main())
