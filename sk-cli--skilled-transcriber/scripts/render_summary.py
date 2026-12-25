#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# MODULE: CANONICAL MEETING SUMMARY RENDERER
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0

"""
Render a Skilled Transcriber meeting summary in the canonical Meeting format.

The canonical body has the seven top-level sections of the Meeting
template in this order: Meeting Summary, In Short, Action Items, Discussion
Points, Decisions Made, Notable Quotes and Meeting Feedback.  The document view adds
the meeting header (date, title, Date/Duration/Words/Template) and the
section dividers used by the reference markdown.

No text is dropped.  Sections of the other template keep their place in the order,
sections the template does not know follow at the end, and the operator's written
notes stay last, word for word.  A list the renderer cannot repeat faithfully keeps
its own lines.  A failed summary, and notes of another template with sections of its
own, are left as they are.

Usage: render_summary.py ID [--scope document|body] [--output PATH]
       render_summary.py --input FILE [--speakers-json F]
       render_summary.py ID --write [--dry-run]
       render_summary.py --all [--write] [--dry-run]
       render_summary.py --wait-for ID [--settle-seconds N]

Options:
    --input FILE       Read a saved `transcriber-cli meetings get ID` JSON envelope
                       instead of calling transcriber-cli.
    --speakers-json F  Read a saved `transcriber-cli speakers show ID` envelope.
    --mentions FILE    Optional JSON map from owner/speaker name to the line
                       used as its group header (for example a ClickUp
                       mention).  Without it the header is bold plain text.
    --scope            document (default) or body.
    --output PATH      Write the rendered text to a file instead of stdout.
    --write            Update the meeting's formattedNotes through
                       `transcriber-cli meetings update-notes`, after saving the
                       previous notes as notes-backup-ID-YYYY-MM-DD.md.
    --all              Render or write every live meeting whose notes hold a summary heading (Meeting Summary, Key Discussion Points, Discussion Points, Progress Updates or Action Items). Other meetings are skipped.
    --exclude ID       Skip this meeting ID with --all (repeatable).
    --dry-run          Print what would change without writing.
    --wait-for ID      Wait until a meeting is completed and its transcript and
                       notes stay unchanged for --settle-seconds, then render
                       and write if needed.  Used by the post-meeting hook.
    --settle-seconds   Quiet period for --wait-for (default 30).
    --poll-seconds N   Poll interval for --wait-for in seconds (default 2.0).
    --timeout          Maximum wait for --wait-for in seconds (default 900).
    --db-path          Pass a database path to transcriber-cli (for a test copy).
    --cli PATH         transcriber-cli path (default $TRANSCRIBER_CLI or
                       /Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli).

Exit codes:
    0 success or nothing to change
    1 an error (bad input, render or write verification failed)
    2 a usage error
"""

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from datetime import date, datetime
from pathlib import Path
from typing import Dict, List, Optional, Sequence, Set, Tuple

DEFAULT_CLI = "/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli"
DEFAULT_SUPPORT = Path.home() / "Library/Application Support/Skilled Transcriber"
MONTHS = (
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December",
)
MONTH_ABBR = ("Jan", "Feb", "Mar", "Apr", "May", "Jun",
              "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")
DIVIDER = "***"

SECTION_ORDER = ("summary", "in_short", "actions", "discussion",
                 "decisions", "quotes", "feedback")
SECTION_ALIASES = {
    "meeting summary": "summary",
    "key discussion points": "discussion",
    "discussion points": "discussion",
    "decisions made": "decisions",
    "action items": "actions",
    "notable quotes": "quotes",
    "meeting feedback": "feedback",
    "sentiment & tone": "sentiment",
    "sentiment and tone": "sentiment",
    "notes for slack": "in_short",
    "in short": "in_short",
    "progress updates": "progress_updates",
    "blockers": "blockers",
}

DIVIDER_RE = re.compile(r"^\s*(?:\*\s*){3,}\s*$|^\s*-{3,}\s*$|^\s*_{3,}\s*$")
EMPTY_HEADING_RE = re.compile(r"^\s*#{2,6}\s*$")
HEADING_RE = re.compile(r"^(#{2,3})\s+(.+?)\s*$")
TOPIC_HEADING_RE = re.compile(r"^#{3,4}\s+(.+?)\s*$")
BULLET_RE = re.compile(r"^(\s*)[-*+]\s+(.*)$")
ITEM_RE = re.compile(r"^(\s*)(?:[-*+]|(\d+[.)]))\s+(.*)$")
NUMBERED_RE = re.compile(r"^\d+[.)]\s")
CHECKBOX_RE = re.compile(r"^\s*(?:[-*+]|(\d+[.)]))\s+\[([ xX])\]\s*(.*)$")
EMPTY_BOX_RE = re.compile(r"^\s*(?:[-*+]|\d+[.)])\s+\[[ xX]?\]\s*$")
MENTION_RE = re.compile(r"^\[@(.+?)\]\(#user_mention#[^)]+\)\s*$")
# The two headings the app puts above the notes the operator typed. Everything below is theirs.
WRITTEN_NOTES_RE = re.compile(r"^(?:### Written notes|## Manual Notes)\s*$")
FENCE_RE = re.compile(r"^\s*(`{3,}(?=[^`]*$)|~{3,})(.*)$")
# The header render_document() writes, line by line without the blank ones.
DOCUMENT_HEADER = tuple(map(re.compile, (
    r"# ", r"\*\*\*$", r"#### ", r"\*\*\*$", r"\*\*Date:\*\*", r"\*\*Duration:\*\*", r"\*\*Words:\*\*",
    r"\*\*Template:\*\*", r"\*\*\*$")))
