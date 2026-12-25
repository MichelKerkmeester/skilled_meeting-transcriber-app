#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# COMPONENT: BATCH MEETING RESUMMARIZATION TESTS
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0

"""Unit tests for sk-cli--skilled-transcriber/scripts/resummarize_meetings.py using synthetic data."""

import json
import os
import sqlite3
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
sys.path.insert(0, str(ROOT / "tests"))

import move_meetings  # noqa: E402
import resummarize_meetings as rm  # noqa: E402
from stand_in_cli import make_library  # noqa: E402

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

    def test_the_stand_up_folder_may_be_called_daily_or_have_a_name_of_its_own(self):
        con = make_db()
        for name, named in (("Daily", None), ("Stand-ups", "Stand-ups")):
            with self.subTest(name=name):
                con.execute("UPDATE meeting_folders SET name=? WHERE id=1", (name,))
                self.assertEqual(rm.template_for_meeting(con, 1, TEMPLATES, named)[0]["name"], "Daily")
                self.assertEqual(rm.template_for_meeting(con, 2, TEMPLATES, named)[0]["name"], "Meeting")

    def test_a_folder_that_only_starts_or_ends_with_the_name_is_no_stand_up_folder(self):
        con = make_db()
        con.execute("UPDATE meeting_folders SET name='Daily planning' WHERE id=1")
        self.assertEqual(rm.template_for_meeting(con, 1, TEMPLATES)[0]["name"], "Meeting")
        con.execute("UPDATE meeting_folders SET name='Daily', parent_id=3 WHERE id=1")
        self.assertEqual(rm.template_for_meeting(con, 1, TEMPLATES)[0]["name"], "Meeting")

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


NEW = DAILY_OK.replace("Daily.", "A new and longer summary.")


