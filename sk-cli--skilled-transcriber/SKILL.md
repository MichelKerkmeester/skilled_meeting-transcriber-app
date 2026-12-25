---
name: sk-cli-skilled-transcriber
description: "Run Skilled Transcriber's meeting library: file meetings, write daily and weekly recaps, roll up action items, edit notes safely."
allowed-tools: [Read, Write, Edit, Bash, Glob, Grep]
version: 0.1.17.0
---

<!-- Keywords: Skilled Transcriber, meetings, meeting notes, transcript, recap, daily recap, weekly recap, action items, to-dos, decisions, file meetings, move meetings, folders, product strategy, daily, strategy person, meeting template, daily template, custom words, vocabulary, dictionary, transcriber-cli, re-transcribe, resummarize, re-summarize, regenerate summaries, batch resummarize, updated templates, recordings, biscotti import, transcription model, speaker names, improve transcript, reading copy, folder structure, export notes, meeting-notes, export tree -->

# Skilled Transcriber Meetings Operator

Runs the operator's Skilled Transcriber meeting library on this Mac: more than 200 meetings with notes, transcripts and audio, filed in the operator's folders. A session reads the library through Skilled Transcriber's bundled CLI. It writes recaps from it and files meetings by the operator's rules. It uses the guarded write paths. Writes wait for a closed app and a dated backup except for the documented open-app paths.

The upstream `transcriber-agent` skill covers reading meetings and replacing notes. This skill adds what it lacks: the operator's folders and filing rules, recaps without screen capture, action-item roll-ups, the meeting templates and vocabulary, workflows for improving a meeting after it is recorded, and the history of the setup.

---

## 1. WHEN TO USE

### Activation Triggers

Use this skill when the request:
- asks for a daily or weekly recap, open action items, or what was decided in or across meetings,
- asks to file, move or regroup meetings, or states a filing rule ("put all X meetings in Y"),
- asks to create, rename, move, reorder or delete a folder through `transcriber-cli folders`. Create, rename, move or delete a folder only through transcriber-cli folders and only when the operator asks for it. A delete also needs a yes after the list of what will move.
- asks to rewrite or tick off something in a meeting's notes,
- asks about the meeting templates, the custom vocabulary or a word Skilled Transcriber keeps getting wrong,
- asks to improve a meeting's transcript reading, speaker names or summary, or which transcription model works best,
- asks to re-summarize or regenerate many/all meeting summaries after template changes,
- asks what `transcriber-cli` can do, or to review the vocabulary or the folder structure as a whole,
- asks for the status of Skilled Transcriber, its recordings, or the to-do list of the setup.

Representative phrases: "daily recap", "weekly recap", "what's open for me", "file my new meetings", "move all meetings with the strategy person to the planning folder", "Skilled Transcriber keeps writing a custom word wrong", "label the speakers in today's meeting", "which transcription model is best", "review my folder structure", "re-summarize all meetings with the updated templates".

### When NOT to Use

- Recording, joining or stopping a meeting live: the operator does that in the app.
- Folder work without an operator request, or a delete before the list and its yes. Create, rename, move or delete a folder only through transcriber-cli folders and only when the operator asks for it. A delete also needs a yes after the list of what will move.

---

## 2. SMART ROUTING

[`references/system-map.md`](./references/system-map.md) loads first in every session as the base model. The request's topic then adds one or two references: filing with the structure review, recaps and action items, notes with templates and the vocabulary review, improving one meeting, batch re-summarization after template changes, the CLI capabilities, the data model for other database writes, or the history and open items. App questions about the fork, Keychain credentials, Chat architecture, history skills, screen recording, MedASR, Phonon, cleanup models or typography load [`references/app/README.md`](./references/app/README.md).

When the folder `sk-local--skilled-transcriber/` exists beside this one, read its `SKILL.md` after this file for the operator's own names and folders. Without it, continue as normal.

A request that is not about the Skilled Transcriber library matches nothing here. Say so instead of loading a near-miss reference.

The machine router, its intent signals and resource map live in [`ROUTER.md`](./ROUTER.md), which calls `discover_markdown_resources()` and `_guard_in_skill()` and returns `UNKNOWN_FALLBACK` on no match. Read it before loading a skill-local resource.

---

## 3. HOW IT WORKS

### Workflow