# A toggle of the app's notes editor: these two lines and everything between them.
TOGGLE_START_RE = re.compile(r"^\s*<details", re.IGNORECASE)
TOGGLE_END_RE = re.compile(r"</details>", re.IGNORECASE)
# Lines that are no list item and no text: a table row, a code fence, an image, HTML but for the marks the app
# puts inside a line, a callout, and a line without any word, such as a rule or the line below a heading.
_OWN_BLOCK = r"\||```|~~~|!\[|<(?!/?(?:span|a|u)\b)[/!a-z]|>\s*\[!|[^\w\s][^\w]*$"
QUOTES_BLOCK_RE = re.compile(rf"^\s*(?:{_OWN_BLOCK})", re.IGNORECASE)
# A quote is one too, except below Notable Quotes.
TASKS_BLOCK_RE = re.compile(rf"^\s*(?:>|{_OWN_BLOCK})", re.IGNORECASE)
# So is a deeper heading, where it names no owner and no speaker.
BLOCK_LINE_RE = re.compile(rf"^\s*(?:#{{1,6}}\s|>|{_OWN_BLOCK})", re.IGNORECASE)
# The mark of a list item. A list that stays a list keeps its numbers, so only a task may lose one.
BULLET_MARK, TASK_MARK = r"^\s*[-*+]\s", r"^\s*(?:[-*+]|\d+[.)])\s"
PLACEHOLDER_RE = re.compile(r"^(?:(?:[-*+]|\d+[.)])\s+)?(?:\[ \]\s+)?((?:none(?: noted)?|n/a)\.?)$", re.IGNORECASE)
PLACEHOLDER_GROUPS = ("**team**", "**unattributed**")
# Notes the app shows and repairs by their exact shape, so no layout may touch them.
FAILED_PREFIXES = ("## summary failed", "## raw transcript")
# The templates this layout belongs to. Another template with its own sections keeps its own layout.
CANONICAL_TEMPLATES = ("", "auto", "meeting", "daily")
FEEDBACK_LABELS = {
    "sentiment & tone": "sentiment", "sentiment and tone": "sentiment", "sentiment": "sentiment",
    "did well": "did_well", "what went well": "did_well",
    "could improve": "could_improve", "improvements": "could_improve",
}
_LABELS = "|".join(re.escape(label) for label in sorted(FEEDBACK_LABELS, key=len, reverse=True))
FEEDBACK_LABEL_RE = re.compile(
    rf"^(?:[-*+]\s+)?(?:\*\*({_LABELS})\s*:?\s*\*\*\s*:?|({_LABELS})\s*:|#{{3,6}}\s+\**({_LABELS})\s*:?\**\s*:?$)\s*(.*)$",
    re.IGNORECASE)
OWNER_WORDS = frozenset(("unassigned", "none", "team"))


class NotesChangedError(RuntimeError):
    """The meeting changed between the read and the write, so nothing was written."""


class ParsedNotes:
    """A summary taken apart, with a place for every line of it."""
    def __init__(self) -> None:
        """Start with every known section empty."""
        self.preamble: List[str] = []
        self.sections: Dict[str, List[str]] = {
            key: [] for key in (*SECTION_ORDER, "sentiment", "progress_updates", "blockers")
        }
        self.extras: List[List[str]] = []
        self.written = ""


def is_divider(line: str) -> bool:
    """Return True for a markdown divider line."""
    return bool(DIVIDER_RE.match(line.strip()))


def is_empty_heading(line: str) -> bool:
    """Return True for a heading with no text."""
    return bool(EMPTY_HEADING_RE.match(line.strip()))


def in_block(lines: Sequence[str]) -> List[bool]:
    """Report for each line whether it belongs to a code block or a toggle, its first and last line included.

    A block that never closes hides nothing, or it would swallow every section after it.
    """
    flags = [False] * len(lines)
    fences = [(index, m.group(1), m.group(2).strip()) for index, m in enumerate(map(FENCE_RE.match, lines)) if m]
    opened = dict((index, fence) for index, fence, _ in fences)
    toggle_ends = [index for index, line in enumerate(lines) if TOGGLE_END_RE.search(line)]
    at = 0
    while at < len(lines):
        end = None
        if at in opened:
            end = next((index for index, fence, info in fences
                        if index > at and fence.startswith(opened[at]) and not info), None)
        elif TOGGLE_START_RE.match(lines[at]):
            end = next((index for index in toggle_ends if index > at), None)
        if end is not None:
            flags[at:end + 1] = [True] * (end + 1 - at)
            at = end
        at += 1
    return flags


def block_lines(lines: Sequence[str]) -> List[str]:
    """Return the lines of the code blocks and toggles, without the indentation a layout may change."""
    split = "\n".join(lines).split("\n")
    return [line.strip() for line, kept in zip(split, in_block(split)) if kept]


def clean_content(lines: Sequence[str]) -> List[str]:
    """Strip divider and empty spacer-heading lines, keeping other lines and every code block and toggle."""
    out: List[str] = []
    for line, code in zip(lines, in_block(lines)):
        line = line.rstrip()
        if not code and (is_divider(line) or is_empty_heading(line)):
            continue
        out.append(line)
    return out


def trim_blank_lines(lines: List[str]) -> List[str]:
    """Drop leading and trailing blank lines and collapse long blank runs outside code and toggles."""
    while lines and not lines[0].strip():
        lines = lines[1:]
    while lines and not lines[-1].strip():
        lines = lines[:-1]
    out: List[str] = []
    blank = False
    for line, code in zip(lines, in_block(lines)):
        if not line.strip():
            if code or not blank:
                out.append("")
            blank = True
        else:
            out.append(line)
            blank = False
    return out


def note_lines(notes: str) -> List[str]:
    """Split notes into lines, whichever line ending they were saved with."""
    return notes.replace("\r\n", "\n").replace("\r", "\n").split("\n")


def split_sections(notes: str) -> ParsedNotes:
    """Split formatted notes into known sections, other sections and written notes.

    Args:
        notes: The meeting's formattedNotes markdown.

    Returns:
        Every line of the notes, in the part it belongs to.
    """
    lines = note_lines(notes)
    parsed = ParsedNotes()
    current, key, level = parsed.preamble, "", 0
    for index, (raw, fenced) in enumerate(zip(lines, in_block(lines))):
        line = raw.rstrip()
        if not fenced and WRITTEN_NOTES_RE.match(line):
            parsed.written = "\n".join(lines[index:]).rstrip()
            break
        m = None if fenced else HEADING_RE.match(line)
        if m:
            title = m.group(2).strip().strip("*").strip().rstrip(":").strip()
            known = SECTION_ALIASES.get(title.lower())
            if known:
                current, key, level = parsed.sections[known], known, len(m.group(1))
                continue
            if title.lower() in FEEDBACK_LABELS:
                current, key = parsed.sections["feedback"], "feedback"
                current.append(f"**{title}**")
                continue
            if key == "discussion" and not any(text.strip() for text in current):
                # Topics written at the section's own level, right below its heading.
                level = 2
            # A topic, owner or speaker below the section's heading. Beside it stands another section.
            inside = key in ("discussion", "actions", "quotes") and len(m.group(1)) > level
            if inside:
                # Sections stand at level 3 in the canonical layout, so what is inside one stands below it.
                line = f"#### {m.group(2)}"
            else:
                parsed.extras.append([])
                current, key = parsed.extras[-1], ""
        # An empty box holds no task, and the next line must not become its text.
        if not key or fenced or not EMPTY_BOX_RE.match(line):
            current.append(line)
    # The header render_document() builds is made again from the meeting, not kept twice.
    parsed.preamble = trim_blank_lines(parsed.preamble)
    shown = [index for index, line in enumerate(parsed.preamble) if line.strip()][:len(DOCUMENT_HEADER)]
    if len(shown) == len(DOCUMENT_HEADER) and all(
            shape.match(parsed.preamble[index]) for shape, index in zip(DOCUMENT_HEADER, shown)):
        parsed.preamble = trim_blank_lines(parsed.preamble[shown[-1] + 1:])
    return parsed


