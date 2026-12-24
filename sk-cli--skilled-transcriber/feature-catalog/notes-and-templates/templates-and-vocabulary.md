---
title: "Templates and vocabulary"
description: "The meeting templates and the custom vocabulary that shape what Skilled Transcriber writes, kept with a snapshot for restoring after a reset."
trigger_phrases:
  - "templates and vocabulary"
  - "meeting template"
  - "custom words"
  - "Skilled Transcriber keeps writing the wrong name"
version: 1.0.0.0
---

# Templates and vocabulary

## 1. OVERVIEW

The meeting templates and the custom vocabulary that shape what Skilled Transcriber writes, kept with a snapshot for restoring after a reset.

The templates decide the sections of every new summary. The vocabulary corrects names and product terms that Skilled Transcriber mishears in transcripts.

---

## 2. HOW IT WORKS

### Templates

`config.json` holds two custom templates. Meeting is the default and uses the canonical layout described in [summary-renderer.md](summary-renderer.md): Meeting Summary, In Short, Action Items, Discussion Points, Decisions Made, Notable Quotes and Meeting Feedback. Daily serves the stand-ups with Meeting Summary, In Short, Action Items, Progress Updates, Blockers and Decisions Made. Both use `***` section dividers. `references/templates-and-vocabulary.md` lists their ids and sections. `status.sh` fails when either is missing and prints which template is the default.

### Vocabulary

Skilled Transcriber applies `custom_words` after transcription: an exact match first, then Jaro-Winkler similarity at each entry's threshold. An entry with a replacement turns a mishearing into the right word, such as a misheard name into its correct spelling. Names use a strict threshold so they do not swallow ordinary words. A new entry is added only for a mishearing seen in real transcripts. The app applies custom words to dictation, CLI transcription and meeting transcripts, including re-transcribed and imported ones. A transcript written before a word was added keeps the old spelling, so that meeting gets the word through a reading copy or a summary review.

### Changing Either

A template or vocabulary change edits `config.json`, so it waits until Skilled Transcriber is closed and the file is backed up. The session then updates `assets/config-snapshot/`, which holds the template, custom-words and meeting-recording snapshots without any key. The template snapshot restores the live template names and prompts; the custom-words snapshot holds 15 generic examples to replace with your own words.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `references/templates-and-vocabulary.md` | Shared | Template ids, sections and the vocabulary rules |
| `assets/config-snapshot/meeting-templates.json` | Shared | The two meeting templates |
| `sk-cli--skilled-transcriber/scripts/render_summary.py` | Script | Canonical renderer for Meeting summaries |
| `assets/config-snapshot/custom-words.json` | Shared | The custom vocabulary |
| `assets/config-snapshot/meeting-recording.json` | Shared | The meeting-recording defaults |
| `sk-cli--skilled-transcriber/scripts/status.sh` | Script | Checks the templates are present and reports the default and the vocabulary |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `manual-testing-playbook/notes-and-templates/vocabulary-fix.md` | Manual playbook | Handles a mishearing that is already covered without adding a duplicate |

---

## 4. SOURCE METADATA

- Group: Notes and templates
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `notes-and-templates/templates-and-vocabulary.md`

Related references:
- [notes-editing.md](notes-editing.md) - how the notes those templates produce are changed
