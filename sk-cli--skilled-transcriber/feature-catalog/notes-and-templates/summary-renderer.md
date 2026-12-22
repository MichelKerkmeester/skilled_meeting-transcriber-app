---
title: "Summary renderer"
description: "Deterministic canonical Meeting markdown renderer for Skilled Transcriber meeting summaries."
trigger_phrases:
  - "summary renderer"
  - "render_summary.py"
  - "canonical meeting summary format"
  - "canonical meeting layout"
version: 1.0.0.0
---

# Summary renderer (render_summary.py)

## 1. OVERVIEW

`sk-cli--skilled-transcriber/scripts/render_summary.py` turns a meeting's `formatted_notes` into the canonical Meeting markdown layout, either as a notes body for Skilled Transcriber or as a full reference document with the date, title, metadata header and dividers.

The renderer is deterministic: the same input gives the same bytes. It never invents missing sections or topics, and it is idempotent on its own output.

---

## 2. HOW IT WORKS

### Canonical Shape

The Meeting body has seven top-level sections in order: `## Meeting Summary`, `### In Short`, `### Action Items`, `### Discussion Points`, `### Decisions Made`, `### Notable Quotes` and `### Meeting Feedback`. Daily uses `## Meeting Summary`, `### In Short`, `### Action Items`, `### Progress Updates`, `### Blockers` and `### Decisions Made`. Every heading is followed by `***` and a blank line. Action items are grouped under bold owner headers, each quote under a bold speaker header, and each discussion topic under `#### **Topic**`. Meeting Feedback puts `**Sentiment & Tone**` first, then `**Did well**` and `**Could improve**`.

The document form adds `# YYYY - D Month`, `#### <meeting title>`, `**Date:**`, `**Duration:**`, `**Words:**` and `**Template:**`. `Words` is the source notes' whitespace word count, matching the reference document.

### Commands

- `render_summary.py ID [--scope document|body] [--output PATH]` prints or writes the rendered markdown.
- `render_summary.py ID --write [--dry-run]` saves the previous notes as `notes-backup-ID-YYYY-MM-DD.md`, calls `transcriber-cli meetings update-notes`, reads the meeting back, and checks that `rawTranscript` is unchanged.
- `render_summary.py --all [--write] [--dry-run] [--exclude ID ...]` processes every live meeting with summary headings and reports per-meeting counts and warnings; `--exclude` skips named meetings.
- `render_summary.py --wait-for ID` waits for the meeting status to be `completed`, notes state `structured_notes`, and the transcript and notes hashes to stay stable for 30 seconds. The post-meeting hook starts it detached so it never races Skilled Transcriber's automatic full pass.
- `--input FILE`, `--speakers-json FILE` and `--mentions FILE` support offline testing, speaker-label mapping and ClickUp mention headers.

### Existing Notes Mapping

The renderer accepts the old template sections too: `Key Discussion Points` becomes Discussion Points, `Notes for Slack` becomes In Short, `Sentiment & Tone` folds into Meeting Feedback, `**Owner:**` action items are grouped by owner, and `(Speaker)` quote suffixes become group headers. Speaker labels from `transcriber-cli speakers show ID` replace `Speaker N` and `Local speaker N` throughout.

Plain discussion bullets without bold topic headings stay as bullets under Discussion Points with a warning instead of invented subheadings. Missing sections are omitted with a warning. A meeting without summary headings is skipped by `--all`.

### Validation

`tests/test_render_summary.py` holds synthetic fixtures that check Meeting and Daily section order, owner and speaker grouping, mention headers, fallback discussion bullets, missing-section warnings and idempotence. The reference comparison was run locally against a document outside the repository; no meeting content or names are committed.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `sk-cli--skilled-transcriber/scripts/render_summary.py` | Script | Parse sections, map speakers, render body and document, guarded write, wait-for |
| `sk-cli--skilled-transcriber/scripts/file_new_meeting.py` | Script | Starts `render_summary.py --wait-for ID` after each meeting |
| `references/templates-and-vocabulary.md` | Shared | Template sections, canonical layout and write rules |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `tests/test_render_summary.py` | Unit test | Synthetic format, mapping and idempotence checks |
| `manual-testing-playbook/notes-and-templates/summary-format.md` | Manual playbook | NOTE-003 render and write check |

---

## 4. SOURCE METADATA

- Group: Notes and templates
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `notes-and-templates/summary-renderer.md`

Related references:
- [templates-and-vocabulary.md](templates-and-vocabulary.md) - the templates and their sections
- [post-meeting-hook.md](../filing/post-meeting-hook.md) - the hook that starts the renderer after each meeting