def make_speaker_replacer(speaker_map: Dict[str, str]):
    """Build a whole-label speaker-name replacement function."""
    mapping = {k: v for k, v in speaker_map.items()
               if k and v and k != v}
    if not mapping:
        return lambda text: text
    keys = sorted(mapping, key=len, reverse=True)
    pattern = re.compile(
        r"(?<![A-Za-z0-9])(?:" + "|".join(re.escape(k) for k in keys) + r")(?![A-Za-z0-9])"
    )

    def replace(text: str) -> str:
        if not text:
            return text
        return pattern.sub(lambda m: mapping[m.group(0)], text)

    return replace


def parse_items(lines: Sequence[str]) -> List[str]:
    """Turn a list section into item strings.

    Supports bullets, numbered items, continuations, and paragraph lines without bullets.
    A numbered item keeps its number, and nested items stay on lines of their own.
    """
    rows = [raw.expandtabs(4).rstrip() for raw in lines]
    indents = [len(m.group(1)) for m in map(ITEM_RE.match, rows) if m]
    base = min(indents) if indents else 0
    items: List[List[str]] = []
    after_blank = True
    for line in rows:
        if not line.strip():
            after_blank = True
            continue
        if is_divider(line) or is_empty_heading(line):
            continue
        m = ITEM_RE.match(line)
        if m and len(m.group(1)) - base >= 2 and items:
            items[-1].append(line[base:])
        elif m:
            items.append([f"{m.group(2)} {m.group(3).strip()}" if m.group(2) else m.group(3).strip()])
        elif items and (not after_blank or line.startswith(" ")):
            items[-1][-1] += " " + line.strip()
        else:
            items.append([line.strip()])
        after_blank = False
    return [text for text in ("\n".join(item).strip() for item in items) if text]


def bullet(item: str) -> str:
    """Return the list line of one item from parse_items()."""
    return item if NUMBERED_RE.match(item) else f"- {item}"


def words(text: str) -> str:
    """Return the words of a text with one space between them, for comparing layouts."""
    return " ".join(re.findall(r"\w+", text.lower()))


def keeps_every_word(source: Sequence[str], rendered: Sequence[str], ignored: Sequence[str] = (),
                     mark: str = BULLET_MARK) -> bool:
    """Report whether a rendered section still says everything its source lines say.

    Args:
        source: The section's lines.
        rendered: The lines made from them.
        ignored: Label texts the layout replaces by its own.
        mark: The pattern of a list mark the layout may replace.

    Returns:
        False when a phrase of the source is missing from the rendered lines.
    """
    after = f" {words(' '.join(rendered))} "
    for line in source:
        # Bold owners, checkboxes and "(Speaker)" endings move, so each part is looked up alone.
        for part in re.split(rf"\*\*|[()\[\]]|{mark}", line):
            phrase = words(part or "")
            if phrase and phrase not in ignored and f" {phrase} " not in after:
                return False
    return True


def parse_summary(lines: Sequence[str], replace) -> str:
    """Normalize the Meeting Summary paragraphs."""
    content = trim_blank_lines(clean_content(lines))
    return "\n".join(replace(line) for line in content).strip()


def parse_in_short(lines: Sequence[str], replace) -> List[str]:
    """Normalize the In Short bullet items."""
    return [replace(item) for item in parse_items(lines)]


def clean_owner(owner: str) -> str:
    """Normalize an owner label."""
    value = owner.strip().strip("*").strip().rstrip(":").strip()
    if not value or value.lower() in ("unassigned", "none"):
        return "Team"
    return value


def parse_header_line(line: str) -> Optional[str]:
    """Recognize a group header line and return its name."""
    text = line.strip()
    if not text:
        return None
    m = re.match(r"^\*\*([^*]+?)\*\*\s*:?\s*$", text)
    if m:
        return m.group(1).strip().rstrip(":").strip()
    m = MENTION_RE.match(text)
    if m:
        return m.group(1).strip()
    m = re.match(r"^@(\S+)\s*$", text)
    if m:
        return m.group(1).strip()
    m = re.match(r"^#{3,6}\s+(.+)$", text)
    if m:
        return m.group(1).strip().strip("*").strip().rstrip(":").strip()
    return None


def split_owner(text: str) -> Tuple[Optional[str], str]:
    """Split `**Owner:** task` into the owner, or None, and the task."""
    m = re.match(r"^\*\*([^*:]+?)\s*:\s*\*\*\s*(.*)$", text) or re.match(r"^\*\*([^*:]+?)\*\*\s*:\s*(.*)$", text)
    return (m.group(1).strip(), m.group(2).strip()) if m else (None, text)


def parse_actions(lines: Sequence[str], replace) -> Tuple[List[dict], List[str]]:
    """Parse Action Items into grouped owner entries.

    Every bullet, number and checkbox starts a task of its own, and so does a plain line that
    does not run on from a list item right above it.
    """
    items: List[dict] = []
    warnings: List[str] = []
    current_owner: Optional[str] = None
    current: Optional[dict] = None
    # What the line above was part of: "bullet", "number", "text", or "" after a header or at the start.
    shape, after_blank = "", False
    # Below a checkbox a plain bullet is a detail. In a list without any it is an item itself.
    has_boxes = any(CHECKBOX_RE.match(line) for line in lines)
    indents = [len(m.group(1).expandtabs(4)) for m in map(ITEM_RE.match, lines) if m]
    base = min(indents) if indents else 0

    def start(text: str, done: bool, new_shape: str) -> None:
        """Open a task with its own owner, the group's, or the team's."""
        nonlocal current, shape
        owner, text = split_owner(text)
        current = {
            "owner": replace(clean_owner(owner)) if owner is not None else current_owner or "Team",
            "done": done,
            "text": replace(text),
            "cont": [],
        }
        items.append(current)
        shape = new_shape

    for raw in lines:
        line = raw.rstrip()
        if not line.strip():
            after_blank = True
            continue
        if is_divider(line) or is_empty_heading(line):
            continue
        blank_above, after_blank = after_blank, False
        box, item = CHECKBOX_RE.match(line), ITEM_RE.match(line)
        header = parse_header_line(line) if not item else None
        if header is not None:
            current_owner = replace(clean_owner(header))
            current, shape = None, ""
            continue
        if box:
            if box.group(3).strip() and not current_owner and split_owner(box.group(3).strip())[0] is None:
                warnings.append("action item without owner; placed under Team")
            start(box.group(3).strip(), box.group(2) != " ", "number" if box.group(1) else "bullet")
            continue
        if item:
            number, text = item.group(2), item.group(3).strip()
            if current is not None and len(item.group(1).expandtabs(4)) - base >= 2:
                current["cont"].append(replace(line))
                continue
            if number and shape in ("bullet", "text") and not has_boxes and not blank_above and int(number[:-1]) != 1:
                # "before\n15. January": Markdown starts a list in running text only at 1.
                pass
            elif current is None or not has_boxes or (number and shape == "number") or shape == "text":
                start(text, False, "number" if number else "bullet")
                warnings.append("action line without a checkbox; rendered as an item")
                continue
            else:
                current["cont"].append(replace(line))
                continue
        elif current is not None and line.startswith((" ", "\t")):
            current["cont"].append(replace(line))
            continue
        text = line.strip()
        if current is None or blank_above or shape == "text" or split_owner(text)[0] is not None:
            start(text, False, "text")
            warnings.append("action line without a checkbox; rendered as an item")
        elif current["cont"]:
            current["cont"].append("  " + replace(text))
        else:
            current["text"] = (current["text"] + " " + replace(text)).strip()
    return items, warnings


