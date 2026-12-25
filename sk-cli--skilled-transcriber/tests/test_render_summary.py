#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Unit tests for sk-cli--skilled-transcriber/scripts/render_summary.py using synthetic meeting data."""

import os
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
sys.path.insert(0, str(ROOT / "tests"))

import collect_meetings  # noqa: E402
import render_summary as rs  # noqa: E402
from stand_in_cli import make_library  # noqa: E402


SOURCE_NOTES = """## Meeting Summary
A synthetic summary with two paragraphs.

Second paragraph.

## Key Discussion Points
- **Alpha topic:** Discussed alpha with detail.
- **Beta topic:**
  - Nested point one.
  - Nested point two.

## Decisions Made
- Decision one (Group).
- Decision two (Team).

## Action Items
- [ ] **Speaker 1:** Do the first thing.
- [x] **Speaker 2:** Do the second thing.
- [ ] Unassigned task.

## Notable Quotes
- "Quote one." (Speaker 1)
- "Quote two." (Speaker 2)

## Meeting Feedback
**Did well**
- Good thing.

**Could improve**
- Another thing.

## Sentiment & Tone
Calm and focused.

## Notes for Slack
- Short item one.
- Short item two.
"""

MEETING = {
    "id": 1,
    "title": "Synthetic Weekly",
    "startTime": "2026-01-15T09:00:00Z",
    "durationSeconds": 1830,
    "selectedTemplateName": "Meeting",
    "formattedNotes": SOURCE_NOTES,
}


