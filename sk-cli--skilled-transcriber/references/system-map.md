---
title: "Skilled Transcriber Meetings System Map"
description: "Where Skilled Transcriber keeps the operator's meetings, what the bundled CLI can and cannot do, and which changes need the app closed. Loads first in every session."
trigger_phrases:
  - "Skilled Transcriber system map"
  - "where does Skilled Transcriber store meetings"
  - "Skilled Transcriber cli commands"
importance_tier: important
contextType: general
version: 1.0.0.0
---

# Skilled Transcriber Meetings System Map

The base model of the operator's Skilled Transcriber setup. Read it first, then the one routed reference.

---

## 1. OVERVIEW

### Purpose

Gives a session the setup as it is: the app, its data, the library's shape and the safe way to change each part.

### When to Use

Every session. When this file and the live library disagree, trust the library (`sk-cli--skilled-transcriber/scripts/status.sh`, `transcriber-cli`) and fix this file.

---

## 2. THE APP

| Item | Value |
|---|---|
| App | Skilled Transcriber 0.1.1.0, `/Applications/Skilled Transcriber.app`, open source at `github.com/MichelKerkmeester/skilled_meeting-transcriber-app` |
| CLI | `/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli` (not on `PATH`) |
| Data | `~/Library/Application Support/Skilled Transcriber/` |
| Summaries | Backend `claude_code` (Claude Code), default template **Meeting** |
| Transcription | Meetings `parakeet-v3` (since 2026-12-02), dictation `parakeet-unified`, speaker diarization of the microphone on, recordings always saved as `.m4a` |
| Recording | Auto-record and auto-stop on. Calendar meetings come from macOS Calendar through EventKit. Detected Slack calls (desktop app or browser huddle) also start recording with no click, through the app build (`auto_record_detected_meeting_platforms = ["slack"]`, history-and-open-items.md §3). Each source has its own end signal and class through `call-end-detection`: a reliable release stops at once with Undo, a call client whose process quits after running input reads as that release even after the attribution service prunes its audio object, a client that transiently loses its CoreAudio object stays tracked and is re-acquired by pid inside a bounded recovery window so a device switch mid-call does not blind the end, the tracked refresh behind both keeps running while a recording suppresses the start prompt, liveness and re-acquisition key on the process start time so a pid reused after the original process quit reads as gone, the room signal only corroborates since the operator decision of 2026-12-21 dropped the standalone room-gone end, so a closed call tab whose browser keeps the mic for other tabs no longer stops the recording and stays an open item for the operator live capture, an unreliable source counts down 10 seconds with Keep recording and Stop now and has a 10 minute silence net, a next call past the 60 second split threshold starts a new meeting, and `transcriber-cli meetings split` repairs one stored long recording |
| Build | Fork of upstream v0.8.6, now on its own pre-release 0.1.x line (currently 0.1.1.0). The tree is the source: `app/` is edited directly and every change is a commit. The upstream project is an ideas reference only and is never merged into the source. [`upstream-ideas.md`](./upstream-ideas.md) holds the review steps. It is built and installed with `scripts/app.sh`, signed with the Mac's own Apple Development certificate. Sparkle is off, so upstream releases do not install. Only the fork is installed. The upstream app copy went to the Trash on 2026-12-04, and the signed upstream release can be downloaded again from upstream's GitHub releases. The app code rules live in the `sk-code-skilled-transcriber` sk-code mode at [`../../sk-code--skilled-transcriber/SKILL.md`](../../sk-code--skilled-transcriber/SKILL.md) |
| Code map | `app/ARCHITECTURE.md` describes the one Swift package of the app, `native` at `app/native/Package.swift`, and its four products, TranscriberCore, TranscriberAppCore, TranscriberApp and transcriber-cli, with their targets and dependencies, the dictation and meeting flows and the build. A folder under `app/` that holds source files has a `README.md` for them. The `include/` header folders and `xcode` with the Xcode project spec have none |
| Feature catalog | `app/feature-catalog/feature-catalog.md` lists what the forked app does, one entry per feature in 15 category folders. Each entry names its source files, at least one line and symbol as an anchor and whether the feature is upstream's or the fork's. `scripts/checks/check_catalog_anchors.py` checks the anchors, and it must run after a change to the source tree, because a changed file moves lines |
| Item actions | Right-click, Control-click or Shift-F10 on an item opens the shared action panel anchored below it (flipped above near the bottom edge) with only that item's actions; Command K labels the item group with the item's title and the global group with the page name. The action panel's anchored context menu lives in `app/native/sources/native-app/design-system/organisms/item-context-menu.swift` |
| Sync | iCloud sync **off**. Meeting data and recordings are stored on this Mac, but content can leave through a configured remote summary backend or approved hosted Mistral transcription/check. Local summary backends keep their calls on this Mac. Model and catalog downloads are inbound fetches, not outbound meeting-content exceptions. The signed cleanup model catalog is fetched over HTTPS at launch and when the Models page opens ([`app/cleanup-model-updates.md`](./app/cleanup-model-updates.md)) |

