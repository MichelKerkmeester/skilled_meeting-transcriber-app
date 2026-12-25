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

The renderer is deterministic: the same input gives the same bytes. It never invents missing sections or topics, it drops no text, and it is idempotent on its own output.

---

## 2. HOW IT WORKS

### Canonical Shape

The Meeting body has seven top-level sections in order: `## Meeting Summary`, `### In Short`, `### Action Items`, `### Discussion Points`, `### Decisions Made`, `### Notable Quotes` and `### Meeting Feedback`. Daily uses `## Meeting Summary`, `### In Short`, `### Action Items`, `### Progress Updates`, `### Blockers` and `### Decisions Made`. Every heading is followed directly by `***` and then its content. A blank line separates one section from the next. Action items are grouped under bold owner headers, each quote under a bold speaker header, and each discussion topic under `#### **Topic**`. Meeting Feedback puts `**Sentiment & Tone**` first, then `**Did well**` and `**Could improve**`.

The document form adds `# YYYY - D Month`, `#### <meeting title>`, `**Date:**`, `**Duration:**`, `**Words:**` and `**Template:**`. `Words` is the source notes' whitespace word count, matching the reference document.

### Commands

- `render_summary.py ID [--scope document|body] [--output PATH]` prints or writes the rendered markdown.
- `render_summary.py ID --write [--dry-run]` saves the previous notes as `notes-backup-ID-YYYY-MM-DD.md`, calls `transcriber-cli meetings update-notes`, reads the meeting back, and checks that `rawTranscript` is unchanged. If that backup exists with different bytes, `backup_path_for` tries `notes-backup-ID-YYYY-MM-DD-2.md`, `notes-backup-ID-YYYY-MM-DD-3.md` and higher numbered equivalents. An identical original reuses the first matching existing backup, and `write_notes` reports the actual backup name.
- `render_summary.py --all [--write] [--dry-run] [--exclude ID ...]` processes every live meeting with summary headings and reports per-meeting counts and warnings; `--exclude` skips named meetings.
- `render_summary.py --wait-for ID` currently waits for `completed` status and `structured_notes`. It also waits for the transcript and notes hashes to stay stable for 30 seconds. The post-meeting hook starts it detached. An automatic full pass can still write after that signal, so the quiet period does not prove final settlement.
- `--input FILE`, `--speakers-json FILE` and `--mentions FILE` support offline testing, speaker-label mapping and ClickUp mention headers.

### What Is Never Dropped

- The notes the operator typed, which the app puts under `### Written notes` or `## Manual Notes`, stay last and word for word.
- A section of the other template is laid out too, so a Daily keeps its Discussion Points and a Meeting its Blockers.
- A section neither template knows follows at the end, and text above the first heading stays on top. Both print a warning.
- A table, a code block, a toggle, a callout, an image or other HTML from the notes editor makes its list section keep its own lines, and so does a quote outside Notable Quotes. None of their lines becomes a task. A code block or toggle keeps every line and its inner indentation, also a `---` or a heading inside it. Numbered items keep their numbers and nested items their level.
- Each bullet, number, checkbox or plain line under Action Items is a task of its own, with its owner and its ticked state. A numbered task becomes a checkbox and gives up its number. A line after a blank line is not joined to the task above it.
- Only the exact header the document form writes is taken off the top. A heading with a date line of your own stays.
- Notes with a code fence or toggle that never ends are left as they are when moving a section would pull other text into it.
- "None noted." stays a plain line and never becomes an open task.
- A failed summary, a raw transcript, and notes of another template with sections of its own are left as they are.
- An edit made between the read and the write stops the write. The hook's waiter then starts its quiet period again.

### Existing Notes Mapping

The renderer accepts the old template sections too: `Key Discussion Points` becomes Discussion Points, `Notes for Slack` becomes In Short, `Sentiment & Tone` folds into Meeting Feedback, `**Owner:**` action items are grouped by owner, and `(Speaker)` quote suffixes become group headers. Speaker labels from `transcriber-cli speakers show ID` replace `Speaker N` and `Local speaker N` throughout.

Plain discussion bullets without bold topic headings stay as bullets under Discussion Points with a warning instead of invented subheadings. Missing sections are omitted with a warning. A meeting without summary headings is skipped by `--all`.

### Validation

`tests/test_render_summary.py` holds synthetic fixtures that check Meeting and Daily section order, owner and speaker grouping, mention headers, fallback discussion bullets, missing-section warnings and idempotence. They also walk through 1,500 mixes of headings and lines and check that no word is lost, count the open tasks before and after for each block of the notes editor, and run the guarded write against `tests/stand_in_cli.py`. The reference comparison was run locally against a document outside the repository; no meeting content or names are committed.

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
| `tests/test_render_summary.py` | Unit test | Synthetic format, mapping, nothing-lost, guarded write and idempotence checks |
| `tests/stand_in_cli.py` | Test helper | A small `transcriber-cli` on an invented library |
| `manual-testing-playbook/notes-and-templates/summary-format.md` | Manual playbook | NOTE-003 render and write check |

---

## 4. SOURCE METADATA

- Group: Notes and templates
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `notes-and-templates/summary-renderer.md`

Related references:
- [templates-and-vocabulary.md](templates-and-vocabulary.md) - the templates and their sections
- [post-meeting-hook.md](../filing/post-meeting-hook.md) - the hook that starts the renderer after each meeting
