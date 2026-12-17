#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# MODULE: Check Readme Images Tests
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
"""Tests for check_readme_images.py built in temporary git repositories."""
from __future__ import annotations

import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

CHECKER = Path(__file__).resolve().parent / "check_readme_images.py"
IMAGE_ONE = "app/assets/screenshots/screens/dark/01-meetings-list.png"
IMAGE_MOVING = "app/assets/screenshots/screens/dark/19d-chat-answering.png"
UI_FILE = "app/muesli-native/sources/muesli-native-app/about-view.swift"
PREFIX = "app/assets/screenshots/screens/dark/"


def write_file(path: Path, content: str) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")
    return path


def run_git(root: Path, *args: str) -> str:
    result = subprocess.run(
        [
            "git",
            "-C",
            str(root),
            "-c",
            "user.name=Test",
            "-c",
            "user.email=test@example.com",
            "-c",
            "commit.gpgsign=false",
            *args,
        ],
        capture_output=True,
        text=True,
        check=True,
    )
    return result.stdout.strip()


def run_checker(root: Path) -> tuple[int, str]:
    result = subprocess.run(
        [sys.executable, "-I", str(CHECKER), "--root", str(root)],
        capture_output=True,
        text=True,
    )
    return result.returncode, (result.stdout or "") + (result.stderr or "")


class CheckReadmeImagesTest(unittest.TestCase):
    def setUp(self) -> None:
        self._temp = tempfile.TemporaryDirectory()
        self.addCleanup(self._temp.cleanup)
        self.root = Path(self._temp.name)
        run_git(self.root, "init", "-q")
        write_file(self.root / UI_FILE, "let version = 1\n")
        run_git(self.root, "add", UI_FILE)
        run_git(self.root, "commit", "-q", "-m", "base")
        self.base_commit = run_git(self.root, "rev-parse", "HEAD")
        write_file(self.root / UI_FILE, "let version = 2\n")
        run_git(self.root, "add", UI_FILE)
        run_git(self.root, "commit", "-q", "-m", "ui")
        self.ui_head = run_git(self.root, "rev-parse", "HEAD")
        (self.root / IMAGE_ONE).parent.mkdir(parents=True, exist_ok=True)
        (self.root / IMAGE_ONE).write_bytes(b"one")
        (self.root / IMAGE_MOVING).write_bytes(b"moving")
        self.index = self.root / "app/assets/screenshots/screens/index.md"
        self._write_index(self.ui_head)
        self.readme = self.root / "README.md"
        write_file(
            self.readme,
            "# Demo\n\n"
            f"![Hero]({IMAGE_ONE})\n\n"
            f'<img src="{IMAGE_ONE}" alt="Hero again" width="900" />\n',
        )

    def _write_index(self, head: str) -> None:
        write_file(
            self.index,
            "# Screen captures\n\n"
            f"Head: {head}\n\n"
            "| Shot | State | Size | Moving | Picture |\n"
            "|---|---|---|---|---|\n"
            "| 01-meetings-list | Meetings list | 1225x800 | - | [dark](./dark/01-meetings-list.png) |\n"
            "| 19d-chat-answering | Chat answering | 1225x800 | moving | [dark](./dark/19d-chat-answering.png) |\n",
        )

    def test_good_readme_passes_with_external_images_ignored(self) -> None:
        write_file(
            self.readme,
            (self.root / "README.md").read_text(encoding="utf-8")
            + "\n![Badge](https://img.shields.io/badge/license-MIT-green)\n",
        )
        code, output = run_checker(self.root)
        self.assertEqual(code, 0, output)
        self.assertIn("readme_images=2 missing=0 unlisted=0 moving=0 stale=0", output)
        self.assertIn("RESULT: PASS", output)

    def test_missing_image_fails(self) -> None:
        write_file(self.readme, f"![Missing]({PREFIX}done-check-missing.png)\n")
        code, output = run_checker(self.root)
        self.assertEqual(code, 1, output)
        self.assertIn("RESULT: FAIL", output)
        self.assertRegex(output, r"\bmissing=1\b")

    def test_unlisted_shot_fails(self) -> None:
        target = self.root / PREFIX / "done-check-unlisted.png"
        shutil.copyfile(self.root / IMAGE_ONE, target)
        write_file(self.readme, f"![Unlisted]({PREFIX}done-check-unlisted.png)\n")
        code, output = run_checker(self.root)
        self.assertEqual(code, 1, output)
        self.assertIn("RESULT: FAIL", output)
        self.assertRegex(output, r"\bunlisted=1\b")

    def test_moving_shot_fails(self) -> None:
        write_file(self.readme, f"![Moving]({IMAGE_MOVING})\n")
        code, output = run_checker(self.root)
        self.assertEqual(code, 1, output)
        self.assertIn("RESULT: FAIL", output)
        self.assertRegex(output, r"\bmoving=1\b")

    def test_stale_index_head_fails(self) -> None:
        self._write_index(self.base_commit)
        code, output = run_checker(self.root)
        self.assertEqual(code, 1, output)
        self.assertIn("RESULT: FAIL", output)
        self.assertRegex(output, r"\bstale=1\b")

    def test_newer_index_head_passes(self) -> None:
        write_file(self.root / "notes.txt", "later\n")
        run_git(self.root, "add", "notes.txt")
        run_git(self.root, "commit", "-q", "-m", "docs")
        newer = run_git(self.root, "rev-parse", "HEAD")
        self._write_index(newer)
        code, output = run_checker(self.root)
        self.assertEqual(code, 0, output)
        self.assertIn("RESULT: PASS", output)
        self.assertTrue(re.search(r"stale=0", output))


if __name__ == "__main__":
    unittest.main()
