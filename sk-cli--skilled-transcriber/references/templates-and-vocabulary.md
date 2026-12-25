---
title: "Skilled Transcriber Notes, Templates and Vocabulary"
description: "How to rewrite a meeting's notes, the two meeting templates and how to restore or change them, and the custom vocabulary with its matching rules."
trigger_phrases:
  - "rewrite meeting notes"
  - "meeting template"
  - "Skilled Transcriber custom words"
  - "add a word to Skilled Transcriber dictionary"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Notes, Templates and Vocabulary

Notes are written per meeting through the CLI. Templates and custom words live in `config.json`.

---

## 1. OVERVIEW

### Purpose

Changes notes, templates and vocabulary without breaking the app's view of them or exposing the keys in `config.json`.

### When to Use

"Rewrite the notes of X", "tick off that action item", "change the meeting template", "Skilled Transcriber keeps writing a custom word wrong", or after a reset that lost the templates.

---

## 2. NOTES

- `transcriber-cli meetings update-notes ID --file notes.md` replaces the whole summary (`formatted_notes`). Start from `formattedNotes` in `transcriber-cli meetings get ID` and change only what was asked.
- The operator's written notes (`manual_notes`) have no CLI path; change them per `data-model.md` with Skilled Transcriber closed, or leave them to the operator.
- Keep the sections and their order from the template the meeting uses. Never put the transcript in the notes. Never edit `raw_transcript` directly. Only approved app re-transcription or guarded `transcriber-cli meetings repair-transcript` may replace it. CLI repair needs the operator's yes, a dry run before apply, the sidecar backup and the compare-and-swap guard. It leaves the summary and recording untouched. App re-transcription replaces the transcript and regenerates the summary while keeping written notes.
- Skilled Transcriber can also regenerate the summary in the app (pick a template, then summarize). That replaces the whole summary; the operator does it, or asks for it. Written notes are kept.

### Canonical Meeting Layout

`sk-cli--skilled-transcriber/scripts/render_summary.py` renders a meeting's summary into the canonical Meeting or Daily layout deterministically, using `***` section dividers. It reads `transcriber-cli meetings get ID` and, when the fork's `speakers` command is present, maps speaker labels to names from `transcriber-cli speakers show ID`. It saves the previous notes as `notes-backup-ID-YYYY-MM-DD.md` before calling `update-notes`, reads the notes back, and confirms the transcript is unchanged.

- `ID --scope document` (the default) prints the reference document: the date title, meeting title, Date/Duration/Words/Template header and dividers around the canonical body.
- `ID --scope body` prints the canonical notes body. `ID --write` writes that body to `formatted_notes`. `--all --write` processes every live meeting with a summary heading. `--exclude ID` (repeatable) skips an excluded meeting.
- The Meeting order is Meeting Summary, In Short, Action Items (grouped by owner), Discussion Points (each bold topic becomes a `#### **Topic**` subheading), Decisions Made, Notable Quotes (grouped by speaker) and Meeting Feedback (Sentiment & Tone, Did well, Could improve). Daily keeps Meeting Summary, In Short, Action Items, Progress Updates, Blockers and Decisions Made. Missing sections are omitted with a warning; plain Discussion Points bullets are kept rather than inventing topics.
- No text is dropped. The operator's written notes stay last and word for word, a section of the other template is laid out too, and a section neither template knows follows at the end. A failed summary, and notes of another template with sections of its own, are left as they are. Every line of a code block or a toggle stays. A list section with a table, a toggle, a callout, an image or a quote in it keeps its own lines, so none of them turns into a task. Otherwise each numbered or plain line under Action Items becomes a task with its own owner and state.
- `--mentions FILE` accepts a JSON name-to-header map for ClickUp mention lines; plain names are the default.
- The post-meeting hook starts `render_summary.py --wait-for ID` in the background. It currently waits for completed status, structured notes and stable transcript and notes hashes for 30 seconds. An automatic full pass can still write after that signal, so quiet notes do not prove final settlement.

---

## 3. TEMPLATES

