#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# MODULE: SKILLED TRANSCRIBER NOTES EXPORT INTO THE FOLDER TREE
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0

"""
Write each meeting's notes as Markdown into a tree under meeting-notes/ that
mirrors the folders in Skilled Transcriber, in the same header-and-footer format as its own auto-export, except that for structured notes of a non-Granola meeting beginning ## Raw Transcript the app also resolves speaker labels and appends ---, ## Raw Transcript and the whole transcript when lines are missing, which render() does not write.
Skilled Transcriber writes every new export flat into meeting-notes/; this script puts it in
its folder, and rewrites exports after the notes were edited.

A file is replaced, moved or removed only when its bytes are, at that moment, the ones this
script or the app last wrote for the same meeting. A stored hash with the meeting's id and
start tells, and so does an exact byte-for-byte match with a fresh render of exactly one
meeting. Every other file stays where it is, also one that was edited by hand or got a name
of your own, and the new export takes a free name. A page the app wrote because a
summary failed never replaces anything. The hashes are in a small record in the export
folder, and in the app's own index of its exports.

Usage: export_notes.py (--all | --sweep | --wait-for ID) [--dry-run] [--timeout S] [--db PATH] [--out DIR]
Output: one line per file written, moved or left in place, then a summary line.

Options:
    --all         Write every meeting whose notes hold a section, then remove its older notes exports.
    --sweep       Move existing exports into their folders, without rewriting them.
    --wait-for    Wait for a new export of meeting ID, then sweep (the post-meeting hook).
    --timeout     Seconds --wait-for waits, 300 by default.
    --dry-run     Report what would change and write nothing.
    --db          Another transcriber.db, for testing on a copy. Needs --out outside the live export folder.
    --out         Another export folder, for testing.
"""

import argparse
import calendar
import contextlib
import ctypes
import errno
import fcntl
import hashlib
import json
import os
import re
import sqlite3
import sys
import tempfile
import time
import unicodedata
from datetime import datetime
from pathlib import Path
from typing import Dict, FrozenSet, Iterator, List, NamedTuple, Optional, Set, Tuple, Union

# ───────────────────────────────────────────────────────────────
# 1. CONFIGURATION
# ───────────────────────────────────────────────────────────────

SUPPORT_DIR = Path.home() / "Library/Application Support/Skilled Transcriber"
DB_PATH = SUPPORT_DIR / "transcriber.db"
CONFIG_PATH = SUPPORT_DIR / "config.json"
SKILL_ROOT = Path(__file__).resolve().parent.parent
REPO_ROOT = SKILL_ROOT.parent
DEFAULT_OUT = REPO_ROOT / "meeting-notes"
FOOTER_PATH = SKILL_ROOT / "assets" / "export-footer.txt"

# The app's export footer: its logo as an inline PNG and a link, copied byte for byte.
FOOTER = FOOTER_PATH.read_text(encoding="utf-8")

# The app's index of the files it wrote: "<meeting id>.md" to the path, the kind, a hash, the meeting's start and
# the hashes of the versions it wrote over. A page without a summary has its own entry, "<meeting id>.page.md".
INDEX_NAME = "meeting-markdown-export-index.json"

# This script's own record, in the export folder. Each line is a JSON list with a hash of the file, the
# meeting's id, its start in seconds, the kind, the state and hashes of the places it was seen in, or a hash
# of an entry of the app's index with the entry's key. It never holds a title, a path or text.
RECORD_NAME = ".notes-export-record.jsonl"

# What an export holds. Only the first kind may be replaced or removed.
NOTES = "notes"
# Typed notes, a transcript or a full meeting export.
OTHER = "other"

# Whether the bytes are the last ones written for the meeting, or newer ones took their place.
LAST, GONE = "last", "gone"

UNPROVEN_REASON = "edited by hand, or written before the record of exports had it, so it stays"
GONE_REASON = "an earlier version, not the last one written, so it stays"
SHARED_REASON = "several meetings have this very export, so it stays"
OWN_NAME_REASON = "its name is not one an export gets, so it stays where you put it"
FOREIGN_REASON = "it was written for another meeting or a deleted one"

# What the app stores or exports when it could not make a summary. By then the summary from before is gone
# from the library, so an earlier export can be its last copy.
NO_SUMMARY = re.compile(
    r"\s*(?:\Z|No transcript available\s*\Z|(?:\*No structured notes available[^\n]*\n\s*)?"
    r"## (?:Summary failed|Raw Transcript)[ \t]*(?:\r?\n|\Z))", re.IGNORECASE)

# A title can be empty, or hold a line break when a command set it.
HEADER = re.compile(r"# (.*?)\n\n\*\*(?:Date|Created in Granola):\*\* ([^\n]+)\n", re.DOTALL)
HEADER_END = "\n---\n\n"
# The footer's shape decides, so an export an earlier version signed is still an export.
FOOTER_SHAPE = re.compile(
    r'\n\n---\n\n<img src="data:image/png;base64,[A-Za-z0-9+/=]+" alt="[^"\n]+ logo" width="24" height="24" />'
    r"\n\n\[Exported with [^\]\n]+\]\(https://[^\s()]+\)\s*\Z"
)
GRANOLA_SOURCE = "granola_import"

# The app cuts a title at 50 characters. This limit only keeps a very long title a legal file name.
MAX_SLUG_CHARS = 180
# The hook starts beside the app's export, so an export this much older than the wait still counts as new.
FRESH_SECONDS = 60
# The clocks of the world, in minutes from UTC. Every offset is a whole number of quarters.
EARLIEST_ZONE, LATEST_ZONE, ZONE_STEP = -12 * 60, 14 * 60, 15
# From stdio.h: a rename that fails when the new name is taken.
RENAME_EXCL = 4
NOT_SUPPORTED = (errno.ENOTSUP, errno.EINVAL, errno.ENOSYS)