class RenderTests(unittest.TestCase):
    def setUp(self):
        self.speakers = {"Speaker 1": "Taylor", "Speaker 2": "Jordan"}

    def test_body_shape_and_order(self):
        body, warnings = rs.render_body(MEETING, self.speakers)
        self.assertTrue(any("without owner" in warning for warning in warnings))
        headings = [line for line in body.splitlines()
                    if line.startswith("## ") or line.startswith("### ")]
        self.assertEqual(headings, [
            "## Meeting Summary",
            "### In Short",
            "### Action Items",
            "### Discussion Points",
            "### Decisions Made",
            "### Notable Quotes",
            "### Meeting Feedback",
        ])
        self.assertIn("#### **Alpha topic**", body)
        self.assertIn("#### **Beta topic**", body)
        self.assertIn("- Nested point one.", body)
        self.assertIn("**Taylor**\n- [ ] Do the first thing.", body)
        self.assertIn("**Jordan**\n- [x] Do the second thing.", body)
        self.assertIn("**Team**\n- [ ] Unassigned task.", body)
        self.assertIn("**Sentiment & Tone**", body)
        self.assertIn("- Calm and focused.", body)
        self.assertNotIn("Speaker 1", body)
        self.assertNotIn("Speaker 2", body)

    def test_idempotent(self):
        body, _ = rs.render_body(MEETING, self.speakers)
        canonical = dict(MEETING, formattedNotes=body)
        body2, warnings = rs.render_body(canonical, self.speakers)
        self.assertEqual(body, body2)
        self.assertEqual(warnings, [])

    def test_document_header_matches_reference_layout(self):
        body, _ = rs.render_body(MEETING, self.speakers)
        doc = rs.render_document(MEETING, body, len(SOURCE_NOTES.split()))
        self.assertTrue(doc.startswith(
            "# 2026 - 15 January\n\n***\n#### Synthetic Weekly\n***\n"
            "**Date:** 15 Jan 2026 at "
        ))
        self.assertIn("**Duration:** 30m 30s\n**Words:** ", doc)
        self.assertIn("**Template:** Meeting\n***\n\n## Meeting Summary\n***\n", doc)

    def test_mentions_override_group_headers(self):
        mentions = {"Taylor": "[@Taylor Example](#user_mention#1)", "Team": "@Team"}
        body, _ = rs.render_body(MEETING, self.speakers, mentions)
        self.assertIn("[@Taylor Example](#user_mention#1)\n- [ ] Do the first thing.", body)
        self.assertIn("@Team\n- [ ] Unassigned task.", body)

    def test_fallback_keeps_plain_discussion_bullets(self):
        meeting = dict(MEETING, formattedNotes=SOURCE_NOTES.replace(
            "- **Alpha topic:** Discussed alpha with detail.\n"
            "- **Beta topic:**\n  - Nested point one.\n  - Nested point two.",
            "- Plain bullet one.\n- Plain bullet two."
        ))
        body, warnings = rs.render_body(meeting, {})
        self.assertIn("- Plain bullet one.", body)
        self.assertIn("discussion points without bold topic headings", "; ".join(warnings))

    def test_daily_template_layout(self):
        daily_notes = """## Meeting Summary
***
Daily summary.

## In Short
***
- Short update.

### Action Items
***
- [ ] **Speaker 1:** First task.

### Progress Updates
***
- **Speaker 1:** Shipped the form.

### Blockers
***
- **Speaker 2:** Waiting on review.

### Decisions Made
***
- We decided one thing.
"""
        meeting = dict(
            MEETING,
            selectedTemplateName="Daily",
            formattedNotes=daily_notes,
        )
        body, warnings = rs.render_body(meeting, self.speakers)
        self.assertEqual(warnings, [])
        headings = [line for line in body.splitlines()
                    if line.startswith("## ") or line.startswith("### ")]
        self.assertEqual(headings, [
            "## Meeting Summary",
            "### In Short",
            "### Action Items",
            "### Progress Updates",
            "### Blockers",
            "### Decisions Made",
        ])
        self.assertNotIn("### Discussion Points", body)
        self.assertIn("**Taylor**\n- [ ] First task.", body)
        self.assertIn("- **Taylor:** Shipped the form.", body)
        self.assertIn("- **Jordan:** Waiting on review.", body)
        canonical = dict(meeting, formattedNotes=body)
        body2, warnings2 = rs.render_body(canonical, self.speakers)
        self.assertEqual(body, body2)
        self.assertEqual(warnings2, [])

    def test_missing_section_is_omitted_with_warning(self):
        notes = SOURCE_NOTES.replace("## Meeting Summary\nA synthetic summary with two paragraphs.\n\nSecond paragraph.\n\n", "")
        meeting = dict(MEETING, formattedNotes=notes)
        body, warnings = rs.render_body(meeting, self.speakers)
        self.assertNotIn("## Meeting Summary", body)
        self.assertTrue(any("missing section: summary" in w for w in warnings))


def render(notes, template="Meeting", title="Synthetic Weekly"):
    """Render twice, because the second run of a batch must change nothing."""
    speakers = {"Speaker 1": "Taylor", "Speaker 2": "Jordan"}
    record = {"title": title, "formattedNotes": notes, "selectedTemplateName": template}
    body, warnings = rs.render_body(record, speakers)
    again, _ = rs.render_body(dict(record, formattedNotes=body), speakers)
    return body, warnings, again


