#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# MODULE: SKILLED TRANSCRIBER POST-MEETING FILING HOOK
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0

"""
File a newly finished meeting into its folder by the standing rules in
references/filing.md, start export_notes.py in the background to move the
meeting's notes export into the matching folder under meeting-notes/, and start
render_summary.py --wait-for in the background to format the summary after the
meeting settles. Skilled Transcriber runs this file after each recorded meeting and writes
one JSON event to stdin:

    {"schemaVersion":1,"event":"meeting.completed","kind":"meeting","id":42,"completedAt":"..."}

Usage: file_new_meeting.py [--dry-run] [--db PATH] < event.json
Output: nothing on stdout (Skilled Transcriber discards it). Every decision is appended to
        meeting-hook-filing.jsonl beside the database. Exit 0 when the meeting
        was filed or deliberately left unfiled, 1 on an error Skilled Transcriber should log,
        2 on an event this script does not understand.

Options:
    --dry-run   Decide and journal, but write nothing to the database.
    --db        Another transcriber.db, for testing on a copy. The journal lands beside it.
"""

import argparse
import json
import os
import re
import sqlite3
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path
from typing import Callable, Dict, List, Optional, Tuple

# ───────────────────────────────────────────────────────────────
# 1. CONFIGURATION
# ───────────────────────────────────────────────────────────────

SUPPORT_DIR = Path.home() / "Library/Application Support/Skilled Transcriber"
DB_PATH = SUPPORT_DIR / "transcriber.db"
JOURNAL_NAME = "meeting-hook-filing.jsonl"
EXPORT_SCRIPT = Path(__file__).resolve().parent / "export_notes.py"
EXPORT_LOG_NAME = "meeting-hook-export.log"
SUMMARY_SCRIPT = Path(__file__).resolve().parent / "render_summary.py"
SUMMARY_LOG_NAME = "meeting-hook-summary-format.log"

REQUIRED_COLUMNS = {
    "meetings": {"id", "title", "folder_id", "updated_at", "sync_dirty", "deleted_at"},
    "meeting_folders": {"id", "name", "parent_id"},
    "meeting_participants": {"meeting_id", "display_name", "email_address", "is_suppressed"},
}

# The app itself writes folder_id only through a single-column UPDATE, so this
# write survives the app running. Waiting out its write lock is enough.
BUSY_TIMEOUT_SECONDS = 10

# The rules name the operator's own folders, meeting titles and colleagues, so
# none of them live in this file. They are set on this machine and never
# committed: "filing_rules", "strategy_person" and "company_folder" in the
# git-ignored local-settings.json at the repository root, with
# TRANSCRIBER_STRATEGY_PERSON and TRANSCRIBER_COMPANY_FOLDER as environment overrides for
# the two names. local-settings.example.json shows the shape with invented
# values. With no settings the hook files nothing by title and leaves every
# meeting unfiled for a reading, which is always safe.
LOCAL_SETTINGS = Path(__file__).resolve().parent.parent.parent / "local-settings.json"

# The keys a filing rule may use to match a meeting title. A rule matches when
# any one of the keys it carries matches. Text values are compared in the
# normalized form, so they are case and dash insensitive.
MATCH_KEYS = ("title_starts", "title_contains", "title_contains_all", "title_search", "title_match")


def read_local_settings(path: Path = LOCAL_SETTINGS) -> dict:
    """Read the git-ignored local settings, or nothing when they are absent or unreadable.

    Args:
        path: The settings file.

    Returns:
        The settings object, or an empty dict.
    """
    if not path.is_file():
        return {}
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        print(f"Warning: {path.name} is unreadable, so no filing rule applies: {exc}", file=sys.stderr)
        return {}
    return data if isinstance(data, dict) else {}


def load_strategy_person(settings: dict) -> str:
    """Read the strategy person's name from the environment or local settings.

    Args:
        settings: The parsed local settings.

    Returns:
        The name in lower case, or an empty string when rule 2 is off.
    """
    name = os.environ.get("TRANSCRIBER_STRATEGY_PERSON", "") or settings.get("strategy_person", "")
    return str(name or "").strip().lower()


def load_company_folder(settings: dict) -> str:
    """Read the company-wide folder name from the environment or local settings.

    Args:
        settings: The parsed local settings.

    Returns:
        The folder name, or an empty string when rule 9 is off.
    """
    name = os.environ.get("TRANSCRIBER_COMPANY_FOLDER", "") or settings.get("company_folder", "")
    return str(name or "").strip()


