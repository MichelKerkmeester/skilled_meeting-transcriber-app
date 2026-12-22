#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Unit tests for sk-cli--skilled-transcriber/scripts/collect_meetings.py canonical section parsing."""

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import collect_meetings as cm  # noqa: E402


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


if __name__ == "__main__":
    unittest.main()
