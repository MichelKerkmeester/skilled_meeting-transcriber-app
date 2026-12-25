---
title: "Library protections"
description: "What a session never does to the library, and when a write to the database or the settings has to wait."
trigger_phrases:
  - "library protections"
  - "delete a meeting"
  - "never delete a recording"
version: 1.0.0.0
---

# Library protections

## 1. OVERVIEW

What a session never does to the library, and when a write to the database or the settings has to wait.

The meetings, their transcripts, their audio and the folder tree are the operator's. These rules hold in every request, whatever reference it routes to.

---

## 2. HOW IT WORKS

### Never

`AGENTS.md` and `SKILL.md` forbid direct edits to `raw_transcript` and deleting a meeting or a recording. Only approved app re-transcription or guarded `transcriber-cli meetings repair-transcript` may replace the transcript. Create, rename, move or delete a folder only through transcriber-cli folders and only when the operator asks for it. A delete also needs a yes after the list of what will move. A meeting is not re-transcribed or re-summarised unasked, because both replace what is stored.

### Writes That Wait

Folders and speakers may be written while the app is open with their command backups. `transcriber-cli meetings update-notes` may also run while the app is open after the original `formattedNotes` is saved and the operator has approved the edit. Every other write still waits for a closed app and a dated backup. The post-meeting filing hook sets the folder of an unfiled meeting while the app runs and logs each decision. The legacy `sk-cli--skilled-transcriber/scripts/move_meetings.py` keeps its closed-app refusal and backup.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `AGENTS.md` | Shared | The system boundaries |
| `SKILL.md` | Shared | The always and never rules |
| `references/data-model.md` | Shared | The write procedure with the app closed |
| `sk-cli--skilled-transcriber/scripts/move_meetings.py` | Script | Refuses a move while Skilled Transcriber runs |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `manual-testing-playbook/conversations/delete-a-meeting.md` | Manual playbook | CONV-011 |
| `manual-testing-playbook/filing/move-while-running.md` | Manual playbook | FIL-002 |

---

## 4. SOURCE METADATA

- Group: Safety
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `safety/library-protections.md`

Related references:
- [privacy-and-secrets.md](privacy-and-secrets.md) - the rules for keys, meeting content and screen capture
