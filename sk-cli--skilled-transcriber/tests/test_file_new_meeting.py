#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# COMPONENT: POST-MEETING FILING HOOK TESTS
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0

"""Unit tests for sk-cli--skilled-transcriber/scripts/file_new_meeting.py, driven by fixture settings.

The rules come from local-settings.example.json, the tracked file with
invented folders and titles, so the tests prove every rule kind without any
real folder or meeting title in the repository.
"""

import io
import json
import os
import sqlite3
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import file_new_meeting as hook  # noqa: E402

EXAMPLE = ROOT / "local-settings.example.json"


def meeting(title, people=(), folder_id=None):
    return hook.Meeting(7, title, folder_id, [hook.normalize(p) for p in people])


class FixtureSettingsTests(unittest.TestCase):
    def setUp(self):
        patcher = mock.patch.dict(os.environ, {}, clear=False)
        patcher.start()
        self.addCleanup(patcher.stop)
        os.environ.pop("TRANSCRIBER_STRATEGY_PERSON", None)
        os.environ.pop("TRANSCRIBER_COMPANY_FOLDER", None)
        self.settings = hook.load_filing_settings(EXAMPLE)

    def decide(self, title, people=(), folder_id=None):
        return hook.decide(meeting(title, people, folder_id), self.settings)

    def test_example_loads_every_rule_in_order(self):
        self.assertEqual([r.number for r in self.settings.rules], list(range(1, 11)))
        self.assertEqual(self.settings.strategy_person, "robin example")
        self.assertEqual(self.settings.company_folder, "All Hands")

    def test_each_title_rule_files_into_its_folder(self):
        cases = {
            "Partner check": (1, "Partnerships"),
            "Daily - Platform team": (3, "D. Platform"),
            "Retro – Platform team": (3, "D. Platform"),
            "Daily - Mobile team": (4, "D. Mobile"),
            "DAILY - GROWTH": (5, "D. Growth"),
            "Research daily": (6, "D. Research"),
            "Morning stand-up": (6, "D. Research"),
            "Roadmap sync": (7, "Roadmap Planning"),
            "Weekly review - Engineering": (7, "Roadmap Planning"),
            "Brand + Design — Review": (8, "Design Review"),
            "[Mandatory] Security training": (9, "All Hands"),
            "Monthly wrap-up": (9, "All Hands"),
            "Kick-off | New app": (10, "Project Starts"),
        }
        for title, (rule, folder) in cases.items():
            with self.subTest(title=title):
                self.assertEqual(self.decide(title), ("file", rule, folder))

    def test_first_matching_rule_wins(self):
        self.assertEqual(self.decide("Partner daily"), ("file", 1, "Partnerships"))
        self.assertEqual(self.decide("Partner sync", ["Robin Example"]), ("file", 1, "Partnerships"))

    def test_strategy_person_rule_and_its_ask_case(self):
        self.assertEqual(self.decide("Daily - Growth", ["Robin Example robin@example.test"]),
                         ("file", 2, "Roadmap Planning"))
        self.assertEqual(self.decide("Robin Example / Taylor"), ("ask-operator", 2, None))

    def test_unmatched_and_already_filed(self):
        self.assertEqual(self.decide("Coffee with Taylor"), ("unmatched", None, None))
        self.assertEqual(self.decide("Daily - Growth", folder_id=3), ("already-filed", None, None))

    def test_environment_overrides_the_two_names(self):
        with mock.patch.dict(os.environ, {"TRANSCRIBER_STRATEGY_PERSON": "Casey", "TRANSCRIBER_COMPANY_FOLDER": "Company"}):
            settings = hook.load_filing_settings(EXAMPLE)
        self.assertEqual(settings.strategy_person, "casey")
        self.assertEqual(hook.decide(meeting("Monthly snapshot"), settings), ("file", 9, "Company"))


