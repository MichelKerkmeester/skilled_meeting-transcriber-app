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

Usage: render_summary.py ID [--scope document|body] [--output PATH]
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
    --all              Render or write every live meeting with notes.
    --dry-run          Print what would change without writing.
    --wait-for ID      Wait until a meeting is completed and its transcript and
                       notes stay unchanged for --settle-seconds, then render
                       and write if needed.  Used by the post-meeting hook.
    --settle-seconds   Quiet period for --wait-for (default 30).
    --timeout          Maximum wait for --wait-for in seconds (default 900).
    --db-path          Pass a database path to transcriber-cli (for a test copy).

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
from typing import Dict, List, Optional, Sequence, Tuple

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
HEADING_RE = re.compile(r"^#{2,3}\s+(.+?)\s*$")
TOPIC_HEADING_RE = re.compile(r"^#{3,4}\s+(.+?)\s*$")
BULLET_RE = re.compile(r"^(\s*)[-*+]\s+(.*)$")
CHECKBOX_RE = re.compile(r"^\s*[-*+]\s+\[([ xX])\]\s*(.*)$")
MENTION_RE = re.compile(r"^\[@(.+?)\]\(#user_mention#[^)]+\)\s*$")


def is_divider(line: str) -> bool:
    """Return True for a markdown divider line."""
    return bool(DIVIDER_RE.match(line.strip()))


def is_empty_heading(line: str) -> bool:
    """Return True for a heading with no text."""
    return bool(EMPTY_HEADING_RE.match(line.strip()))


def clean_content(lines: Sequence[str]) -> List[str]:
    """Strip divider and empty spacer-heading lines, keeping other lines."""
    out: List[str] = []
    for line in lines:
        line = line.rstrip()
        if is_divider(line) or is_empty_heading(line):
            continue
        out.append(line)
    return out


def trim_blank_lines(lines: List[str]) -> List[str]:
    """Drop leading and trailing blank lines and collapse long blank runs."""
    while lines and not lines[0].strip():
        lines = lines[1:]
    while lines and not lines[-1].strip():
        lines = lines[:-1]
    out: List[str] = []
    blank = False
    for line in lines:
        if not line.strip():
            if not blank:
                out.append("")
            blank = True
        else:
            out.append(line)
            blank = False
    return out


def split_sections(notes: str) -> Tuple[Dict[str, List[str]], List[str]]:
    """Split formatted notes into known sections.

    Args:
        notes: The meeting's formattedNotes markdown.

    Returns:
        A mapping of section key to its lines, and warnings.
    """
    lines = notes.replace("\r\n", "\n").replace("\r", "\n").split("\n")
    sections: Dict[str, List[str]] = {
        key: [] for key in (*SECTION_ORDER, "sentiment", "progress_updates", "blockers")
    }
    warnings: List[str] = []
    current: Optional[str] = None
    for raw in lines:
        line = raw.rstrip()
        m = HEADING_RE.match(line)
        if m:
            title = m.group(1).strip().strip("*").strip().rstrip(":").strip()
            key = SECTION_ALIASES.get(title.lower())
            if key:
                current = key
                continue
        if current is not None:
            sections[current].append(line)
        else:
            stripped = line.strip()
            if not stripped:
                continue
            if (stripped.startswith("#") or is_divider(stripped)
                    or re.match(r"^\*\*(Date|Duration|Words|Template):\*\*", stripped)):
                continue
            warnings.append("text before the first heading was ignored")
    return sections, warnings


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
    """Turn a list section into plain item strings.

    Supports bullets, continuations, and paragraph lines without bullets.
    """
    items: List[str] = []
    current: List[str] = []

    def flush() -> None:
        if current:
            text = " ".join(part.strip() for part in current if part.strip())
            if text:
                items.append(text)
            current.clear()

    for raw in lines:
        line = raw.rstrip()
        if not line.strip():
            flush()
            continue
        if is_divider(line) or is_empty_heading(line):
            continue
        m = BULLET_RE.match(line)
        if m:
            if m.group(1):
                current.append(m.group(2).strip())
            else:
                flush()
                current.append(m.group(2).strip())
        else:
            current.append(line.strip())
    flush()
    return items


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
    return None