def parse_topic_bullet(text: str) -> Tuple[Optional[str], str]:
    """Split a `**Topic:** body` bullet into topic and body."""
    m = re.match(r"^\*\*([^*:]+?)\s*:\s*\*\*\s*(.*)$", text)
    if not m:
        m = re.match(r"^\*\*([^*:]+?)\*\*\s*:\s*(.*)$", text)
    if not m:
        return None, text
    return m.group(1).strip().rstrip(":").strip(), m.group(2).strip()


def dedent_line(line: str, amount: int) -> str:
    """Remove up to `amount` leading spaces."""
    count = 0
    while count < len(line) and count < amount and line[count] == " ":
        count += 1
    return line[count:]


def parse_discussion(lines: Sequence[str], replace) -> Tuple[List[dict], List[str]]:
    """Parse Discussion Points into topic blocks, preserving plain fallback."""
    cleaned = clean_content(lines)
    fenced = in_block(cleaned)
    warnings: List[str] = []
    # Already canonical output: `#### **Topic**` headings.
    has_topic_heading = any(TOPIC_HEADING_RE.match(line.strip()) for line, code in zip(cleaned, fenced) if not code)
    if has_topic_heading:
        blocks: List[dict] = []
        intro: List[str] = []
        current: Optional[dict] = None
        for line, code in zip(cleaned, fenced):
            m = None if code else TOPIC_HEADING_RE.match(line.strip())
            if m:
                if current is not None:
                    current["body"] = "\n".join(trim_blank_lines(current["lines"])).strip()
                    blocks.append(current)
                title = m.group(1).strip().strip("*").strip().rstrip(":").strip()
                current = {"topic": replace(title), "lines": []}
            elif current is not None:
                current["lines"].append(replace(line))
            else:
                intro.append(replace(line))
        if current is not None:
            current["body"] = "\n".join(trim_blank_lines(current["lines"])).strip()
            blocks.append(current)
        if any(line.strip() for line in intro):
            blocks.insert(0, {"topic": None, "body": "\n".join(trim_blank_lines(intro)).strip()})
        return blocks, warnings

    # Source template: bullets, some beginning `**Topic:**`.
    bullet_indents = [len(m.group(1)) for m, code in zip(map(BULLET_RE.match, cleaned), fenced) if m and not code]
    base_indent = min(bullet_indents) if bullet_indents else 0
    items: List[dict] = []
    current: Optional[dict] = None
    loose: List[str] = []

    def flush() -> None:
        nonlocal current
        if current is not None:
            items.append(current)
            current = None

    # Each line below a bullet stands with the indentation it may lose. A code block or toggle moves as a whole.
    margin: Optional[int] = None
    for line, code in zip(cleaned, fenced):
        if not code:
            margin = None
        elif margin is None:
            margin = len(line) - len(line.lstrip(" "))
        if not line.strip():
            if current is not None:
                current["cont"].append(("", 0))
            elif code:
                loose.append("")
            continue
        may_lose = len(line) if margin is None else margin
        m = None if code else BULLET_RE.match(line)
        if m:
            indent = len(m.group(1))
            text = m.group(2).strip()
            if indent <= base_indent:
                flush()
                topic, body = parse_topic_bullet(text)
                current = {"topic": topic, "text": body, "cont": []}
            elif current is not None:
                current["cont"].append((line, may_lose))
            else:
                current = {"topic": None, "text": line.strip(), "cont": []}
        else:
            if current is not None:
                current["cont"].append((line, may_lose))
            else:
                loose.append(line)
    flush()
    # Lines before the first bullet stay before it.
    intro = "\n".join(trim_blank_lines([replace(line) for line in loose])).strip()
    blocks = [{"topic": None, "body": intro}] if intro else []
    if items and all(item.get("topic") for item in items):
        for item in items:
            body_lines: List[str] = []
            if item["text"]:
                body_lines.append(item["text"])
            body_lines += [dedent_line(cont, min(base_indent + 2, may_lose)) for cont, may_lose in item["cont"]]
            body = "\n".join(trim_blank_lines([replace(line) for line in body_lines])).strip()
            blocks.append({"topic": replace(item["topic"]), "body": body})
        return blocks, warnings

    # Fallback: no topic structure — keep the source bullets/paragraphs under
    # Discussion Points instead of inventing headings.
    if items:
        warnings.append("discussion points without bold topic headings; kept as bullets")
        raw_lines: List[str] = []
        for item in items:
            first = item.get("text") or ""
            if item.get("topic"):
                first = f"**{item['topic']}:** {first}".strip()
            if first:
                raw_lines.append(f"- {first}")
            raw_lines += [dedent_line(cont, min(base_indent, may_lose)) for cont, may_lose in item["cont"]]
        blocks.append({"topic": None, "body": "\n".join(trim_blank_lines([replace(x) for x in raw_lines])).strip()})
    return blocks, warnings


def parse_decisions(lines: Sequence[str], replace) -> List[str]:
    """Normalize Decisions Made into bullet items."""
    return [replace(item) for item in parse_items(lines)]


