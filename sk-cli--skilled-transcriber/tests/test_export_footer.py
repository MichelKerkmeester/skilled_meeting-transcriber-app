#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""The export footer is a repository asset read by sk-cli--skilled-transcriber/scripts/export_notes.py, outside the app tree the app tests copy."""

import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FOOTER = ROOT / "assets" / "export-footer.txt"


class ExportFooterTests(unittest.TestCase):
    def test_footer_links_the_repository_not_the_unverified_domain(self):
        footer = FOOTER.read_text(encoding="utf-8")
        self.assertIn("https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app", footer)
        self.assertNotIn("skilled" + "transcriber.com", footer)


if __name__ == "__main__":
    unittest.main()
