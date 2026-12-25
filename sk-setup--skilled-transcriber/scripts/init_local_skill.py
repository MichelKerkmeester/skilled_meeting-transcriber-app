#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# MODULE: LOCAL SKILL SCAFFOLDER
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0

"""
Write a new sk-local--skilled-transcriber/ folder from this skill's templates.

Usage: python3 -I init_local_skill.py [--root DIR] [--dry-run]
Output: one line per file. Exit 0, or 1 when the folder exists, when git does not
        ignore it or when git already tracks a file in it. Nothing is overwritten.
"""

import argparse
import subprocess
import sys
from pathlib import Path

LOCAL_NAME = "sk-local--skilled-transcriber"
TEMPLATES = Path(__file__).resolve().parent.parent / "assets" / "templates"
SUFFIX = ".tmpl"


def git_problem(root: Path) -> str:
    """Say why git would pick the local skill up.

    Args:
        root: The repository root the local skill goes into.

    Returns:
        A one-line problem, or an empty string when the folder is safe or there is no repository.
    """
    def git(*args: str) -> "subprocess.CompletedProcess[str]":
        return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True)

    if git("rev-parse", "--is-inside-work-tree").returncode != 0:
        return ""
    if git("ls-files", "--", LOCAL_NAME).stdout.strip():
        return f"git already tracks files in {LOCAL_NAME}/"
    if git("check-ignore", "-q", f"{LOCAL_NAME}/SKILL.md").returncode != 0:
        return f"git does not ignore {LOCAL_NAME}/. Add /{LOCAL_NAME}/ to .gitignore first"
    return ""


def main() -> int:
    """Scaffold the local skill and return the exit status."""
    parser = argparse.ArgumentParser(description="Scaffold a git-ignored local skill.")
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    target = args.root / LOCAL_NAME
    problem = f"{target} already exists" if target.exists() else git_problem(args.root)
    if problem:
        print(f"FAIL  {problem}", file=sys.stderr)
        return 1
    for source in sorted(TEMPLATES.rglob("*" + SUFFIX)):
        relative = source.relative_to(TEMPLATES).as_posix()[:-len(SUFFIX)]
        relative = ".gitignore" if relative == "gitignore" else relative
        print(("would write  " if args.dry_run else "wrote  ") + f"{LOCAL_NAME}/{relative}")
        if not args.dry_run:
            path = target / relative
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(source.read_text(encoding="utf-8"), encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