The app was installed 2026-11-28, replacing Minutes and Biscotti, both removed.

---

## 3. DATA ON DISK

| Path under `~/Library/Application Support/Skilled Transcriber/` | What it is |
|---|---|
| `transcriber.db` (+ `-wal`, `-shm`) | SQLite library: meetings, folders, people, chat, search index. It has no numbered schema version. The CLI envelope reports `schemaVersion` 1 |
| `config.json` | Settings, templates, custom words. Secrets live in the login Keychain ([`app/credential-storage.md`](./app/credential-storage.md)), and the saved file holds settings only: read named settings only, never print the file |
| `meeting-recordings/` | One `.m4a` per meeting; the 127 imported meetings use `<local start>_<title>_<id8>.m4a` |
| `config-unreadable-*.json` | The settings file as it was when the app could not read it in full. The app makes the copy before its first save and shows where it is |
| `transcriber-backup-*.db`, `config-backup-*.json` | Dated backups taken before each change; keep the newest few |
| `meeting-hook-filing.jsonl`, `meeting-hook-export.log` | The filing hook's decisions, and the output of the export move it starts |
| `notes-backup-ID-YYYY-MM-DD.md`, `transcript-backup-ID-before-bleed-YYYYMMDD-HHMMSS.txt` | A meeting's summary or transcript as it was before a change. A transcript backup taken in the same second adds `-2`, `-3` and so on |

---

## 4. THE LIBRARY

- **Meetings**: 127 imported from Biscotti (20 Oct to 27 Nov 2026), plus every new recording. `sk-cli--skilled-transcriber/scripts/status.sh` prints the live count and folder tree.
- **Folders**: the operator's own tree. Typically a `Daily` parent with one subfolder per team, topic folders such as planning and design, `Random`, the company folder and a folder for kick-offs. The folder names the hook files into are the operator's own and live in `filing_rules` in the git-ignored `local-settings.json`. The operator renames and reshapes folders through `transcriber-cli folders` or in the app, so read the tree live before filing.
- **People**: 19 people linked across meetings by email or by name. The operator is one of them.
- **Imported meetings** carry `source = 'meeting'`, the canonical sections, a transcript in Skilled Transcriber's `[HH:mm:ss] Name: text` form, the original audio and a row in `meeting_imports` (provider `granola`, workspace `Biscotti`) that stops a re-import from duplicating them.

The full data model, for writes the CLI cannot do, is [`data-model.md`](./data-model.md).

---

## 5. WHAT THE CLI DOES

`transcriber-cli` in every reference of this skill stands for `/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli`, which is not on `PATH`. The commands keep the short name for reading. To run one, replace `transcriber-cli` with the full path, or set `CLI="/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli"` once and replace it with `"$CLI"`. It prints JSON with `ok`, `command`, `data` and `meta`. These are the everyday commands; every other command, the 27 transcription models, the dictionary format and what this setup keeps off are in [`cli-capabilities.md`](./cli-capabilities.md). Run `transcriber-cli spec` before relying on an option.