def parse_actions(lines: Sequence[str], replace) -> Tuple[List[dict], List[str]]:
    """Parse Action Items into grouped owner entries."""
    items: List[dict] = []
    warnings: List[str] = []
    current_owner: Optional[str] = None
    current_item: Optional[dict] = None
    for raw in lines:
        line = raw.rstrip()
        if not line.strip() or is_divider(line) or is_empty_heading(line):
            continue
        header = parse_header_line(line) if not CHECKBOX_RE.match(line) and not BULLET_RE.match(line) else None
        if header is not None:
            current_owner = replace(clean_owner(header))
            current_item = None
            continue
        m = CHECKBOX_RE.match(line)
        if m:
            done = m.group(1).strip().lower() == "x"
            rest = m.group(2).strip()
            owner: Optional[str] = None
            mo = re.match(r"^\*\*([^*:]+?)\s*:\s*\*\*\s*(.*)$", rest)
            if not mo:
                mo = re.match(r"^\*\*([^*:]+?)\*\*\s*:\s*(.*)$", rest)
            if mo:
                owner = mo.group(1).strip()
                rest = mo.group(2).strip()
            elif current_owner:
                owner = current_owner
            else:
                owner = "Team"
                if rest:
                    warnings.append("action item without owner; placed under Team")
            owner = replace(clean_owner(owner))
            current_item = {
                "owner": owner,
                "done": done,
                "text": replace(rest),
                "cont": [],
            }
            items.append(current_item)
            continue
        bm = BULLET_RE.match(line)
        if bm or line.startswith((" ", "\t")):
            if current_item is not None:
                current_item["cont"].append(replace(line.rstrip()))
            else:
                text = bm.group(2).strip() if bm else line.strip()
                current_item = {
                    "owner": current_owner or "Team",
                    "done": False,
                    "text": replace(text),
                    "cont": [],
                }
                items.append(current_item)
                warnings.append("action line without a checkbox; rendered as an item")
        else:
            if current_item is not None and not current_item["cont"]:
                current_item["text"] = (current_item["text"] + " " + replace(line.strip())).strip()
            elif current_item is not None:
                current_item["cont"].append("  " + replace(line.strip()))
            else:
                current_item = {
                    "owner": current_owner or "Team",
                    "done": False,
                    "text": replace(line.strip()),
                    "cont": [],
                }
                items.append(current_item)
                warnings.append("action line without a checkbox; rendered as an item")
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
    warnings: List[str] = []
    # Already canonical output: `#### **Topic**` headings.
    has_topic_heading = any(TOPIC_HEADING_RE.match(line.strip()) for line in cleaned)
    if has_topic_heading:
        blocks: List[dict] = []
        intro: List[str] = []
        current: Optional[dict] = None
        for raw in cleaned:
            line = raw.rstrip()
            m = TOPIC_HEADING_RE.match(line.strip())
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
    bullet_indents = [len(BULLET_RE.match(line).group(1)) for line in cleaned if BULLET_RE.match(line)]
    base_indent = min(bullet_indents) if bullet_indents else 0
    items: List[dict] = []
    current: Optional[dict] = None
    loose: List[str] = []

    def flush() -> None:
        nonlocal current
        if current is not None:
            items.append(current)
            current = None

    for raw in cleaned:
        line = raw.rstrip()
        if not line.strip():
            if current is not None:
                current["cont"].append("")
            continue
        m = BULLET_RE.match(line)
        if m:
            indent = len(m.group(1))
            text = m.group(2).strip()
            if indent <= base_indent:
                flush()
                topic, body = parse_topic_bullet(text)
                current = {"topic": topic, "text": body, "cont": []}
            elif current is not None:
                current["cont"].append(line)
            else:
                current = {"topic": None, "text": line.strip(), "cont": []}
        else:
            if current is not None:
                current["cont"].append(line)
            else:
                loose.append(line)
    flush()
    if loose and items:
        items[0]["cont"] = loose + items[0]["cont"]
    elif loose:
        items.append({"topic": None, "text": "\n".join(loose).strip(), "cont": []})

    blocks = []
    if items and all(item.get("topic") for item in items):
        for item in items:
            body_lines: List[str] = []
            if item["text"]:
                body_lines.append(item["text"])
            for cont in item["cont"]:
                if cont == "":
                    body_lines.append("")
                else:
                    dedented = dedent_line(cont, base_indent + 2)
                    body_lines.append(dedented if dedented else cont.strip())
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
                raw_lines.append(f"- {first}" if not first.startswith(("-", "*")) else first)
            for cont in item["cont"]:
                if cont == "":
                    raw_lines.append("")
                else:
                    raw_lines.append(dedent_line(cont, base_indent))
        blocks.append({"topic": None, "body": "\n".join(trim_blank_lines([replace(x) for x in raw_lines])).strip()})
    elif loose:
        blocks.append({"topic": None, "body": "\n".join(trim_blank_lines([replace(x) for x in loose])).strip()})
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