class Meeting:
    """One meeting as the filing rules see it."""
    def __init__(self, meeting_id: int, title: str, folder_id: Optional[int], people: List[str]) -> None:
        """Hold one meeting's fields and its normalized title.

        Args:
            meeting_id: The meeting's id.
            title: The meeting's title.
            folder_id: The current folder, or None when unfiled.
            people: Normalized participant lines.
        """
        self.id = meeting_id
        self.title = title
        self.folder_id = folder_id
        self.people = people
        self.key = normalize(title)


def normalize(text: str) -> str:
    """Lower-case text, plain its quotes and dashes and collapse whitespace.

    Args:
        text: A title or a participant line.

    Returns:
        The text in the form the rules compare against.
    """
    text = text.lower().strip()
    for fancy, plain in (("’", "'"), ("–", "-"), ("—", "-")):
        text = text.replace(fancy, plain)
    return re.sub(r"\s+", " ", text)


def company_wide_title(key: str) -> bool:
    """Report whether a normalized title reads as a company-wide session.

    Args:
        key: The normalized title.

    Returns:
        True for a bracketed "mandatory" tag or a monthly wrap-up or snapshot.
    """
    return bool(
        re.search(r"[\[{(]mandatory[\]})]", key) is not None
        or ("monthly" in key and ("wrap-up" in key or "snapshot" in key))
    )


class Rule:
    """One numbered filing rule read from the local settings."""
    def __init__(self, number: int, folder: str, kind: str, predicate: Optional[Callable[[Meeting], bool]]) -> None:
        """Hold one rule.

        Args:
            number: The rule number the journal records.
            folder: The leaf name of the folder the rule files into.
            kind: "title", "strategy_person" or "company_wide".
            predicate: The title test for a "title" rule, else None.
        """
        self.number = number
        self.folder = folder
        self.kind = kind
        self.predicate = predicate


def _text_list(value: object) -> List[str]:
    """Normalize a string or a list of strings from the settings.

    Args:
        value: A string, a list of strings or anything else.

    Returns:
        The non-empty normalized strings.

    Raises:
        ValueError: When the value is neither a string nor a list of strings.
    """
    if isinstance(value, str):
        value = [value]
    if not isinstance(value, list) or not all(isinstance(item, str) for item in value):
        raise ValueError("expected a string or a list of strings")
    return [normalize(item) for item in value if item.strip()]


def title_predicate(entry: dict) -> Callable[[Meeting], bool]:
    """Build the title test of one "title" rule from its match keys.

    Args:
        entry: One rule object from the settings.

    Returns:
        A predicate that holds when any of the rule's match keys matches.

    Raises:
        ValueError: When the rule has no match key or a key holds a bad value.
    """
    tests: List[Callable[[Meeting], bool]] = []
    if "title_starts" in entry:
        prefixes = tuple(_text_list(entry["title_starts"]))
        tests.append(lambda m, p=prefixes: bool(p) and m.key.startswith(p))
    if "title_contains" in entry:
        parts = _text_list(entry["title_contains"])
        tests.append(lambda m, p=parts: any(part in m.key for part in p))
    if "title_contains_all" in entry:
        every = _text_list(entry["title_contains_all"])
        tests.append(lambda m, p=every: bool(p) and all(part in m.key for part in p))
    if "title_search" in entry:
        found = re.compile(str(entry["title_search"]))
        tests.append(lambda m, r=found: r.search(m.key) is not None)
    if "title_match" in entry:
        anchored = re.compile(str(entry["title_match"]))
        tests.append(lambda m, r=anchored: r.match(m.key) is not None)
    if not tests:
        raise ValueError(f"a title rule needs one of {', '.join(MATCH_KEYS)}")
    return lambda m: any(test(m) for test in tests)