class Meeting:
    """One live meeting, as the export needs it."""
    def __init__(self, row: tuple, folder: str) -> None:
        """Hold the fields the export header and path use.

        Args:
            row: (id, title, start_time, duration_seconds, word_count, template, notes, source, written notes).
            folder: The folder path such as 'Daily/D. Growth', or '' when unfiled.
        """
        self.id, title, start, self.duration, self.words, self.template, notes, self.source, written = row
        self.title, self.notes, self.written = title or "", notes or "", written or ""
        self.start = parse_start(start)
        self.folder = folder

    @property
    def date_line(self) -> str:
        """The header date, local time to the minute, in the script's own fixed day-first 24-hour form.

        The app writes the date in the Mac's region instead, whose forms date_forms() lists.
        """
        return f"{self.start.day} {self.start.strftime('%b %Y')} at {self.start.strftime('%H:%M')}"

    @property
    def second(self) -> int:
        """The start as whole seconds since 1970, which tells the meeting from a later one with the same id."""
        return int(self.start.timestamp())

    @property
    def clock_minute(self) -> int:
        """The date and time its header shows, as whole minutes, without the zone a header leaves out."""
        return calendar.timegm(self.start.timetuple()) // 60

    @property
    def writable(self) -> bool:
        """Whether the notes have at least one section, so --all writes an export."""
        return "## " in self.notes

    @property
    def failed(self) -> bool:
        """Whether the library has no summary of this meeting, only what the app puts in its place."""
        return NO_SUMMARY.match(self.notes) is not None


class ExportFile:
    """What one file in the export folder says about itself."""
    def __init__(self, path: Path, stat: os.stat_result, raw: bytes, header: "re.Match[str]", footer: int) -> None:
        """Take the header and the text of one export apart.

        Args:
            path: The file.
            stat: Its facts from before the text was read.
            raw: The whole file.
            header: The match of HEADER.
            footer: Where the footer starts in the text.
        """
        self.path, self.stat, self.text = path, stat, header.string
        self.digest = hashlib.sha256(raw).hexdigest()
        self.title, self.shown_date = header.group(1), header.group(2)
        end = self.text.find(HEADER_END, header.end() - 1)
        # The text between the header and the footer.
        self.body = self.text[end + len(HEADER_END):footer] if end >= 0 else ""
        # Whether it is a page without a summary, which never replaces anything.
        self.failed = NO_SUMMARY.match(self.body) is not None

    @property
    def date(self) -> str:
        """The date line with plain spaces. The app writes a narrow no-break space before AM and PM."""
        return self.shown_date.replace("\u202f", " ").replace("\u00a0", " ")

    @property
    def own_name(self) -> bool:
        """Whether the operator named this file: an export starts with its date, in small letters and hyphens."""
        name = unicodedata.normalize("NFC", self.path.name)
        stem = name[:-len(".md")]
        return not (name.endswith(".md") and re.match(r"\d{4}-\d{2}-\d{2}-.", stem) and stem == stem.lower()
                    and all(c == "-" or c.isalnum() or unicodedata.category(c).startswith("M") for c in stem))


# A meeting as a record names it: its id and its start in seconds.
Owner = Tuple[int, int]


class Record:
    """The exports this script wrote or recognised, by a hash of their bytes."""
    def __init__(self, path: Path) -> None:
        """Read the record.

        Args:
            path: Its file. A missing one is an empty record, and an unreadable line proves nothing.
        """
        self.path = path
        # Content hash to (meeting id, start, kind) to the last state noted.
        self.rows: Dict[str, Dict[Tuple[int, int, str], str]] = {}
        # The same to the places this script last saw or put it in, as Library.spot() writes them.
        self.places: Dict[Tuple[str, int, int, str], FrozenSet[str]] = {}
        # The key of each entry of the app's index to the mark this script saw there last.
        self.marks: Dict[str, str] = {}
        self.unsaved: List[str] = []
        self.error: Optional[OSError] = None
        try:
            text = path.read_bytes().decode("utf-8", "replace")
        except OSError:
            text = ""
        # A run that was cut off can leave half a line, and the next one must not be glued to it.
        self.torn = bool(text) and not text.endswith("\n")
        for line in text.split("\n"):
            try:
                fields = json.loads(line)
                if len(fields) == 2 and isinstance(fields[0], str) and isinstance(fields[1], str):
                    self.marks[fields[1]] = fields[0]
                    continue
                digest, meeting, second, kind, state, *places = fields
            except (TypeError, ValueError):
                continue
            if type(meeting) is int and type(second) is int and kind in (NOTES, OTHER) and state in (LAST, GONE):
                self.rows.setdefault(str(digest), {})[(meeting, second, kind)] = state
                self.places[(str(digest), meeting, second, kind)] = frozenset(map(str, places))

    def note(self, m: Owner, kind: str, digest: str, state: str = LAST,
             places: Optional[FrozenSet[str]] = None) -> None:
        """Note that these bytes are the last ones written for a meeting, or are so no longer.

        Args:
            m: The meeting.
            kind: What the export holds.
            digest: The hash of the bytes.
            state: LAST or GONE.
            places: Every place the file is in now, or None to leave what is known.
        """
        known, key = self.rows.setdefault(digest, {}), (digest, *m, kind)
        before = self.places.get(key, frozenset())
        places = before if places is None else places
        if known.get((*m, kind)) != state or places != before:
            known[(*m, kind)], self.places[key] = state, places
            self.unsaved.append(json.dumps([digest, *m, kind, state, *sorted(places)]))

    def mark(self, key: str, mark: str) -> None:
        """Note the entry of the app's index that has this key now."""
        if self.marks.get(key) != mark:
            self.marks[key] = mark
            self.unsaved.append(json.dumps([mark, key]))

    def names(self, digest: str, state: str = LAST) -> Set[Tuple[Owner, str]]:
        """Return each meeting and kind these bytes have this state for."""
        return {((number, second), kind) for (number, second, kind), known in self.rows.get(digest, {}).items()
                if known == state}

    def retire(self, present: Set[str]) -> None:
        """Forget each notes export that is gone from the folder while the meeting has another one there.

        A file with those bytes that comes back, from a backup or a bin, is then no longer the last export.

        Args:
            present: The hashes of all exports in the folder now.
        """
        last = [(digest, m) for digest in self.rows for m, kind in self.names(digest) if kind == NOTES]
        filed = {m for digest, m in last if digest in present}
        for digest, m in last:
            if digest not in present and m in filed:
                self.note(m, NOTES, digest, GONE)

    def save(self) -> None:
        """Add the new lines to the file. A failure is kept in error, because the exports matter more."""
        if not self.unsaved:
            return
        try:
            with self.path.open("ab") as stream:
                stream.write((("\n" if self.torn else "") + "\n".join(self.unsaved) + "\n").encode("ascii"))
        except OSError as exc:
            self.error = exc
        else:
            self.unsaved, self.torn, self.error = [], False, None


class Entry(NamedTuple):
    """The last Markdown file the app wrote for one meeting, with a summary or without one, from its index."""
    number: int
    # Whether it is a page without a summary, which the app keeps apart from the meeting's export.
    page: bool
    # A hash of the whole entry, which tells a new write from one seen before.
    mark: str
    path: str
    kind: str
    # Both are None in an entry of an app from before the hash.
    digest: Optional[str]
    owner: Optional[Owner]
    # The hashes of the versions the app itself wrote over.
    earlier: FrozenSet[str]