def parse_quotes(lines: Sequence[str], replace) -> Tuple[List[Tuple[str, List[str]]], List[str]]:
    """Parse Notable Quotes into grouped (speaker, quotes) entries."""
    warnings: List[str] = []
    groups: Dict[str, List[str]] = {}
    order: List[str] = []
    current_speaker: Optional[str] = None

    def add_quote(speaker: str, quote: str) -> None:
        if speaker not in groups:
            groups[speaker] = []
            order.append(speaker)
        if quote:
            groups[speaker].append(quote)

    for raw in lines:
        line = raw.rstrip()
        if not line.strip() or is_divider(line) or is_empty_heading(line):
            continue
        header = parse_header_line(line) if not BULLET_RE.match(line) else None
        if header is not None:
            current_speaker = replace(header.strip())
            continue
        m = BULLET_RE.match(line)
        if m:
            text = m.group(2).strip()
            speaker = current_speaker
            if current_speaker is None:
                mq = re.match(r"^(.*)\s+\(([^()]+)\)\s*$", text)
                if mq:
                    text = mq.group(1).strip()
                    speaker = mq.group(2).strip()
            if speaker:
                speaker = replace(speaker)
            else:
                speaker = "Unattributed"
                warnings.append("quote without a speaker; grouped as Unattributed")
            add_quote(replace(speaker), replace(text))
        else:
            if current_speaker:
                add_quote(replace(current_speaker), replace(line.strip()))
            else:
                add_quote("Unattributed", replace(line.strip()))
                warnings.append("quote line without a speaker; grouped as Unattributed")
    return [(speaker, groups[speaker]) for speaker in order], warnings


def parse_feedback(lines: Sequence[str], replace) -> Tuple[Dict[str, List[str]], List[str]]:
    """Parse Meeting Feedback into its labelled parts."""
    warnings: List[str] = []
    buckets: Dict[str, List[str]] = {
        "sentiment": [], "did_well": [], "could_improve": [], "unlabeled": [],
    }
    current = "unlabeled"
    for raw in lines:
        line = raw.rstrip()
        if is_divider(line) or is_empty_heading(line):
            continue
        m = FEEDBACK_LABEL_RE.match(line.strip())
        if m:
            current = FEEDBACK_LABELS[(m.group(1) or m.group(2) or m.group(3)).lower()]
            line = m.group(4)
        buckets[current].append(replace(line))

    if any(line.strip() for line in buckets["unlabeled"]):
        warnings.append("feedback without a Did well/Could improve label; kept above the labels")
    result = {key: parse_items(found) for key, found in buckets.items()}
    for key in ("sentiment", "did_well", "could_improve"):
        if not result[key]:
            warnings.append(f"missing feedback part: {key}")
    return result, warnings


def header_for_group(name: str, mentions: Optional[Dict[str, str]]) -> str:
    """Return the group header line for an owner or speaker."""
    if mentions and name in mentions:
        return str(mentions[name])
    return f"**{name}**"


def grouped(groups: Sequence[Tuple[str, Sequence[str]]], mentions: Optional[Dict[str, str]]) -> List[str]:
    """Return the lines of owner or speaker groups with a blank line between them."""
    lines: List[str] = []
    for name, entries in groups:
        lines += ([""] if lines else []) + [header_for_group(name, mentions), *entries]
    return lines


def action_lines(items: Sequence[dict], mentions: Optional[Dict[str, str]]) -> List[str]:
    """Return the Action Items lines, grouped by owner in the order they appear."""
    groups: Dict[str, List[str]] = {}
    for item in items:
        entries = groups.setdefault(item["owner"], [])
        entries.append(f"- [{'x' if item['done'] else ' '}] {item['text']}")
        entries.extend(item["cont"])
    return grouped(list(groups.items()), mentions)


def discussion_lines(blocks: Sequence[dict]) -> List[str]:
    """Return the Discussion Points lines, one subheading per topic."""
    lines: List[str] = []
    for block in blocks:
        if lines:
            lines.append("")
        if block.get("topic"):
            lines += [f"#### **{block['topic']}**", DIVIDER]
        if block.get("body"):
            lines.append(block["body"])
    return lines


def feedback_lines(feedback: Dict[str, List[str]]) -> List[str]:
    """Return the Meeting Feedback lines, unlabelled remarks first."""
    lines = [bullet(item) for item in feedback["unlabeled"]]
    for label, key in (("Sentiment & Tone", "sentiment"), ("Did well", "did_well"),
                       ("Could improve", "could_improve")):
        if feedback[key]:
            lines += ([""] if lines else []) + [f"**{label}**", *map(bullet, feedback[key])]
    return lines