class RunTests(unittest.TestCase):
    """Whole runs of the script on an invented library, with a stand-in for transcriber-cli."""

    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        # An apostrophe and a percent sign, which a path may hold.
        self.home = Path(folder.name).resolve() / "Robin's 100% library"
        (self.home / "out" / "generated").mkdir(parents=True)
        self.db = make_library(self.home / "transcriber.db")
        self.addCleanup(self.db.close)
        self.db.execute("INSERT INTO meeting_folders VALUES (1, 'Dailies', NULL)")
        for number in (1, 2, 3):
            self.db.execute("INSERT INTO meetings (id, title, formatted_notes, folder_id, selected_template_name, "
                            "selected_template_skeleton) VALUES (?, 'Invented', ?, 1, 'Old', '## Old layout')",
                            (number, "## Old\nold"))
            (self.home / "out" / "generated" / f"{number}.md").write_text(NEW)
            source = rm.source_hash({"formattedNotes": "## Old\nold", "rawTranscript": "[09:00:01] Speaker 1: hi"})
            (self.home / "out" / "generated" / f"{number}.json").write_text(json.dumps({"source": source}))
        self.db.commit()
        templates = [{"id": rm.MEETING_TEMPLATE_ID, "name": "Meeting", "prompt": "new meeting prompt"},
                     {"id": rm.DAILY_TEMPLATE_ID, "name": "Daily", "prompt": "new daily prompt", "skeleton": "## New layout"}]
        (self.home / "config.json").write_text(json.dumps({"custom_meeting_templates": templates}))

    def run_script(self, *options, db=None, env=None):
        done = subprocess.run(
            [sys.executable, "-I", str(ROOT / "scripts" / "resummarize_meetings.py"), *options,
             "--db", str(db or self.home / "transcriber.db"), "--config", str(self.home / "config.json"),
             "--out-dir", str(self.home / "out"), "--cli", str(ROOT / "tests" / "stand_in_cli.py")],
            capture_output=True, text=True, env={**os.environ, **(env or {})})
        self.assertNotIn("Traceback", done.stderr)
        return done

    def rows(self, column):
        return [row[0] for row in self.db.execute(f"SELECT {column} FROM meetings ORDER BY id")]

    def test_a_library_without_the_stand_up_folder_gets_a_warning(self):
        self.assertEqual(self.run_script("--list").stderr, "")
        self.db.execute("UPDATE meeting_folders SET name='Stand-ups' WHERE id=1")
        self.db.commit()
        done = self.run_script("--list")
        self.assertIn("--daily-folder", done.stderr)
        self.assertIn("daily= 0", done.stdout)
        done = self.run_script("--list", "--daily-folder", "Stand-ups")
        self.assertEqual((done.returncode, done.stderr), (0, ""))
        self.assertIn("daily= 3", done.stdout)

    def test_a_named_folder_that_does_not_exist_stops_the_run(self):
        self.assertEqual(self.run_script("--apply-templates", "--daily-folder", "Dialy").returncode, 1)
        self.assertEqual(self.rows("selected_template_name"), ["Old", "Old", "Old"])

    def test_an_excluded_meeting_stays_out_when_ids_name_it(self):
        self.assertEqual(self.run_script("--apply-notes", "--ids", "1,2", "--exclude", "2").returncode, 0)
        self.assertEqual(self.rows("formatted_notes"), [NEW, "## Old\nold", "## Old\nold"])

    def test_templates_change_only_for_the_named_meetings(self):
        done = self.run_script("--apply-templates", "--ids", "1")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(self.rows("selected_template_name"), ["Daily", "Old", "Old"])

    def test_an_id_that_is_no_target_stops_the_run_before_it_starts(self):
        done = self.run_script("--apply-notes", "--ids", "1,99")
        self.assertEqual(done.returncode, 1)
        self.assertIn("[99]", done.stderr)
        self.assertEqual(self.rows("formatted_notes")[0], "## Old\nold")

    def test_an_empty_ids_option_does_not_mean_every_meeting(self):
        for ids in ("", ",", " "):
            for action in ("--apply-notes", "--apply-templates"):
                with self.subTest(ids=ids, action=action):
                    self.assertEqual(self.run_script(action, "--ids", ids).returncode, 1)
        self.assertEqual(self.rows("formatted_notes")[0], "## Old\nold")
        self.assertEqual(self.rows("selected_template_name"), ["Old", "Old", "Old"])

    def test_the_old_layout_does_not_stay_behind_under_the_new_prompt(self):
        self.run_script("--apply-templates")
        self.assertEqual(set(self.rows("selected_template_skeleton")), {"## New layout"})

    def test_every_template_run_has_a_backup_of_its_own(self):
        self.run_script("--apply-templates")
        self.db.execute("UPDATE meetings SET title='Renamed between the runs' WHERE id=1")
        self.db.commit()
        self.run_script("--apply-templates")
        backups = sorted(self.home.glob("transcriber-backup-*.db"), key=lambda path: path.stat().st_mtime_ns)
        self.assertEqual(len(backups), 2)
        copy = sqlite3.connect(backups[-1])
        self.addCleanup(copy.close)
        self.assertEqual(copy.execute("SELECT title FROM meetings WHERE id=1").fetchone()[0], "Renamed between the runs")

    def test_written_notes_added_after_the_generation_stop_the_apply(self):
        self.db.execute("UPDATE meetings SET manual_notes='- typed later' WHERE id=1")
        self.db.execute("UPDATE meetings SET formatted_notes=? WHERE id=2", ("## Old\n\n### Written notes\n\n- mine",))
        self.db.commit()
        before = self.rows("formatted_notes")
        done = self.run_script("--apply-notes")
        self.assertIn("FAIL 1 written_notes", done.stdout)
        self.assertIn("FAIL 2 written_notes", done.stdout)
        self.assertEqual(self.rows("formatted_notes")[:2], before[:2])

    def test_a_missing_or_malformed_source_is_not_treated_as_fresh(self):
        for content in (None, "not json", "{}", '{"source": ""}'):
            with self.subTest(content=content):
                path = self.home / "out" / "generated" / "1.json"
                if content is None:
                    path.unlink()
                else:
                    path.write_text(content)
                before = self.rows("formatted_notes")
                for extra in ([], ["--dry-run"]):
                    done = self.run_script("--apply-notes", "--ids", "1", *extra)
                    self.assertEqual(done.returncode, 1)
                    self.assertIn("FAIL 1 missing_source", done.stdout)
                    self.assertEqual(self.rows("formatted_notes"), before)
                source = rm.source_hash({"formattedNotes": "## Old\nold", "rawTranscript": "[09:00:01] Speaker 1: hi"})
                path.write_text(json.dumps({"source": source}))

    def test_a_summary_edited_after_the_generation_is_not_replaced(self):
        made_from = {"formattedNotes": "## Old\nold", "rawTranscript": self.rows("raw_transcript")[0]}
        for number in (1, 2):
            (self.home / "out" / "generated" / f"{number}.json").write_text(json.dumps({"source": rm.source_hash(made_from)}))
        self.db.execute("UPDATE meetings SET formatted_notes=? WHERE id=2", ("## Old\nedited in the app",))
        self.db.commit()
        done = self.run_script("--apply-notes")
        self.assertIn("ok 1 applied", done.stdout)
        self.assertIn("FAIL 2 changed_since_generate", done.stdout)
        self.assertEqual(self.rows("formatted_notes")[1], "## Old\nedited in the app")

    def test_the_open_library_is_refused_under_every_name_it_has(self):
        # An invented home whose library the stand-in says the app has open.
        support = self.home / "Library" / "Application Support" / "Skilled Transcriber"
        support.mkdir(parents=True)
        live = support / "transcriber.db"
        os.link(self.home / "transcriber.db", live)
        tools = self.home / "bin"
        tools.mkdir()
        (tools / "pgrep").write_text("#!/bin/sh\necho 1\n")
        (tools / "pgrep").chmod(0o755)
        env = {"HOME": str(self.home), "PATH": f"{tools}{os.pathsep}{os.environ['PATH']}"}
        names = [live, self.home / "transcriber.db"]
        other_case = self.home / "LIBRARY" / "application support" / "Skilled Transcriber" / "transcriber.db"
        if other_case.exists():
            names.append(other_case)
        for name in names:
            with self.subTest(name=name):
                done = self.run_script("--apply-templates", db=name, env=env)
                self.assertEqual(done.returncode, 1)
                self.assertIn("is running", done.stderr)
        self.assertEqual(self.rows("selected_template_name"), ["Old", "Old", "Old"])
        copy = self.home / "copy.db"
        copy.write_bytes(live.read_bytes())
        self.assertEqual(self.run_script("--apply-templates", db=copy, env=env).returncode, 0)

    def test_the_folder_move_knows_the_open_library_the_same_way(self):
        live = self.home / "transcriber.db"
        linked = self.home / "other name.db"
        os.link(live, linked)
        with mock.patch.object(move_meetings, "DB_PATH", live):
            self.assertTrue(move_meetings.is_live_library(linked))
            self.assertTrue(move_meetings.is_live_library(self.home / "missing.db"))
            self.assertFalse(move_meetings.is_live_library(self.home / "config.json"))

    def test_half_a_batch_option_does_not_mean_every_meeting(self):
        for options in (("--batch-index", "0"), ("--batch-count", "2"), ("--batch-index", "0", "--batch-count", "0")):
            with self.subTest(options=options):
                self.assertEqual(self.run_script("--generate", *options).returncode, 2)


if __name__ == "__main__":
    unittest.main()
