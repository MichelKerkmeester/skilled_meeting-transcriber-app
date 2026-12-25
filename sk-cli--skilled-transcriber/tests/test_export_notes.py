#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# COMPONENT: NOTES EXPORT TREE TESTS
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0

"""Tests for sk-cli--skilled-transcriber/scripts/export_notes.py on invented libraries.

Every case runs the script's main() with the options the hook gives, on a library and an
export folder made for that case, and looks at the files that are left.
"""

import ast
import contextlib
import errno
import fcntl
import hashlib
import io
import itertools
import json
import os
import sqlite3
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path
from typing import Dict
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import export_notes  # noqa: E402

SCRIPT = ROOT / "scripts" / "export_notes.py"
FOOTER = (ROOT / "assets" / "export-footer.txt").read_text(encoding="utf-8")
ONE, TWO = "2026-12-02T09:00:00Z", "2026-12-02T15:00:00Z"
PLAIN, SECOND = "Growth/2026-12-02-daily-notes.md", "Growth/2026-12-02-daily-2-notes.md"


def export_text(body, title="Daily", date="2 Dec 2026 at 09:00"):
    return f"# {title}\n\n**Date:** {date}\n**Duration:** 1s\n**Words:** 1\n\n---\n\n{body}\n\n---\n\n{FOOTER}"


WRITERS = {"write_text", "write_bytes", "rename", "renames", "unlink", "remove", "removedirs", "rmdir", "rmtree", "move",
           "copy", "copy2", "copyfile", "copytree", "copymode", "link", "symlink", "symlink_to", "hardlink_to", "link_to",
           "truncate", "ftruncate", "chmod", "touch", "mkdir", "makedirs", "mkstemp", "mkdtemp", "fdopen", "sendfile",
           "NamedTemporaryFile", "TemporaryFile", "TemporaryDirectory", "system", "exchangedata"}
MODULES = {"os", "shutil", "tempfile"}


def disk_calls(script: Path) -> Dict[str, list]:
    """Map each function of a script to its calls that change something on disk, in their order."""
    found = {}

    def writes(call, name, module):
        if name == "open":
            mode = [arg.value for arg in [*call.args, *(k.value for k in call.keywords if k.arg == "mode")]
                    if isinstance(arg, ast.Constant) and isinstance(arg.value, str)]
            return module == "os" and "O_RDONLY" not in ast.dump(call) or any(set(m) & set("wax+") for m in mode)
        # A text has replace() too, with two arguments.
        return name in WRITERS or (name == "replace" and (module == "os" or len(call.args) == 1))

    def walk(node, where):
        for child in ast.iter_child_nodes(node):
            inside = where
            if isinstance(child, (ast.FunctionDef, ast.ClassDef)):
                inside = f"{where}.{child.name}".lstrip(".")
            elif isinstance(child, ast.Call):
                called = child.func
                name = called.attr if isinstance(called, ast.Attribute) else getattr(called, "id", "")
                owner = getattr(getattr(called, "value", None), "id", "")
                if writes(child, name, owner):
                    found.setdefault(where, []).append(f"{owner}.{name}" if owner in MODULES else name)
            walk(child, inside)

    walk(ast.parse(script.read_text(encoding="utf-8")), "")
    return found


class ExportTreeTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        # A space and a percent sign, because a real library path has the first.
        self.home = Path(folder.name).resolve() / "100% made up"
        # The live library and its settings are made up too, so no case looks at the real ones.
        support = self.home / "Library/Application Support/Skilled Transcriber"
        for name, path in (("DB_PATH", support / "transcriber.db"), ("CONFIG_PATH", support / "config.json"),
                           ("DEFAULT_OUT", self.home / "live-notes")):
            patched = mock.patch.object(export_notes, name, path)
            patched.start()
            self.addCleanup(patched.stop)
        self.out = self.home / "meeting-notes"
        self.out.mkdir(parents=True)
        self.db = sqlite3.connect(self.home / "transcriber.db")
        self.addCleanup(self.db.close)
        self.db.executescript("""
            CREATE TABLE meeting_folders (id INTEGER PRIMARY KEY, name TEXT, parent_id INTEGER);
            CREATE TABLE meetings (id INTEGER PRIMARY KEY, title TEXT, start_time TEXT,
              duration_seconds REAL, word_count INTEGER, selected_template_name TEXT, formatted_notes TEXT,
              source TEXT DEFAULT 'meeting', folder_id INTEGER, manual_notes TEXT DEFAULT '',
              deleted_at REAL);
            INSERT INTO meeting_folders VALUES (1, 'Growth', NULL), (2, 'Design', NULL);
        """)

    def meeting(self, number, start=ONE, notes=None, title="Daily", folder=1, seconds=1, template=None,
                source="meeting", written=""):
        notes = f"## Summary\nbody {number}" if notes is None else notes
        self.db.execute("INSERT INTO meetings VALUES (?,?,?,?,1,?,?,?,?,?,NULL)",
                        (number, title, start, seconds, template, notes, source, folder, written))
        self.db.commit()

    def change(self, sql):
        self.db.execute(sql)
        self.db.commit()

    def delete(self, number):
        # What the app does: the row stays, its title and text do not.
        self.change("UPDATE meetings SET title='Deleted Meeting', formatted_notes=NULL, manual_notes='', deleted_at=1 "
                    f"WHERE id={number}")

    def run_script(self, *options, zone="UTC"):
        # In this process, because a new Python for each of some hundred runs takes minutes on a busy Mac.
        out, err = io.StringIO(), io.StringIO()
        command = [str(SCRIPT), *options, "--db", str(self.home / "transcriber.db"), "--out", str(self.out)]
        try:
            with mock.patch.dict(os.environ, {"TZ": zone}), mock.patch.object(sys, "argv", command), \
                    contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
                time.tzset()
                code = export_notes.main()
        finally:
            time.tzset()
        return subprocess.CompletedProcess(command, code, out.getvalue(), err.getvalue())

    def write(self, name, text):
        path = self.out / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(text if isinstance(text, bytes) else text.encode("utf-8"))
        return path

    def app_export(self, text, number=1, kind="notes", name="2026-12-02-daily-notes.md", hashed=True):
        # What the app does: a flat file, and its facts in the index as this meeting's only entry.
        return self.index_file(self.write(name, text), number, kind, hashed)

    def index_file(self, path, number=1, kind="notes", hashed=True):
        """Index a file as the app does. An app from before the hash leaves out the last two facts."""
        index = self.home / "meeting-markdown-export-index.json"
        record = json.loads(index.read_text()) if index.exists() else {}
        facts = path.stat()
        entry = {"path": str(path), "kind": kind, "size": facts.st_size, "modified": facts.st_mtime}
        if hashed:
            start = self.db.execute("SELECT start_time FROM meetings WHERE id=?", (number,)).fetchone()
            entry.update(sha256=hashlib.sha256(path.read_bytes()).hexdigest(), start=start[0] if start else ONE)
        record[f"{number}.md"] = entry
        index.write_text(json.dumps(record))
        return path

    def app_places(self, body, number=1):
        """Export as the app does in place() of meeting-markdown-auto-exporter.swift, and return the file.

        A page without a summary has its own entry and never replaces a summary. An entry with a hash is
        never dropped, and has the hashes of the versions the app wrote over.
        """
        path = self.home / "meeting-markdown-export-index.json"
        index = json.loads(path.read_text()) if path.exists() else {}
        summary, page = f"{number}.md", f"{number}.page.md"
        failed = export_notes.NO_SUMMARY.match(body) is not None
        own = page if failed else summary
        raw = export_text(body).encode("utf-8")
        start, = self.db.execute("SELECT start_time FROM meetings WHERE id=?", (number,)).fetchone()

        def untouched(entry):
            file = Path(entry["path"])
            return not entry.get("retired") and file.is_file() and (
                (file.stat().st_size, file.stat().st_mtime) == (entry["size"], entry["modified"]))

        replaced = next((key for key in ([page] if failed else [summary, page])
                         if key in index and untouched(index[key])), None)
        earlier = set(index.get(own, {}).get("earlier", []))
        if replaced:
            target = Path(index[replaced]["path"])
            earlier |= {index[replaced]["sha256"], *index[replaced].get("earlier", [])}
            if replaced != own:
                del index[replaced]
        else:
            names = itertools.chain(["2026-12-02-daily-notes.md"],
                                    (f"2026-12-02-daily-notes-{n}.md" for n in itertools.count(2)))
            target = next(self.out / name for name in names if not (self.out / name).exists())
        target.write_bytes(raw)
        digest = hashlib.sha256(raw).hexdigest()
        index[own] = {"path": str(target), "kind": "notes", "size": len(raw), "modified": target.stat().st_mtime,
                      "sha256": digest, "start": start}
        if earlier - {digest}:
            index[own]["earlier"] = sorted(earlier - {digest})
        for key, entry in index.items():
            if key != own and entry["path"] == str(target):
                entry["retired"] = True
        path.write_text(json.dumps(index))
        return target

    def text(self, name):
        return (self.out / name).read_text(encoding="utf-8")

    def files(self):
        return sorted(str(p.relative_to(self.out)) for p in self.out.rglob("*")
                      if p.is_file() and p.name != export_notes.RECORD_NAME)

    # A file of another meeting

    def two_exports_then_the_first_meeting_is_deleted(self):
        self.meeting(1)
        self.meeting(2, TWO)
        self.run_script("--all")
        self.assertEqual(self.files(), [SECOND, PLAIN])
        self.delete(1)

    def test_the_last_copy_of_a_deleted_meeting_survives_every_mode(self):
        for options in (["--sweep"], ["--all"], ["--wait-for", "2", "--timeout", "0"]):
            with self.subTest(options=options):
                self.db.execute("DELETE FROM meetings")
                self.two_exports_then_the_first_meeting_is_deleted()
                done = self.run_script(*options)
                self.assertIn("body 1", self.text(PLAIN))
                self.assertIn("body 2", self.text(SECOND))
                self.assertIn(f"left    {PLAIN}: it was written for another meeting or a deleted one", done.stdout)
                self.assertEqual(done.returncode, 1)

    def test_a_deleted_meeting_in_the_same_minute_makes_the_header_no_proof(self):
        self.meeting(1)
        self.run_script("--all")
        self.delete(1)
        self.meeting(2)
        self.run_script("--all")
        self.assertIn("body 1", self.text(PLAIN))
        self.assertIn("body 2", self.text(SECOND))
        self.assertEqual(self.run_script("--all").stdout.splitlines()[-1], "0 changes, 1 left in place")

    def test_the_apps_own_record_proves_an_export_the_header_cannot(self):
        self.meeting(1)
        self.delete(1)
        self.meeting(2)
        self.app_export(export_text("an earlier body 2"), number=2)
        self.assertEqual(self.run_script("--sweep").returncode, 0)
        self.assertEqual(self.files(), [PLAIN])

    def test_twins_with_one_title_and_minute_do_not_grow_the_tree(self):
        self.meeting(1, notes="## Same\ntext")
        self.meeting(2, notes="## Same\ntext")
        self.run_script("--all")
        self.run_script("--all")
        self.assertEqual(self.files(), [SECOND, PLAIN])

    def test_a_deleted_meeting_with_the_same_clock_time_in_another_zone_keeps_its_last_copy(self):
        # 09:00 in Amsterdam, then 09:00 in New York on the same day.
        for options in ("--all", "--sweep"):
            with self.subTest(options=options):
                self.db.execute("DELETE FROM meetings")
                self.meeting(1, "2026-12-02T08:00:00Z")
                self.run_script("--all", zone="Europe/Amsterdam")
                (self.out / export_notes.RECORD_NAME).unlink(missing_ok=True)
                self.delete(1)
                self.meeting(2, "2026-12-02T14:00:00Z")
                if options == "--sweep":
                    self.write("2026-12-02-daily-notes.md", export_text("## Summary\nbody 2"))
                done = self.run_script(options, zone="America/New_York")
                self.assertIn("body 1", self.text(PLAIN))
                self.assertIn(f"kept    {PLAIN}: ", done.stdout)
                self.assertTrue(any("body 2" in self.text(name) for name in self.files()))
                for name in self.files():
                    (self.out / name).unlink()

    def test_a_live_meeting_with_the_same_clock_time_in_another_zone_keeps_its_export(self):
        self.meeting(1, "2026-12-02T08:00:00Z")
        self.run_script("--all", zone="Europe/Amsterdam")
        (self.out / export_notes.RECORD_NAME).unlink(missing_ok=True)
        self.meeting(2, "2026-12-02T14:00:00Z")
        self.run_script("--all", zone="America/New_York")
        self.assertIn("body 1", self.text(PLAIN))

    def test_a_deleted_meeting_at_another_clock_time_leaves_the_present_text_a_proof(self):
        # The day before at the same time, and the same day at an odd minute: no zone shows 09:00 for them.
        for number, start in ((1, "2026-12-01T09:00:00Z"), (2, "2026-12-02T09:07:00Z")):
            self.meeting(number, start)
            self.delete(number)
        self.meeting(3)
        self.write("2026-12-02-daily-notes.md", export_text("## Summary\nbody 3"))
        self.assertEqual(self.run_script("--sweep").returncode, 0)
        self.assertEqual(self.files(), [PLAIN])

    def edit_and_run(self, number, times=3):
        for edit in range(times):
            self.change(f"UPDATE meetings SET formatted_notes='## Summary\nedit {edit} of {number}' WHERE id={number}")
            done = self.run_script("--all")
        return done

    def test_edits_do_not_add_files_when_the_header_is_no_proof(self):
        # A false start, deleted, and the real meeting in the same minute.
        self.meeting(1)
        self.delete(1)
        self.meeting(2)
        self.assertEqual(self.edit_and_run(2).returncode, 0)
        self.assertEqual(self.files(), [PLAIN])
        self.assertIn("edit 2 of 2", self.text(PLAIN))
        # A folder move keeps the size and the time, so the older copy is still known and goes.
        self.change("UPDATE meetings SET folder_id=2, formatted_notes='## Summary\nmoved' WHERE id=2")
        self.assertEqual(self.run_script("--all").returncode, 0)
        self.assertEqual(self.files(), ["Design/2026-12-02-daily-notes.md"])

    def test_edits_do_not_add_files_for_twins_or_an_empty_title(self):
        self.meeting(1)
        self.meeting(2)
        self.run_script("--all")
        self.edit_and_run(1)
        self.assertEqual(self.edit_and_run(2).returncode, 0)
        self.assertEqual(self.files(), [SECOND, PLAIN])
        self.assertIn("edit 2 of 1", self.text(PLAIN))
        self.assertIn("edit 2 of 2", self.text(SECOND))
        for title in ("", "Two\nlines"):
            with self.subTest(title=title):
                self.db.execute("DELETE FROM meetings")
                for name in self.files():
                    (self.out / name).unlink()
                self.meeting(3, title=title)
                self.assertEqual(self.edit_and_run(3).returncode, 0)
                self.assertEqual(len(self.files()), 1)

    def test_the_record_still_knows_a_file_of_a_meeting_deleted_since(self):
        self.meeting(1)
        self.run_script("--all")
        self.db.execute("DELETE FROM meetings")
        self.meeting(2)
        self.assertIn("written for another meeting", self.run_script("--all").stdout)
        self.assertIn("body 1", self.text(PLAIN))
        self.assertIn("body 2", self.text(SECOND))

    def test_a_file_changed_by_hand_is_no_longer_the_recorded_one(self):
        self.meeting(1)
        self.delete(1)
        self.meeting(2)
        self.run_script("--all")
        self.write(PLAIN, self.text(PLAIN).replace("body 2", "words of my own"))
        self.edit_and_run(2)
        self.assertIn("words of my own", self.text(PLAIN))
        self.assertEqual(self.files(), [SECOND, PLAIN])

    def test_an_unreadable_record_proves_nothing_and_stops_nothing(self):
        self.meeting(1)
        for content in ("no json", "{}", "[[1]]", "[1]", "null"):
            with self.subTest(content=content):
                (self.out / export_notes.RECORD_NAME).write_text(content)
                self.assertEqual(self.run_script("--all").returncode, 0)
                self.assertEqual(self.files(), [PLAIN])

    def test_moving_the_first_of_two_meetings_keeps_both_exports(self):
        self.meeting(1)
        self.meeting(2, TWO)
        self.run_script("--all")
        self.change("UPDATE meetings SET folder_id=2 WHERE id=1")
        self.assertEqual(self.run_script("--sweep").returncode, 0)
        self.assertEqual(self.files(), ["Design/2026-12-02-daily-notes.md", SECOND])

    def test_a_document_of_the_operator_is_never_replaced(self):
        self.meeting(1)
        for content in (b"my own page\n", b"\xff\xfe not text", b""):
            for flat, options in ((None, "--all"), (export_text("## Summary\nbody 1"), "--sweep")):
                with self.subTest(content=content, options=options):
                    self.write(PLAIN, content)
                    if flat:
                        self.app_export(flat)
                    done = self.run_script(options)
                    self.assertEqual((self.out / PLAIN).read_bytes(), content)
                    self.assertIn("body 1", self.text(SECOND))
                    self.assertIn(f"kept    {PLAIN}", done.stdout)
                    (self.out / SECOND).unlink()

    def test_a_link_at_the_target_is_left_alone(self):
        self.meeting(1)
        elsewhere = self.home / "elsewhere.md"
        elsewhere.write_text(export_text("body 1"), encoding="utf-8")
        (self.out / "Growth").mkdir()
        (self.out / PLAIN).symlink_to(elsewhere)
        self.run_script("--all")
        self.assertTrue((self.out / PLAIN).is_symlink())
        self.assertIn("body 1", self.text(SECOND))

    def test_a_page_that_only_looks_like_an_export_is_no_export(self):
        self.meeting(1)
        page = self.write("mine.md", "# Daily\n\n**Date:** 2 Dec 2026 at 09:00\nmy own words\n")
        self.run_script("--all")
        self.assertIn("my own words", page.read_text())

    # What a file is known by

    def restore(self):
        # What rsync, tar and zip do to a folder: whole seconds, and here all the same one.
        for name in self.files():
            os.utime(self.out / name, (1_700_000_000, 1_700_000_000))

    def test_exports_of_one_size_and_time_never_stand_for_each_other(self):
        for options in ("--sweep", "--all"):
            with self.subTest(options=options):
                self.db.execute("DELETE FROM meetings")
                self.meeting(1, title="Alpha")
                self.meeting(2, title="Bravo")
                self.run_script("--all")
                self.restore()
                self.run_script("--sweep")
                self.delete(1)
                for _ in range(2):
                    self.run_script(options)
                    self.run_script("--all")
                self.assertIn("body 1", self.text("Growth/2026-12-02-alpha-notes.md"))
                self.assertIn("body 2", self.text("Growth/2026-12-02-bravo-notes.md"))

    def test_a_restored_folder_is_still_known(self):
        self.meeting(1)
        self.run_script("--all")
        self.restore()
        self.assertEqual(self.edit_and_run(1).returncode, 0)
        self.assertEqual(self.files(), [PLAIN])

    def test_one_text_of_two_meetings_proves_nothing_without_its_own_time(self):
        self.meeting(1, notes="## Same\ntext")
        self.meeting(2, notes="## Same\ntext")
        self.run_script("--all")
        self.restore()
        for _ in range(2):
            self.run_script("--all")
            self.assertEqual(self.files(), [SECOND, PLAIN])
        self.delete(1)
        self.edit_and_run(2)
        self.assertEqual(len([name for name in self.files() if "## Same" in self.text(name)]), 2)
        self.assertTrue(any("edit 2 of 2" in self.text(name) for name in self.files()))

    def test_one_text_of_two_meetings_is_nobodys_when_the_app_names_one(self):
        self.meeting(1, notes="## Same\ntext")
        self.meeting(2, notes="## Same\ntext")
        self.run_script("--all")
        (self.out / export_notes.RECORD_NAME).unlink()
        flat = self.app_export(export_text("## Same\ntext"), number=2)
        self.assertIn("0 changes", self.run_script("--all").stdout)
        self.edit_and_run(2)
        self.assertEqual(self.files(), [flat.name, SECOND, "Growth/2026-12-02-daily-3-notes.md", PLAIN])
        self.assertIn("edit 2 of 2", self.text("Growth/2026-12-02-daily-3-notes.md"))

    def test_an_id_given_out_again_does_not_take_the_old_export(self):
        # The app exported meeting 7, the library went back to a backup, and another meeting got id 7.
        old = export_text("## Summary\nthe old seven")
        for title, start in (("Weekly", "2026-12-03T11:20:00Z"), ("Daily", "2026-12-03T09:00:00Z"),
                             ("Daily", "2026-12-02T10:07:00Z")):
            for action in (["--wait-for", "7", "--timeout", "0"], ["--sweep"]):
                with self.subTest(title=title, start=start, action=action):
                    self.db.execute("DELETE FROM meetings")
                    for name in self.files() + [export_notes.RECORD_NAME]:
                        (self.out / name).unlink(missing_ok=True)
                    flat = self.app_export(old, number=7)
                    self.meeting(7, start, title=title)
                    self.run_script(*action)
                    self.run_script("--all")
                    self.assertEqual(flat.read_text(encoding="utf-8"), old)
                    self.assertEqual(len(self.files()), 2)

    def test_the_apps_index_still_counts_after_a_new_title_or_another_zone(self):
        self.meeting(1)
        self.app_export(export_text("## Summary\nbody 1"))
        self.change("UPDATE meetings SET title='Weekly' WHERE id=1")
        self.assertEqual(self.run_script("--sweep").returncode, 0)
        self.assertEqual(self.files(), ["Growth/2026-12-02-weekly-notes.md"])
        self.meeting(2, TWO)
        self.app_export(export_text("## Summary\nbody 2", date="2 Dec 2026 at 15:00"), number=2)
        self.assertEqual(self.run_script("--sweep", zone="Asia/Tokyo").returncode, 0)
        self.assertEqual(self.files(), ["Growth/2026-12-02-weekly-notes.md", "Growth/2026-12-03-daily-notes.md"])

    def test_half_a_line_in_the_record_spoils_no_other_line(self):
        self.meeting(1)
        self.run_script("--all")
        record = self.out / export_notes.RECORD_NAME
        record.write_bytes(record.read_bytes() + b'["0123')
        self.assertEqual(self.edit_and_run(1).returncode, 0)
        self.assertEqual(self.files(), [PLAIN])

    # After an upgrade, with no record yet

    def test_an_export_from_before_the_record_stays_and_is_named_once(self):
        # The earlier hook filed the first text. Then the layout step saved it and changed the summary.
        for body in ("before the layout", "before the layout\nand mine"):
            with self.subTest(body=body):
                self.db.execute("DELETE FROM meetings")
                for name in self.files() + [export_notes.RECORD_NAME]:
                    (self.out / name).unlink(missing_ok=True)
                self.meeting(1, notes="## Summary\nafter the layout")
                (self.home / "notes-backup-1-2026-12-02.md").write_text("## Summary\nbefore the layout\n")
                # An entry of an app from before the hash is no proof either.
                self.index_file(self.write(PLAIN, export_text(f"## Summary\n{body}")), hashed=False)
                for changes in (1, 0, 0):
                    done = self.run_script("--all")
                    self.assertEqual(done.stdout.count(PLAIN), 1)
                    self.assertIn(f"kept    {PLAIN}: edited by hand, or written before the record", done.stdout)
                    self.assertIn(f"{changes} changes, 0 left in place", done.stdout)
                    self.assertEqual(done.returncode, 0)
                    self.assertEqual(self.text(PLAIN), export_text(f"## Summary\n{body}"))
                    self.assertIn("after the layout", self.text(SECOND))
                    self.assertEqual(self.files(), [SECOND, PLAIN])

    def test_an_export_from_before_the_record_with_the_present_text_becomes_known(self):
        for action in ("--all", "--sweep"):
            with self.subTest(action=action):
                self.db.execute("DELETE FROM meetings")
                for name in self.files() + [export_notes.RECORD_NAME]:
                    (self.out / name).unlink(missing_ok=True)
                self.meeting(1)
                self.app_export(export_text("## Summary\nbody 1"), hashed=False)
                self.run_script(action)
                self.assertEqual(self.files(), [PLAIN])
                self.assertEqual(self.edit_and_run(1).returncode, 0)
                self.assertEqual(self.files(), [PLAIN])
                self.assertIn("edit 2 of 1", self.text(PLAIN))

    def test_a_header_alone_moves_nothing(self):
        self.meeting(1)
        flat = self.write("2026-12-02-daily-notes.md", export_text("## Summary\nwords of my own"))
        for option in ("--sweep", "--all", "--all"):
            done = self.run_script(option)
            self.assertIn("words of my own", flat.read_text(encoding="utf-8"))
            self.assertIn(f"kept    {flat.name}: edited by hand", done.stdout)
        self.assertEqual(self.files(), [flat.name, PLAIN])

    def test_an_earlier_version_that_comes_back_is_not_replaced(self):
        # Only the bytes written last count. Version one comes back from a backup, for the operator to look at.
        for name in (PLAIN, "2026-12-02-daily-notes.md"):
            with self.subTest(name=name):
                self.db.execute("DELETE FROM meetings")
                for old in self.files() + [export_notes.RECORD_NAME]:
                    (self.out / old).unlink(missing_ok=True)
                self.meeting(1)
                self.run_script("--all")
                first = self.text(PLAIN)
                self.edit_and_run(1, times=2)
                self.write(name, first)
                self.change("UPDATE meetings SET formatted_notes='## Summary\nlater' WHERE id=1")
                for option in ("--sweep", "--all"):
                    self.assertIn(f"kept    {name}: an earlier version", self.run_script(option).stdout)
                self.assertEqual(self.text(name), first)
                self.assertTrue(any("later" in self.text(found) for found in self.files()))
                self.assertEqual(len(self.files()), 2)

    def start_over(self, body="version one", folder=1):
        """Leave one meeting and an empty export folder without a record."""
        self.db.execute("DELETE FROM meetings")
        for name in self.files() + [export_notes.RECORD_NAME]:
            (self.out / name).unlink(missing_ok=True)
        (self.home / "meeting-markdown-export-index.json").unlink(missing_ok=True)
        self.meeting(1, notes=f"## Summary\n{body}", folder=folder)

    def edit(self, body):
        self.change(f"UPDATE meetings SET formatted_notes='## Summary\n{body}' WHERE id=1")

    def assert_kept(self, name, text, later):
        """Run every mode, also after another edit, and look for the version put back and the newest one."""
        for option in ("--sweep", "--all", "--all"):
            done = self.run_script(option)
            self.assertEqual(self.text(name), text)
            self.assertIn(f"kept    {name}: an earlier version", done.stdout)
            self.assertEqual(done.returncode, 0)
        self.assertTrue(any(later in self.text(found) for found in self.files()))
        self.edit("still later")
        self.run_script("--all")
        self.assertEqual(self.text(name), text)
        self.assertTrue(any("still later" in self.text(found) for found in self.files()))

    def test_a_version_the_app_replaced_itself_stays_when_it_comes_back(self):
        # No hook, no folder: the app replaces its own file, and the script has seen only the first version.
        flat = "2026-12-02-daily-notes.md"
        for hashed, back in itertools.product((True, False), (flat, "2026-12-02-daily-4-notes.md", "Design/" + flat)):
            with self.subTest(hashed=hashed, back=back):
                self.start_over(folder=None)
                self.app_export(export_text("## Summary\nversion one"), hashed=hashed)
                self.assertEqual(self.run_script("--all").stdout, "0 changes, 0 left in place\n")
                first = self.text(flat)
                self.edit("version two")
                self.app_export(export_text("## Summary\nversion two"), hashed=hashed)
                self.write(back, first)
                self.assert_kept(back, first, "version two")

    def test_a_version_the_app_wrote_over_stays_whatever_the_app_exports_next(self):
        flat = "2026-12-02-daily-notes.md"
        for then in ("another meeting takes the name", "another meeting", "a newer version", "a page"):
            with self.subTest(then=then):
                self.start_over(folder=None)
                self.meeting(2, notes="## Summary\nbody 2", folder=None)
                first = self.app_places("## Summary\nversion one").read_text()
                self.run_script("--sweep")
                self.edit("version two")
                self.app_places("## Summary\nversion two").unlink()
                if then == "another meeting takes the name":
                    self.app_places("## Summary\nbody 2", 2).rename(self.out / "2026-12-02-daily-2-notes.md")
                self.write(flat, first)
                if then == "another meeting":
                    self.app_places("## Summary\nbody 2", 2)
                elif then == "a newer version":
                    self.edit("version three")
                    self.app_places("## Summary\nversion three")
                elif then == "a page":
                    self.app_places(self.FAILURES[0])
                self.assert_kept(flat, first, "body 2" if then == "a page" else "version")

    def test_a_path_that_went_to_another_export_is_no_new_version(self):
        # The script wrote version three over what the app wrote. Then the entry of version two is retired.
        self.start_over(folder=None)
        for body in ("version one", "version two"):
            self.edit(body)
            self.app_places(f"## Summary\n{body}")
            self.run_script("--sweep")
        self.edit("version three")
        self.run_script("--all")
        index = self.home / "meeting-markdown-export-index.json"
        index.write_text(index.read_text().replace('"kind"', '"retired": true, "kind"'))
        self.edit("version four")
        self.assertIn("updated 2026-12-02-daily-notes.md", self.run_script("--all").stdout)
        self.assertEqual(self.files(), ["2026-12-02-daily-notes.md"])

    def test_a_version_the_app_wrote_again_is_the_last_one_again(self):
        self.start_over()
        self.app_export(export_text("## Summary\nversion one"))
        self.run_script("--sweep")
        for body in ("version two", "version one", "version three"):
            self.edit(body)
            self.app_export(export_text(f"## Summary\n{body}"))
            self.assertEqual(self.run_script("--sweep").returncode, 0)
            self.assertEqual(self.files(), [PLAIN])
            self.assertIn(body, self.text(PLAIN))

    def killed(self, option, call, before):
        """Run the script and stop it for good right before or after its first such call."""
        real = getattr(os, call) if call == "replace" else getattr(export_notes, call)

        def stop(*args):
            if not before:
                real(*args)
            raise KeyboardInterrupt
        with mock.patch.object(os if call == "replace" else export_notes, call, stop), \
                self.assertRaises(KeyboardInterrupt):
            self.run_script(option)

    def test_a_version_a_killed_run_replaced_stays_when_it_comes_back(self):
        for option in ("--all", "--sweep"):
            with self.subTest(option=option):
                self.start_over()
                self.run_script("--all")
                first = self.text(PLAIN)
                self.edit("version two")
                if option == "--sweep":
                    self.app_export(export_text("## Summary\nversion two"))
                self.killed(option, "replace", before=False)
                self.assertIn("version two", self.text(PLAIN))
                self.write(PLAIN, first)
                self.assert_kept(PLAIN, first, "version two")

    def test_an_older_copy_a_killed_run_left_is_an_earlier_version(self):
        # The app's flat file is version two, the filed one version one, and the run writes version three.
        self.start_over()
        self.run_script("--all")
        flat = self.app_export(export_text("## Summary\nversion two"))
        second = self.text(flat.name)
        self.edit("version three")
        self.killed("--all", "replace", before=False)
        self.write(PLAIN, second)
        self.assert_kept(PLAIN, second, "version three")

    def test_a_run_killed_right_before_it_replaces_loses_nothing(self):
        self.start_over()
        self.run_script("--all")
        first = self.text(PLAIN)
        self.edit("version two")
        self.killed("--all", "replace", before=True)
        self.assertEqual(self.files(), [PLAIN])
        self.assert_kept(PLAIN, first, "version two")

    def test_a_version_stays_when_the_folder_is_a_link(self):
        elsewhere = self.home / "elsewhere"
        elsewhere.mkdir()
        (self.out / "Growth").symlink_to(elsewhere)
        self.meeting(1, notes="## Summary\nversion one")
        self.run_script("--all")
        filed = elsewhere / Path(PLAIN).name
        first = filed.read_text(encoding="utf-8")
        self.edit("version two")
        self.assertIn(f"updated {PLAIN}", self.run_script("--all").stdout)
        self.assertEqual(self.run_script("--all").stdout, "0 changes, 0 left in place\n")
        filed.write_text(first, encoding="utf-8")
        self.assertIn(f"kept    {PLAIN}: an earlier version", self.run_script("--all").stdout)
        self.edit("version three")
        self.assertEqual(self.run_script("--all").returncode, 0)
        self.assertEqual(filed.read_text(encoding="utf-8"), first)
        self.assertIn("version three", self.text(SECOND))

    def test_a_linked_folder_is_read_and_a_folder_with_two_paths_only_once(self):
        # A good export behind a link, and then a summary that fails: the same as in a normal folder.
        for link in (self.home / "elsewhere", self.out / "Design"):
            with self.subTest(link=link.name):
                self.start_over()
                link.mkdir(exist_ok=True)
                (self.out / "Growth").symlink_to(link)
                self.meeting(2, TWO, folder=2)
                self.run_script("--all")
                before = {name: self.text(name) for name in (PLAIN, SECOND) if (self.out / name).exists()}
                self.db.execute("UPDATE meetings SET formatted_notes=? WHERE id=1", (self.FAILURES[0],))
                self.db.commit()
                for _ in range(2):
                    done = self.run_script("--all")
                    self.assertEqual(done.returncode, 0, done.stdout)
                    self.assertIn("meeting 1 has no summary now, so its last export with one stays", done.stdout)
                    self.assertIn("0 changes, 0 left in place", done.stdout)
                    self.assertEqual({name: self.text(name) for name in before}, before)
                (self.out / "Growth").unlink()
                for path in link.glob("*.md"):
                    path.unlink()

    def test_an_earlier_version_stays_one_when_the_notes_read_like_it_again(self):
        self.start_over()
        self.run_script("--all")
        first = self.text(PLAIN)
        self.edit("version two")
        self.run_script("--all")
        self.write(PLAIN, first)
        self.edit("version one")
        self.assertIn("0 changes", self.run_script("--all").stdout)
        self.edit("version three")
        self.run_script("--all")
        self.assertEqual(self.text(PLAIN), first)
        self.assertIn("version three", self.text(SECOND))

    def test_nothing_is_replaced_when_the_record_cannot_be_saved(self):
        self.start_over()
        self.run_script("--all")
        first = self.text(PLAIN)
        self.edit("version two")
        record = self.out / export_notes.RECORD_NAME
        record.chmod(0o400)
        done = self.run_script("--all")
        record.chmod(0o600)
        self.assertEqual(done.returncode, 1)
        self.assertIn(f"left    {PLAIN}: not written: ", done.stdout)
        self.assertEqual((self.files(), self.text(PLAIN)), ([PLAIN], first))
        self.assertEqual(self.run_script("--all").returncode, 0)
        self.assertIn("version two", self.text(PLAIN))

    def test_a_new_write_with_an_unsaved_record_exits_one(self):
        self.meeting(1)

        def fail_save(record):
            record.error = OSError(errno.EIO, "Input/output error")

        with mock.patch.object(export_notes.Record, "save", fail_save):
            done = self.run_script("--all")
        self.assertEqual(done.returncode, 1)
        self.assertIn("Warning: the record of written files was not saved", done.stderr)
        self.assertIn("body 1", self.text(PLAIN))

    def test_a_replace_the_disk_refuses_is_done_by_the_next_run(self):
        self.start_over()
        self.run_script("--all")
        self.edit("version two")
        with mock.patch.object(os, "replace", side_effect=OSError(errno.EIO, "Input/output error")):
            self.assertEqual(self.run_script("--all").returncode, 1)
        self.assertIn("version one", self.text(PLAIN))
        self.assertEqual(self.run_script("--all").returncode, 0)
        self.assertEqual(self.files(), [PLAIN])
        self.assertIn("version two", self.text(PLAIN))

    # A copy of the library

    def test_a_copy_of_the_library_never_works_in_the_live_export_folder(self):
        live, config = export_notes.DB_PATH, export_notes.CONFIG_PATH
        live.parent.mkdir(parents=True)
        config.write_text(json.dumps({"auto_export_markdown_folder_path": str(self.out)}))
        self.meeting(1, notes="## Summary\nthe older one")
        copy, link = self.home / "transcriber.db", self.home / "same.db"
        live.write_bytes(copy.read_bytes())
        link.symlink_to(live)
        with contextlib.closing(sqlite3.connect(live)) as db, db:
            db.execute("UPDATE meetings SET formatted_notes='## Summary\nthe last good one'")

        def run(*options):
            out, err = io.StringIO(), io.StringIO()
            with mock.patch.object(sys, "argv", [str(SCRIPT), *map(str, options)]), \
                    contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
                return export_notes.main(), err.getvalue()
        # The live library is the live one under every name of its file.
        for options in ((), ("--db", live), ("--db", link)):
            self.assertEqual(run("--all", *options)[0], 0)
        last = self.text(PLAIN)
        self.assertIn("the last good one", last)
        (self.home / "linked").symlink_to(self.out)
        for action in (["--all"], ["--sweep"], ["--all", "--dry-run"], ["--wait-for", 1, "--timeout", 0]):
            for out in ([], ["--out", self.out], ["--out", self.home / "linked"], ["--out", self.out / "Growth"],
                        ["--out", self.home]):
                with self.subTest(action=action, out=out):
                    code, error = run(*action, "--db", copy, *out)
                    self.assertEqual(code, 2)
                    self.assertIn("is not the live library", error)
                    self.assertEqual((self.files(), self.text(PLAIN)), ([PLAIN], last))
        other = self.home / "another"
        other.mkdir()
        self.assertEqual(run("--all", "--db", copy, "--out", other)[0], 0)
        self.assertIn("the older one", (other / PLAIN).read_text(encoding="utf-8"))
        self.assertEqual(self.text(PLAIN), last)

    def test_imported_typed_notes_emptied_before_the_first_run_are_kept(self):
        typed = export_text("## Action Items\n- call Sam").replace("**Date:**", "**Created in Granola:**")
        self.meeting(1, notes="## Action Items\nbody 1", source="granola_import")
        self.app_export(typed)
        self.run_script("--all")
        self.assertIn(typed, [self.text(name) for name in self.files()])

    # A name of the operator's own

    def test_a_copy_under_a_name_of_your_own_is_never_moved_or_removed(self):
        self.meeting(1)
        self.run_script("--all")
        mine = ("For client/Version one.md", "Growth/client.md", "Growth/2026-12-02-Daily-notes copy.md")
        for name in mine:
            self.write(name, self.text(PLAIN))
        for action in (["--sweep"], ["--all"], ["--wait-for", "1", "--timeout", "0"]):
            done = self.run_script(*action)
            self.assertEqual(done.returncode, 0)
            for name in mine:
                self.assertEqual(done.stdout.count(f"kept    {name}: its name is not one an export gets"), 1)
        self.edit_and_run(1)
        for name in mine:
            self.assertIn("body 1", self.text(name))
        self.assertIn("edit 2 of 1", self.text(PLAIN))
        self.assertEqual(len(self.files()), 4)

    def test_a_copy_under_a_name_of_your_own_does_not_end_the_wait(self):
        self.meeting(1)
        self.run_script("--all")
        self.write("For client/Version one.md", self.text(PLAIN))
        os.utime(self.out / PLAIN, (1000, 1000))
        self.assertIn("no new export of meeting 1", self.run_script("--wait-for", "1", "--timeout", "0").stdout)

    def test_a_name_changed_only_in_case_or_accents_is_your_own(self):
        good, page = "## Summary\nafter the resume", self.FAILURES[0]
        names = ("2026-12-02-Daily-notes.md", "2026-12-02-daily-2-NOTES.md", "2026-12-02-D\u00e0ily-notes.md",
                 "2026-12-02-daily-notes.MD")
        for name, notes, action in itertools.product(names, (good, page), ("--all", "--wait-for")):
            with self.subTest(name=name, notes=notes[:12], action=action):
                self.db.execute("DELETE FROM meetings")
                for old in self.files() + [export_notes.RECORD_NAME]:
                    (self.out / old).unlink(missing_ok=True)
                self.meeting(1)
                self.run_script("--all")
                first = self.text(PLAIN)
                (self.out / PLAIN).rename(self.out / "Growth" / name)
                self.db.execute("UPDATE meetings SET formatted_notes=? WHERE id=1", (notes,))
                self.db.commit()
                if action == "--wait-for":
                    self.app_export(export_text(notes))
                    self.run_script("--wait-for", "1", "--timeout", "0")
                for _ in range(2):
                    done = self.run_script("--all")
                    self.assertEqual(done.returncode, 0)
                self.assertIn("0 changes", done.stdout)
                self.assertIn(name, os.listdir(self.out / "Growth"))
                self.assertEqual(self.text(f"Growth/{name}"), first)
                self.assertEqual([self.text(found) for found in self.files() if found != f"Growth/{name}"],
                                 [export_text(notes)])

    def test_a_free_name_is_free_without_case_and_accents(self):
        # As a disk that tells capitals apart sees it too: only the names in the folder count.
        self.write("Growth/Caf\u00c9-Stra\u00dfe.md", "mine")
        for name, free in (("cafe-strasse.md", False), ("cafe\u0301-stra\u00dfe.md", False), ("cafe-strasse-2.md", True)):
            with self.subTest(name=name):
                self.assertIs(export_notes.is_free(self.out / "Growth" / name, set()), free)
        self.assertFalse(export_notes.is_free(self.out / "New" / "A.md", {export_notes.fold(str(self.out / "new" / "a.md"))}))

    def test_an_unfiled_title_with_an_accent_gets_one_unnumbered_file(self):
        flat = "2026-12-02-cafe-notes.md"
        accented = ("2026-12-02-caf\u00e9-notes.md", "2026-12-02-cafe\u0301-notes.md")
        for name, action in itertools.product(accented, ("--sweep", "--all")):
            with self.subTest(export=name, action=action):
                self.start_over("body 1", folder=None)
                self.change("UPDATE meetings SET title='Caf\u00e9' WHERE id=1")
                self.app_export(export_text("## Summary\nbody 1", title="Caf\u00e9"), name=name)
                done = self.run_script(action)
                self.assertEqual(done.returncode, 0, done.stdout)
                self.assertEqual(self.files(), [flat])
                self.assertNotIn("kept    ", done.stdout)
                self.assertIn("body 1", self.text(flat))
                self.assertEqual(self.run_script(action).stdout, "0 changes, 0 left in place\n")
                self.assertEqual(self.files(), [flat])
        # A file edited by hand in that place stays with its text.
        for name, action in itertools.product((flat, *accented), ("--sweep", "--all")):
            with self.subTest(edited=name, action=action):
                self.start_over("body 1", folder=None)
                self.change("UPDATE meetings SET title='Caf\u00e9' WHERE id=1")
                edited = export_text("## Summary\nmy own words", title="Caf\u00e9")
                self.write(name, edited)
                done = self.run_script(action)
                self.assertEqual(done.returncode, 0, done.stdout)
                self.assertIn(f"kept    {name}: ", done.stdout)
                self.assertEqual(self.text(name), edited)
                expected = [name] if action == "--sweep" else sorted([name, "2026-12-02-cafe-2-notes.md"])
                self.assertEqual(self.files(), expected)

    # The one function that replaces, moves and deletes

    def test_nothing_goes_when_its_bytes_are_not_the_last_ones_written(self):
        self.meeting(1)
        self.meeting(2, TWO)
        self.run_script("--all")
        free = self.out / "Growth" / "2026-12-02-free-notes.md"
        with mock.patch.dict(os.environ, {"TZ": "UTC"}):
            time.tzset()
            library = export_notes.load_library(self.home / "transcriber.db", self.out)
            export_notes.scan(library)
            first, second = library.meetings
            # Edited after the scan, and one byte is enough.
            self.write(PLAIN, self.text(PLAIN).replace("body 1", "body I"))
            edited, other = self.text(PLAIN), self.text(SECOND)
            for source, target in ((self.out / PLAIN, None), (self.out / PLAIN, free), ("new", self.out / PLAIN),
                                   (self.out / SECOND, None), ("new", self.out / SECOND),
                                   (self.out / SECOND, self.out / PLAIN)):
                for dry_run in (True, False):
                    with self.subTest(source=str(source), target=target, dry_run=dry_run):
                        with self.assertRaises(export_notes.Stays):
                            export_notes.change(library, first, source, target, dry_run)
                        self.assertEqual((self.text(PLAIN), self.text(SECOND)), (edited, other))
                        self.assertEqual(self.files(), [SECOND, PLAIN])
            # A page without a summary replaces not even the meeting's own proven export.
            second.notes = self.FAILURES[0]
            with self.assertRaises(export_notes.Stays):
                export_notes.change(library, second, export_notes.render(second), self.out / SECOND, False)
            self.assertEqual(self.text(SECOND), other)
        time.tzset()

    def test_only_one_function_touches_a_file_in_the_export_folder(self):
        """List every call that writes, moves or deletes a file. A new one has to go through change()."""
        allowed = {
            "export_notes.py": {
                "Record.save": ["open"],
                # Called by change() alone, see below.
                "claim": ["os.open", "os.replace", "unlink"],
                "change": ["mkdir", "tempfile.mkstemp", "os.fdopen", "chmod", "unlink", "os.replace", "mkdir", "unlink"],
            },
            # The hook and the batch helper write their logs, their own work folder and backups beside the library.
            "file_new_meeting.py": {
                "journal": ["open"], "start_export_move": ["mkdir", "open"], "start_summary_format": ["open"]},
            "resummarize_meetings.py": {
                "generate_one": ["tempfile.mkdtemp", "shutil.rmtree"],
                "backup_current_notes": ["write_text"],
                "summary_generate_mode": ["mkdir", "write_text", "replace", "write_text"],
                "summary_apply_notes_mode": ["write_text", "unlink"],
            },
        }
        for script, functions in allowed.items():
            with self.subTest(script=script):
                self.assertEqual(disk_calls(ROOT / "scripts" / script), functions)
        text = (ROOT / "scripts" / "export_notes.py").read_text(encoding="utf-8")
        self.assertEqual(text.count("claim("), 2, "claim() is for change() alone")

    def test_a_title_in_another_script_is_an_export_name(self):
        for title, name in (("Cafe\u0301 \u6771\u4eac", "cafe\u0301-\u6771\u4eac"), ("\u0939\u093f\u0928", "\u0939\u093f\u0928")):
            with self.subTest(title=title):
                self.db.execute("DELETE FROM meetings")
                self.meeting(1, title=title)
                flat = self.app_export(export_text("## Summary\nbody 1", title=title), name=f"2026-12-02-{name}-notes.md")
                self.assertEqual(self.run_script("--sweep").returncode, 0)
                self.assertFalse(flat.exists())
                for left in self.files():
                    (self.out / left).unlink()

    # Two runs, a run that is cut off, and other disks

    def test_a_second_run_waits_for_the_first(self):
        self.meeting(1)
        folder = os.open(self.out, os.O_RDONLY)
        self.addCleanup(os.close, folder)
        fcntl.flock(folder, fcntl.LOCK_EX)
        second = subprocess.Popen(
            [sys.executable, "-I", str(SCRIPT), "--all", "--db", str(self.home / "transcriber.db"), "--out", str(self.out)],
            stdout=subprocess.DEVNULL, env={**os.environ, "HOME": str(self.home)})
        with self.assertRaises(subprocess.TimeoutExpired):
            second.wait(2)
        self.assertEqual(self.files(), [])
        fcntl.flock(folder, fcntl.LOCK_UN)
        self.assertEqual(second.wait(60), 0)
        self.assertEqual(self.files(), [PLAIN])

    def test_an_export_is_known_before_it_has_its_name(self):
        self.meeting(1)
        library = export_notes.load_library(self.home / "transcriber.db", self.out)
        with mock.patch.object(export_notes, "claim", side_effect=KeyboardInterrupt), self.assertRaises(KeyboardInterrupt):
            export_notes.write_all(library, self.out, False)
        self.assertEqual(len(export_notes.Record(self.out / export_notes.RECORD_NAME).rows), 1)
        self.assertEqual(self.files(), [])

    def test_a_file_that_changes_while_it_is_read_is_no_export(self):
        self.meeting(1)
        path, read = self.app_export(export_text("## Summary\nbody 1")), Path.read_bytes

        def edited_meanwhile(file):
            if file == path:
                path.write_text(self.text(path.name).replace("body 1", "words of my own"), encoding="utf-8")
            return read(file)
        with mock.patch.object(Path, "read_bytes", edited_meanwhile):
            self.assertIsNone(export_notes.read_export(path))

    def test_a_disk_without_the_exclusive_rename_is_still_written_and_never_over_a_file(self):
        def refuse(*_):
            export_notes.ctypes.set_errno(errno.ENOTSUP)
            return -1
        for rename in (refuse, None):
            with self.subTest(rename=rename), mock.patch.object(export_notes, "RENAME_NEW", rename):
                source, target = self.write("a.md", "source"), self.write("b.md", "taken")
                with self.assertRaises(FileExistsError):
                    export_notes.claim(source, target)
                self.assertEqual((source.read_text(), target.read_text()), ("source", "taken"))
                target.unlink()
                export_notes.claim(source, target)
                self.assertEqual((source.exists(), target.read_text()), (False, "source"))
                with self.assertRaises(OSError):
                    export_notes.claim(self.out / "gone.md", self.out / "c.md")
                self.assertFalse((self.out / "c.md").exists())

    # Another kind of export of the same meeting

    def test_transcript_and_full_exports_are_no_copies_of_the_notes(self):
        self.meeting(1)
        self.run_script("--all")
        transcript = export_text("## Raw Transcript\n\n[09:00:01] A: hi")
        full = export_text("## Summary\nbody 1\n\n---\n\n## Raw Transcript\n\n[09:00:01] A: hi")
        for options in ("--sweep", "--all"):
            for name, text, kind in (("2026-12-02-daily-transcript.md", transcript, "transcript"),
                                     ("2026-12-02-daily.md", full, "full_meeting")):
                with self.subTest(options=options, kind=kind):
                    self.app_export(text, kind=kind, name=name)
                    self.assertEqual(self.run_script(options).returncode, 0)
                    self.assertIn("body 1", self.text(PLAIN))
                    self.assertEqual(self.files(), sorted([PLAIN, f"Growth/{name}"]))
                    # It follows its meeting, and an export of the same name takes a number.
                    self.app_export(text + "\n", kind=kind, name=name)
                    self.assertEqual(self.run_script(options).returncode, 0)
                    self.assertEqual(self.text(f"Growth/{name}"), text)
                    self.change("UPDATE meetings SET folder_id=2 WHERE id=1")
                    self.assertEqual(self.run_script(options).returncode, 0)
                    self.assertEqual(self.text(f"Design/{name}"), text)
                    self.assertEqual(self.text(f"Design/{Path(name).stem}-2.md"), text + "\n")
                    self.change("UPDATE meetings SET folder_id=1 WHERE id=1")
                    for left in (name, f"{Path(name).stem}-2.md"):
                        (self.out / "Design" / left).unlink()
                    self.run_script("--sweep")

    def test_an_export_of_the_typed_notes_is_no_copy_of_the_summary(self):
        typed = "- call Sam\n\n## Later\n- ask Kim"
        self.meeting(1, written=typed)
        self.run_script("--all")
        mine = "2026-12-02-daily-notes.md"
        for now in (typed, typed + "\n- one more since", ""):
            # The operator typed on, or cleared the notes, after the export.
            for options in ("--sweep", "--all"):
                with self.subTest(now=now, options=options):
                    self.db.execute("UPDATE meetings SET manual_notes=? WHERE id=1", (now,))
                    self.db.commit()
                    self.write(mine, export_text(typed))
                    self.assertEqual(self.run_script(options).returncode, 0)
                    self.assertEqual(self.run_script("--all").returncode, 0)
                    self.assertEqual(self.files(), [mine, PLAIN])
                    self.assertIn("call Sam", self.text(mine))
                    self.assertIn("body 1", self.text(PLAIN))
                    (self.out / mine).unlink()

    def test_a_summary_with_the_typed_notes_below_it_is_still_a_copy(self):
        self.meeting(1, written="- call Sam")
        self.app_export(export_text("## Summary\nold\n\n### Written notes\n\n- call Sam"))
        self.assertEqual(self.run_script("--all").returncode, 0)
        self.assertEqual(self.files(), [PLAIN])

    def test_typed_notes_that_share_a_heading_with_the_summary_are_never_lost(self):
        typed = "## Action Items\n- call Sam"
        summary = "## Summary\nbody 1\n\n## Action Items\n- [ ] ship"
        empty = "UPDATE meetings SET manual_notes='' WHERE id=1"
        # Seen as typed notes first and emptied then, emptied before any run, and under the plain name.
        for name, seen_first in itertools.product(("2026-12-02-daily-notes.md", PLAIN), (True, False)):
            for action in ("--all", "--sweep"):
                with self.subTest(name=name, seen_first=seen_first, action=action):
                    self.db.execute("DELETE FROM meetings")
                    for old in self.files() + [export_notes.RECORD_NAME]:
                        (self.out / old).unlink(missing_ok=True)
                    self.meeting(1, notes=summary, written=typed)
                    self.write(name, export_text(typed))
                    if seen_first:
                        self.assertEqual(self.run_script(action).returncode, 0)
                    self.change(empty)
                    for _ in range(2):
                        done = self.run_script("--all")
                        self.assertEqual(done.returncode, 0)
                        self.assertNotIn("removed", done.stdout)
                    self.assertEqual(len(self.files()), 2)
                    texts = [self.text(found) for found in self.files()]
                    self.assertIn(export_text(typed), texts)
                    self.assertTrue(any("body 1" in text for text in texts))
                    self.assertIn(f"kept    {name}: ", done.stdout)

    def test_a_summary_that_reads_like_the_typed_notes_adds_one_file_at_most(self):
        typed = "## Action Items\n- call Sam"
        for folder in (None, 1):
            with self.subTest(folder=folder):
                self.start_over(folder=folder)
                self.db.execute("UPDATE meetings SET formatted_notes=?, manual_notes=?", (typed, typed))
                self.db.commit()
                self.app_places(typed)
                self.run_script("--all")
                first = self.files()
                self.assertLessEqual(len(first), 1 if folder is None else 2)
                for _ in range(3):
                    self.assertEqual(self.run_script("--all").stdout, "0 changes, 0 left in place\n")
                    self.assertEqual(self.files(), first)
                # An edit still leaves the typed notes alone, and adds the one file for the summary.
                self.edit("something new")
                for _ in range(2):
                    self.assertEqual(self.run_script("--all").returncode, 0)
                self.assertIn(export_text(typed), [self.text(name) for name in self.files()])
                self.assertEqual(sum("something new" in self.text(name) for name in self.files()), 1)

    def test_a_kind_once_known_outlives_the_library_text(self):
        # The summary becomes word for word what the typed notes were, and changes again.
        typed = "## Action Items\n- call Sam"
        self.meeting(1, written=typed)
        self.write("Growth/mine.md", export_text(typed))
        self.run_script("--all")
        self.change(f"UPDATE meetings SET manual_notes='', formatted_notes='{typed}' WHERE id=1")
        self.run_script("--all")
        self.change("UPDATE meetings SET formatted_notes='## Summary\nnew' WHERE id=1")
        self.run_script("--all")
        self.assertEqual(self.text("Growth/mine.md"), export_text(typed))
        self.assertEqual(self.files(), [PLAIN, "Growth/mine.md"])

    def test_imported_typed_notes_the_app_exported_as_notes_are_kept(self):
        # The app's own notes export holds the typed notes of an imported meeting that has no summary.
        typed = "## Action Items\n- call Sam"
        self.meeting(1, notes="", written=typed)
        self.app_export(export_text(typed))
        self.run_script("--sweep")
        self.change("UPDATE meetings SET manual_notes='', formatted_notes='## Action Items\nbody 1' WHERE id=1")
        self.assertEqual(self.run_script("--all").returncode, 0)
        self.assertTrue(any("call Sam" in self.text(name) for name in self.files()))
        self.assertTrue(any("body 1" in self.text(name) for name in self.files()))

    # The same meeting

    def test_a_filed_export_edited_by_hand_survives_a_resume(self):
        self.meeting(1)
        self.app_export(export_text("## Summary\nbody 1"))
        self.run_script("--wait-for", "1", "--timeout", "0")
        self.write(PLAIN, self.text(PLAIN).replace("body 1", "body 1\na line of my own"))
        for body in ("after the resume", "after a second one"):
            self.app_export(export_text(f"## Summary\n{body}"))
            done = self.run_script("--wait-for", "1", "--timeout", "0")
            self.assertEqual(done.returncode, 0)
            self.assertIn(f"kept    {PLAIN}: edited by hand", done.stdout)
            self.assertEqual(done.stdout.count("kept "), 1)
            self.assertIn("a line of my own", self.text(PLAIN))
            self.assertIn(body, self.text(SECOND))
            self.assertEqual(self.files(), [SECOND, PLAIN])
        self.assertEqual(self.run_script("--all").returncode, 0)
        self.assertIn("a line of my own", self.text(PLAIN))
        self.assertEqual(self.files(), [SECOND, PLAIN])

    def test_an_edited_filed_export_does_not_end_the_wait(self):
        self.meeting(1)
        self.run_script("--all")
        self.write(PLAIN, self.text(PLAIN).replace("body 1", "edited just now"))
        self.assertIn("no new export of meeting 1", self.run_script("--wait-for", "1", "--timeout", "0").stdout)

    def test_a_title_changed_in_case_or_punctuation_keeps_one_file(self):
        self.meeting(1)
        self.run_script("--all")
        for title in ("daily", "Daily!", "DAILY"):
            with self.subTest(title=title):
                self.change(f"UPDATE meetings SET title='{title}' WHERE id=1")
                self.assertEqual(self.run_script("--all").returncode, 0)
                self.assertEqual(self.files(), [PLAIN])
                self.assertTrue(self.text(PLAIN).startswith(f"# {title}\n"))

    def test_a_new_title_renames_the_one_file(self):
        self.meeting(1)
        self.run_script("--all")
        for options, title in (("--sweep", "Weekly"), ("--all", "Monthly")):
            self.change(f"UPDATE meetings SET title='{title}' WHERE id=1")
            self.assertEqual(self.run_script(options).returncode, 0)
            self.assertEqual(self.files(), [f"Growth/2026-12-02-{title.lower()}-notes.md"])

    def test_a_change_of_time_zone_keeps_one_file_for_each_meeting(self):
        self.meeting(1)
        # This one starts on another day in New York.
        self.meeting(2, "2026-12-03T02:00:00Z", title="Late")
        self.run_script("--all")
        for zone, late in (("America/New_York", "02"), ("Asia/Tokyo", "03"), ("UTC", "03")):
            with self.subTest(zone=zone):
                self.assertEqual(self.run_script("--all", zone=zone).returncode, 0)
                self.assertEqual(self.files(), [PLAIN, f"Growth/2026-12-{late}-late-notes.md"])

    def test_a_newer_export_replaces_the_filed_one_and_an_older_one_does_not(self):
        self.meeting(1)
        self.app_export(export_text("## Summary\nfiled"))
        self.run_script("--sweep")
        self.app_export(export_text("## Summary\nnewer"))
        done = self.run_script("--sweep")
        self.assertEqual(done.returncode, 0)
        self.assertIn(f"replaced {PLAIN}: by the newer export 2026-12-02-daily-notes.md", done.stdout)
        self.assertIn("1 changes", done.stdout)
        self.assertIn("newer", self.text(PLAIN))
        self.assertEqual(self.files(), [PLAIN])
        flat = self.write("2026-12-02-daily-notes.md", export_text("## Summary\nstale"))
        os.utime(flat, (1000, 1000))
        self.index_file(flat)
        self.assertEqual(self.run_script("--sweep").returncode, 1)
        self.assertIn("newer", self.text(PLAIN))
        self.assertIn("stale", flat.read_text(encoding="utf-8"))

    # The app puts one of these in the place of a summary it could not make.
    FAILURES = (
        "## Summary failed\n\nMeeting: Daily\n\nNo answer.\n\n## Raw Transcript\n\n[09:00:01] A: hi",
        "## Raw Transcript\n\nRecovered from live transcript checkpoints.\n\n[09:00:01] A: hi",
    )
    NO_NOTES = "*No structured notes available. Raw transcript included below.*\n\n## Raw Transcript\n\n[09:00:01] A: hi"

    def failed_resume(self, page, exported=None):
        """A filed summary with a correction, and then a resume whose summary fails."""
        self.db.execute("DELETE FROM meetings")
        for name in self.files() + [export_notes.RECORD_NAME]:
            (self.out / name).unlink(missing_ok=True)
        self.meeting(1, notes="## Summary\ncorrected by hand in the app")
        self.app_export(export_text("## Summary\ncorrected by hand in the app"))
        self.run_script("--wait-for", "1", "--timeout", "0")
        self.assertEqual(self.files(), [PLAIN])
        self.db.execute("UPDATE meetings SET formatted_notes=? WHERE id=1", (page,))
        self.db.commit()
        return self.app_export(export_text(exported or page))

    def test_a_failed_summary_never_takes_the_place_of_a_good_one(self):
        for page, exported in ((self.FAILURES[0], None), (self.FAILURES[1], self.NO_NOTES), (self.FAILURES[1], None)):
            for action in (["--wait-for", "1", "--timeout", "0"], ["--sweep"], ["--all"]):
                with self.subTest(page=page[:18], action=action):
                    flat = self.failed_resume(page, exported)
                    for step in (action, ["--sweep"], ["--all"]):
                        done = self.run_script(*step)
                        self.assertEqual(done.returncode, 0, done.stdout)
                        self.assertIn("corrected by hand", self.text(PLAIN))
                        self.assertEqual(self.files(), ["2026-12-02-daily-notes.md", PLAIN])
                        self.assertIn(f"kept    {flat.name}: it has no summary", done.stdout)
                    self.assertIn(f"kept    {PLAIN}: meeting 1 has no summary now", done.stdout)
                    # A folder move takes the good export along.
                    self.change("UPDATE meetings SET folder_id=2 WHERE id=1")
                    self.assertEqual(self.run_script("--all").returncode, 0)
                    self.assertIn("corrected by hand", self.text("Design/2026-12-02-daily-notes.md"))

    def test_the_next_good_summary_replaces_both(self):
        for resumed_again in (True, False):
            with self.subTest(resumed_again=resumed_again):
                self.failed_resume(self.FAILURES[0])
                self.run_script("--wait-for", "1", "--timeout", "0")
                self.change("UPDATE meetings SET formatted_notes='## Summary\nafter the retry' WHERE id=1")
                if resumed_again:
                    self.app_export(export_text("## Summary\nafter the retry"))
                self.assertEqual(self.run_script("--sweep" if resumed_again else "--all").returncode, 0)
                self.assertEqual(self.files(), [PLAIN])
                self.assertIn("after the retry", self.text(PLAIN))

    def test_a_page_beside_an_unfiled_summary_replaces_nothing_and_goes_with_the_next_summary(self):
        flat, beside = "2026-12-02-daily-notes.md", "2026-12-02-daily-notes-2.md"
        for page, folder in itertools.product(self.FAILURES, (None, 1)):
            with self.subTest(page=page[:18], folder=folder):
                self.start_over("corrected by hand", folder)
                good = self.app_places("## Summary\ncorrected by hand")
                for _ in range(2):
                    # The summary fails twice. The second page takes the place of the first.
                    self.db.execute("UPDATE meetings SET formatted_notes=?", (page + "\nmore",))
                    self.db.commit()
                    self.assertEqual(self.app_places(page + "\nmore").name, beside)
                    self.assertIn("corrected by hand", good.read_text())
                filed = flat if folder is None else PLAIN
                for step in (["--wait-for", "1", "--timeout", "0"], ["--sweep"], ["--all"], ["--all"]):
                    done = self.run_script(*step)
                    self.assertEqual(done.returncode, 0, done.stdout)
                    self.assertIn("corrected by hand", self.text(filed))
                    self.assertEqual(self.files(), sorted([filed, beside]))
                    self.assertIn(f"kept    {beside}: it has no summary", done.stdout)
                self.edit("after the retry")
                self.app_places("## Summary\nafter the retry")
                self.assertEqual(self.run_script("--all").returncode, 0)
                self.assertEqual(self.files(), [filed])
                self.assertIn("after the retry", self.text(filed))

    def test_a_page_somebody_deletes_leaves_the_summary_the_last_one(self):
        self.start_over(folder=None)
        self.app_places("## Summary\nversion one")
        self.run_script("--sweep")
        self.app_places(self.FAILURES[0]).unlink()
        self.run_script("--sweep")
        self.edit("version two")
        self.assertIn("updated 2026-12-02-daily-notes.md", self.run_script("--all").stdout)
        self.assertEqual(self.files(), ["2026-12-02-daily-notes.md"])

    def test_a_failure_page_left_from_before_does_not_end_the_wait(self):
        flat = self.failed_resume(self.FAILURES[0])
        self.assertNotIn("waited", self.run_script("--wait-for", "1", "--timeout", "0").stdout)
        for path in (flat, self.out / PLAIN):
            os.utime(path, (1000, 1000))
        self.assertIn("no new export of meeting 1", self.run_script("--wait-for", "1", "--timeout", "0").stdout)

    def test_a_failure_page_is_filed_when_it_is_the_only_export(self):
        for action in ("--sweep", "--all"):
            with self.subTest(action=action):
                self.db.execute("DELETE FROM meetings")
                (self.out / export_notes.RECORD_NAME).unlink(missing_ok=True)
                self.meeting(1, notes=self.FAILURES[0])
                self.app_export(export_text(self.FAILURES[0]))
                self.assertEqual(self.run_script(action).returncode, 0)
                self.assertEqual(self.files(), [PLAIN])
                # An older good export, such as one put back from a backup, takes its place.
                good = self.app_export(export_text("## Summary\nput back"))
                os.utime(good, (1000, 1000))
                self.index_file(good)
                self.assertEqual(self.run_script(action).returncode, 0)
                self.assertEqual(self.files(), [PLAIN])
                self.assertIn("put back", self.text(PLAIN))
                (self.out / PLAIN).unlink()

    def test_all_rewrites_after_an_edit_and_removes_only_older_notes_exports(self):
        self.meeting(1)
        self.app_export(export_text("## Summary\nfirst text"))
        self.run_script("--all")
        self.assertEqual(self.files(), [PLAIN])
        self.change("UPDATE meetings SET formatted_notes='## Summary\nedited' WHERE id=1")
        self.assertIn(f"updated {PLAIN}", self.run_script("--all").stdout)
        self.assertIn("edited", self.text(PLAIN))
        self.assertEqual(self.run_script("--all").stdout, "0 changes, 0 left in place\n")

    def test_a_folder_renamed_only_in_case_or_accents_keeps_its_exports(self):
        self.change("UPDATE meeting_folders SET name='Caf\u00e9' WHERE id=1")
        self.meeting(1)
        self.run_script("--all")
        for name in ("caf\u00e9", "CAFE\u0301"):
            with self.subTest(name=name):
                self.change(f"UPDATE meeting_folders SET name='{name}' WHERE id=1")
                self.run_script("--all")
                self.run_script("--all")
                self.assertTrue(self.files())
                self.assertIn("body 1", self.text(self.files()[0]))

    def test_a_dry_run_writes_nothing(self):
        self.meeting(1)
        self.write("2026-12-02-daily-notes.md", export_text("## Summary\nfirst text"))
        for option in ("--all", "--sweep"):
            self.assertIn("dry run: ", self.run_script(option, "--dry-run").stdout)
            self.assertEqual(self.files(), ["2026-12-02-daily-notes.md"])
            self.assertFalse((self.out / "Growth").exists())
            self.assertFalse((self.out / export_notes.RECORD_NAME).exists())

    def test_notes_without_a_section_are_filed_but_not_written(self):
        self.meeting(1, notes="- only a list")
        self.write("2026-12-02-daily-notes.md", export_text("- only a list"))
        self.assertEqual(self.run_script("--all").returncode, 0)
        self.assertEqual(self.files(), [PLAIN])

    def test_a_very_long_title_is_written(self):
        self.meeting(1, title="word " * 100)
        self.meeting(2, TWO)
        self.assertEqual(self.run_script("--all").returncode, 0)
        self.assertEqual(len(self.files()), 2)

    def test_an_unreadable_start_time_stops_only_its_own_meeting(self):
        self.meeting(1, start="yesterday")
        self.meeting(2, TWO)
        self.assertEqual(self.run_script("--all").returncode, 0)
        self.assertEqual(self.files(), [PLAIN])

    def test_the_wait_is_not_over_for_an_export_that_was_filed_long_ago(self):
        self.meeting(1)
        filed = self.write(PLAIN, export_text("## Summary\nbody 1"))
        os.utime(filed, (1000, 1000))
        self.index_file(filed)
        done = self.run_script("--wait-for", "1", "--timeout", "0")
        self.assertIn("no new export of meeting 1", done.stdout)
        self.app_export(export_text("## Summary\nafter the resume"))
        done = self.run_script("--wait-for", "1", "--timeout", "0")
        self.assertNotIn("waited", done.stdout)
        self.assertIn("after the resume", self.text(PLAIN))

    # A file that appears, and a write that fails, while the script runs

    def test_a_name_taken_since_the_check_is_not_replaced(self):
        source, target = self.write("a.md", "source"), self.write("b.md", "just written by the app")
        with self.assertRaises(FileExistsError):
            export_notes.claim(source, target)
        self.assertEqual((source.read_text(), target.read_text()), ("source", "just written by the app"))

    def test_a_failed_write_keeps_the_older_copy(self):
        self.meeting(1)
        self.app_export(export_text("## Summary\nthe only copy"))
        with mock.patch.dict(os.environ, {"TZ": "UTC"}):
            time.tzset()
            library = export_notes.load_library(self.home / "transcriber.db", self.out)
        time.tzset()
        with mock.patch.object(export_notes, "change", side_effect=OSError(28, "No space left on device")):
            report, unplaced = export_notes.write_all(library, self.out, False)
        self.assertIn("not written: No space left on device", report[0])
        self.assertEqual((unplaced, self.files()), (1, ["2026-12-02-daily-notes.md"]))

    # The app's own format

    def test_the_header_has_the_apps_form(self):
        for seconds, shown in ((900, "15 minutes"), (3600, "1h 0m"), (59.6, "1 minutes"), (125, "2m 5s"), (3.4, "3s")):
            with self.subTest(seconds=seconds):
                self.db.execute("DELETE FROM meetings")
                self.meeting(1, seconds=seconds)
                self.run_script("--all")
                self.assertIn(f"**Duration:** {shown}\n", self.text(PLAIN))
        self.db.execute("DELETE FROM meetings")
        self.meeting(1, template=None, source="granola_import", notes="## Summary\nbody\n")
        self.run_script("--all")
        self.assertEqual(self.text(PLAIN), (
            "# Daily\n\n**Created in Granola:** 2 Dec 2026 at 09:00\n**Source:** Imported from Granola\n"
            f"**Words:** 1\n\n---\n\n## Summary\nbody\n\n\n---\n\n{FOOTER}"))

    def test_an_export_from_a_mac_in_another_english_region_is_filed(self):
        self.meeting(2, TWO)
        self.write("2026-12-02-daily-notes.md", export_text("## Summary\nbody 2", date="Dec 2, 2026 at 3:00\u202fPM"))
        self.assertEqual(self.run_script("--sweep").returncode, 0)
        self.assertEqual(self.files(), [PLAIN])


if __name__ == "__main__":
    unittest.main()