| Template | Id | Sections |
|---|---|---|
| **Meeting** (default) | `7B1E6A52-3C4D-4E8F-9A10-BA57E2000001` | Meeting Summary, In Short, Action Items, Discussion Points, Decisions Made, Notable Quotes, Meeting Feedback (Sentiment & Tone, Did well, Could improve) |
| **Daily** | `7B1E6A52-3C4D-4E8F-9A10-BA57E2000002` | Meeting Summary, In Short, Action Items, Progress Updates, Blockers, Decisions Made |

Both were shaped on the sections the operator used in Biscotti. Skilled Transcriber shows them as "Custom" in `transcriber-cli skills list`. The snapshot in [`../assets/config-snapshot/meeting-templates.json`](../assets/config-snapshot/meeting-templates.json) holds the exact prompts and output skeletons. On 2026-12-15 the Meeting prompt moved to this layout: In Short, Action Items, Discussion Points, Decisions Made, Notable Quotes and Meeting Feedback, with Sentiment & Tone inside Meeting Feedback; both prompts use `***` section dividers, and Daily gained In Short and the new section order.

### Structured templates and placeholders

The app's Templates page edits the same `custom_meeting_templates` entries. On that page the prompt is labelled Instructions and the skeleton Output layout, while the stored keys keep their names. The layout is edited there as a formatted document that shows each placeholder as a named chip, or as its stored text, and the stored string does not change by being opened. Each custom template may carry an optional `skeleton` string next to its `prompt`: a markdown output skeleton the summarisation request asks the model to fill. A template without a `skeleton` (or one whose value is nil or blank) is prompt-only and sends byte-identical instructions to before. The five built-in app starters carry skeletons matching their headings; Auto stays prompt-only. The skill's Meeting and Daily entries carry skeletons whose headings are the renderer's section names, so a structured template's output still renders through `sk-cli--skilled-transcriber/scripts/render_summary.py` (`SECTION_ORDER` and `SECTION_ALIASES`).

The Templates page keeps its edits as a draft. The draft is written on every way out of the page, including quitting the app, and the stored template is checked when the draft is restored and again on Save. A damaged draft file is moved aside to a dated `templates-unsaved-draft-<date>-<uuid>.json` copy and kept, and a failed write is reported while the text stays in memory. A kept draft whose stored template changed or was removed opens as a new unsaved template with a free name and a banner that says so.

Placeholder syntax in a skeleton is `{{name}}` with no whitespace and a lowercase name matching `[a-z][a-z0-9_]*`. Escapes are scanned left to right before placeholders: `{{{{` renders as a literal `{{`, `}}}}` renders as a literal `}}`, and lone braces are literal. To print a literal `{{title}}`, write `{{{{title}}}}`. Placeholders are recognised only in the skeleton; the prompt stays verbatim. Malformed input (an unclosed `{{`, an empty `{{}}`, whitespace inside the braces, uppercase or symbols in the name) is a validation error, and a skeleton is limited to 16 KB.

| Placeholder | Filled by | Meaning |
|---|---|---|
| `{{title}}` | App | Meeting title; "Untitled meeting" only in a preview fixture without one |
| `{{date}}` | App | Meeting start date; "Date not recorded" when missing |
| `{{attendees}}` | App | Sanitised participant names, comma separated; "None noted." when empty |
| `{{summary}}` | Model | Concise 2 to 3 sentence overview |
| `{{action_items}}` | Model | Markdown task list lines starting `- [ ]` |
| `{{decisions}}` | Model | Markdown bullet lines of decisions reached |

App placeholders are substituted before the request is sent. Model placeholders stay visible in the skeleton block with a short legend telling the model what to write and that empty sections read "None noted.".

### Export and import format (v2)

Template export writes a versioned JSON object:

```json
{
  "format": "transcriber-templates",
  "version": 2,
  "templates": [
    {
      "name": "Fixture Follow-up",
      "icon": "square.and.pencil",
      "description": "For a follow-up call",
      "prompt": "Use a concise, factual tone.",
      "skeleton": "# {{title}}\n\nDate: {{date}}\nAttendees: {{attendees}}\n\n## Summary\n{{summary}}\n"
    }
  ]
}
```