| Need | Command |
|---|---|
| Paths and schema | `transcriber-cli info` |
| Find meetings | `transcriber-cli meetings list --limit N [--folder-id ID]` (no date or text filter) |
| Find meetings by words or date | `transcriber-cli meetings search QUERY [--limit N] [--from ISO] [--until ISO]` (every word must match, a double-quoted part stays one phrase, full title matches first then the newest; --limit 1-50, default 10; read-only, needs the index the app builds) |
| One meeting | `transcriber-cli meetings get ID` |
| Replace a meeting's summary notes (`formatted_notes`) | `transcriber-cli meetings update-notes ID --file notes.md` or `--stdin` |
| List and manage folders | `transcriber-cli folders list`, `create`, `rename`, `move`, `reorder` and `delete` |
| File meetings in a folder or as unfiled | `transcriber-cli folders file ID... --folder ID` or `--unfiled` |
| Inspect a call source's end signals | `transcriber-cli meetings signals [--bundle ID] [--watch] [--seconds 120] [--follow-log] [--json]` (read-only, no meeting content) |
| Split a stored long recording | `transcriber-cli meetings split ID (--at HH:mm:ss,... \| --detect-silence) --dry-run`, then `--apply` on the operator's yes |
| Render a meeting summary in the canonical Meeting layout | `python3 -I sk-cli--skilled-transcriber/scripts/render_summary.py ID [--scope document|body] [--write]` |
| Transcribe a file, such as a saved recording | `transcriber-cli transcribe FILE [--format json] [--model NAME] [--dictionary PATH]` (`--save-meeting` and `--summarize` ask first) |
| Search across sources | `transcriber-cli history sample --from ISO --until ISO --sources meetings [--query TOPIC]` |
| Templates and chat skills | `transcriber-cli skills list`, `transcriber-cli skills get ID` |

It has no general `manual_notes`, title or arbitrary-config editor. `meetings update-notes` changes `formatted_notes`. `meetings repair-transcript` changes `raw_transcript`, including recording-mode re-transcription. `meetings split` makes its transactional transcript and meeting changes. `speakers` changes labels, meeting people and review data. `folders` changes folder trees and placements, while `folders reorder` changes `folder_order`. `dictionary` changes `custom_words`. `connector` changes the theme library and selected default theme. `model-terms medasr --accept` records MedASR acceptance. `transcribe --save-meeting` creates a new imported meeting. [`cli-capabilities.md`](./cli-capabilities.md) §8 holds the boundary and approvals.

---

## 6. HOW EACH PART IS CHANGED

| Change | How | App state |
|---|---|---|
| Summary notes of one meeting | `transcriber-cli meetings update-notes` | Running is fine after the original `formattedNotes` is saved and the operator approves the edit. The CLI retries a busy database. Do not edit a meeting the operator has open in the notes editor |
| Written notes (`manual_notes`) | A transaction per [`data-model.md`](./data-model.md), after a backup | **Closed** |
| Folder of a meeting | `transcriber-cli folders file` | Running, with the command's own backup and read-back |
| Folder of a meeting, legacy path | `sk-cli--skilled-transcriber/scripts/move_meetings.py` | **Closed**; the script refuses otherwise and backs up first |
| Folder of a new, unfiled meeting | The post-meeting hook, `sk-cli--skilled-transcriber/scripts/file_new_meeting.py` ([`filing.md`](./filing.md) §5) | Running; Skilled Transcriber starts it |
| Notes export into the folder tree under `meeting-notes/` | The hook starts `sk-cli--skilled-transcriber/scripts/export_notes.py`; after a notes edit or a move, run it with `--all` ([`filing.md`](./filing.md) §5) | Running; it only reads the database |
| Re-transcribe a meeting from its saved recording | On the operator's yes only, in the app or through Code Mode ([`improving-meetings.md`](./improving-meetings.md) §4) | Running |
| Create, rename, move, reorder or delete a folder | `transcriber-cli folders` | Running, only on the operator's ask and with the command's backups. A delete also needs a yes after the list of what will move |
| Templates, custom words, a setting | Edit `config.json` from a backup, per [`templates-and-vocabulary.md`](./templates-and-vocabulary.md) | **Closed** |
| Any other database field | A transaction per [`data-model.md`](./data-model.md), after a backup | **Closed** |

Quit with `osascript -e 'tell application "Skilled Transcriber" to quit'`, check with `pgrep -f 'Skilled Transcriber.app/Contents/MacOS'`, relaunch with `open -a "Skilled Transcriber"`. After relaunching, read the change back through `transcriber-cli`.
