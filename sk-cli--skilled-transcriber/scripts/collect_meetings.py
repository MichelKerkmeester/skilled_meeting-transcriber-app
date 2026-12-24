#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# MODULE: SKILLED TRANSCRIBER MEETING COLLECTOR
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0

"""
Read-only digest of Skilled Transcriber meetings, the input for recaps, action-item
roll-ups and filing decisions.

Usage: python3 -I collect_meetings.py [--from YYYY-MM-DD] [--to YYYY-MM-DD]
           [--folder NAME] [--person NAME] [--unfiled] [--open-actions]
           [--full] [--format markdown|json] [--db PATH]
Output: one block per meeting (newest first) on stdout; exit 0, 1 on bad input,
        2 on a command-line usage error from argparse.

Options:
    --from / --to   Local calendar dates, inclusive. Default: no date limit.
    --folder        Folder name or "Parent / Child" path; a parent includes its children.
    --person        Display name of a participant, case-insensitive.
    --unfiled       Only meetings that sit in no folder.
    --open-actions  Only unticked "- [ ]" lines: the summary's Action Items section
                    and anywhere in the operator's written notes.
    --full          The whole summary and written notes instead of the recap sections.
    --format        markdown (default) or json.
    --db            Another transcriber.db, such as a backup copy. Default: the live library.
"""

import argparse
import json
import re
import sqlite3
import sys
from datetime import date, datetime
from pathlib import Path
from typing import Dict, List, Optional

# ───────────────────────────────────────────────────────────────
# 1. CONFIGURATION
# ───────────────────────────────────────────────────────────────

DB_PATH = Path.home() / "Library/Application Support/Skilled Transcriber/transcriber.db"

# The sections a recap needs, as headed by the app's Auto template and the two
# meeting templates. Quotes, feedback and Slack notes are left to --full.
RECAP_SECTIONS = [
    "Meeting Summary", "Key Discussion Points", "Discussion Points",
    "Progress Updates", "Blockers", "Decisions Made", "Action Items",
]

# Headings that hold action items in some templates. --open-actions reads only
# "Action Items", so the collector warns instead of dropping them silently.
UNREAD_ACTION_SECTIONS = ("Commitments", "Next Steps", "Decision and Next Steps")

# The marks render_summary.py knows: a section with a quote, an image or a table keeps the ones it was typed with.
OPEN_BOX_RE = re.compile(r"^\s*(?:[-*+]|\d+[.)])\s+\[ \]\s*(\S.*?)\s*$")
OWNER_LINE_RES = tuple(map(re.compile, (
    r"^\*\*([^*]+)\*\*\s*:?\s*$", r"^\[@(.+?)\]\(#user_mention#[^)]+\)\s*$", r"^@(\S+)\s*$", r"^#{4,6}\s+(.+)$")))
INLINE_OWNER_RE = re.compile(r"^\*\*(?:[^*]+:\s*\*\*|[^*:]+\*\*\s*:)")

# ───────────────────────────────────────────────────────────────
# 2. DATA ACCESS
# ───────────────────────────────────────────────────────────────


def connect_read_only(path: Path) -> sqlite3.Connection:
    """Open the library read-only, so a running Skilled Transcriber is never disturbed."""
    if not path.exists():
        raise SystemExit(f"Error: Skilled Transcriber database not found at {path}")
    return sqlite3.connect(f"file:{path}?mode=ro", uri=True)


def folder_paths(db: sqlite3.Connection) -> Dict[int, str]:
    """Map folder id to its display path, such as 'Daily / Product'."""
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


def participants(db: sqlite3.Connection) -> Dict[int, List[str]]:
    """Map meeting id to the names of its visible participants, in order."""
    result: Dict[int, List[str]] = {}
    for mid, name in db.execute(
        "SELECT meeting_id, display_name FROM meeting_participants "
        "WHERE is_suppressed = 0 ORDER BY meeting_id, insertion_order"
    ):
        result.setdefault(mid, []).append(name)
    return result


