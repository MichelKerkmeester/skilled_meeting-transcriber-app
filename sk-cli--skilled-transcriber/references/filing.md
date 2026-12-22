---
title: "Skilled Transcriber Filing Rules"
description: "Which folder each kind of meeting belongs in, the operator's standing rules, and the procedure for moving meetings safely."
trigger_phrases:
  - "file my meetings"
  - "move meetings to folder"
  - "Skilled Transcriber folder rules"
importance_tier: important
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Filing Rules

The operator's folder tree and the rules that decide where a meeting goes.

---

## 1. OVERVIEW

### Purpose

Keeps filing consistent with what the operator already decided, and moves meetings without losing a change.

### When to Use

"File my new meetings", "move all meetings with X to Y", or any request about folders. Read the live tree first with `bash sk-cli--skilled-transcriber/scripts/status.sh`: the operator renames folders in the app.

---

## 2. STANDING RULES

Apply them in this order; the first that matches wins. The rules name the operator's own folders, meeting titles and colleagues, so they live on this machine, never in the repository: the `filing_rules` list in the git-ignored `local-settings.json` at the system root. [`local-settings.example.json`](../local-settings.example.json) shows the shape with invented folders and titles, and the table below uses those same invented names.

| # | Rule | Folder |
|---|---|---|
| 1 | Anything about partnerships (title or topic) | `Partnerships` |
| 2 | **The strategy person took part**, unless rule 1 matched | `Roadmap Planning` |
| 3 | Title starts `Daily - Platform team`, or `Retro - Platform team` | `Dailies / D. Platform` |
| 4 | Title starts `Daily - Mobile team`, or `Retro - Mobile team` | `Dailies / D. Mobile` |
| 5 | Title starts `Daily - Growth` | `Dailies / D. Growth` |
| 6 | Any other daily stand-up, such as `Research daily` | `Dailies / D. Research` |
| 7 | `Roadmap sync`, `Priorities weekly`, `Weekly review - Engineering`, product data and metrics sessions | `Roadmap Planning` |
| 8 | `Brand + Design - Review`, design system, UI QC and brand work | `Design Review` |
| 9 | Company-wide sessions: `[Mandatory]`, monthly wrap-ups and snapshots | the company folder |
| 10 | A project `Kick off` | `Project Starts` |
| 11 | Everything else: 1:1s, ad-hoc syncs, one-off topics | `Random` |

### Settings Keys

All three keys sit in `local-settings.json`. With the file absent or unreadable the hook applies no rule and leaves every new meeting unfiled for "file my new meetings", which is always safe.

| Key | Holds | Override |
|---|---|---|
| `strategy_person` | The colleague rule 2 names. With it unset, rule 2 is off | `TRANSCRIBER_STRATEGY_PERSON` |
| `company_folder` | The folder rule 9 files into. With it unset, rule 9 is off | `TRANSCRIBER_COMPANY_FOLDER` |
| `filing_rules` | The ordered rules the hook applies | None |

Each entry in `filing_rules` is an object with a `rule` number, the leaf `folder` it files into, and one way to match:

- `title_starts`, `title_contains` or `title_contains_all`: a string or a list of strings, compared case and dash insensitive. `title_contains_all` needs every string present.
- `title_search` or `title_match`: a regular expression over the lower-case title, anywhere or from the start.
- `"strategy_person": true`: rule 2, the strategy person in the participant list.
- `"company_wide": true`: rule 9, a company-wide title, filed into `company_folder` unless the entry names its own `folder`.

A rule with several match keys matches when any one of them does. A malformed rule is skipped with a warning on stderr and the rest still apply. Rule 11 is never written down: the hook does not apply it.

"Took part" means the person is a participant (`collect_meetings.py --person NAME`), not only named in the title. A title that names someone who is not in the transcript is the operator's call: ask, and record the answer in [`history-and-open-items.md`](./history-and-open-items.md).

When a folder in this table no longer exists, stop and ask; never create or rename folders yourself.

---

## 3. PROCEDURE

1. `bash sk-cli--skilled-transcriber/scripts/status.sh` for the live tree and the unfiled count.
2. Pick the meetings: `python3 -I sk-cli--skilled-transcriber/scripts/collect_meetings.py --unfiled --format json`, or `--person`, `--folder`, `--from/--to`.
3. Decide each meeting's folder from §2 and show the operator the plan when it moves more than a few meetings or touches a rule-1 or rule-2 edge case.
4. Rehearse: `python3 -I sk-cli--skilled-transcriber/scripts/move_meetings.py --dry-run --to "Roadmap Planning" 12 34`.
5. Quit Skilled Transcriber, then run the same command without `--dry-run`. It refuses while Skilled Transcriber runs, backs up the database and prints old and new folder per meeting.
6. `open -a "Skilled Transcriber"`, then `transcriber-cli meetings list --folder-id ID` to read the result back.
7. Add a dated line to [`history-and-open-items.md`](./history-and-open-items.md). Record a new standing rule in `filing_rules` in `local-settings.json` when the operator states one and a title or participant decides it (§5).

