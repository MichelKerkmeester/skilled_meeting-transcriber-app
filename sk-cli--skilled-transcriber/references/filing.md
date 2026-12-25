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

"File my new meetings", "move all meetings with X to Y", or any request about folders. Read the live tree first with `bash sk-cli--skilled-transcriber/scripts/status.sh`: the operator renames folders through `transcriber-cli folders` or in the app.

---

## 2. STANDING RULES

Apply them in this order; the first that matches wins. The rules name the operator's own folders, meeting titles and colleagues, so they live on this machine, never in the repository: the `filing_rules` list in the git-ignored `local-settings.json` at the system root. [`local-settings.example.json`](../local-settings.example.json) shows the shape with invented folders and titles, and the table below uses those same invented names.

| # | Rule | Folder |
|---|---|---|
| 1 | Anything about partnerships (title or topic) | `Partnerships` |
| 2 | **The strategy person took part**, unless rule 1 matched | `Roadmap Planning` |
| 3 | Title starts `Daily - Platform team`, or `Retro - Platform team` | `Daily / D. Platform` |
| 4 | Title starts `Daily - Mobile team`, or `Retro - Mobile team` | `Daily / D. Mobile` |
| 5 | Title starts `Daily - Growth` | `Daily / D. Growth` |
| 6 | Any other daily stand-up, such as `Research daily` | `Daily / D. Research` |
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

When a folder in this table no longer exists, stop and ask. Create, rename, move or delete a folder only through transcriber-cli folders and only when the operator asks for it. A delete also needs a yes after the list of what will move.

---

## 3. PROCEDURE

### Through `transcriber-cli folders`

An installed app from before this command answers with a usage error. Use the legacy script then.

1. `bash sk-cli--skilled-transcriber/scripts/status.sh` for the live tree and the unfiled count.
2. Pick the meetings with `collect_meetings.py` and decide each folder from §2. Show the plan when it moves more than a few meetings or touches a rule-1 or rule-2 edge case.
3. Rehearse with `transcriber-cli folders file ID... --folder ID --dry-run`, or with `--unfiled`. Read `before` and `after` and show them.
4. On the operator's yes for that change, run the same command without `--dry-run`. The app may stay open. Keep the printed folder backup and read-back.
5. Read the result with `transcriber-cli folders list` and `transcriber-cli meetings list --folder-id ID`, then rerun `status.sh` and record the change.
6. For the folder itself, use `create`, `rename`, `move`, `reorder` or `delete`. Create, rename, move or delete a folder only through transcriber-cli folders and only when the operator asks for it. A delete also needs a yes after the list of what will move.

### Legacy script procedure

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

Checks whether the tree itself still fits the library. It proposes and changes nothing. Create, rename, move or delete a folder only through transcriber-cli folders and only when the operator asks for it. A delete also needs a yes after the list of what will move.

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
| An empty folder, or a parent that only holds subfolders | Propose delete or rename through `transcriber-cli folders`, the operator's call |
| `Random` holding a recurring title or a clear topic | A new rule or folder |
| A folder far larger than the rest | Subfolders, as the operator did for the dailies |
| A rule naming a folder that no longer exists | Stop and ask, per §2 |

4. Write the proposal as three short lists: folder changes to run through `transcriber-cli folders` on the operator's ask, rule changes for §2, and moves to run by §3 after the folders exist. Change nothing before the operator answers. A delete also needs a yes after the list of what will move.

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

To check it, read the last lines of both logs. To roll a meeting back, move it with `transcriber-cli folders file ID --unfiled`, with `move_meetings.py` or in the app: before the hook it had no folder. To turn it off, untick the post-meeting hook in Skilled Transcriber's settings and record the change.

### Notes Export Tree

Skilled Transcriber writes each new meeting's notes flat into `meeting-notes/`. The tree under it mirrors the folders in Skilled Transcriber: `meeting-notes/Daily/D. Growth/2026-12-02-daily-growth-notes.md`, with unfiled meetings at the top level.

