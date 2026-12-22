#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Unit tests for sk-cli--skilled-transcriber/scripts/render_summary.py using synthetic meeting data."""

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import render_summary as rs  # noqa: E402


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


if __name__ == "__main__":
    unittest.main()