# ───────────────────────────────────────────────────────────────
# 3. NOTES PARSING
# ───────────────────────────────────────────────────────────────


def split_sections(notes: str) -> Dict[str, str]:
    """Split a notes document on its '## ' and '### ' section headings."""
    sections: Dict[str, str] = {}
    current: Optional[str] = None
    lines: List[str] = []

    def keep() -> None:
        """Store the section read so far. A heading that comes twice holds both parts."""
        if current is not None:
            parts = (sections.get(current, ""), "\n".join(lines).strip())
            sections[current] = "\n".join(part for part in parts if part)

    for line in (notes or "").splitlines():
        m = re.match(r"^#{2,3}\s+(.+?)\s*$", line)
        if m:
            keep()
            current, lines = m.group(1).strip(), []
        elif current is not None:
            lines.append(line)
    keep()
    return sections


def open_boxes(text: str) -> List[str]:
    """Return the text of each unticked box, whatever list mark it has."""
    return [m.group(1) for m in map(OPEN_BOX_RE.match, text.splitlines()) if m]


def open_actions(sections: Dict[str, str], manual: str) -> List[str]:
    """List the unticked action items of one meeting.

    Canonical summaries group task lines under an owner of their own, bold or a
    heading, so that owner is carried onto each of its item lines as `- [ ] **Owner:**`.
    A line that names its owner already keeps it.

    Args:
        sections: The summary split by heading, from split_sections().
        manual: The operator's written notes, or None.

    Returns:
        The summary's open items, then the written notes' open items, each as `- [ ] `.
    """
    summary: List[str] = []
    current_owner: Optional[str] = None
    for line in sections.get("Action Items", "").splitlines():
        owner = next((m for m in (known.match(line.strip()) for known in OWNER_LINE_RES) if m), None)
        if owner:
            current_owner = owner.group(1).strip().strip("*").strip().rstrip(":").strip()
        for task in open_boxes(line):
            named = not current_owner or INLINE_OWNER_RE.match(task)
            summary.append(f"- [ ] {task}" if named else f"- [ ] **{current_owner}:** {task}")
    # Written notes have no fixed headings, so any unticked box there counts.
    return summary + [f"- [ ] {task} (written notes)" for task in open_boxes(manual or "")]


# ───────────────────────────────────────────────────────────────
# 4. SELECTION
# ───────────────────────────────────────────────────────────────


def parse_day(value: Optional[str], name: str) -> Optional[date]:
    """Parse an inclusive local calendar date, or exit on a bad value.

    Args:
        value: The option value, or None when it was not given.
        name: The option name without dashes, for the error message.

    Returns:
        The date, or None when no value was given.
    """
    if value is None:
        return None
    try:
        return date.fromisoformat(value)
    except ValueError:
        raise SystemExit(f"Error: --{name} must be YYYY-MM-DD, got {value!r}")


def parse_start(value: str) -> datetime:
    """Read a stored start time as local time, with or without a zone or fractional seconds."""
    return datetime.fromisoformat(value.replace("Z", "+00:00")).astimezone()