1. **Orient.** Read `references/system-map.md`, then the routed reference. Before a change, read `references/history-and-open-items.md`.
2. **Check.** Run `bash sk-cli--skilled-transcriber/scripts/status.sh` (read-only, under a second). It prints the live folder tree, the counts and whether the templates and privacy settings are as expected.
3. **Read.** Use `sk-cli--skilled-transcriber/scripts/collect_meetings.py` for ranges, people, folders and open action items, and `transcriber-cli meetings get ID` for one full meeting. Any other CLI command or option comes from `references/cli-capabilities.md`, checked against `transcriber-cli spec`.
4. **Act with a rollback.** The summary notes (`formatted_notes`) change through `transcriber-cli meetings update-notes`; batch template-driven regeneration goes through `sk-cli--skilled-transcriber/scripts/resummarize_meetings.py` per `references/batch-resummarize.md`. The operator's written notes (`manual_notes`) have no CLI path and change per `references/data-model.md`. Folder and meeting-folder writes go through `transcriber-cli folders`, with dry runs, private backups and a confirmed delete. Create, rename, move or delete a folder only through transcriber-cli folders and only when the operator asks for it. A delete also needs a yes after the list of what will move. The legacy `sk-cli--skilled-transcriber/scripts/move_meetings.py` remains a closed-app path with its own backup. Settings and other database fields change with Skilled Transcriber closed, after a backup, per the routed reference. To restore, quit Skilled Transcriber, copy the dated backup (`transcriber-backup-<date>-before-<reason>.db`, or the path the write prints) over `transcriber.db` and delete `transcriber.db-wal` and `transcriber.db-shm` beside it.
5. **Verify.** Relaunch Skilled Transcriber when it was closed, read the change back through `transcriber-cli`, and rerun `sk-cli--skilled-transcriber/scripts/status.sh`.
6. **Record.** Append a dated line to `references/history-and-open-items.md`, and record any new standing rule in the routed reference.
7. **Report** in plain words: the outcome, what changed and how it was checked, and the one thing that is the operator's to do.

### Output Contract

A recap is decision-first and short, with owners and the meeting each point came from. A change report starts with the outcome, then what changed and how it was proven. Every command the operator must type is one line.

### Verification

`bash sk-cli--skilled-transcriber/scripts/status.sh` exits 0 and prints no `FAIL` line. After a change to the skill itself, run the scenarios in [`manual-testing-playbook/manual-testing-playbook.md`](./manual-testing-playbook/manual-testing-playbook.md). Each feature they check is described in [`feature-catalog/feature-catalog.md`](./feature-catalog/feature-catalog.md).

---

## 4. RULES

### ✅ ALWAYS

- Treat the live library as the source of truth. Read the folder tree before filing; the operator renames folders.
- Apply the standing rules in `references/filing.md` in their order. Ask when a meeting sits on a rule's edge.
- Folders and speakers may be written while the app is open with their command backups. `transcriber-cli meetings update-notes` may also run while the app is open after the original `formattedNotes` is saved and the operator has approved the edit. Every other write still waits for a closed app and a dated backup. Create, rename, move or delete a folder only through transcriber-cli folders and only when the operator asks for it. A delete also needs a yes after the list of what will move.
- Build recaps only from notes and transcripts. Say when a meeting has no notes.
- Name a speaker only where the transcript ties the line to that person (`references/improving-meetings.md` §5), and save the summary before every `update-notes`.
- Pass the exported dictionary from `sk-cli--skilled-transcriber/scripts/vocabulary.py export` to `transcribe --dictionary`, never `config.json`.
- Meeting data and recordings are stored on this Mac, but content can leave through a configured remote summary backend or approved hosted Mistral transcription/check. The approved remote summary backends are `chatgpt`, `openai`, `anthropic`, `claude_code` and a remote `custom_llm`. Local summary backends such as `gemma_mlx`, `ollama`, `lmstudio` and a local `custom_llm` keep the summary call on this Mac. `transcribe --summarize` waits for the operator's yes. Model and catalog downloads are inbound fetches, not outbound meeting-content exceptions.
- Before `transcribe FILE --model voxtral-small-3.1`, with or without `--send-audio-to-mistral`, or `mistral-check FILE... [--realtime]`, get the operator's yes for that audio file. Stored consent and the flag are not the operator's yes. Privacy mode hard-refuses every hosted send, with or without the flag.

### ❌ NEVER

- Never print `config.json` or any API key in it. Read named keys only.
- Never edit `raw_transcript` directly. Only approved app re-transcription or guarded `transcriber-cli meetings repair-transcript` may replace it. The CLI path requires the operator's yes, `--dry-run` before `--apply`, the sidecar backup and the compare-and-swap guard. Recording mode requires a saved two-channel recording and handles a resumed meeting one session at a time. CLI repair leaves the summary and recording untouched. App re-transcription replaces the transcript and regenerates the summary while keeping written notes. Never delete a meeting or a recording.
- Create, rename, move or delete a folder only through transcriber-cli folders and only when the operator asks for it. A delete also needs a yes after the list of what will move.
- Never turn on iCloud sync without the operator's yes, and never point the post-meeting hook at anything but `sk-cli--skilled-transcriber/scripts/file_new_meeting.py`.
- Never re-transcribe or re-summarize a meeting unasked: re-transcribing replaces the transcript and regenerates the summary (written notes are kept), and re-summarizing replaces the summary.
- Never run `transcribe --save-meeting` or `--summarize`, or `model-terms --accept`, without the operator's yes.

### ⚠️ ESCALATE IF

- A folder a rule names no longer exists, or a meeting matches two rules.
- `move_meetings.py` reports a schema change, or a read-back does not match.
- `status.sh` shows missing recordings or a failed `quick_check`.
- The same symptom survives three fixes.

---

## 5. SUCCESS CRITERIA