Rollback: the script prints its backup path; quit Skilled Transcriber, copy it over `transcriber.db`, and delete `transcriber.db-wal` and `transcriber.db-shm` beside it.

---

## 4. STRUCTURE REVIEW

Checks whether the tree itself still fits the library. It proposes; the operator creates, renames and deletes folders in the app, and states any new rule.

1. Read the tree and counts: `bash sk-cli--skilled-transcriber/scripts/status.sh`.
2. Find recurring series and where they sit:
   ```bash
   sqlite3 -readonly "$HOME/Library/Application Support/Skilled Transcriber/transcriber.db" "select m.title, count(*) n, min(date(m.start_time)), max(date(m.start_time)), group_concat(distinct coalesce(f.name,'(none)')) from meetings m left join meeting_folders f on f.id=m.folder_id where m.deleted_at is null group by lower(m.title) having n>=3 order by n desc"
   ```
3. Look for these signals:

| Signal | Proposal |
|---|---|
| A series of three or more with no rule in §2 | A rule naming its folder, for the operator to state |
| A series split across folders, or partly `(none)` | Move the strays by §3 |
| An empty folder, or a parent that only holds subfolders | Delete or rename it in the app, the operator's call |
| `Random` holding a recurring title or a clear topic | A new rule or folder |
| A folder far larger than the rest | Subfolders, as the operator did for the dailies |
| A rule naming a folder that no longer exists | Stop and ask, per §2 |

4. Write the proposal as three short lists: folder changes for the operator in the app, rule changes for §2, and moves to run by §3 after the folders exist. Change nothing before the operator answers.

A typical first review finds the newest dailies still unfiled, which §3 files, an old daily folder left empty, and a parent folder holding only subfolders.

---

## 5. POST-MEETING HOOK

Skilled Transcriber runs `sk-cli--skilled-transcriber/scripts/file_new_meeting.py` after each recorded or imported meeting. It sends the meeting id as JSON on stdin and logs a failure with its stderr to `meeting-hook.log` in its support folder.

The hook files a meeting only when it sits in no folder, using the rules in §2 in their order:

- Each rule in `filing_rules` in its order: title rules by their match keys, rule 2 by the strategy person in the participant list, rule 9 by a company-wide title.
- A title that names the strategy person when they are not a participant stays unfiled: the ask case above.
- Rule 11 is not applied. A one-off topic often belongs in a topic folder such as `Roadmap Planning` or `Design Review`, which only reading the meeting decides, so it stays unfiled for "file my new meetings".
- It finds a folder by its own name, such as `D. Growth`, so renaming a parent folder changes nothing. A missing folder stops it with a logged error and leaves the meeting unfiled.

Every decision is a line in `meeting-hook-filing.jsonl` beside the database: the id, title, rule, folder and outcome (`filed`, `already-filed`, `ask-operator`, `unmatched`). Skilled Transcriber writes a folder only through a one-column update, so the hook can write while the app runs. Replayed over a real library, it agreed with every meeting it would file and left the rest for a reading.

To check it, read the last lines of both logs. To roll a meeting back, move it with `move_meetings.py` or in the app: before the hook it had no folder. To turn it off, untick the post-meeting hook in Skilled Transcriber's settings and record the change.

### Notes Export Tree

Skilled Transcriber writes each new meeting's notes flat into `meeting-notes/`. The tree under it mirrors the folders in Skilled Transcriber: `meeting-notes/Dailies/D. Growth/2026-12-02-daily-growth-notes.md`, with unfiled meetings at the top level.

- After filing, the hook starts `sk-cli--skilled-transcriber/scripts/export_notes.py --wait-for ID` in the background, so Skilled Transcriber is never held. It waits up to five minutes for the meeting's export, then moves every export whose header names one meeting into that meeting's folder. Its output goes to `meeting-hook-export.log` beside the database.
- An export is matched to its meeting by the title and the date line of its header. A file no meeting matches, or several do, stays where it is and is reported.
- Re-transcribing or editing notes does not re-export. After a notes edit, or when you move meetings between folders, run `python3 -I sk-cli--skilled-transcriber/scripts/export_notes.py --all`: it rewrites every export in Skilled Transcriber's format and moves or removes older copies. `--sweep` only moves files, and `--dry-run` reports without writing.
- A second meeting with the same file name on the same day gets `-2` before `-notes`.

The format matches Skilled Transcriber's own export byte for byte: the title, date, duration, word count and template, the notes, and Skilled Transcriber's footer kept in `assets/export-footer.txt`.