class Library:
    """The meetings, with what proves which export belongs to which of them."""
    def __init__(self, meetings: List[Meeting], deleted_minutes: Set[int], folders: Set[str],
                 index: Dict[str, Entry], record: Record, out: Path) -> None:
        """Index the meetings by their id and by the two facts an export header carries.

        Args:
            meetings: Every live meeting, oldest first.
            deleted_minutes: The start minutes of deleted meetings, whose titles are gone.
            folders: The path of every folder of the app under the export folder.
            index: The entries of the app, by their key.
            record: What this script has seen.
            out: The export folder.
        """
        self.meetings, self.deleted_minutes, self.folders = meetings, deleted_minutes, folders
        self.index, self.record, self.out = index, record, out
        self.indexed: Dict[str, List[Entry]] = {}
        for entry in index.values():
            if entry.digest is not None:
                self.indexed.setdefault(entry.digest, []).append(entry)
        # The place of each file scan() proved, to its hash, meeting id and kind. This run writes newer bytes
        # before it removes such a copy, and until then the copy counts as proven where it is.
        self.proven: Dict[str, Tuple[str, int, str]] = {}
        self.by_owner = {(m.id, m.second): m for m in meetings}
        self.by_header: Dict[Tuple[str, str], List[Meeting]] = {}
        self.by_title: Dict[str, List[Meeting]] = {}
        for m in meetings:
            self.by_title.setdefault(m.title, []).append(m)
            for date in date_forms(m):
                self.by_header.setdefault((m.title, date), []).append(m)

    def spot(self, path: Path) -> str:
        """Return a hash of a place in the export folder, the same after the whole folder moved."""
        place = os.path.relpath(claimed(path), fold(os.path.realpath(self.out)))
        return hashlib.sha256(place.encode("utf-8", "replace")).hexdigest()[:16]

    def catch_up(self, present: Dict[str, Set[str]]) -> None:
        """Take in what the app wrote since the last run, before any file is judged.

        The app replaces its own file when nobody touched it. What this script recorded in that very place is
        then an earlier version, also when it stands there again. An export this script filed elsewhere is
        still the one the newer file may replace, as long as that newer file is there. A page without a
        summary is newer than no summary, so it only makes the versions older that the app wrote over.

        Args:
            present: The hash of each export in the folder to the places it is in.
        """
        current = {(entry.owner, entry.digest) for entry in self.index.values()}
        for key, entry in self.index.items():
            if self.record.marks.get(key) == entry.mark:
                continue
            written = self.spot(Path(entry.path))
            missing = entry.kind == NOTES and entry.digest is not None and entry.digest not in present
            for digest, known in self.record.rows.items():
                for (meeting, second, kind), state in list(known.items()):
                    m = (meeting, second)
                    if meeting != entry.number or entry.owner not in (None, m):
                        continue
                    if digest == entry.digest:
                        self.record.note(m, kind, digest)
                    elif kind == NOTES and state == LAST and not entry.page:
                        filed = self.record.places[(digest, *m, kind)] & present.get(digest, set()) - {written}
                        if missing or not filed:
                            self.record.note(m, kind, digest, GONE)
            for digest in entry.earlier:
                if (entry.owner, digest) not in current:
                    self.record.note(entry.owner, NOTES, digest, GONE)
            self.record.mark(key, entry.mark)

    def supersede(self, m: Owner, last: str) -> List[str]:
        """Note that every notes export of a meeting but the one with this hash is an earlier version.

        Args:
            m: The meeting.
            last: The hash of the export that is the last one from here on.

        Returns:
            The recorded hashes that counted until now, to note them again when the write fails.
        """
        until_now = [digest for digest in self.record.rows
                     if digest != last and (m, NOTES) in self.record.names(digest)]
        for digest in until_now:
            self.record.note(m, NOTES, digest, GONE)
        for entry in self.index.values():
            if (entry.owner == m and entry.kind == NOTES and entry.digest not in (None, last)
                    and not any(key[:2] == m for key in self.record.rows.get(entry.digest, {}))):
                self.record.note(m, NOTES, entry.digest, GONE)
        return until_now


class Found(NamedTuple):
    """One export in the folder with its proven meeting and kind, or why nothing is proven."""
    export: ExportFile
    meeting: Optional[Meeting]
    kind: str
    reason: str
    # Every meeting these bytes are the last ones for, more than one when several share them.
    owners: FrozenSet[Owner] = frozenset()


class Stays(OSError):
    """A file that is not proven to be the meeting's own export, so nothing may happen to it."""

# ───────────────────────────────────────────────────────────────
# 2. FORMAT
# ───────────────────────────────────────────────────────────────


def slug(text: str) -> str:
    """Turn a title into this script's file-name form: lower case, ASCII-folded
    (NFKD, non-ASCII dropped), words joined by hyphens, cut at MAX_SLUG_CHARS.

    The app keeps Unicode alphanumerics and cuts the title at 50 characters
    (suggestedFilename), so an app export whose name diverges is recognised by
    its hash or exact bytes rather than by name. It is filed under this
    script's name.

    Args:
        text: The meeting title.

    Returns:
        The slug, 'meeting' when nothing is left.
    """
    plain = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "-", plain.lower()).strip("-")[:MAX_SLUG_CHARS].strip("-") or "meeting"


def parse_start(value: str) -> datetime:
    """Read a stored start time as local time.

    Args:
        value: The start_time column, with or without a zone or fractional seconds.

    Returns:
        The local start time.
    """
    return datetime.fromisoformat(value.replace("Z", "+00:00")).astimezone()


def date_forms(m: Meeting) -> Set[str]:
    """List the English forms the app gives this start time, which follow the Mac's region.

    Args:
        m: The meeting.

    Returns:
        Day first and month first, each with a 24-hour and a 12-hour clock.
    """
    month, twelve = m.start.strftime("%b"), m.start.strftime("%I:%M %p").lstrip("0")
    days = (f"{m.start.day} {month} {m.start.year}", f"{month} {m.start.day}, {m.start.year}")
    return {f"{day}{joint}{clock}" for day in days for joint in (" at ", ", ")
            for clock in (m.start.strftime("%H:%M"), twelve)}


