#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# MODULE: Check Notice Lines Tests
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
"""Tests for check_notice_lines.py built in temporary folders."""
from __future__ import annotations

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

CHECKER = Path(__file__).resolve().parent / "check_notice_lines.py"
NATIVE = "app/native/sources/native-app"
ELEMENTS = f"{NATIVE}/resources/licenses/AI-Elements-NOTICE.txt"
ABOUT = f"{NATIVE}/about-acknowledgements.swift"
NOTICES = """# Notices

Our own code is under Apache-2.0, Copyright (c)
2026 Michel Kerkmeester.

- **Skilled Transcriber and its scripts** (`scripts/`): Copyright (c)
  2026 Michel Kerkmeester.
- **AI Elements** (`app/NOTICE`): Copyright 2026 Pranav Hari and
  contributors; source `obra/LLM.swift`.
- **Fonts** (`resources/fonts/*.ttf`): Copyright (c) 2016 The Inter Project Authors.
| `term` | MIT | Full notice in the Term section of app/NOTICE |

## Appendix

Files in lib/gone/ and app/gone/ of the package, lines 3-4.
"""


class NoticeLinesTest(unittest.TestCase):
    """One sound tree, changed by one fault per test."""

    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        (self.root / "scripts").mkdir()
        self.write("THIRD-PARTY-NOTICES", NOTICES)
        self.write("app/NOTICE", "Term\nCopyright (c) 2019 Somebody Else\n")
        self.write(f"{NATIVE}/resources/fonts/a.ttf", "")
        self.write(ELEMENTS, "AI Elements\nCopyright 2026 Pranav Hari and contributors\n")
        self.write(ABOUT, 'AboutAcknowledgement(id: "app", name: "Skilled Transcriber", copyright: "Copyright (c) 2026 Michel Kerkmeester")\n'
                          'AboutAcknowledgement(id: "x", name: "X", copyright: "Copyright 2026 Pranav Hari", noticePath: "NOTICE")\n')

    def write(self, path: str, text: str) -> None:
        target = self.root / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text, encoding="utf-8")

    def swap(self, path: str, old: str, new: str) -> None:
        text = (self.root / path).read_text(encoding="utf-8")
        self.assertIn(old, text)
        self.write(path, text.replace(old, new))

    def run_checker(self) -> tuple[int, str]:
        result = subprocess.run([sys.executable, "-I", str(CHECKER), "--root", str(self.root)], capture_output=True, text=True)
        return result.returncode, result.stdout

    def expect_fault(self, text: str) -> None:
        code, output = self.run_checker()
        self.assertEqual(code, 1, output)
        self.assertIn(text, output)
        self.assertNotIn("Traceback", output)

    def test_sound_tree_passes(self) -> None:
        self.assertEqual(self.run_checker(), (0, "notice_faults=0\n"))

    def test_product_name_on_third_party_line(self) -> None:
        self.swap("THIRD-PARTY-NOTICES", "Pranav Hari and\n  contributors", "Skilled Transcriber\n  contributors")
        self.expect_fault("credits Skilled Transcriber contributors")

    def test_owner_on_third_party_entry(self) -> None:
        self.swap("THIRD-PARTY-NOTICES", "2016 The Inter Project Authors", "2016 Michel Kerkmeester")
        self.expect_fault("a third-party entry credits Michel Kerkmeester")

    def test_product_name_in_bundled_notice(self) -> None:
        self.swap(ELEMENTS, "Pranav Hari", "Skilled Transcriber")
        self.expect_fault("no copyright line names Pranav Hari")

    def test_owner_in_app_notice(self) -> None:
        self.swap("app/NOTICE", "Somebody Else", "Michel Kerkmeester")
        self.expect_fault("app/NOTICE:1")

    def test_acknowledgement_credits_product(self) -> None:
        self.swap(ABOUT, "2026 Pranav Hari", "2026 Skilled Transcriber contributors")
        self.expect_fault("entry x credits this product")

    def test_acknowledgement_opens_missing_notice(self) -> None:
        self.swap(ABOUT, '"NOTICE"', '"GONE"')
        self.expect_fault("opens GONE")

    def test_moved_path(self) -> None:
        self.swap("THIRD-PARTY-NOTICES", "`scripts/`", "`scripts/`, `app/fork/`, `SKILL.md`")
        self.expect_fault("app/fork/ does not exist")
        self.expect_fault("SKILL.md does not exist")

    def test_line_number(self) -> None:
        self.swap("THIRD-PARTY-NOTICES", "in the Term section of app/NOTICE", "at app/NOTICE lines 19-46")
        self.expect_fault("name the section, not a line number")


if __name__ == "__main__":
    unittest.main()