The `skeleton` and `description` keys are omitted when nil. Import accepts this v2 object, the legacy bare array of `{name, prompt, icon}` entries, and the app config shape `{ "custom_meeting_templates": [...] }`. A file with a version above 2 is refused with a newer-version message. Import merges by trimmed lowercased name, preserves existing ids and names, and updates an entry when its prompt, skeleton, icon or description differs. An entry without an `icon` or a `description` keeps the one the template already has; an entry whose skeleton fails placeholder validation is skipped and counted.

To change or restore them, with Skilled Transcriber closed:
1. Copy `config.json` to `config-backup-<date>.json`.
2. Replace the matching entries of `custom_meeting_templates` (keyed by `id`) and, when needed, `default_meeting_template_id`. Leave every other key untouched.
3. Write to a temporary file, parse it back, then move it over `config.json` and keep mode `600`.
4. Relaunch and confirm both names in `transcriber-cli skills list`; update the snapshot.

---

## 4. VOCABULARY

Skilled Transcriber applies `custom_words` to dictation, to meeting transcripts and to `transcriber-cli transcribe --dictionary`: an exact match first, then Jaro-Winkler similarity at the entry's `matching_threshold` (0.70 to 0.95). Each entry is `{id, word, replacement?, matching_threshold}`.

**A stored transcript keeps its old spelling.** The words reach the live lines, the finished transcript of a new meeting, an imported file and a re-transcription. A meeting recorded before a word was added gets the vocabulary through a re-transcription in the app, or through a reading copy and a summary review ([`improving-meetings.md`](./improving-meetings.md) §4 and §6).

| Rule | Why |
|---|---|
| Use 0.95 for names and short words | At looser thresholds a short first name could swallow ordinary words |
| Add a replacement only for a mishearing seen in real transcripts | A misheard name appeared 80 times. A misheard colleague name waited for the operator's word before its entry (2026-12-01) |
| Phrases are fine | `Contoson Managed` → `Contoso Managed`, `Contos Deals` → `Contoso Deals` |

The snapshot in [`../assets/config-snapshot/custom-words.json`](../assets/config-snapshot/custom-words.json) holds 15 example entries. Replace them with your own words. Add one the same way as a template change, with a new UUID, then update the snapshot. An entry changes future dictation, meetings and CLI output. It never rewrites a stored transcript. An entry may carry `added_at`, an ISO 8601 UTC time such as `2026-12-05T16:00:00Z`, and `tags`, a list of labels, and Skilled Transcriber's Dictionary screen sets both.

With the app's `transcriber-cli dictionary` commands, an agent checks a word with `transcriber-cli dictionary list --query T` and tries it on a text or a meeting with `transcriber-cli dictionary apply`, which saves nothing. It changes words only through the rule of [`cli-capabilities.md`](./cli-capabilities.md) §6: `--dry-run` first, then the write on the operator's yes for that change.

---

## 5. VOCABULARY REVIEW

Run it weekly or when a name keeps coming out wrong.

1. Count the misses: `python3 -I sk-cli--skilled-transcriber/scripts/vocabulary.py scan --from MON --to DAY`. It reads the database read-only and lists every entry whose misheard form still appears, per meeting, in transcripts and summaries. Add `--term SPELLING` for each suspected new mishearing, such as a name from the summaries' hedges or the people list.
2. Sort each hit:
   - **Covered entry, still in meetings**: expected, because the transcript was written before the entry was added. Fix the summaries that matter through [`improving-meetings.md`](./improving-meetings.md) §6; add nothing.
   - **New mishearing seen in two or more meetings**: propose an entry with a replacement, 0.95 for names and short words.
   - **A spelling that may be a real person**: ask the operator before any entry, as was done for a misheard colleague name on 2026-12-01.
3. Show the operator the proposed entries with their counts. On a yes, add them per §4 with Skilled Transcriber closed, update `assets/config-snapshot/custom-words.json`, and record the change.

`scan` and `export` never write `config.json`; the export holds `word`, `replacement` and `matching_threshold` only.