def collect(args: argparse.Namespace) -> List[dict]:
    """Read the meetings that match the filters, newest first.

    Args:
        args: The parsed command line.

    Returns:
        One dict per meeting with its folder, people, recap sections and open items.
    """
    start, end = parse_day(args.date_from, "from"), parse_day(args.date_to, "to")
    if start and end and start > end:
        raise SystemExit("Error: --from is after --to")
    db = connect_read_only(Path(args.db) if args.db else DB_PATH)
    paths = folder_paths(db)
    people = participants(db)

    folder_ids = None
    if args.folder:
        wanted = args.folder.strip().lower()
        roots = [fid for fid, p in paths.items() if p.lower() == wanted or p.lower().split(" / ")[-1] == wanted]
        if not roots:
            raise SystemExit(f"Error: no folder named {args.folder!r}. Folders: {sorted(paths.values())}")
        prefixes = [paths[fid].lower() for fid in roots]
        folder_ids = {
            fid for fid, p in paths.items()
            if any(p.lower() == x or p.lower().startswith(x + " / ") for x in prefixes)
        }

    meetings = []
    for mid, title, start_time, duration, folder_id, notes, manual in db.execute(
        "SELECT id, title, start_time, duration_seconds, folder_id, formatted_notes, manual_notes "
        "FROM meetings WHERE deleted_at IS NULL ORDER BY julianday(start_time) DESC, id DESC"
    ):
        local = parse_start(start_time)
        if (start and local.date() < start) or (end and local.date() > end):
            continue
        if args.unfiled and folder_id is not None:
            continue
        if folder_ids is not None and folder_id not in folder_ids:
            continue
        names = people.get(mid, [])
        if args.person and args.person.lower() not in (n.lower() for n in names):
            continue
        sections = split_sections(notes)
        for heading in UNREAD_ACTION_SECTIONS:
            if sections.get(heading):
                print(
                    f'Warning: meeting {mid} has a "{heading}" section that '
                    '--open-actions does not read. Only "Action Items" is.',
                    file=sys.stderr,
                )
        recap = {k: sections[k] for k in RECAP_SECTIONS if sections.get(k)}
        if (manual or "").strip():
            recap["Written notes"] = manual.strip()
        meetings.append({
            "id": mid,
            "title": title,
            "start": local.strftime("%Y-%m-%d %H:%M"),
            "minutes": round((duration or 0) / 60),
            "folder": paths.get(folder_id, "(no folder)") if folder_id is not None else "(no folder)",
            "people": names,
            "sections": recap,
            "open_actions": open_actions(sections, manual),
            "notes": "\n\n".join(
                p for p in [(notes or "").strip(), (manual or "").strip() and "## Written notes\n\n" + manual.strip()]
                if p
            ),
        })
    db.close()
    return meetings


# ───────────────────────────────────────────────────────────────
# 5. OUTPUT
# ───────────────────────────────────────────────────────────────


def render_markdown(meetings: List[dict], args: argparse.Namespace) -> str:
    """Format meetings as one Markdown block each.

    Args:
        meetings: The output of collect().
        args: The parsed command line, for --open-actions and --full.

    Returns:
        The text to print, or a line saying nothing matched.
    """
    if not meetings:
        return "No meetings match."
    out = []
    for m in meetings:
        head = f"### {m['start']} · {m['title']} (id {m['id']}, {m['minutes']} min, {m['folder']})"
        people = f"People: {', '.join(m['people']) or 'none recorded'}"
        if args.open_actions:
            if m["open_actions"]:
                out.append("\n".join([head, people, *m["open_actions"]]))
            continue
        body = m["notes"].strip() if args.full else "\n\n".join(f"**{k}**\n{v}" for k, v in m["sections"].items())
        out.append("\n".join([head, people, "", body or "(no notes)"]))
    return "\n\n".join(out) if out else "No open action items."


def main() -> int:
    """Parse the command line and print the digest.

    Returns:
        0, since bad input exits through SystemExit.
    """
    parser = argparse.ArgumentParser(description="Read-only digest of Skilled Transcriber meetings.")
    parser.add_argument("--from", dest="date_from")
    parser.add_argument("--to", dest="date_to")
    parser.add_argument("--folder")
    parser.add_argument("--person")
    parser.add_argument("--unfiled", action="store_true")
    parser.add_argument("--open-actions", action="store_true")
    parser.add_argument("--full", action="store_true")
    parser.add_argument("--format", choices=["markdown", "json"], default="markdown")
    parser.add_argument("--db")
    args = parser.parse_args()

    meetings = collect(args)
    if args.format == "json":
        if args.open_actions:
            meetings = [m for m in meetings if m["open_actions"]]
        for m in meetings:
            if not args.full:
                m.pop("notes")
        print(json.dumps(meetings, indent=2, ensure_ascii=False))
    else:
        print(render_markdown(meetings, args))
    return 0


if __name__ == "__main__":
    sys.exit(main())