def parse_rules(raw: object, company_folder: str) -> List[Rule]:
    """Turn the "filing_rules" list from the settings into rules, in order.

    A malformed rule is skipped with a warning rather than stopping the hook,
    because a hook that crashes leaves every later meeting unfiled too.

    Args:
        raw: The "filing_rules" value, normally a list of objects.
        company_folder: The company folder, used by a "company_wide" rule without its own folder.

    Returns:
        The valid rules in the order the settings list them.
    """
    if raw is None:
        return []
    if not isinstance(raw, list):
        print("Warning: filing_rules is not a list, so no filing rule applies", file=sys.stderr)
        return []
    rules: List[Rule] = []
    for index, entry in enumerate(raw, start=1):
        try:
            if not isinstance(entry, dict):
                raise ValueError("a rule must be an object")
            number = entry.get("rule", index)
            if not isinstance(number, int) or isinstance(number, bool):
                raise ValueError("rule must be a whole number")
            folder = str(entry.get("folder", "") or "").strip()
            if entry.get("strategy_person") is True:
                kind, predicate = "strategy_person", None
            elif entry.get("company_wide") is True:
                kind, predicate = "company_wide", None
                folder = folder or company_folder
            else:
                kind, predicate = "title", title_predicate(entry)
            if not folder and kind != "company_wide":
                raise ValueError("a rule needs a folder")
            rules.append(Rule(number, folder, kind, predicate))
        except (ValueError, re.error) as exc:
            print(f"Warning: filing rule {index} skipped: {exc}", file=sys.stderr)
    return rules


class FilingSettings:
    """Everything the decision reads from this machine's settings."""
    def __init__(self, strategy_person: str, company_folder: str, rules: List[Rule]) -> None:
        """Hold the two names and the ordered rules.

        Args:
            strategy_person: The strategy person's name in lower case, or "".
            company_folder: The company-wide folder, or "".
            rules: The rules in the order they apply.
        """
        self.strategy_person = strategy_person
        self.company_folder = company_folder
        self.rules = rules


def load_filing_settings(path: Path = LOCAL_SETTINGS) -> FilingSettings:
    """Read the filing settings from the environment and the local settings file.

    Args:
        path: The settings file.

    Returns:
        The settings. With no file and no environment, no rule applies.
    """
    settings = read_local_settings(path)
    company_folder = load_company_folder(settings)
    return FilingSettings(
        load_strategy_person(settings),
        company_folder,
        parse_rules(settings.get("filing_rules"), company_folder),
    )


# ───────────────────────────────────────────────────────────────
# 2. GUARDS
# ───────────────────────────────────────────────────────────────


class HookError(Exception):
    """An error Skilled Transcriber should record in meeting-hook.log."""


def read_event(raw: str) -> int:
    """Validate the app's hook event and return its meeting id.

    Args:
        raw: The text the app wrote to stdin.

    Returns:
        The positive meeting id.

    Raises:
        ValueError: When the event is not one this script understands.
    """
    try:
        event = json.loads(raw)
    except json.JSONDecodeError as exc:
        raise ValueError(f"stdin is not JSON: {exc}") from exc
    if not isinstance(event, dict):
        raise ValueError("event is not a JSON object")
    if event.get("schemaVersion") != 1 or event.get("event") != "meeting.completed" or event.get("kind") != "meeting":
        raise ValueError(
            f"unsupported event: schemaVersion={event.get('schemaVersion')!r} event={event.get('event')!r}"
        )
    meeting_id = event.get("id")
    if not isinstance(meeting_id, int) or isinstance(meeting_id, bool) or meeting_id <= 0:
        raise ValueError(f"event id is not a positive integer: {meeting_id!r}")
    return meeting_id


def check_schema(db: sqlite3.Connection) -> None:
    """Stop when a column this hook reads or writes is missing.

    Args:
        db: An open connection to a Skilled Transcriber library.

    Raises:
        HookError: When a required column is missing.
    """
    for table, needed in REQUIRED_COLUMNS.items():
        have = {row[1] for row in db.execute(f"PRAGMA table_info({table})")}
        missing = needed - have
        if missing:
            raise HookError(f"Skilled Transcriber's database changed: {table} lacks {sorted(missing)}")


def folder_paths(db: sqlite3.Connection) -> Dict[int, str]:
    """Map folder id to its display path, such as 'Daily / Product'.

    Args:
        db: An open connection to a Skilled Transcriber library.

    Returns:
        The full 'Parent / Child' path for every folder id.
    """
    rows = db.execute("SELECT id, name, parent_id FROM meeting_folders").fetchall()
    by_id = {fid: (name, parent) for fid, name, parent in rows}
    paths: Dict[int, str] = {}
    for fid in by_id:
        parts, current, seen = [], fid, set()
        while current is not None and current in by_id and current not in seen:
            seen.add(current)
            name, current = by_id[current]
            parts.append(name)
        paths[fid] = " / ".join(reversed(parts))
    return paths


