#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# COMPONENT: STAND-IN FOR TRANSCRIBER-CLI
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0

"""A small transcriber-cli for the script tests, on an invented library. It mimics only the
ok/data shape the script tests read, not the real failure envelope with its command, error code
and fix, nor the real meeting list row fields. It never looks at a real one, because --db-path is required.

STAND_IN_EDIT_AT=N edits the notes just before the Nth read of a meeting, as a person would who
types in the app while a script runs.
"""

import json
import os
import sqlite3
import sys
from pathlib import Path


def make_library(path):
    """Create an empty invented library and return its connection."""
    db = sqlite3.connect(path)
    db.executescript("""
        CREATE TABLE meeting_folders (id INTEGER PRIMARY KEY, name TEXT, parent_id INTEGER);
        CREATE TABLE meeting_participants (meeting_id INTEGER, display_name TEXT, is_suppressed INTEGER,
          insertion_order INTEGER);
        CREATE TABLE meetings (id INTEGER PRIMARY KEY, title TEXT, start_time TEXT DEFAULT '2026-12-02T09:00:00Z',
          duration_seconds REAL DEFAULT 60, raw_transcript TEXT DEFAULT '[09:00:01] Speaker 1: hi',
          formatted_notes TEXT, manual_notes TEXT DEFAULT '', selected_template_id TEXT,
          selected_template_name TEXT DEFAULT 'Meeting', selected_template_kind TEXT, selected_template_prompt TEXT,
          selected_template_skeleton TEXT, folder_id INTEGER, updated_at REAL DEFAULT 0, sync_dirty INTEGER DEFAULT 0,
          deleted_at REAL);
    """)
    return db


def main():
    """Answer one command."""
    args = sys.argv[1:]
    place = args.index("--db-path")
    path = Path(args[place + 1])
    del args[place:place + 2]
    db = sqlite3.connect(path)
    group, command = args[:2]
    if (group, command) == ("speakers", "show"):
        labels = [{"label": "Speaker 1", "name": "Taylor", "nameIsIdentifier": False}]
        print(json.dumps({"ok": True, "data": {"meetingID": int(args[2]), "labels": labels}}))
        return 0
    if command == "list":
        rows = [{"id": row[0]} for row in db.execute("SELECT id FROM meetings WHERE deleted_at IS NULL")]
        print(json.dumps({"ok": True, "data": rows}))
        return 0
    number = int(args[2])
    if command == "update-notes":
        text = Path(args[args.index("--file") + 1]).read_text(encoding="utf-8")
        if not text.strip():
            print(json.dumps({"ok": False, "error": {"message": "Meeting notes cannot be empty."}}))
            return 1
        db.execute("UPDATE meetings SET formatted_notes=? WHERE id=?", (text, number))
        db.commit()
    elif os.environ.get("STAND_IN_EDIT_AT"):
        counter = path.with_suffix(".reads")
        reads = int(counter.read_text() if counter.exists() else 0) + 1
        counter.write_text(str(reads))
        if reads == int(os.environ["STAND_IN_EDIT_AT"]):
            db.execute("UPDATE meetings SET formatted_notes=formatted_notes || '\n- typed meanwhile' WHERE id=?", (number,))
            db.commit()
    row = db.execute("SELECT title, start_time, duration_seconds, raw_transcript, formatted_notes, manual_notes, "
                     "selected_template_name FROM meetings WHERE id=? AND deleted_at IS NULL", (number,)).fetchone()
    if row is None:
        print(json.dumps({"ok": False, "error": {"message": "not found"}}))
        return 1
    names = ("title", "startTime", "durationSeconds", "rawTranscript", "formattedNotes", "manualNotes", "selectedTemplateName")
    data = dict(zip(names, row), id=number, status="completed", notesState="structured_notes" if (row[4] or "").strip() else "missing")
    print(json.dumps({"ok": True, "data": data, "meta": {"dbPath": str(path)}}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