def parse_feedback(feedback_lines: Sequence[str], sentiment_lines: Sequence[str],
                   replace) -> Tuple[Dict[str, List[str]], List[str]]:
    """Parse Meeting Feedback and the separate Sentiment & Tone section."""
    warnings: List[str] = []
    buckets: Dict[str, List[str]] = {
        "sentiment": [], "did_well": [], "could_improve": [], "__unlabeled": [],
    }
    current: Optional[str] = None
    for raw in feedback_lines:
        line = raw.rstrip()
        if not line.strip() or is_divider(line) or is_empty_heading(line):
            continue
        m = re.match(r"^\*\*(.+?)\*\*\s*:?\s*$", line.strip())
        if m:
            label = m.group(1).strip().lower()
            if label in ("sentiment & tone", "sentiment and tone", "sentiment"):
                current = "sentiment"
                continue
            if label in ("did well", "what went well"):
                current = "did_well"
                continue
            if label in ("could improve", "improvements"):
                current = "could_improve"
                continue
        buckets[current or "__unlabeled"].append(replace(line))

    if buckets["__unlabeled"]:
        warnings.append("feedback without a Did well/Could improve label ignored")
    sentiment_items = parse_items(buckets["sentiment"])
    if not sentiment_items:
        sentiment_items = parse_items(sentiment_lines)
    elif parse_items(sentiment_lines):
        pass
    result = {
        "sentiment": [replace(x) for x in sentiment_items],
        "did_well": [replace(x) for x in parse_items(buckets["did_well"])],
        "could_improve": [replace(x) for x in parse_items(buckets["could_improve"])],
    }
    for key in ("sentiment", "did_well", "could_improve"):
        if not result[key]:
            warnings.append(f"missing feedback part: {key}")
    return result, warnings


def header_for_group(name: str, mentions: Optional[Dict[str, str]]) -> str:
    """Return the group header line for an owner or speaker."""
    if mentions and name in mentions:
        return str(mentions[name])
    return f"**{name}**"


