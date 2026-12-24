#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Unit tests for sk-cli--skilled-transcriber/scripts/collect_meetings.py canonical section parsing."""

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import collect_meetings as cm  # noqa: E402
import render_summary as rs  # noqa: E402

sys.path.insert(0, str(ROOT / "tests"))
from stand_in_cli import make_library  # noqa: E402


NOTES = """## Meeting Summary
* * *
A synthetic summary.

### In Short
* * *
- Short point.

### Action Items
* * *
**Owner One**
- [ ] First task.
- [ ] Second task.

**Team**
- [ ] Third task.

### Discussion Points
* * *
#### **Topic**
* * *
Body text.

### Decisions Made
* * *
- Decision one.
"""


class CollectTests(unittest.TestCase):
    def test_reads_two_and_three_hash_sections(self):
        sections = cm.split_sections(NOTES)
        self.assertIn("Meeting Summary", sections)
        self.assertIn("Discussion Points", sections)
        self.assertIn("Action Items", sections)
        self.assertIn("Decisions Made", sections)

    def test_open_actions_carries_owner_header_onto_lines(self):
        sections = cm.split_sections(NOTES)
        actions = cm.open_actions(sections, "")
        self.assertEqual(actions, [
            "- [ ] **Owner One:** First task.",
            "- [ ] **Owner One:** Second task.",
            "- [ ] **Team:** Third task.",
        ])

    def test_old_inline_owner_line_is_unchanged(self):
        sections = {"Action Items": "- [ ] **Owner One:** Old style task."}
        self.assertEqual(cm.open_actions(sections, ""), [
            "- [ ] **Owner One:** Old style task.",
        ])

    def test_a_section_that_keeps_its_own_lines_loses_no_open_task(self):
        # A quote, image or table makes the layout keep the lines, with the marks they were typed with.
        tasks = "* [ ] **Anna:** one\n+ [ ] **Ben**: two\n1. [ ] three\n2) [ ] four\n  - [ ] five\n* [x] done"
        for block in ("> note", "![plan](plan.png)", "| a | b |\n| - | - |"):
            with self.subTest(block=block):
                notes = f"## Meeting Summary\nText.\n\n### Action Items\n{tasks}\n\n{block}\n\n#### **Cleo:**\n- [ ] six"
                body, _ = rs.render_body({"formattedNotes": notes}, {}, {})
                self.assertIn("* [ ] ", body)
                for text in (notes, body):
                    self.assertEqual(cm.open_actions(cm.split_sections(text), "* [ ] mine\n* [x] ticked\n- [ ]"), [
                        "- [ ] **Anna:** one", "- [ ] **Ben**: two", "- [ ] three", "- [ ] four", "- [ ] five",
                        "- [ ] **Cleo:** six", "- [ ] mine (written notes)"])

    def test_a_heading_that_comes_twice_keeps_both_parts(self):
        sections = cm.split_sections("## Action Items\n- [ ] first\n## Blockers\n- x\n### Action Items\n- [ ] second")
        self.assertEqual(cm.open_actions(sections, ""), ["- [ ] first", "- [ ] second"])

    def test_a_start_time_with_fractions_and_a_library_without_open_items(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "transcriber.db"
            db = make_library(path)
            db.execute("INSERT INTO meetings (id, title, start_time, formatted_notes) "
                       "VALUES (1, 'Invented', '2026-12-02T09:00:00.250Z', 'Text')")
            db.commit()
            db.close()
            run = [sys.executable, "-I", str(ROOT / "scripts" / "collect_meetings.py"), "--db", str(path)]
            digest = subprocess.run(run, capture_output=True, text=True)
            self.assertIn("Invented (id 1", digest.stdout, digest.stderr)
            actions = subprocess.run([*run, "--open-actions"], capture_output=True, text=True)
            self.assertEqual(actions.stdout, "No open action items.\n")


if __name__ == "__main__":
    unittest.main()