def duration(seconds: Optional[float]) -> str:
    """Format a duration the way the app's header does: '1h 0m', '27m 6s', '15 minutes', '2s'.

    Args:
        seconds: The meeting length.

    Returns:
        The formatted length.
    """
    total = int((seconds or 0) + 0.5)
    hours, rest = divmod(total, 3600)
    minutes, secs = divmod(rest, 60)
    if hours:
        return f"{hours}h {minutes}m"
    if minutes:
        return f"{minutes}m {secs}s" if secs else f"{minutes} minutes"
    return f"{secs}s"


def render(m: Meeting, date: Optional[str] = None) -> str:
    """Build the export text: header, notes and the app's footer.

    Args:
        m: The meeting.
        date: The date line of an export to compare with, whose form follows the region of the Mac.

    Returns:
        The file content, without a final newline. It matches the app's own export only
        when the date argument is the app's shown date, as written_now() passes, except
        for structured notes of a non-Granola meeting beginning ## Raw Transcript, where
        the app also resolves speaker labels and appends ---, ## Raw Transcript and the
        whole transcript when lines are missing, which render() does not write.
    """
    date = date or m.date_line
    if m.source == GRANOLA_SOURCE:
        facts = [f"**Created in Granola:** {date}", "**Source:** Imported from Granola"]
    else:
        facts = [f"**Date:** {date}", f"**Duration:** {duration(m.duration)}"]
    facts.append(f"**Words:** {m.words}")
    if m.template:
        facts.append(f"**Template:** {m.template}")
    header = f"# {m.title}\n\n" + "\n".join(facts) + "\n"
    return f"{header}\n---\n\n{m.notes}\n\n---\n\n{FOOTER}"


def read_export(path: Path) -> Optional[ExportFile]:
    """Read what an export file says about itself.

    Args:
        path: A Markdown file in the export folder.

    Returns:
        Its title, date and text, or None when it is not a complete Skilled Transcriber export or changes meanwhile.
    """
    try:
        if path.is_symlink() or not path.is_file():
            return None
        stat, raw = path.stat(), path.read_bytes()
        text, after = raw.decode("utf-8"), path.stat()
    except (OSError, UnicodeDecodeError):
        return None
    if (stat.st_size, stat.st_mtime_ns) != (after.st_size, after.st_mtime_ns):
        # Somebody is writing it, so its text and its time can be those of two versions.
        return None
    footer, header = FOOTER_SHAPE.search(text), HEADER.match(text)
    return ExportFile(path, stat, raw, header, footer.start()) if footer and header else None

# ───────────────────────────────────────────────────────────────
# 3. LIBRARY
# ───────────────────────────────────────────────────────────────


def export_folder() -> Path:
    """Return the folder Skilled Transcriber auto-exports to, read from its one named setting.

    Returns:
        The configured export folder, or meeting-notes/ in this repository.
    """
    try:
        value = json.loads(CONFIG_PATH.read_text(encoding="utf-8")).get("auto_export_markdown_folder_path")
    except (OSError, ValueError):
        value = None
    return Path(value) if value else DEFAULT_OUT


def folder_paths(db: sqlite3.Connection) -> Dict[int, str]:
    """Map folder id to its path on disk, such as 'Daily/D. Growth'.

    Args:
        db: An open connection to a Skilled Transcriber library.

    Returns:
        The path of every folder, with '/' inside a name replaced by '-'.
    """
    rows = db.execute("SELECT id, name, parent_id FROM meeting_folders").fetchall()
    by_id = {fid: (name, parent) for fid, name, parent in rows}
    paths: Dict[int, str] = {}
    for fid in by_id:
        parts, current, seen = [], fid, set()
        while current is not None and current in by_id and current not in seen:
            seen.add(current)
            name, current = by_id[current]
            part = name.replace("/", "-").strip()
            # A '.' or '..' part would climb out of the export folder.
            parts.append(part if part not in ("", ".", "..") else "Untitled")
        paths[fid] = "/".join(reversed(parts))
    return paths