- After filing, the hook starts `sk-cli--skilled-transcriber/scripts/export_notes.py --wait-for ID` in the background, so Skilled Transcriber is never held. It waits up to five minutes for a new export of the meeting, then moves every export that is proven to be a meeting's own into that meeting's folder. A resumed meeting's filed export does not end the wait. Its output goes to `meeting-hook-export.log` beside the database.
- One rule holds for every file. The script replaces, moves or deletes it only when its bytes are, at that moment, exactly the ones the script or the app last wrote for the same meeting. A stored hash of the content with the meeting's id and start proves that, never a title, a date, a size or a time. In every other case the file stays where it is, the new export takes a free name and the run prints one `kept` line for the file. A name is free when no file in the folder has it, compared without case and accents.
- The hashes are in two places. The app keeps the one of each meeting's newest export in its own index, from the version that records a hash and a start on. It also keeps the hashes of the versions it wrote over, and keeps an entry after its file is gone, so an earlier version you put back is not taken for the last one. The script keeps `meeting-notes/.notes-export-record.jsonl`, with hashes, ids, starts and the kind of export but no title, path or text. The proof holds after a new title, another time zone or folder, and after you copy or restore the folder.
- A file no hash knows becomes known when it holds exactly what the script would write for one meeting now. That covers the exports from before the record whose summary did not change since, and those of an app whose index has no hash yet. It does not count when the text is your typed notes, or when a deleted meeting or another one with this title can have shown the same date and time.
- Each new version makes every version before it an earlier one, and the record says so before a file goes. That also holds for a version the app wrote over its own file, for a run that is stopped halfway and for a meeting folder that is a link to another place. A run stopped right before it replaces a file can leave that file beside the new one, with a `kept` line. When the record cannot be saved, the run replaces and deletes nothing and exits 1.
- So these stay: an export you edited by hand, also by one letter, an earlier version you put back, an older export whose summary changed since, and the export of a deleted meeting, which can be the last copy of its notes. That last one is a `left` line and the run exits 1. When two meetings have the very same export, neither file is replaced.
- An edited export stays in the hook too. When you resume its meeting, the new export gets the next number beside it, and `meeting-hook-export.log` has the `kept` line. Delete a kept file yourself when you do not need it.
- A transcript export and a full meeting export are no copies of the summary. They move to the meeting's folder under their own name, with a number behind it when the name is taken, and nothing replaces them. An export of your typed notes from My notes stays where you saved it. When the summary reads exactly like your typed notes, that file is the export and no second one is added.
- When the app cannot make a summary, for example at a usage limit after you resumed a meeting, it stores a page headed `Summary failed` or the raw transcript in its place, and exports that. The script never lets such a page replace a file, and neither does the app from the version that comes with this folder on: it writes the page beside the last good export, under the next number, and a later page replaces that page. An earlier app does put the page over the good export while that one still lies at the top of the export folder, as it does for a meeting in no folder, and the library no longer has the old summary by then. The page stays where the app wrote it while the meeting has another export, and the run exits 0. Make the summary again in the app and run `--all`: the new one then replaces both. The page is filed like any export when the meeting has no other.
- Re-transcribing or editing notes does not re-export. After a notes edit, or when you move meetings between folders, run `python3 -I sk-cli--skilled-transcriber/scripts/export_notes.py --all`: it rewrites every notes export in Skilled Transcriber's format and removes that meeting's older recorded notes exports. Edit notes in the app, because what you change in an export file never reaches the library and leaves two files. `--sweep` only moves files. A newer export of a meeting replaces its older one, which the output shows as a `replaced` line, and `--dry-run` reports without writing.
- A file whose name is not one an export gets, such as `Version one.md` or `2026-12-02-Daily-notes.md`, is yours: no run moves, replaces or removes it, and the output has one `kept` line for it. An export name starts with the date and has only small letters, digits and hyphens. A copy that keeps its export name is filed like any other export, so give your own copy a name of its own.
- A copy of the library never works in the live export folder. With `--db` on a copy the script stops with exit 2, unless `--out` names a folder outside the live one that does not hold it either.
- Two runs never work in the folder at the same time: the second waits until the first is done.
- A second meeting with the same file name on the same day gets `-2` before `-notes`, and keeps it.

On a Mac that writes dates day first with a 24-hour clock, the format matches Skilled Transcriber's own export byte for byte: the title, date, duration, word count and template, the notes, and Skilled Transcriber's footer kept in `assets/export-footer.txt`.