class NothingIsLostTests(unittest.TestCase):
    """Every line the notes hold is still there after the layout."""

    def assertStable(self, rendered):
        self.assertEqual(rendered[0], rendered[2])

    def test_written_notes_stay_last_and_word_for_word(self):
        written = "### Written notes\n\n- call   Sam\n\n## Action Items\n- [ ] Speaker 1 sends the deck\n1. one"
        ends = {"Meeting": "### Meeting Feedback\n**Could improve**\n- Slow start", "Daily": "### Decisions Made\n- We ship"}
        for template, end in ends.items():
            with self.subTest(template=template):
                rendered = render(f"## Meeting Summary\nText.\n\n{end}\n\n{written}", template)
                self.assertTrue(rendered[0].endswith(f"\n\n{written}"))
                self.assertIn(end.split("- ")[1] + "\n\n### Written notes", rendered[0])
                self.assertStable(rendered)

    def test_the_older_manual_notes_heading_is_protected_too(self):
        rendered = render("## Meeting Summary\nText.\n\n## Manual Notes\n\n- mine")
        self.assertTrue(rendered[0].endswith("\n\n## Manual Notes\n\n- mine"))

    def test_sections_of_the_other_template_are_kept(self):
        for template in ("Meeting", "Daily"):
            with self.subTest(template=template):
                rendered = render(
                    "## Meeting Summary\nText.\n### Progress Updates\n- shipped\n### Blockers\n- waiting\n"
                    "### Discussion Points\n- **Alpha:** detail\n### Notable Quotes\n- \"Quote\" (Speaker 1)\n"
                    "### Meeting Feedback\n**Did well**\n- focus", template)
                for text in ("- shipped", "- waiting", "#### **Alpha**", "**Taylor**\n- \"Quote\"", "- focus"):
                    self.assertIn(text, rendered[0])
                self.assertStable(rendered)

    def test_an_unknown_section_is_kept_at_the_end(self):
        rendered = render("## Meeting Summary\nText.\n### Risks\n- Speaker 1 is away\n### Discussion Points\n- **A:** b")
        self.assertTrue(rendered[0].endswith("\n\n### Risks\n- Taylor is away"))
        self.assertIn("section outside the template; kept at the end", rendered[1])
        self.assertStable(rendered)

    def test_text_before_the_first_heading_is_kept_but_not_the_document_header(self):
        rendered = render("A line on top.\n\n## Meeting Summary\nText.")
        self.assertTrue(rendered[0].startswith("A line on top.\n\n## Meeting Summary"))
        self.assertStable(rendered)
        body, _ = rs.render_body(MEETING, {})
        document = rs.render_document(MEETING, body, 5)
        self.assertEqual(rs.render_body(dict(MEETING, formattedNotes=document), {})[0], body)

    def test_notes_this_layout_does_not_own_are_left_alone(self):
        cases = {
            "Stand-up": "## Yesterday\n- a\n## Today\n- b\n## Blockers\n- c",
            "Meeting": "## Summary failed\n\nMeeting: X\n\nNo answer.\n\n### Written notes\n\n- mine\n\n## Raw Transcript\n\nT",
            "Daily": "## Raw Transcript\n[09:00:01] A: hi",
            "Auto": "Only a paragraph.",
        }
        for template, notes in cases.items():
            with self.subTest(template=template):
                self.assertEqual(render(notes, template)[0], notes)

    def test_feedback_without_a_label_and_both_sentiments_are_kept(self):
        rendered = render("## Meeting Summary\nText.\n### Meeting Feedback\nGood pace.\n**Sentiment & Tone**\nCalm.\n"
                          "**Did well:** the demo\n#### Could improve\n- timing\n## Sentiment & Tone\nFocused.")
        self.assertIn("### Meeting Feedback\n***\n- Good pace.\n\n**Sentiment & Tone**\n- Calm.\n- Focused.\n\n"
                      "**Did well**\n- the demo\n\n**Could improve**\n- timing", rendered[0])
        self.assertStable(rendered)

    def test_an_empty_section_makes_no_task_and_no_quote(self):
        for text in ("None noted.", "- None noted.", "**Team**\n- [ ] None noted."):
            with self.subTest(text=text):
                rendered = render(f"## Meeting Summary\nText.\n### Action Items\n{text}\n### Notable Quotes\nNone noted.")
                self.assertIn("### Action Items\n***\nNone noted.\n\n### Notable Quotes\n***\nNone noted.", rendered[0])
                self.assertStable(rendered)

    def test_lists_keep_their_shape(self):
        rendered = render("## Meeting Summary\nText.\n### In Short\n- one\n  - below one\n  - also below\n- two\n"
                          "### Decisions Made\n1. first\n2. second\n### Action Items\n- plain a\n- **Speaker 1:** plain b\n- [ ]")
        self.assertIn("- one\n  - below one\n  - also below\n- two", rendered[0])
        self.assertIn("***\n1. first\n2. second", rendered[0])
        self.assertIn("**Team**\n- [ ] plain a\n\n**Taylor**\n- [ ] plain b\n\n", rendered[0])
        self.assertStable(rendered)

    def test_a_table_and_code_keep_their_lines(self):
        table = "| Owner | Task |\n|---|---|\n| Sam | Deck |"
        code = "```\n## not a heading\n```"
        rendered = render(f"## Meeting Summary\nText.\n### Action Items\n{table}\n### Decisions Made\n{code}")
        self.assertIn(f"### Action Items\n***\n{table}", rendered[0])
        self.assertIn(f"### Decisions Made\n***\n{code}", rendered[0])
        self.assertStable(rendered)

    def actions(self, text):
        """Return the rendered Action Items of one section text."""
        rendered = render(f"## Meeting Summary\nText.\n### Action Items\n{text}")
        self.assertStable(rendered)
        return rendered[0].split("### Action Items\n***\n")[1]

    def test_numbered_tasks_keep_their_owner_and_state(self):
        self.assertEqual(self.actions("1. [x] **Ann:** Send the deck\n2. [ ] **Bob:** Call the bank"),
                         "**Ann**\n- [x] Send the deck\n\n**Bob**\n- [ ] Call the bank")
        self.assertEqual(self.actions("**Ann**\n1. Send the deck\n   - by Friday\n2. Call the bank\n1. [ ]"),
                         "**Ann**\n- [ ] Send the deck\n   - by Friday\n- [ ] Call the bank")

    def test_plain_lines_are_tasks_of_their_own(self):
        self.assertEqual(self.actions("Send the deck\n**Bob:** Call the bank\nBook a room"),
                         "**Team**\n- [ ] Send the deck\n- [ ] Book a room\n\n**Bob**\n- [ ] Call the bank")

    def test_a_remark_after_a_blank_line_is_not_part_of_the_task_above(self):
        self.assertEqual(self.actions("- [x] **Ann:** Send the deck\n  and the notes\nto all\n\nThe rest waits."),
                         "**Ann**\n- [x] Send the deck\n  and the notes\n  to all\n\n**Team**\n- [ ] The rest waits.")

    def test_a_number_inside_running_text_starts_no_task(self):
        self.assertEqual(self.actions("- Deliver before\n15. January"), "**Team**\n- [ ] Deliver before 15. January")

    def test_a_heading_with_a_date_line_of_the_operator_is_no_document_header(self):
        top = "# Board day offsite\n\n**Date:** moved to 14 January\n**Location:** Room 4"
        rendered = render(f"{top}\n\n## Meeting Summary\nText.")
        self.assertTrue(rendered[0].startswith(f"{top}\n\n## Meeting Summary"))
        self.assertStable(rendered)

    def test_code_keeps_every_line_in_every_section(self):
        code = "```yaml\n---\n- [ ]\n### Topic\n##\n\n\n***\n- a: 1\n```"
        for heading in ("## Meeting Summary", "### In Short", "### Action Items", "### Discussion Points",
                        "### Decisions Made", "### Notable Quotes", "### Meeting Feedback"):
            for before in ("", "- **Topic:** see\n", "#### **Topic**\n***\n"):
                with self.subTest(heading=heading, before=before):
                    rendered = render(f"{heading}\n{before}{code}\n### Blockers\n- one")
                    self.assertIn(code, rendered[0])
                    self.assertStable(rendered)

    def test_a_fence_without_an_end_does_not_turn_other_text_into_code(self):
        notes = "### Risks\n```\n---\n```\n### Decisions Made\n- one\n```\n## Meeting Summary\nText."
        self.assertEqual(render(notes)[0], notes)

    TOGGLE = "<details>\n<summary>Later</summary>\n\n### Ideas\n---\n- [ ] Ask Kim\n  - by phone\n\n\n- [ ]\n</details>"

    def test_blocks_of_the_notes_editor_keep_their_lines_and_add_no_task(self):
        tasks = "- [ ] **Speaker 1:** Send the deck\n- [ ] Call the bank"
        blocks = (self.TOGGLE, "> Said twice\n> and again", "> [!NOTE]\n> Not before Friday", "Setext\n======",
                  "Who | What\n--- | ---\nSam | Deck", "<div>raw</div>", "- - -", "![Board](board.png)")
        for block in blocks:
            for heading in ("### Action Items", "### In Short", "### Decisions Made", "### Blockers", "### Meeting Feedback"):
                for notes in (f"{heading}\n{tasks}\n\n{block}", f"{heading}\n{block}\n\n{tasks}"):
                    with self.subTest(block=block, heading=heading, first=notes.endswith(tasks)):
                        notes = f"## Meeting Summary\nText.\n\n{notes}"
                        rendered = render(notes)
                        self.assertIn(block, rendered[0])
                        self.assertStable(rendered)
                        self.assertEqual(*(len(collect_meetings.open_actions(collect_meetings.split_sections(text), ""))
                                           for text in (notes, rendered[0])))

    def test_a_toggle_and_a_callout_stay_whole_in_every_other_section(self):
        for block in (self.TOGGLE, "> [!NOTE]\n> Not before Friday"):
            for heading in ("## Meeting Summary", "### Discussion Points", "### Notable Quotes", "### Risks"):
                for before in ("", "- **Topic:** see\n", "- one\n", "#### **Topic**\n***\n"):
                    with self.subTest(block=block[:6], heading=heading, before=before):
                        rendered = render(f"{heading}\n{before}{block}\n### Blockers\n- one")
                        self.assertIn(block, rendered[0])
                        self.assertStable(rendered)

    def test_a_quote_below_the_quotes_keeps_its_speaker(self):
        self.assertIn("**Taylor**\n- > We ship",
                      render("## Meeting Summary\nText.\n### Notable Quotes\n**Speaker 1**\n> We ship")[0])

    def test_a_block_below_a_topic_moves_as_a_whole(self):
        code = "```yaml\na:\n  b:\n    c: 1\n```"
        indented = code.replace("\n", "\n  ")
        for given in (code, "  " + indented):
            with self.subTest(given=given):
                rendered = render(f"## Meeting Summary\nText.\n### Discussion Points\n- **Topic:** see\n{given}")
                self.assertIn(f"#### **Topic**\n***\nsee\n{code}", rendered[0])
                self.assertStable(rendered)

    def test_no_word_is_lost_in_any_mix_of_shapes(self):
        headings = ("## Meeting Summary", "### In Short", "## Action Items", "### Discussion Points", "### Topic",
                    "### Decisions Made", "### Notable Quotes", "### Meeting Feedback", "## Sentiment & Tone",
                    "### Blockers", "## Risks", "### Did well", "#### Deeper", "### Written notes", "")
        shapes = ("- {}", "  - {}", "{}", "1. {}", "- [ ] **Speaker 1:** {}", "- [x] {}", "**{}**", "- **Topic {}:** body",
                  "**Did well**\n{}", "| {} | b |", '- "{}" (Speaker 2)', "", "***", "> {}", "Did well: {}", "- [ ]",
                  "2. [x] **Sam:** {}", "15. {}", "```\n---\n## {}\n```", "```",
                  "<details>\n<summary>{}</summary>\n\n## In it\n---\n- [ ] a\n  - b\n</details>", "<details>", "</details>",
                  "> [!NOTE]\n> {}", "{}\n====", "- - -", "a | b\n--- | ---\n{} | d", "<div>{}</div>", "![{}](a.png)")
        # A fixed walk through the mixes, so a failure repeats.
        state = 1
        for case in range(1500):
            lines, count = [], 0
            for _ in range(4):
                state = (state * 1103515245 + 12345) % 2 ** 31
                lines.append(headings[(state >> 8) % len(headings)])
                for _ in range((state >> 16) % 4):
                    state = (state * 1103515245 + 12345) % 2 ** 31
                    count += 1
                    lines.append(shapes[(state >> 8) % len(shapes)].format(f"word{count}"))
            notes = "\n".join(lines)
            body, _, again = render(notes, ("Meeting", "Daily", "", "Stand-up")[case % 4])
            self.assertEqual(set(re.findall(r"word\d+", notes)), set(re.findall(r"word\d+", body)), notes)
            self.assertEqual(body, again, notes)