def render_body(meeting: dict, speaker_map: Dict[str, str],
                mentions: Optional[Dict[str, str]] = None) -> Tuple[str, List[str]]:
    """Render the canonical notes body from a meeting record.

    Args:
        meeting: The `data` object from `transcriber-cli meetings get ID`.
        speaker_map: Label to name mapping from `transcriber-cli speakers show ID`.
        mentions: Optional name to group-header replacement map.

    Returns:
        (body markdown, warnings).
    """
    notes = meeting.get("formattedNotes") or ""
    replace = make_speaker_replacer(speaker_map)
    sections, warnings = split_sections(notes)
    template_name = (meeting.get("selectedTemplateName") or "").strip().lower()
    is_daily = template_name == "daily"
    if not is_daily and not any((sections["discussion"], sections["quotes"], sections["feedback"])) \
            and any((sections["progress_updates"], sections["blockers"])):
        is_daily = True
    expected = (("summary", "in_short", "actions", "progress_updates",
                 "blockers", "decisions")
                if is_daily else
                ("summary", "in_short", "actions", "discussion",
                 "decisions", "quotes", "feedback"))
    for key in expected:
        if not any(line.strip() for line in sections[key]):
            warnings.append(f"missing section: {key}")
    blocks: List[str] = []

    summary = parse_summary(sections["summary"], replace)
    if summary:
        blocks.append(f"## Meeting Summary\n{DIVIDER}\n{summary}")

    in_short = parse_in_short(sections["in_short"], replace)
    if in_short:
        blocks.append(f"### In Short\n{DIVIDER}\n" + "\n".join(f"- {item}" for item in in_short))

    action_items, action_warnings = parse_actions(sections["actions"], replace)
    warnings.extend(action_warnings)
    if action_items:
        groups: Dict[str, List[dict]] = {}
        order: List[str] = []
        for item in action_items:
            owner = item["owner"]
            if owner not in groups:
                groups[owner] = []
                order.append(owner)
            groups[owner].append(item)
        lines = ["### Action Items", DIVIDER]
        for index, owner in enumerate(order):
            if index:
                lines.append("")
            lines.append(header_for_group(owner, mentions))
            for item in groups[owner]:
                box = "x" if item["done"] else " "
                lines.append(f"- [{box}] {item['text']}")
                for cont in item["cont"]:
                    lines.append(cont)
        blocks.append("\n".join(lines))

    if is_daily:
        for title, key in (("Progress Updates", "progress_updates"),
                             ("Blockers", "blockers")):
            items = [replace(item) for item in parse_items(sections[key])]
            if items:
                blocks.append(f"### {title}\n{DIVIDER}\n"
                              + "\n".join(f"- {item}" for item in items))
        decisions = parse_decisions(sections["decisions"], replace)
        if decisions:
            blocks.append("### Decisions Made\n" + DIVIDER + "\n"
                          + "\n".join(f"- {item}" for item in decisions))
        body = "\n\n".join(block for block in blocks if block.strip()).strip()
        return body, warnings

    blocks_discussion, disc_warnings = parse_discussion(sections["discussion"], replace)
    warnings.extend(disc_warnings)
    if blocks_discussion:
        lines = ["### Discussion Points", DIVIDER]
        first = True
        for block in blocks_discussion:
            if not first:
                lines.append("")
            first = False
            if block.get("topic"):
                lines.append(f"#### **{block['topic']}**")
                lines.append(DIVIDER)
            if block.get("body"):
                lines.append(block["body"])
        blocks.append("\n".join(lines))

    decisions = parse_decisions(sections["decisions"], replace)
    if decisions:
        blocks.append("### Decisions Made\n" + DIVIDER + "\n"
                      + "\n".join(f"- {item}" for item in decisions))

    quotes, quote_warnings = parse_quotes(sections["quotes"], replace)
    warnings.extend(quote_warnings)
    if quotes:
        lines = ["### Notable Quotes", DIVIDER]
        for index, (speaker, items) in enumerate(quotes):
            if index:
                lines.append("")
            lines.append(header_for_group(speaker, mentions))
            lines.extend(f"- {quote}" for quote in items)
        blocks.append("\n".join(lines))

    feedback, feedback_warnings = parse_feedback(sections["feedback"], sections["sentiment"], replace)
    warnings.extend(feedback_warnings)
    if any(feedback.values()):
        lines = ["### Meeting Feedback", DIVIDER]
        first = True
        for label, key in (("Sentiment & Tone", "sentiment"),
                           ("Did well", "did_well"),
                           ("Could improve", "could_improve")):
            items = feedback.get(key) or []
            if not items:
                continue
            if not first:
                lines.append("")
            first = False
            lines.append(f"**{label}**")
            lines.extend(f"- {item}" for item in items)
        blocks.append("\n".join(lines))

    body = "\n\n".join(block for block in blocks if block.strip()).strip()
    return body, warnings


def duration_text(seconds: Optional[float]) -> str:
    """Format a duration as the app's header does."""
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
    parser.add_argument("--all", action="store_true", help="Process every live meeting")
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
                        result = write_notes(cli, args.wait_for, meeting, meta, body,
                                             args.db_path, args.dry_run)
                        print(f"meeting {args.wait_for}: {result}")
                    else:
                        print(f"meeting {args.wait_for}: unchanged")
                    return 0
                time.sleep(max(args.poll_seconds, 0.2))
            print(f"Error: timed out waiting for meeting {args.wait_for}", file=sys.stderr)
            return 1

        if args.all:
            listed = run_cli(cli, ["meetings", "list", "--limit", "10000"], args.db_path)
            rows = listed.get("data") or []
            excluded = set(args.exclude)
            ids = [int(row["id"]) for row in rows
                   if isinstance(row, dict) and "id" in row and int(row["id"]) not in excluded]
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