def resolve_leaf(paths: Dict[int, str], leaf: str) -> int:
    # By leaf name, so renaming a parent folder in the app does not break filing.
    """Find the one folder with a given leaf name.

    Args:
        paths: Folder id to display path, from folder_paths().
        leaf: The folder's own name, any case.

    Returns:
        The id of the matching folder.

    Raises:
        HookError: When no folder or several folders carry the name.
    """
    matches = [fid for fid, p in paths.items() if p.split(" / ")[-1].lower() == leaf.lower()]
    if len(matches) != 1:
        found = "no folder" if not matches else f"{len(matches)} folders"
        raise HookError(f"{found} named {leaf!r}; update filing_rules in local-settings.json")
    return matches[0]


# ───────────────────────────────────────────────────────────────
# 3. DECIDE AND FILE
# ───────────────────────────────────────────────────────────────


def load_meeting(db: sqlite3.Connection, meeting_id: int) -> Meeting:
    """Read one meeting and its visible participants.

    Args:
        db: An open connection to a Skilled Transcriber library.
        meeting_id: The id from the hook event.

    Returns:
        The meeting with its normalized title and participant lines.

    Raises:
        HookError: When the meeting is missing or deleted.
    """
    row = db.execute(
        "SELECT id, title, folder_id FROM meetings WHERE id = ? AND deleted_at IS NULL", (meeting_id,)
    ).fetchone()
    if row is None:
        raise HookError(f"meeting {meeting_id} not found or deleted")
    people = [
        normalize(f"{name or ''} {email or ''}")
        for name, email in db.execute(
            "SELECT display_name, email_address FROM meeting_participants "
            "WHERE meeting_id = ? AND is_suppressed = 0",
            (meeting_id,),
        )
    ]
    return Meeting(row[0], row[1] or "", row[2], people)


def decide(m: Meeting, settings: Optional[FilingSettings] = None) -> Tuple[str, Optional[int], Optional[str]]:
    """Return (outcome, rule number, folder leaf) for one meeting.

    The first rule that decides wins. A title that names the strategy person
    when that person did not take part is the operator's call, so it stops the
    rules with "ask-operator" instead of falling through to a later rule.

    Args:
        m: The meeting to file.
        settings: The filing settings, read from this machine when omitted.

    Returns:
        The outcome, the deciding rule number and the folder leaf.
    """
    settings = settings if settings is not None else load_filing_settings()
    if m.folder_id is not None:
        return "already-filed", None, None
    person = settings.strategy_person
    for rule in settings.rules:
        if rule.kind == "strategy_person":
            if not person:
                continue
            if any(person in line for line in m.people):
                return "file", rule.number, rule.folder
            if person in m.key:
                return "ask-operator", rule.number, None
        elif rule.kind == "company_wide":
            if rule.folder and company_wide_title(m.key):
                return "file", rule.number, rule.folder
        elif rule.predicate is not None and rule.predicate(m):
            return "file", rule.number, rule.folder
    return "unmatched", None, None


def journal(path: Path, entry: dict) -> None:
    """Append one timestamped decision to the filing journal.

    Args:
        path: The journal file beside the library.
        entry: The decision to record.
    """
    entry = {"at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"), **entry}
    with path.open("a", encoding="utf-8") as handle:
        handle.write(json.dumps(entry, ensure_ascii=False) + "\n")