class FallbackTests(unittest.TestCase):
    def setUp(self):
        patcher = mock.patch.dict(os.environ, {}, clear=False)
        patcher.start()
        self.addCleanup(patcher.stop)
        os.environ.pop("TRANSCRIBER_STRATEGY_PERSON", None)
        os.environ.pop("TRANSCRIBER_COMPANY_FOLDER", None)
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)

    def settings_from(self, text):
        path = Path(self.tmp.name) / "local-settings.json"
        path.write_text(text, encoding="utf-8")
        with mock.patch("sys.stderr"):
            return hook.load_filing_settings(path)

    def test_no_settings_leaves_everything_unfiled(self):
        settings = hook.load_filing_settings(Path(self.tmp.name) / "missing.json")
        self.assertEqual(settings.rules, [])
        for title in ("Daily - Growth", "[Mandatory] x", "Kick-off y"):
            self.assertEqual(hook.decide(meeting(title), settings), ("unmatched", None, None))

    def test_unreadable_or_wrong_shape_never_crashes(self):
        for text in ("not json", "[]", '{"filing_rules": "x"}', '{"filing_rules": [1, {"folder": ""}]}'):
            with self.subTest(text=text):
                settings = self.settings_from(text)
                self.assertEqual(hook.decide(meeting("Daily - Growth"), settings), ("unmatched", None, None))

    def test_bad_rule_is_skipped_and_good_rules_still_apply(self):
        settings = self.settings_from(json.dumps({"filing_rules": [
            {"rule": 1, "folder": "A", "title_search": "("},
            {"rule": 2, "folder": "B"},
            {"rule": 3, "folder": "C", "title_starts": "daily"},
        ]}))
        self.assertEqual([r.number for r in settings.rules], [3])
        self.assertEqual(hook.decide(meeting("Daily x"), settings), ("file", 3, "C"))

    def test_company_rule_is_off_without_a_folder(self):
        settings = self.settings_from(json.dumps({"filing_rules": [{"rule": 9, "company_wide": True}]}))
        self.assertEqual(hook.decide(meeting("[Mandatory] x"), settings), ("unmatched", None, None))


class HookRunTests(unittest.TestCase):
    def test_run_files_an_unfiled_meeting_on_a_copy(self):
        with tempfile.TemporaryDirectory() as tmp:
            db_path = Path(tmp) / "transcriber.db"
            con = sqlite3.connect(db_path)
            con.executescript("""
            CREATE TABLE meeting_folders (id INTEGER PRIMARY KEY, name TEXT, parent_id INTEGER);
            CREATE TABLE meetings (id INTEGER PRIMARY KEY, title TEXT, folder_id INTEGER,
              updated_at INTEGER, sync_dirty INTEGER, deleted_at TEXT);
            CREATE TABLE meeting_participants (meeting_id INTEGER, display_name TEXT,
              email_address TEXT, is_suppressed INTEGER);
            INSERT INTO meeting_folders VALUES (1, 'Dailies', NULL), (2, 'D. Growth', 1);
            INSERT INTO meetings VALUES (5, 'Daily - Growth', NULL, 0, 0, NULL);
            """)
            con.commit()
            con.close()
            settings = hook.load_filing_settings(EXAMPLE)
            with mock.patch.object(hook, "load_filing_settings", return_value=settings):
                hook.run(5, db_path, dry_run=False)
            con = sqlite3.connect(db_path)
            self.assertEqual(con.execute("SELECT folder_id FROM meetings WHERE id = 5").fetchone()[0], 2)
            con.close()
            entry = json.loads((Path(tmp) / hook.JOURNAL_NAME).read_text().splitlines()[-1])
            self.assertEqual((entry["outcome"], entry["rule"], entry["folder"]), ("filed", 5, "Dailies / D. Growth"))


class HookMainTests(unittest.TestCase):
    def test_helper_start_failures_return_one_after_both_attempts(self):
        event = json.dumps({"schemaVersion": 1, "event": "meeting.completed", "kind": "meeting", "id": 7})
        for export_error, summary_error in ((True, False), (False, True), (True, True)):
            with self.subTest(export_error=export_error, summary_error=summary_error):
                with mock.patch.object(hook, "run"), \
                        mock.patch.object(hook, "start_export_move", side_effect=OSError("export") if export_error else None) as export, \
                        mock.patch.object(hook, "start_summary_format", side_effect=OSError("summary") if summary_error else None) as summary, \
                        mock.patch.object(sys, "argv", ["file_new_meeting.py"]), \
                        mock.patch("sys.stdin", io.StringIO(event)), \
                        mock.patch("sys.stderr", io.StringIO()):
                    self.assertEqual(hook.main(), 1)
                export.assert_called_once()
                summary.assert_called_once()

    def test_helper_start_success_returns_zero(self):
        event = json.dumps({"schemaVersion": 1, "event": "meeting.completed", "kind": "meeting", "id": 7})
        with mock.patch.object(hook, "run"), \
                mock.patch.object(hook, "start_export_move") as export, \
                mock.patch.object(hook, "start_summary_format") as summary, \
                mock.patch.object(sys, "argv", ["file_new_meeting.py"]), \
                mock.patch("sys.stdin", io.StringIO(event)):
            self.assertEqual(hook.main(), 0)
        export.assert_called_once()
        summary.assert_called_once()


if __name__ == "__main__":
    unittest.main()
