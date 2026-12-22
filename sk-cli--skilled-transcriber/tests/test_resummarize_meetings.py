#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# COMPONENT: BATCH MEETING RESUMMARIZATION TESTS
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0

"""Unit tests for sk-cli--skilled-transcriber/scripts/resummarize_meetings.py using synthetic data."""

import sqlite3
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import resummarize_meetings as rm  # noqa: E402

TEMPLATES = {
    rm.MEETING_TEMPLATE_ID: {
        "id": rm.MEETING_TEMPLATE_ID, "name": "Meeting", "kind": "custom",
        "prompt": "Meeting template",
    },
    rm.DAILY_TEMPLATE_ID: {
        "id": rm.DAILY_TEMPLATE_ID, "name": "Daily", "kind": "custom",
        "prompt": "Daily template",
    },
}


def make_db():
    con = sqlite3.connect(":memory:")
    con.executescript("""
    CREATE TABLE meeting_folders (id INTEGER PRIMARY KEY, name TEXT, parent_id INTEGER);
    CREATE TABLE meetings (
      id INTEGER PRIMARY KEY, title TEXT, folder_id INTEGER, raw_transcript TEXT,
      formatted_notes TEXT, manual_notes TEXT, deleted_at TEXT
    );
    CREATE TABLE meeting_participants (
      meeting_id INTEGER, display_name TEXT, is_suppressed INTEGER
    );
    INSERT INTO meeting_folders VALUES (1, 'Dailies', NULL);
    INSERT INTO meeting_folders VALUES (2, 'D. Growth', 1);
    INSERT INTO meeting_folders VALUES (3, 'Roadmap Planning', NULL);
    INSERT INTO meetings VALUES (1, 'Daily', 2, '[00:00:01] A: hi', 'old', '', NULL);
    INSERT INTO meetings VALUES (2, 'Weekly', 3, '[00:00:01] A: hi', 'old', '', NULL);
    INSERT INTO meetings VALUES (3, 'Empty', 3, '   ', '', '', NULL);
    INSERT INTO meetings VALUES (4, 'Deleted', 3, 'some transcript', 'old', '', '2026-01-01');
    INSERT INTO meeting_participants VALUES (1, 'Taylor', 0);
    INSERT INTO meeting_participants VALUES (1, 'Unnamed contact', 0);
    INSERT INTO meeting_participants VALUES (1, 'taylor@example.com', 0);
    INSERT INTO meeting_participants VALUES (1, 'Taylor', 0);
    """)
    return con


DAILY_OK = """## Meeting Summary
***
Daily.
## In Short
***
- Point.
### Action Items
***
- [ ] Task.
### Progress Updates
***
- Update.
### Blockers
***
- None.
### Decisions Made
***
- Decision.
"""


class ResummarizeTests(unittest.TestCase):
    def test_targets_skip_deleted_empty_and_excluded(self):
        con = make_db()
        self.assertEqual(rm.target_ids(con), [1, 2])
        self.assertEqual(rm.target_ids(con, [2]), [1])

    def test_template_mapping_uses_dailies_folder_tree(self):
        con = make_db()
        daily, path = rm.template_for_meeting(con, 1, TEMPLATES)
        self.assertEqual(daily["name"], "Daily")
        self.assertEqual(path, "Dailies / D. Growth")
        weekly, path2 = rm.template_for_meeting(con, 2, TEMPLATES)
        self.assertEqual(weekly["name"], "Meeting")
        self.assertEqual(path2, "Roadmap Planning")

    def test_participant_filter_and_roster_format(self):
        con = make_db()
        self.assertEqual(rm.participant_names(con, 1), ["Taylor"])
        lines = rm.roster_lines(["Taylor"])
        self.assertEqual(lines, ["- <participant_name>Taylor</participant_name>"])

    def test_validate_accepts_correct_daily_layout(self):
        self.assertEqual(rm.validate_text(DAILY_OK, "Daily"), [])

    def test_validate_reports_missing_order_and_failure_marker(self):
        self.assertIn("missing:Blockers", rm.validate_text("## Meeting Summary\n***\ntext", "Daily"))
        unordered = DAILY_OK.replace(
            "## Meeting Summary\n***\nDaily.\n## In Short\n***\n- Point.\n",
            "## In Short\n***\n- Point.\n## Meeting Summary\n***\nDaily.\n")
        self.assertIn("heading_order", rm.validate_text(unordered, "Daily"))
        self.assertIn("failure marker", rm.validate_text("## Summary failed\n" + DAILY_OK, "Daily"))

    def test_instructions_include_live_template_and_optional_notes(self):
        text = rm.summary_instructions(TEMPLATES[rm.MEETING_TEMPLATE_ID], "old notes", "")
        self.assertIn("Follow this note template exactly:", text)
        self.assertIn("Current generated notes may also be provided.", text)
        self.assertIn("Meeting template", text)
        text2 = rm.summary_instructions(TEMPLATES[rm.DAILY_TEMPLATE_ID], None, "")
        self.assertNotIn("Current generated notes", text2)


if __name__ == "__main__":
    unittest.main()