class SelectAllTests(unittest.TestCase):
    def test_selection_widens_until_every_live_meeting_is_covered(self):
        first = [{"id": number} for number in range(1, 10001)]
        second = [{"id": 10001}, {"id": 2}]
        with mock.patch.object(rs, "run_cli", side_effect=[{"data": first}, {"data": second}]) as run:
            ids = rs.select_all_meeting_ids("fixture", None, {2})
        self.assertEqual(len(ids), 10000)
        self.assertEqual(ids[-1], 10001)
        self.assertNotIn(2, ids)
        self.assertEqual([call.args[1] for call in run.call_args_list], [
            ["meetings", "list", "--limit", "10000"],
            ["meetings", "list", "--limit", "20000"],
        ])


class WriteTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.path = Path(folder.name).resolve() / "made up" / "transcriber.db"
        self.path.parent.mkdir()
        self.db = make_library(self.path)
        self.addCleanup(self.db.close)
        self.db.execute("INSERT INTO meetings (id, title, formatted_notes) VALUES (1, 'Invented', ?)",
                        ("## Meeting Summary\nText.\n## Decisions Made\n- one",))
        self.db.commit()

    def run_script(self, *options, edit_at=""):
        return subprocess.run(
            [sys.executable, "-I", str(ROOT / "scripts" / "render_summary.py"), *options, "--db-path", str(self.path),
             "--cli", str(ROOT / "tests" / "stand_in_cli.py")],
            capture_output=True, text=True, env={**os.environ, "STAND_IN_EDIT_AT": edit_at})

    def notes(self):
        return self.db.execute("SELECT formatted_notes FROM meetings WHERE id=1").fetchone()[0]

    def test_a_write_backs_up_and_reads_back(self):
        done = self.run_script("1", "--write")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertIn("### Decisions Made\n***\n- one", self.notes())
        backup = next(self.path.parent.glob("notes-backup-1-*.md"))
        self.assertEqual(backup.read_text(), "## Meeting Summary\nText.\n## Decisions Made\n- one")

    def test_an_id_beside_all_changes_nothing(self):
        before = self.notes()
        for options in (("1", "--all"), ("--all", "--wait-for", "1"), ("1", "--wait-for", "1")):
            with self.subTest(options=options):
                done = self.run_script(*options, "--write", "--timeout", "1")
                self.assertEqual(done.returncode, 2)
                self.assertEqual(self.notes(), before)

    def test_an_edit_made_while_rendering_is_not_overwritten(self):
        done = self.run_script("1", "--write", edit_at="2")
        self.assertEqual(done.returncode, 1)
        self.assertIn("changed while it was rendered", done.stderr)
        self.assertEqual(self.notes(), "## Meeting Summary\nText.\n## Decisions Made\n- one\n- typed meanwhile")

    def test_the_hook_waits_again_after_such_an_edit(self):
        # The first read notes the text, the second finds it quiet, the third is the check before the write.
        done = self.run_script("--wait-for", "1", "--settle-seconds", "0", "--poll-seconds", "0.2", edit_at="3")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertIn("- typed meanwhile", self.notes())
        self.assertIn("### Decisions Made\n***", self.notes())


if __name__ == "__main__":
    unittest.main()