def run(meeting_id: int, db_path: Path, dry_run: bool) -> None:
    """Decide where one meeting belongs and file it when a rule decides.

    Args:
        meeting_id: The id from the hook event.
        db_path: The library to change.
        dry_run: Decide and journal, but write nothing.

    Raises:
        HookError: When the library or the write does not match expectations.
    """
    if not db_path.exists():
        raise HookError(f"Skilled Transcriber database not found at {db_path}")
    journal_path = db_path.parent / JOURNAL_NAME
    db = sqlite3.connect(db_path, timeout=BUSY_TIMEOUT_SECONDS)
    try:
        check_schema(db)
        meeting = load_meeting(db, meeting_id)
        outcome, rule, leaf = decide(meeting)
        entry = {"id": meeting.id, "title": meeting.title, "outcome": outcome, "rule": rule}
        if outcome != "file":
            journal(journal_path, entry)
            return
        paths = folder_paths(db)
        folder_id = resolve_leaf(paths, leaf)
        entry["folder"] = paths[folder_id]
        if dry_run:
            journal(journal_path, {**entry, "outcome": "dry-run"})
            return
        with db:
            changed = db.execute(
                "UPDATE meetings SET folder_id = ?, updated_at = strftime('%s','now'), sync_dirty = 1 "
                "WHERE id = ? AND folder_id IS NULL AND deleted_at IS NULL",
                (folder_id, meeting.id),
            ).rowcount
        after = db.execute("SELECT folder_id FROM meetings WHERE id = ?", (meeting.id,)).fetchone()
        if changed != 1 or after is None or after[0] != folder_id:
            journal(journal_path, {**entry, "outcome": "not-written"})
            raise HookError(f"meeting {meeting.id} was not filed; its folder is now {after[0] if after else None}")
        journal(journal_path, {**entry, "outcome": "filed", "rollback_folder_id": None})
    finally:
        db.close()


def start_export_move(meeting_id: int, db_path: Path, dry_run: bool) -> None:
    # Detached, because the app may write the export after this hook returns and
    # the hook must not hold the app for the minutes the export can take.
    """Start export_notes.py in the background to move this meeting's export into its folder.

    Args:
        meeting_id: The id from the hook event.
        db_path: The library the hook used.
        dry_run: Pass --dry-run on, so a test moves nothing.
    """
    command = [sys.executable, str(EXPORT_SCRIPT), "--wait-for", str(meeting_id)]
    if db_path != DB_PATH:
        # A test on a copy of the library must never move files in the live export folder.
        test_out = db_path.parent / "meeting-notes"
        test_out.mkdir(exist_ok=True)
        command += ["--db", str(db_path), "--out", str(test_out), "--timeout", "15"]
    if dry_run:
        command.append("--dry-run")
    with (db_path.parent / EXPORT_LOG_NAME).open("a", encoding="utf-8") as log:
        log.write(f"[{datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')}] meeting {meeting_id}\n")
        log.flush()
        subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=log, stderr=log, start_new_session=True)


def start_summary_format(meeting_id: int, db_path: Path, dry_run: bool) -> None:
    # Detached, because the meeting's automatic full pass can rewrite the
    # transcript and summary after this hook returns. The waiter holds until the
    # meeting is completed and stable, then renders the canonical notes body.
    """Start render_summary.py --wait-for in the background for this meeting.

    Args:
        meeting_id: The id from the hook event.
        db_path: The library the hook used.
        dry_run: Pass --dry-run on, so a test writes nothing.
    """
    command = [sys.executable, str(SUMMARY_SCRIPT), "--wait-for", str(meeting_id)]
    if db_path != DB_PATH:
        command += ["--db-path", str(db_path)]
    if dry_run:
        command.append("--dry-run")
    with (db_path.parent / SUMMARY_LOG_NAME).open("a", encoding="utf-8") as log:
        log.write(f"[{datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')}] meeting {meeting_id}\n")
        log.flush()
        subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=log, stderr=log, start_new_session=True)


def main() -> int:
    """Read the event from stdin and file its meeting.

    Returns:
        0 when filed or left unfiled on purpose, 1 on an error, 2 on an unknown event.
    """
    parser = argparse.ArgumentParser(description="File a finished Skilled Transcriber meeting by the standing rules.")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--db")
    args = parser.parse_args()
    db_path = Path(args.db).expanduser().resolve() if args.db else DB_PATH
    try:
        meeting_id = read_event(sys.stdin.read())
    except ValueError as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 2
    try:
        run(meeting_id, db_path, args.dry_run)
    except (HookError, sqlite3.Error, OSError) as exc:
        print(f"Error: meeting {meeting_id}: {exc}", file=sys.stderr)
        return 1
    else:
        # Start the move only after a filing that returned, so a failed filing leaves the export alone.
        failed = False
        try:
            start_export_move(meeting_id, db_path, args.dry_run)
        except OSError as exc:
            failed = True
            print(f"Error: meeting {meeting_id}: export move not started: {exc}", file=sys.stderr)
        try:
            start_summary_format(meeting_id, db_path, args.dry_run)
        except OSError as exc:
            failed = True
            print(f"Error: meeting {meeting_id}: summary formatter not started: {exc}", file=sys.stderr)
        return 1 if failed else 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