def render_body(meeting: dict, speaker_map: Dict[str, str],
                mentions: Optional[Dict[str, str]] = None) -> Tuple[str, List[str]]:
    """Render the canonical notes body from a meeting record.

    Args:
        meeting: The `data` object from `transcriber-cli meetings get ID`.
        speaker_map: Label to name mapping from `transcriber-cli speakers show ID`.
        mentions: Optional name to group-header replacement map.

    Returns:
        (body markdown, warnings). The body is the unchanged notes when this layout is not theirs.
    """
    notes = meeting.get("formattedNotes") or ""
    replace = make_speaker_replacer(speaker_map)
    if notes.lstrip().lower().startswith(FAILED_PREFIXES):
        return notes, ["the summary failed; left as it is"]
    parsed = split_sections(notes)
    sections = parsed.sections
    template_name = (meeting.get("selectedTemplateName") or "").strip().lower()
    if not any(line.strip() for lines in sections.values() for line in lines):
        return notes, ["no section of the Meeting or Daily template; left as it is"]
    if parsed.extras and template_name not in CANONICAL_TEMPLATES:
        return notes, ["another template with sections of its own; left as it is"]
    is_daily = template_name == "daily"
    if not is_daily and not any((sections["discussion"], sections["quotes"], sections["feedback"])) \
            and any((sections["progress_updates"], sections["blockers"])):
        is_daily = True
    expected = (("summary", "in_short", "actions", "progress_updates",
                 "blockers", "decisions")
                if is_daily else
                ("summary", "in_short", "actions", "discussion",
                 "decisions", "quotes", "feedback"))
    warnings = [f"missing section: {key}" for key in expected
                if not any(line.strip() for line in sections[key])]
    blocks: List[str] = []

    def add(heading: str, source: List[str], build, ignored: Sequence[str] = (),
            stands_alone=BLOCK_LINE_RE.match, mark: str = BULLET_MARK) -> None:
        """Add one section, in its own lines when the layout would lose or merge something."""
        content = trim_blank_lines(clean_content(source))
        if not content:
            return
        said = [line.strip() for line in content if line.strip() and line.strip().lower() not in PLACEHOLDER_GROUPS]
        own = [replace(line) for line in content]
        if len(said) == 1 and PLACEHOLDER_RE.match(said[0]):
            # "None noted." is no task of the team and no quote of anybody.
            own, lines, found = said, said, []
        else:
            lines, found = ([], []) if any(map(stands_alone, content)) else build()
        if lines and keeps_every_word(own, lines, ignored, mark) and block_lines(own) == block_lines(lines):
            warnings.extend(found)
        else:
            warnings.append(f"{heading.lstrip('# ')} kept in its own layout")
            lines = own
        only = PLACEHOLDER_RE.match(lines[0]) if len(lines) == 1 else None
        blocks.append(f"{heading}\n{DIVIDER}\n" + (only.group(1) if only else "\n".join(lines)))

    def nothing(_: str) -> bool:
        """Say no line of this section needs its own layout."""
        return False

    def items(key: str):
        """Return a builder for a plain list section."""
        return lambda: ([bullet(replace(item)) for item in parse_items(sections[key])], [])

    def actions() -> Tuple[List[str], List[str]]:
        found, notices = parse_actions(sections["actions"], replace)
        return action_lines(found, mentions), notices

    def discussion() -> Tuple[List[str], List[str]]:
        found, notices = parse_discussion(sections["discussion"], replace)
        return discussion_lines(found), notices

    def quotes() -> Tuple[List[str], List[str]]:
        found, notices = parse_quotes(sections["quotes"], replace)
        return grouped([(name, [f"- {quote}" for quote in said]) for name, said in found], mentions), notices

    def feedback() -> Tuple[List[str], List[str]]:
        found, notices = parse_feedback(own_feedback, replace)
        return feedback_lines(found), notices

    # A mention map may give a group another header, and then the name itself is meant to go.
    names = tuple(words(name) for name in (mentions or {}))
    owners = (*OWNER_WORDS, *names)
    add("## Meeting Summary", sections["summary"],
        lambda: (parse_summary(sections["summary"], replace).split("\n"), []), stands_alone=nothing)
    add("### In Short", sections["in_short"], items("in_short"))
    # A heading here names an owner or a speaker, so it does not make the section keep its own layout.
    add("### Action Items", sections["actions"], actions, owners, stands_alone=TASKS_BLOCK_RE.match,
        mark=TASK_MARK)
    add("### Progress Updates", sections["progress_updates"], items("progress_updates"))
    add("### Blockers", sections["blockers"], items("blockers"))
    add("### Discussion Points", sections["discussion"], discussion, stands_alone=nothing)
    add("### Decisions Made", sections["decisions"], items("decisions"))
    add("### Notable Quotes", sections["quotes"], quotes, names, stands_alone=QUOTES_BLOCK_RE.match)
    # The sentiment section moves under its label here, which a table or an unknown shape must not lose.
    own_feedback = list(sections["feedback"])
    if any(line.strip() for line in sections["sentiment"]):
        own_feedback += ["", "**Sentiment & Tone**", *trim_blank_lines(list(sections["sentiment"]))]
    add("### Meeting Feedback", own_feedback, feedback, tuple(words(label) for label in FEEDBACK_LABELS),
        stands_alone=lambda line: BLOCK_LINE_RE.match(line) and not FEEDBACK_LABEL_RE.match(line.strip()))

    title = (meeting.get("title") or "").strip()
    preamble = [replace(line) for line in parsed.preamble
                if not (title and line.strip() == f"# {title}")]
    if any(line.strip() for line in preamble):
        warnings.append("text before the first heading; kept at the top")
        blocks.insert(0, "\n".join(preamble).strip())
    for extra in parsed.extras:
        warnings.append("section outside the template; kept at the end")
        blocks.append("\n".join(replace(line) for line in extra).strip())
    if parsed.written:
        blocks.append(parsed.written)
    body = "\n\n".join(block for block in blocks if block.strip()).strip()
    # A fence or toggle without an end pairs with another one once its section moves, and what was text turns into code.
    if sorted(map(replace, block_lines(note_lines(notes)))) != sorted(block_lines([body])):
        return notes, ["a code block or toggle without an end; left as it is"]
    return body, warnings


def duration_text(seconds: Optional[float]) -> str:
    """Format a duration for the Duration line of the canonical document.

    The form is the document's own, not the app export header's.
    """
    total = int(seconds or 0)
    hours, rest = divmod(total, 3600)
    minutes, secs = divmod(rest, 60)
    if hours:
        return f"{hours}h {minutes}m" if minutes else f"{hours}h"
    if minutes:
        return f"{minutes}m {secs}s" if secs else f"{minutes}m"
    return f"{secs}s"


def local_start(meeting: dict) -> Optional[datetime]:
    """Parse startTime into the Mac's local timezone."""
    value = meeting.get("startTime")
    if not value:
        return None
    try:
        return datetime.fromisoformat(str(value).replace("Z", "+00:00")).astimezone()
    except ValueError:
        return None


def date_heading(start: datetime) -> str:
    """Build the H1 day heading, for example `2026 - 15 December`."""
    return f"{start.year} - {start.day} {MONTHS[start.month - 1]}"


def date_line(start: datetime) -> str:
    """Build the Date metadata line."""
    return f"{start.day} {MONTH_ABBR[start.month - 1]} {start.year} at {start.strftime('%H:%M')}"


def render_document(meeting: dict, body: str, word_count: Optional[int] = None) -> str:
    """Build the full reference-layout markdown document."""
    start = local_start(meeting)
    heading = date_heading(start) if start else (meeting.get("title") or "Meeting")
    dateline = date_line(start) if start else ""
    dline = duration_text(meeting.get("durationSeconds"))
    count = word_count if word_count is not None else len((meeting.get("formattedNotes") or "").split())
    template = meeting.get("selectedTemplateName") or "Auto"
    header = (
        f"# {heading}\n\n"
        f"{DIVIDER}\n"
        f"#### {meeting.get('title') or 'Meeting'}\n"
        f"{DIVIDER}\n"
        f"**Date:** {dateline}\n"
        f"**Duration:** {dline}\n"
        f"**Words:** {count}\n"
        f"**Template:** {template}\n"
        f"{DIVIDER}\n"
    )
    return header + "\n" + body if body else header.rstrip() + "\n"


def cli_available(path: str) -> bool:
    """Return whether the transcriber-cli path is executable."""
    return Path(path).is_file() and os.access(path, os.X_OK)


def run_cli(cli: str, args: Sequence[str], db_path: Optional[str] = None) -> dict:
    """Run transcriber-cli and return its parsed JSON envelope."""
    if not cli_available(cli):
        raise RuntimeError(f"transcriber-cli not found at {cli}")
    cmd = [cli] + list(args)
    if db_path:
        cmd += ["--db-path", str(db_path)]
    proc = subprocess.run(cmd, capture_output=True, text=True)
    if proc.returncode != 0:
        detail = (proc.stderr or proc.stdout or "").strip()
        raise RuntimeError(f"transcriber-cli exited {proc.returncode}: {detail[:500]}")
    try:
        payload = json.loads(proc.stdout)
    except ValueError as exc:
        raise RuntimeError(f"transcriber-cli returned invalid JSON: {exc}") from exc
    if not isinstance(payload, dict) or payload.get("ok") is not True:
        error = payload.get("error") if isinstance(payload, dict) else None
        raise RuntimeError(f"transcriber-cli failed: {error}")
    return payload