def load_index(db_path: Path) -> Dict[str, Entry]:
    """Read the app's index of the Markdown files it wrote, kept beside the library.

    Args:
        db_path: The library.

    Returns:
        Each entry by its key, empty when there is no readable index. An entry without a hash or a start is
        from an earlier app and proves nothing, because a size and a time fit several files.
    """
    try:
        raw = json.loads((db_path.parent / INDEX_NAME).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    index: Dict[str, Entry] = {}
    for key, facts in (raw.items() if isinstance(raw, dict) else ()):
        number, _, extension = key.partition(".")
        if not (number.isdigit() and extension in ("md", "page.md") and isinstance(facts, dict) and facts.get("kind")):
            continue
        # The app adds this when the path went to another export. It is no new version of this one.
        facts.pop("retired", None)
        mark = hashlib.sha256(json.dumps(facts, sort_keys=True).encode("utf-8")).hexdigest()
        digest, owner = facts.get("sha256"), None
        try:
            owner = (int(number), int(parse_start(facts["start"]).timestamp()))
        except (KeyError, AttributeError, TypeError, ValueError):
            digest = None
        if not isinstance(digest, str):
            digest = owner = None
        earlier = facts.get("earlier") if owner is not None else None
        index[key] = Entry(int(number), extension != "md", mark, str(facts.get("path")),
                           NOTES if facts["kind"] == "notes" else OTHER, digest, owner,
                           frozenset(map(str, earlier)) if isinstance(earlier, list) else frozenset())
    return index


def load_library(db_path: Path, out: Path) -> Library:
    """Read every live meeting and what tells its export from another one.

    Args:
        db_path: The Skilled Transcriber library, opened read-only.
        out: The export folder, which holds this script's own record.

    Returns:
        The library.
    """
    db = sqlite3.connect(f"{db_path.as_uri()}?mode=ro", uri=True)
    try:
        paths = folder_paths(db)
        rows = db.execute(
            "SELECT id, title, start_time, duration_seconds, word_count, selected_template_name, "
            "formatted_notes, source, manual_notes, folder_id FROM meetings WHERE deleted_at IS NULL "
            "ORDER BY julianday(start_time), id"
        ).fetchall()
        deleted = db.execute("SELECT start_time FROM meetings WHERE deleted_at IS NOT NULL").fetchall()
    finally:
        db.close()
    meetings, minutes = [], set()
    for row in rows:
        try:
            meetings.append(Meeting(row[:9], paths.get(row[9], "") if row[9] is not None else ""))
        except (AttributeError, ValueError):
            print(f"Warning: meeting {row[0]} has no readable start time, so its export stays as it is", file=sys.stderr)
    for (start,) in deleted:
        try:
            minutes.add(int(parse_start(start).timestamp() // 60))
        except (AttributeError, ValueError):
            continue
    return Library(meetings, minutes, set(paths.values()), load_index(db_path), Record(out / RECORD_NAME), out)

# ───────────────────────────────────────────────────────────────
# 4. OWNERSHIP AND PATHS
# ───────────────────────────────────────────────────────────────


def is_typed(m: Meeting, export: ExportFile) -> bool:
    """Report whether an export holds exactly the notes the operator typed."""
    return bool(m.written.strip()) and export.body.strip() == m.written.strip()


def can_show(clock: int, minute: int) -> bool:
    """Report whether a start could stand in a header as this date and time.

    A header has no time zone. An export made before the Mac changed its zone shows the
    clock of that zone, so another start can read the same.

    Args:
        clock: The date and time of a header, as whole minutes.
        minute: The start of a meeting, as whole minutes since 1970.

    Returns:
        True when some zone gives that start this clock time.
    """
    offset = clock - minute
    return EARLIEST_ZONE <= offset <= LATEST_ZONE and offset % ZONE_STEP == 0


def written_now(library: Library, export: ExportFile) -> List[Meeting]:
    """List the meetings whose export render() would produce with these very bytes."""
    return [m for m in library.by_header.get((export.title, export.date), [])
            if export.text == render(m, export.shown_date)]


def recognised(library: Library, export: ExportFile, found: List[Meeting]) -> bool:
    """Report whether a file no hash knows counts as written by this script, because it would write the same.

    That is how exports from before the record, and those of an app whose index has no hash, become known.

    Args:
        library: The library.
        export: The export.
        found: The meetings from written_now().

    Returns:
        False when no or several meetings fit, when the text is the operator's typed notes, or when a
        deleted meeting or another one with the title can have shown this date and time.
    """
    if len(found) != 1 or is_typed(found[0], export):
        return False
    m = found[0]
    others = {other.second // 60 for other in library.by_title[m.title] if other is not m}
    return not any(can_show(m.clock_minute, minute) for minute in library.deleted_minutes | others)


def prove(library: Library, export: ExportFile) -> Found:
    """Tell for which meeting this script or the app last wrote the bytes of a file.

    A stored hash proves it, with the meeting's id and start, and so does an exact byte-for-byte
    match with a fresh render of exactly one meeting. The header does not: the operator can have
    changed the text below it, and two meetings can share a title and a time. Bytes that were written
    for several meetings, for a deleted one or before a later version prove nothing.

    Args:
        library: The library.
        export: The file as it was just read.

    Returns:
        The file with its meeting and kind, or with the reason why it stays.
    """
    def stays(reason: str) -> Found:
        return Found(export, None, OTHER, reason)

    if export.own_name:
        return stays(OWN_NAME_REASON)
    names, gone = library.record.names(export.digest), library.record.names(export.digest, GONE)
    known, before = {owner for owner, _ in names | gone}, {owner for owner, _ in gone}
    for entry in library.indexed.get(export.digest, []):
        owner, kind = entry.owner, entry.kind
        if owner not in known:
            m = library.by_owner.get(owner)
            # The app's notes export of an imported meeting can hold the notes the operator typed.
            if m is not None and (is_typed(m, export) or (m.source == GRANOLA_SOURCE and export.text != render(m))):
                kind = OTHER
            names.add((owner, kind))
    found = written_now(library, export)
    if not names:
        # What is known to be an earlier version stays one, also when the notes read like it again.
        if gone or not recognised(library, export, found):
            return stays(GONE_REASON if gone else UNPROVEN_REASON)
        names = {((found[0].id, found[0].second), NOTES)}
    owners = {owner for owner, _ in names} | {(m.id, m.second) for m in found}
    # The file can be the earlier version of one meeting and the last one of another.
    if len(owners | before) > 1:
        return Found(export, None, NOTES, SHARED_REASON, frozenset(owners - before))
    m = library.by_owner.get(next(iter(owners)))
    if m is None:
        return stays(FOREIGN_REASON)
    # One text can be the typed notes in one file and the summary in another. Then it is not replaced.
    return Found(export, m, NOTES if {kind for _, kind in names} == {NOTES} else OTHER, "",
                 frozenset(owners))


def fold(name: str) -> str:
    """Return a name without case and accents, the widest sense in which two names can be the same."""
    plain = unicodedata.normalize("NFKD", unicodedata.normalize("NFKD", name).casefold())
    return "".join(c for c in plain if not unicodedata.combining(c))


def overlaps(one: Path, other: Path) -> bool:
    """Report whether two folders are the same or one lies in the other, on disk and not by their spelling."""
    one, other = Path(os.path.realpath(one)), Path(os.path.realpath(other))
    return (any(same_place(folder, other) for folder in (one, *one.parents))
            or any(same_place(one, folder) for folder in other.parents))


def claimed(path: Path) -> str:
    """Return the folded path as it is on disk, so two links to one folder give a file one name."""
    return fold(os.path.join(os.path.realpath(path.parent), path.name))


def names_in(folder: Path) -> List[str]:
    """List the names in a folder, none when it is not there yet."""
    try:
        return os.listdir(folder)
    except OSError:
        return []


def is_free(path: Path, taken: Set[str], own: FrozenSet[str] = frozenset()) -> bool:
    """Report whether nothing holds a path, compared without case and accents.

    Args:
        path: The path.
        taken: The folded paths that are spoken for.
        own: Folded names in the folder of this meeting's own proven notes exports that go
            to this path or are removed.

    Returns:
        True when no entry of the folder and no other export of this run has the name, or
        when its only holder is one of own.
    """
    if claimed(path) in taken:
        return False
    holders = [name for name in names_in(path.parent) if fold(name) == fold(path.name)]
    if holders:
        return (len(holders) == 1 and fold(holders[0]) in own
                and (not os.path.lexists(path) or same_place(path, path.parent / holders[0])))
    return not os.path.lexists(path)


def same_place(one: Path, other: Path) -> bool:
    """Report whether two paths name one file or folder on disk."""
    try:
        return os.path.samefile(one, other)
    except OSError:
        return False


def exports_in(library: Library) -> List[ExportFile]:
    """Read every export in the tree, in path order. Other Markdown files are left out.

    Args:
        library: The library, whose folders are read too when the tree has a link in their place.

    Returns:
        The exports. A folder that can be reached in two ways is read once.
    """
    folders = [Path(folder) for folder, _, _ in os.walk(library.out)]
    read, files = set(), []
    for folder in folders + [library.out / name for name in sorted(library.folders)]:
        try:
            facts = folder.stat()
        except OSError:
            continue
        if (facts.st_dev, facts.st_ino) not in read:
            read.add((facts.st_dev, facts.st_ino))
            files += [folder / name for name in names_in(folder) if name.endswith(".md")]
    return [export for export in map(read_export, sorted(files)) if export is not None]


def scan(library: Library) -> List[Found]:
    """Read every export in the tree and note what is proven of it.

    Args:
        library: The library.

    Returns:
        The exports in path order.
    """
    exports, present = exports_in(library), {}
    for export in exports:
        present.setdefault(export.digest, set()).add(library.spot(export.path))
    library.catch_up(present)
    found = [prove(library, export) for export in exports]
    for f in found:
        for owner in f.owners:
            # The app forgets a file once it writes a newer one, and the library changes with the next edit.
            library.record.note(owner, f.kind, f.export.digest, places=frozenset(present[f.export.digest]))
    library.record.retire(set(present))
    library.proven = {library.spot(f.export.path): (f.export.digest, f.meeting.id, f.kind)
                      for f in found if f.meeting is not None}
    return found


def with_summary(found: List[Found]) -> Set[int]:
    """Return the meetings that have an export with a summary."""
    return {f.meeting.id for f in found if f.meeting is not None and f.kind == NOTES and not f.export.failed}


def targets(library: Library, out: Path, found: List[Found], wanted: Set[int],
            texts: Dict[int, str]) -> Tuple[Dict[int, Path], Dict[Path, str]]:
    """Give each wanted meeting one file path that holds its own export or nothing.

    An export that already sits in its folder keeps its number, also after the meeting that
    held the plain name was deleted. One with a summary goes before a page without. Another gets
    the first number no file holds.

    Args:
        library: The library.
        out: The export folder.
        found: The exports from scan().
        wanted: The ids to place.
        texts: The export each meeting is about to get. A file that has this text already is its place too,
            unless it is another meeting's.

    Returns:
        (meeting id to its path, a report line for each file that holds a wanted name).
    """
    result: Dict[int, Path] = {}
    taken: Set[str] = set()
    held: Dict[Path, str] = {}
    reasons = {f.export.path: f.reason for f in found if f.meeting is None}
    waiting = []
    for m in library.meetings:
        if m.id not in wanted:
            continue
        base = f"{m.start.strftime('%Y-%m-%d')}-{slug(m.title)}"
        folder = out / m.folder if m.folder else out
        numbered = re.compile(rf"{re.escape(base)}(?:-(\d+))?-notes\.md")
        placed, same = [], []
        for f in found:
            name = numbered.fullmatch(f.export.path.name)
            if name and same_place(f.export.path.parent, folder):
                spot = (f.export.failed, int(name.group(1) or 1), f.export.path)
                if f.meeting is m and f.kind == NOTES:
                    placed.append(spot)
                elif f.meeting in (None, m) and f.export.text == texts.get(m.id):
                    same.append(spot)
        if placed:
            result[m.id] = min(placed)[2]
            taken.add(claimed(result[m.id]))
        else:
            waiting.append((m, base, folder, same))
    for m, base, folder, same in waiting:
        own = frozenset(fold(f.export.path.name) for f in found
                        if f.meeting is m and f.kind == NOTES and same_place(f.export.path.parent, folder))
        path, n = folder / f"{base}-notes.md", 2
        # Nothing has to be written where the very text is already, whoever wrote it.
        present = next((spot[2] for spot in sorted(same) if claimed(spot[2]) not in taken), None)
        while present is None and not is_free(path, taken, own):
            if claimed(path) not in taken:
                holder = next((path.with_name(name) for name in names_in(folder) if fold(name) == fold(path.name)), path)
                why = reasons.get(holder, f"not proven to be the notes export of meeting {m.id}")
                held[holder] = f"kept    {holder.relative_to(out)}: {why}, and meeting {m.id} takes the next number"
            path, n = folder / f"{base}-{n}-notes.md", n + 1
        result[m.id] = present or path
        taken.add(claimed(result[m.id]))
    return result, held

# ───────────────────────────────────────────────────────────────
# 5. ACTIONS
# ───────────────────────────────────────────────────────────────


RENAME_NEW = getattr(ctypes.CDLL(None, use_errno=True), "renamex_np", None)


def claim(src: Path, dst: Path) -> None:
    """Move a file to a name nothing holds, in one step that never replaces a file.

    Args:
        src: The file where it is now.
        dst: The free name.

    Raises:
        FileExistsError: When a file took the name since it was checked.
        OSError: When the disk refuses the move.
    """
    # A plain rename would replace a file that appeared since the check.
    if RENAME_NEW is not None:
        if RENAME_NEW(os.fsencode(src), os.fsencode(dst), RENAME_EXCL) == 0:
            return
        code = ctypes.get_errno()
        if code not in NOT_SUPPORTED:
            raise OSError(code, os.strerror(code), str(dst))
    # On a disk without that rename an empty file claims the name first, which also fails when it is taken.
    os.close(os.open(dst, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o644))
    try:
        os.replace(src, dst)
    except OSError:
        dst.unlink()
        raise


def own_export(library: Library, m: Meeting, path: Path, replaced: bool) -> Found:
    """Read a file now, and refuse it unless its bytes are the last ones written for this meeting.

    Args:
        library: The library.
        m: The meeting.
        path: The file.
        replaced: Whether the file is about to go, which only a notes export may.

    Returns:
        The export with its kind.

    Raises:
        Stays: When that is not proven.
    """
    # The disk also finds a file under another spelling, and that spelling is the operator's.
    export = read_export(path) if path.name in names_in(path.parent) else None
    if export is None:
        raise Stays(errno.EEXIST, "not an export, or it changed while this ran")
    digest, number, kind = library.proven.get(library.spot(path), ("", 0, ""))
    if (digest, number) == (export.digest, m.id):
        # It was proven in this very place before this run wrote the newer bytes.
        proof = Found(export, m, kind, "")
    else:
        proof = prove(library, export)
    if proof.meeting is not m or (replaced and proof.kind != NOTES):
        raise Stays(errno.EEXIST, proof.reason or f"not the notes export of meeting {m.id}")
    return proof


def change(library: Library, m: Meeting, source: Union[Path, str], target: Optional[Path], dry_run: bool) -> None:
    """Write, move or delete one export. Nothing else in this skill touches a file in the export folder.

    A file that moves, is replaced or is deleted has to pass own_export() right before that. The record
    says that its bytes are an earlier version before it goes, so a run that is cut off can leave a second
    file but never takes an earlier version for the last one. A target nothing holds is claimed in a step
    that fails when a file appeared there.

    Args:
        library: The library.
        m: The meeting the export belongs to.
        source: The text of a new export, or the file to move or delete.
        target: Where it goes, or None to delete it.
        dry_run: Check only.

    Raises:
        Stays: When a file is not proven to be this meeting's own, or a page without a summary would replace one.
        OSError: When the disk refuses, another file took the name, or the record of what goes cannot be saved.
    """
    draft, owner, record, until_now = None, (m.id, m.second), library.record, []
    # Each file that goes or moves, with the hash of what was proven.
    proven: Dict[Path, str] = {}
    try:
        replaces = target is not None and os.path.lexists(target)
        if isinstance(source, str):
            raw = source.encode("utf-8")
            digest, failed, kind = hashlib.sha256(raw).hexdigest(), m.failed, NOTES
        else:
            moved = own_export(library, m, source, replaced=replaces or target is None)
            digest, failed, kind = moved.export.digest, moved.export.failed, moved.kind
            proven[source] = digest
        if replaces:
            if failed:
                raise Stays(errno.EEXIST, "a page without a summary never replaces a file")
            proven[target] = own_export(library, m, target, replaced=True).export.digest
        if dry_run:
            return
        if isinstance(source, str):
            target.parent.mkdir(parents=True, exist_ok=True)
            handle, name = tempfile.mkstemp(prefix=".transcriber-export-", suffix=".partial", dir=target.parent)
            draft = Path(name)
            with os.fdopen(handle, "wb") as stream:
                stream.write(raw)
            draft.chmod(0o644)
        # Before the file has its name, so no cut-off run leaves an export the next one does not know.
        if target is None:
            # A copy goes only while the export with the present text stays.
            until_now = library.supersede(owner, hashlib.sha256(render(m).encode("utf-8")).hexdigest())
        else:
            if replaces or draft is not None:
                until_now = library.supersede(owner, digest)
            places = record.places.get((digest, *owner, kind), frozenset())
            if draft is None:
                places -= {library.spot(source)}
            record.note(owner, kind, digest, places=places | {library.spot(target)})
        record.save()
        if record.error is not None and (replaces or target is None):
            raise OSError(record.error.errno, "the record of written files cannot be saved, so nothing is replaced")
        for path, seen in proven.items():
            now = read_export(path)
            if now is None or now.digest != seen:
                raise Stays(errno.EEXIST, "it changed while this ran")
        if target is None:
            source.unlink()
        elif replaces:
            os.replace(draft or source, target)
        else:
            target.parent.mkdir(parents=True, exist_ok=True)
            claim(draft or source, target)
        for path in proven:
            library.proven.pop(library.spot(path), None)
    except OSError:
        for earlier in until_now:
            record.note(owner, NOTES, earlier)
        record.save()
        raise
    finally:
        if draft is not None and draft.exists():
            draft.unlink()


def place(library: Library, m: Meeting, src: Path, dst: Path, out: Path, dry_run: bool) -> Tuple[str, bool]:
    """Move one export to its target. Only the same meeting's older notes export is replaced.

    Args:
        library: The library.
        m: The meeting the export belongs to.
        src: The file where it is now.
        dst: Where it belongs.
        out: The export folder.
        dry_run: Report only.

    Returns:
        (a one-line report, whether nothing is left to do for the export).
    """
    name = src.relative_to(out)
    newer, present = read_export(src), read_export(dst)
    if newer is not None and present is not None:
        if newer.failed:
            return f"kept    {name}: it has no summary, and {dst.relative_to(out)} is the last export", True
        # A summary replaces a page without one at any age.
        if not present.failed and newer.stat.st_mtime < present.stat.st_mtime:
            return f"left    {name}: older than {dst.relative_to(out)}", False
    try:
        change(library, m, src, dst, dry_run)
    except OSError as exc:
        return f"left    {name}: {exc.strerror or exc}", False
    if present is not None:
        return f"replaced {dst.relative_to(out)}: by the newer export {name}", True
    return f"moved   {src.name} -> {dst}", True


def free_name(path: Path, taken: Set[str]) -> Path:
    """Return a path nothing holds: the given one, or the first with a number behind it, as the app does.

    Args:
        path: The wanted path.
        taken: The folded paths that are spoken for.

    Returns:
        The free path.
    """
    free, n = path, 2
    while not is_free(free, taken):
        free, n = path.with_name(f"{path.stem}-{n}{path.suffix}"), n + 1
    return free


def move_all(library: Library, out: Path, found: List[Found], paths: Dict[int, Path], held: Dict[Path, str],
             dry_run: bool) -> Tuple[List[str], int]:
    """Move the listed exports into their meetings' folders.

    Args:
        library: The library.
        out: The export folder.
        found: Exports from scan().
        paths: The notes export path of each meeting, from targets().
        held: The files targets() has a report line for.
        dry_run: Report only.

    Returns:
        (report lines, number of files that could not be placed).
    """
    report, unplaced = [], 0
    taken = {claimed(path) for path in paths.values()}
    # A summary goes first, so a page without one stays beside it whatever their names are.
    for export, m, kind, reason, _ in sorted(found, key=lambda f: f.export.failed):
        if m is None:
            foreign = reason == FOREIGN_REASON
            unplaced += foreign
            # One line for each file, and targets() may have it already.
            if foreign or (export.path not in held and export.path not in paths.values()):
                report.append(f"{'left' if foreign else 'kept'}    {export.path.relative_to(out)}: {reason}")
            continue
        if kind == NOTES:
            target = paths[m.id]
        else:
            # What is not a copy of the summary keeps its own name.
            folder = out / m.folder if m.folder else out
            if same_place(export.path.parent, folder):
                continue
            target = free_name(folder / export.path.name, taken)
            taken.add(claimed(target))
        if same_place(export.path, target):
            continue
        line, done = place(library, m, export.path, target, out, dry_run)
        report.append(line)
        unplaced += 0 if done else 1
    return report, unplaced


def sweep(library: Library, out: Path, dry_run: bool) -> Tuple[List[str], int]:
    """Move every export with a proven owner into that meeting's folder.

    Args:
        library: The library.
        out: The export folder.
        dry_run: Report only.

    Returns:
        (report lines, number of files that could not be placed).
    """
    found = scan(library)
    if not dry_run:
        # Saved before anything moves, so a run that is cut off still leaves what it learned.
        library.record.save()
    wanted = {f.meeting.id for f in found if f.meeting is not None and f.kind == NOTES}
    paths, held = targets(library, out, found, wanted, {})
    report, unplaced = move_all(library, out, found, paths, held, dry_run)
    return list(held.values()) + report, unplaced


def write_all(library: Library, out: Path, dry_run: bool) -> Tuple[List[str], int]:
    """Write every meeting's export at its path, then remove its older notes exports.

    Args:
        library: The library.
        out: The export folder.
        dry_run: Report only.

    Returns:
        (report lines, number of files that could not be placed).
    """
    found = scan(library)
    if not dry_run:
        library.record.save()
    summaries = with_summary(found)
    exported = {f.meeting.id for f in found if f.meeting is not None and f.kind == NOTES}
    # A page without a summary replaces nothing, so it is only written for a meeting that has no export.
    spared = {m.id for m in library.meetings if m.failed and m.id in exported}
    texts = {m.id: render(m) for m in library.meetings if m.writable and m.id not in spared}
    paths, held = targets(library, out, found, set(texts) | exported, texts)
    report = list(held.values())
    unplaced, current = 0, set()
    for m in library.meetings:
        if m.id in spared & summaries:
            report.append(f"kept    {paths[m.id].relative_to(out)}: meeting {m.id} has no summary now, "
                          "so its last export with one stays")
        if m.id not in texts:
            continue
        path = paths[m.id]
        try:
            present = read_export(path)
            if present is None or present.text != texts[m.id]:
                change(library, m, texts[m.id], path, dry_run)
                report.append(f"{'updated' if present is not None else 'wrote  '} {path.relative_to(out)}")
            current.add(m.id)
        except OSError as exc:
            # Its older copies stay, because no current one replaced them.
            report.append(f"left    {path.relative_to(out)}: not written: {exc.strerror or exc}")
            unplaced += 1
    rest = []
    for f in found:
        path, m = f.export.path, f.meeting
        if m is None or f.kind != NOTES or m.id not in texts:
            rest.append(f)
        elif m.id in current and not same_place(path, paths[m.id]):
            try:
                change(library, m, path, None, dry_run)
            except OSError as exc:
                report.append(f"left    {path.relative_to(out)}: not removed: {exc.strerror or exc}")
                unplaced += 1
                continue
            report.append(f"removed {path.relative_to(out)}: older copy of {paths[m.id].relative_to(out)}")
    moved, left = move_all(library, out, rest, paths, held, dry_run)
    return report + moved, unplaced + left


def new_export(library: Library, m: Meeting, out: Path, since: float) -> bool:
    """Report whether an export of one meeting is waiting to be filed or was just written.

    A resumed meeting already has a filed export, and that one is not what the wait is for. Nor is
    a page without a summary that an earlier run left beside it, or a file nothing proves.

    Args:
        library: The library.
        m: The meeting.
        out: The export folder.
        since: The time the wait began.

    Returns:
        True when there is something new.
    """
    folder = out / m.folder if m.folder else out
    found = scan(library)
    summaries = with_summary(found)
    for f in found:
        if f.meeting is m:
            fresh = f.export.stat.st_mtime >= since - FRESH_SECONDS
            left = f.kind == NOTES and f.export.failed and m.id in summaries
            if fresh or not (left or same_place(f.export.path.parent, folder)):
                return True
    return False


def wait_for(meeting_id: int, db_path: Path, out: Path, timeout: int) -> None:
    """Wait until a new export of one meeting exists.

    Args:
        meeting_id: The meeting the post-meeting hook reported.
        db_path: The Skilled Transcriber library.
        out: The export folder.
        timeout: Seconds to wait for the export.
    """
    began, deadline = time.time(), time.monotonic() + timeout
    while True:
        library = load_library(db_path, out)
        mine = next((m for m in library.meetings if m.id == meeting_id), None)
        if mine is not None and new_export(library, mine, out, began):
            return
        if time.monotonic() >= deadline:
            print(f"waited  {timeout}s: no new export of meeting {meeting_id} appeared")
            return
        time.sleep(5)


@contextlib.contextmanager
def alone(out: Path) -> Iterator[None]:
    """Hold the export folder for one run, because two meetings can end together and each starts one.

    Args:
        out: The export folder. A disk that knows no locks is used without one.
    """
    folder = os.open(out, os.O_RDONLY)
    try:
        with contextlib.suppress(OSError):
            fcntl.flock(folder, fcntl.LOCK_EX)
        yield
    finally:
        os.close(folder)

# ───────────────────────────────────────────────────────────────
# 6. ENTRY POINT
# ───────────────────────────────────────────────────────────────


def main() -> int:
    """Parse the options and run one action.

    Returns:
        0 when every export is in place, 1 when a file could not be placed or on an error, 2 when a
        copy of the library would work in the live export folder.
    """
    parser = argparse.ArgumentParser(description="Export Skilled Transcriber notes into a tree that mirrors its folders.")
    action = parser.add_mutually_exclusive_group(required=True)
    action.add_argument("--all", action="store_true")
    action.add_argument("--sweep", action="store_true")
    action.add_argument("--wait-for", type=int, metavar="ID")
    parser.add_argument("--timeout", type=int, default=300)
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--db")
    parser.add_argument("--out")
    args = parser.parse_args()
    db_path = Path(args.db).expanduser().resolve() if args.db else DB_PATH
    out = Path(args.out).expanduser().resolve() if args.out else export_folder()
    if db_path.exists() and not same_place(db_path, DB_PATH) and overlaps(out, export_folder()):
        # A copy has the ids and starts of the live library, so its older text would replace the live exports.
        print(f"Error: {db_path} is not the live library, so name a folder outside the live export folder with --out",
              file=sys.stderr)
        return 2
    if not db_path.exists() or not out.is_dir():
        print(f"Error: missing {db_path if not db_path.exists() else out}", file=sys.stderr)
        return 1
    try:
        if args.wait_for is not None:
            wait_for(args.wait_for, db_path, out, args.timeout)
        with alone(out):
            library = load_library(db_path, out)
            report, unplaced = (write_all if args.all else sweep)(library, out, args.dry_run)
            if not args.dry_run:
                library.record.save()
    except (sqlite3.Error, OSError) as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 1
    for line in report:
        print(line)
    if library.record.error is not None:
        # Nothing is lost: the next run then knows these files by their header or their text only.
        reason = library.record.error.strerror or library.record.error
        print(f"Warning: the record of written files was not saved: {reason}", file=sys.stderr)
    changes = sum(1 for line in report if line.split(" ", 1)[0] in ("wrote", "updated", "moved", "replaced", "removed"))
    print(f"{'dry run: ' if args.dry_run else ''}{changes} changes, {unplaced} left in place")
    return 1 if unplaced or library.record.error is not None else 0


if __name__ == "__main__":
    sys.exit(main())