The task is complete when:
- the requested outcome is visible through `transcriber-cli` or the app,
- `sk-cli--skilled-transcriber/scripts/status.sh` passes after any change,
- the history file and any changed rule match the new state,
- the reply names any open item that is the operator's.

---

## 6. INTEGRATION POINTS

### Inputs

- Skilled Transcriber 0.1.1.0 and its bundled `transcriber-cli`, the library under `~/Library/Application Support/Skilled Transcriber/`, and `python3` and `sqlite3` from macOS.

### Outputs

- Recaps in the chat, notes written back to Skilled Transcriber, folder and meeting-folder management through `transcriber-cli folders` with backups, notes exports under `meeting-notes/` in Skilled Transcriber's folder tree, and dated lines in `references/history-and-open-items.md`.

### Related Workflows

- [`commands/`](../commands/README.md) holds the `/transcriber` slash commands. Each one hands over to a procedure of this skill or the setup skill, so a change to a procedure needs no change there.
- [`sk-setup--skilled-transcriber`](../sk-setup--skilled-transcriber/SKILL.md) builds and checks an operator's own local skill.
- The upstream `transcriber-agent` skill defines the CLI contract this skill builds on.
- `system-spec-kit` (in the Skilled repository) owns the spec packets under `specs/system/`.
- The operator's guide is [`references/user-guide.md`](./references/user-guide.md). Keep it in step when a procedure the operator follows changes.
- The product story, screenshots and install steps are in the [root README](../README.md).

---

## 7. REFERENCES AND RELATED RESOURCES

### Core References

- [`references/system-map.md`](./references/system-map.md): the app, its data, the CLI and how each part is changed.
- [`references/filing.md`](./references/filing.md): folder rules, the move procedure and the structure review.
- [`references/recaps-and-actions.md`](./references/recaps-and-actions.md): daily and weekly recaps, action items, questions across meetings.
- [`references/templates-and-vocabulary.md`](./references/templates-and-vocabulary.md): notes, the meeting templates, custom words and the vocabulary review.
- [`references/data-model.md`](./references/data-model.md): tables, triggers and the write procedure.
- [`references/history-and-open-items.md`](./references/history-and-open-items.md): timeline, open items, settled decisions.
- [`references/cli-capabilities.md`](./references/cli-capabilities.md): every `transcriber-cli` command, model and dictionary format, with this setup's verdict for each.
- [`references/improving-meetings.md`](./references/improving-meetings.md): checking a meeting, reading copies, model comparison, speaker names and summary review.
- [`references/batch-resummarize.md`](./references/batch-resummarize.md): regenerating many summaries from updated Meeting/Daily templates with backups, validation, metadata updates, canonical rendering and re-export.
- [`references/app/README.md`](./references/app/README.md): index of the app references for credentials, cleanup models, Chat architecture, history skills, screen recording, MedASR, Phonon and typography.

### Templates and Assets

- `assets/config-snapshot/`: the meeting templates (`meeting-templates.json`), the custom vocabulary (`custom-words.json`) and the meeting recording settings (`meeting-recording.json`), each with its own `snapshot_date`, for restoring after a reset. The folder `README.md` lists all three.
- `sk-cli--skilled-transcriber/scripts/status.sh`: the read-only status check.
- `sk-cli--skilled-transcriber/scripts/collect_meetings.py`: the read-only meeting digest for recaps and filing.
- `sk-cli--skilled-transcriber/scripts/render_summary.py`: the canonical Meeting/Daily summary renderer; `--write` updates notes after a backup, and the hook starts `--wait-for ID` after each meeting.
- `sk-cli--skilled-transcriber/scripts/resummarize_meetings.py`: target discovery, batch generation, validation, guarded notes apply and template metadata update for re-summarizing meetings.
- `sk-cli--skilled-transcriber/scripts/move_meetings.py`: the guarded folder move.
- `sk-cli--skilled-transcriber/scripts/file_new_meeting.py`: the post-meeting hook that files a new meeting by the standing rules, then starts the export move and summary renderer waiter.
- `sk-cli--skilled-transcriber/scripts/export_notes.py`: the notes export into a `meeting-notes/` tree that mirrors Skilled Transcriber's folders; `--all` rewrites every export after notes edits or moves.
- `assets/export-footer.txt`: Skilled Transcriber's export footer, kept so a rewritten export matches Skilled Transcriber's own byte for byte.
- `sk-cli--skilled-transcriber/scripts/vocabulary.py`: the key-free dictionary export and the read-only mishearing scan.

### Catalog and Playbook

- [`feature-catalog/feature-catalog.md`](./feature-catalog/feature-catalog.md): what the skill does today, one entry per feature with its source anchors.
- [`manual-testing-playbook/manual-testing-playbook.md`](./manual-testing-playbook/manual-testing-playbook.md): one or more scenarios per catalog feature, with results saved under `benchmark/reports/`.

### Loading Notes

- Load only the routed reference. `system-map.md` is the one that always loads.
- The catalog and the playbook are for reviewing and testing the skill. A request about meetings never loads them.