def load_meeting(cli: str, meeting_id: int, db_path: Optional[str] = None) -> Tuple[dict, dict]:
    """Read one meeting through transcriber-cli."""
    payload = run_cli(cli, ["meetings", "get", str(meeting_id)], db_path)
    return payload["data"], payload.get("meta", {})


def load_speaker_map(cli: str, meeting_id: int, db_path: Optional[str] = None) -> Dict[str, str]:
    """Read label-to-name assignments for one meeting; empty on failure."""
    try:
        payload = run_cli(cli, ["speakers", "show", str(meeting_id)], db_path)
    except RuntimeError:
        return {}
    mapping: Dict[str, str] = {}
    for row in (payload.get("data") or {}).get("labels") or []:
        label = row.get("label")
        name = row.get("name")
        if (isinstance(label, str) and isinstance(name, str)
                and not row.get("nameIsIdentifier") and label and name and label != name):
            mapping[label] = name
    return mapping


def load_input(input_path: str) -> Tuple[dict, Optional[dict]]:
    """Read a saved meeting or speakers JSON envelope from disk."""
    try:
        payload = json.loads(Path(input_path).read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        raise RuntimeError(f"cannot read input {input_path}: {exc}") from exc
    if not isinstance(payload, dict):
        raise RuntimeError("input JSON is not an object")
    if "data" in payload and isinstance(payload["data"], dict) and "meetingID" in payload["data"]:
        return payload["data"], None
    if "data" in payload and isinstance(payload["data"], dict):
        return payload["data"], payload.get("meta", {})
    return payload, None


def sha256_text(text: str) -> str:
    """Hash text for read-back comparisons."""
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def support_directory(meeting: dict, meta: dict) -> Path:
    """Find the Skilled Transcriber support directory for backups."""
    db_path = meta.get("dbPath")
    if isinstance(db_path, str) and db_path:
        return Path(db_path).expanduser().resolve().parent
    return DEFAULT_SUPPORT


def backup_path_for(support_dir: Path, meeting_id: int, original: str) -> Path:
    """Choose a notes-backup file that does not overwrite an earlier backup."""
    day = date.today().isoformat()
    base = support_dir / f"notes-backup-{meeting_id}-{day}.md"
    candidate = base
    n = 2
    while candidate.exists():
        try:
            if candidate.read_text(encoding="utf-8") == original:
                return candidate
        except OSError:
            pass
        candidate = support_dir / f"notes-backup-{meeting_id}-{day}-{n}.md"
        n += 1
    return candidate


def write_notes(cli: str, meeting_id: int, meeting: dict, meta: dict, body: str,
                db_path: Optional[str] = None, dry_run: bool = False) -> str:
    """Update formattedNotes through transcriber-cli and verify the read-back."""
    original = meeting.get("formattedNotes") or ""
    if original == body:
        return "unchanged"
    if dry_run:
        return "would-write"
    now, _ = load_meeting(cli, meeting_id, db_path)
    if any((now.get(key) or "") != (meeting.get(key) or "") for key in ("formattedNotes", "rawTranscript", "status")):
        raise NotesChangedError(f"meeting {meeting_id} changed while it was rendered; nothing was written")
    support_dir = support_directory(meeting, meta)
    support_dir.mkdir(parents=True, exist_ok=True)
    backup = backup_path_for(support_dir, meeting_id, original)
    if not backup.exists():
        backup.write_text(original, encoding="utf-8")
    temp_path = None
    try:
        with tempfile.NamedTemporaryFile("w", encoding="utf-8", suffix=".md",
                                         delete=False) as handle:
            handle.write(body)
            temp_path = handle.name
        payload = run_cli(cli, ["meetings", "update-notes", str(meeting_id), "--file", temp_path], db_path)
        if payload.get("ok") is not True:
            raise RuntimeError("update-notes did not report ok")
    finally:
        if temp_path:
            try:
                os.unlink(temp_path)
            except OSError:
                pass
    after, _ = load_meeting(cli, meeting_id, db_path)
    if (after.get("formattedNotes") or "") != body:
        raise RuntimeError(f"read-back mismatch after update-notes for meeting {meeting_id}")
    if (after.get("rawTranscript") or "") != (meeting.get("rawTranscript") or ""):
        raise RuntimeError(f"rawTranscript changed for meeting {meeting_id}")
    return f"written (backup {backup.name})"


def render_one(cli: str, meeting_id: int, speaker_map: Optional[Dict[str, str]],
               mentions: Optional[Dict[str, str]], db_path: Optional[str]) -> Tuple[dict, dict, str, List[str], int]:
    """Load, map speakers, parse and render one meeting."""
    meeting, meta = load_meeting(cli, meeting_id, db_path)
    if speaker_map is None:
        speaker_map = load_speaker_map(cli, meeting_id, db_path)
    body, warnings = render_body(meeting, speaker_map, mentions)
    word_count = len((meeting.get("formattedNotes") or "").split())
    return meeting, meta, body, warnings, word_count


def select_all_meeting_ids(cli: str, db_path: Optional[str], excluded: Set[int]) -> List[int]:
    """Read every live meeting id, widening the CLI window until it is not full."""
    limit = 10000
    selected: Dict[int, None] = {}
    while True:
        listed = run_cli(cli, ["meetings", "list", "--limit", str(limit)], db_path)
        rows = listed.get("data") or []
        for row in rows:
            if isinstance(row, dict) and "id" in row and int(row["id"]) not in excluded:
                selected[int(row["id"])] = None
        if len(rows) < limit:
            return list(selected)
        limit += 10000


def parse_args(argv: Optional[Sequence[str]] = None) -> argparse.Namespace:
    """Parse command-line options."""
    parser = argparse.ArgumentParser(description="Render a meeting summary in the canonical format.")
    parser.add_argument("meeting_id", nargs="?", type=int, help="Meeting ID")
    parser.add_argument("--input", help="Saved meetings get JSON envelope (testing)")
    parser.add_argument("--speakers-json", help="Saved speakers show JSON envelope")
    parser.add_argument("--mentions", help="JSON map from name to group-header line")
    parser.add_argument("--scope", choices=("document", "body"), default="document")
    parser.add_argument("--output", help="Write output to this file")
    parser.add_argument("--write", action="store_true", help="Update Skilled Transcriber formattedNotes")
    parser.add_argument("--all", action="store_true", help="Process every live meeting with a summary heading")
    parser.add_argument("--exclude", type=int, action="append", default=[],
                        help="Meeting ID to skip with --all (repeatable)")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--wait-for", type=int, metavar="ID")
    parser.add_argument("--settle-seconds", type=int, default=30)
    parser.add_argument("--poll-seconds", type=float, default=2.0)
    parser.add_argument("--timeout", type=int, default=900)
    parser.add_argument("--db-path", help="Alternate transcriber.db path")
    parser.add_argument("--cli", default=os.environ.get("TRANSCRIBER_CLI", DEFAULT_CLI))
    return parser.parse_args(argv)


def main(argv: Optional[Sequence[str]] = None) -> int:
    """Run the requested command."""
    args = parse_args(argv)
    cli = str(Path(args.cli).expanduser()) if args.cli else DEFAULT_CLI
    if (args.meeting_id is not None) + args.all + (args.wait_for is not None) > 1:
        # One id beside --all would otherwise change every summary.
        print("Error: give one of a meeting ID, --all and --wait-for", file=sys.stderr)
        return 2
    if args.input and (args.write or args.all or args.wait_for):
        print("Error: --input cannot be combined with --write, --all or --wait-for", file=sys.stderr)
        return 2
    try:
        mentions = None
        if args.mentions:
            mentions = json.loads(Path(args.mentions).read_text(encoding="utf-8"))
            if not isinstance(mentions, dict):
                raise RuntimeError("--mentions must be a JSON object")

        if args.wait_for is not None:
            deadline = time.monotonic() + max(args.timeout, 1)
            last_sig = None
            stable_since = None
            while time.monotonic() < deadline:
                try:
                    meeting, meta = load_meeting(cli, args.wait_for, args.db_path)
                except RuntimeError:
                    time.sleep(max(args.poll_seconds, 0.2))
                    continue
                notes = meeting.get("formattedNotes") or ""
                status = meeting.get("status")
                if status != "completed" or meeting.get("notesState") != "structured_notes" or not notes.strip():
                    last_sig = None
                    stable_since = None
                    time.sleep(max(args.poll_seconds, 0.2))
                    continue
                sig = (sha256_text(meeting.get("rawTranscript") or ""), sha256_text(notes))
                now = time.monotonic()
                if last_sig != sig:
                    last_sig = sig
                    stable_since = now
                elif stable_since is not None and now - stable_since >= max(args.settle_seconds, 0):
                    speaker_map = load_speaker_map(cli, args.wait_for, args.db_path)
                    body, warnings = render_body(meeting, speaker_map, mentions)
                    if warnings:
                        print(f"meeting {args.wait_for}: warnings: {', '.join(dict.fromkeys(warnings))}")
                    if body != notes:
                        try:
                            result = write_notes(cli, args.wait_for, meeting, meta, body,
                                                 args.db_path, args.dry_run)
                        except NotesChangedError:
                            # The app or the operator was faster, so the quiet period starts again.
                            last_sig = None
                            continue
                        print(f"meeting {args.wait_for}: {result}")
                    else:
                        print(f"meeting {args.wait_for}: unchanged")
                    return 0
                time.sleep(max(args.poll_seconds, 0.2))
            print(f"Error: timed out waiting for meeting {args.wait_for}", file=sys.stderr)
            return 1

        if args.all:
            ids = select_all_meeting_ids(cli, args.db_path, set(args.exclude))
            changed = 0
            errors = 0
            for mid in ids:
                try:
                    meeting, meta = load_meeting(cli, mid, args.db_path)
                except RuntimeError as exc:
                    print(f"meeting {mid}: skipped ({exc})")
                    errors += 1
                    continue
                notes = meeting.get("formattedNotes") or ""
                if not notes.strip() or not any(f"## {name}" in notes for name in (
                        "Meeting Summary", "Key Discussion Points", "Discussion Points",
                        "Progress Updates", "Action Items")):
                    print(f"meeting {mid}: skipped (no summary headings)")
                    continue
                speaker_map = load_speaker_map(cli, mid, args.db_path)
                body, warnings = render_body(meeting, speaker_map, mentions)
                if warnings:
                    print(f"meeting {mid}: warnings: {', '.join(dict.fromkeys(warnings))}")
                try:
                    result = write_notes(cli, mid, meeting, meta, body,
                                         args.db_path, args.dry_run or not args.write)
                    if result in ("written", "would-write") or result.startswith("written "):
                        changed += 1
                    print(f"meeting {mid}: {result}" if args.write else
                          f"meeting {mid}: {'would-write' if body != notes else 'unchanged'}")
                except RuntimeError as exc:
                    print(f"meeting {mid}: FAILED ({exc})")
                    errors += 1
            print(f"{'dry run: ' if args.dry_run or not args.write else ''}{changed} changed, {errors} errors")
            return 1 if errors else 0

        if args.input:
            if args.speakers_json:
                sp = json.loads(Path(args.speakers_json).read_text(encoding="utf-8"))
                raw_labels = (sp.get("data") if isinstance(sp, dict) else {}) or {}
                speaker_map = {}
                for row in raw_labels.get("labels") or []:
                    if row.get("label") and row.get("name") and not row.get("nameIsIdentifier"):
                        speaker_map[row["label"]] = row["name"]
            else:
                speaker_map = {}
            meeting = load_input(args.input)[0]
            body, warnings = render_body(meeting, speaker_map, mentions)
            word_count = len((meeting.get("formattedNotes") or "").split())
        else:
            if args.meeting_id is None:
                print("Error: provide a meeting ID, --all or --input", file=sys.stderr)
                return 2
            meeting, meta = load_meeting(cli, args.meeting_id, args.db_path)
            if args.speakers_json:
                sp = json.loads(Path(args.speakers_json).read_text(encoding="utf-8"))
                raw_labels = (sp.get("data") if isinstance(sp, dict) else {}) or {}
                speaker_map = {}
                for row in raw_labels.get("labels") or []:
                    if row.get("label") and row.get("name") and not row.get("nameIsIdentifier"):
                        speaker_map[row["label"]] = row["name"]
            else:
                speaker_map = load_speaker_map(cli, args.meeting_id, args.db_path)
            body, warnings = render_body(meeting, speaker_map, mentions)
            word_count = len((meeting.get("formattedNotes") or "").split())

        if warnings:
            print("warnings: " + "; ".join(dict.fromkeys(warnings)), file=sys.stderr)
        if args.scope == "body":
            rendered = body
        else:
            rendered = render_document(meeting, body, word_count)
        if args.output:
            Path(args.output).write_text(rendered, encoding="utf-8")
        else:
            print(rendered)

        if args.write and not args.input:
            meta = locals().get("meta") or {}
            if args.meeting_id is None:
                print("Error: --write needs a meeting ID", file=sys.stderr)
                return 2
            result = write_notes(cli, args.meeting_id, meeting, meta, body,
                                 args.db_path, args.dry_run)
            print(f"meeting {args.meeting_id}: {result}", file=sys.stderr)
        return 0
    except (RuntimeError, OSError, ValueError) as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
