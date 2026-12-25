---
title: "Improving Skilled Transcriber Meetings"
description: "How to check a recorded meeting, get a corrected reading of its audio, compare transcription models, name speakers on evidence and review the summary through guarded write paths."
trigger_phrases:
  - "improve a meeting transcript"
  - "label speakers in Skilled Transcriber"
  - "name speakers in past meetings"
  - "improve the meeting summary"
  - "best transcription model for Skilled Transcriber"
importance_tier: important
contextType: implementation
version: 1.0.0.0
---

# Improving Skilled Transcriber Meetings

Five workflows for one meeting after it is recorded: check it, read it better, compare models, name the speakers, review the summary. Never edit the stored transcript directly. Only approved app re-transcription or guarded `transcriber-cli meetings repair-transcript` may replace it.

---

## 1. OVERVIEW

### Purpose

Turns "the transcript is bad" or "who said this?" into a checked, reversible procedure. The output is a better summary in Skilled Transcriber and a clear report to the operator. Any transcript replacement uses an approved guarded path.

### When to Use

"Improve the notes of X", "label the speakers", "the transcript is garbled", "which transcription model is best", "check this summary". Vocabulary across many meetings is [`templates-and-vocabulary.md`](./templates-and-vocabulary.md) §5; the folder tree is [`filing.md`](./filing.md) §4.

---

## 2. RULES

- Never edit `raw_transcript` directly. Only approved app re-transcription or guarded `transcriber-cli meetings repair-transcript` may replace it. The CLI path requires the operator's yes, `--dry-run` before `--apply`, the sidecar backup and the compare-and-swap guard. Recording mode requires a saved two-channel recording and handles a resumed meeting one session at a time. CLI repair leaves the summary and recording untouched. App re-transcription replaces the transcript and regenerates the summary while keeping written notes. Filter mode drops only sentences that repeat the system route in the padded window.
- A reading copy is written to `$TMPDIR` and deleted when the work is done. It is saved as a meeting only on the operator's yes (`--save-meeting` makes a second meeting).
- `transcriber-cli` in this file stands for `/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli`, which is not on `PATH`. Type the full path or set `CLI="/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli"` and use `"$CLI"`.
- Before `update-notes`, save the current summary to `"$HOME/Library/Application Support/Skilled Transcriber/notes-backup-ID-YYYY-MM-DD.md"`. After it, read the meeting back and compare.
- A name goes on a line only with evidence from §5. When evidence is missing, the line stays unnamed and the summary says so.
- Re-transcribing or re-summarizing in the app replaces the transcript or the summary. It waits for the operator's yes, and imported meetings are never re-transcribed (settled 2026-11-28). With the yes, a session can drive it (§4).
- Every change gets a dated line in [`history-and-open-items.md`](./history-and-open-items.md).

---

## 3. CHECK A MEETING

Set `DB="$HOME/Library/Application Support/Skilled Transcriber/transcriber.db"` first. The quotes keep the space in the path, and `$HOME` expands where a quoted `~` would not.

Read it with `transcriber-cli meetings get ID` (or `--format json` through Python), then answer these before changing anything:

| Signal | How to read it | What it means |
|---|---|---|
| Notes state | `notesState` is `structured_notes`, `raw_transcript_fallback` or `missing` | Anything but structured means the summary did not run; say so |
| Speaker labels | `sqlite3 -readonly "$DB" "select raw_transcript from meetings where id=ID" \| sed -nE 's/^\[[0-9:]+\] ([^:]+):.*/\1/p' \| sort \| uniq -c` | Many `Multiple speakers` lines or more labels than people means diarization merged or split voices |
| Doubled lines | The same words under `Local speaker N` and `Speaker N` within seconds | Call audio played through the laptop speakers; the app's own hint is headphones |
| Vocabulary misses | `python3 -I sk-cli--skilled-transcriber/scripts/vocabulary.py scan --from DAY --to DAY` | Names the app misheard, which custom words did not fix, in a meeting recorded before the word was added or a spelling no entry covers |
| Summary hedges | `Speaker N`, `apparently`, `Owner not named`, `unclear` in `formattedNotes` | The places §5 and §6 can improve |

Skilled Transcriber may finish its speaker pass and regenerate a summary after a meeting ends, so read the meeting again before acting on an earlier read.

---

## 4. TRANSCRIPTS

### Corrected Reading Copy

The CLI transcribes the saved recording again, applies the vocabulary and prints clean text without speaker labels. Use it for what was said, and the stored transcript for who and when.

```bash
python3 -I sk-cli--skilled-transcriber/scripts/vocabulary.py export --output "$TMPDIR/transcriber-dictionary.json"
/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli transcribe "<savedRecordingPath>" --dictionary "$TMPDIR/transcriber-dictionary.json" --format markdown --output "$TMPDIR/meeting-ID-reading.md"
```

Delete both files when done. A 70-second clip took under a second; a long meeting takes longer but stays on the Mac.

### Compare Models On A Clip

To answer "which model is best for our meetings", measure on the operator's own audio:

1. Cut a clip around a known hard passage (names, crosstalk). `afconvert -f WAVE -d LEI16@16000 -c 1 REC.m4a "$TMPDIR/full.wav"`, then copy the PCM bytes of the wanted seconds into a new wav with Python's `wave` module (the converted file uses the extensible WAV header, so read the `data` chunk directly).
2. Run each candidate with the dictionary: `transcriber-cli transcribe "$TMPDIR/clip.wav" --format json --model NAME --dictionary "$TMPDIR/transcriber-dictionary.json"`.
3. Compare the texts side by side for names, product terms and sentence sense. Report the excerpts, not a verdict from one clip.

Measured in the operator's library on four clips of 60 to 70 seconds from different meetings, each around a passage with names and product terms, with the dictionary:

- Every model read the names right with the dictionary, which meetings in the app do not get.
- `cohere-transcribe` got the most product terms right, at about 7 s per minute of audio against under 1 s for Parakeet. It repeated one phrase once.
- `parakeet-unified` dropped words and turned product terms into similar-sounding ordinary words more often than `parakeet-v3`. `parakeet-v3` kept the filler words.
- `apple-speech` misheard the most.

`cohere-transcribe` cannot be the meeting model ([`cli-capabilities.md`](./cli-capabilities.md) §4), so it serves reading copies only. The same three clips through `whisper-large-turbo`, which meetings allow:

- It gave the best product-term renditions of any model on one clip, and still misheard several terms.
- On another clip it was the only model to get one hard phrase right.
- On the third clip the first half came out in another language, a translation of what was said. The second half was right.

One clip in three changed language, which rules Whisper out for meetings unattended. Among the meeting models, `parakeet-v3` beat `parakeet-unified` on two of three clips, and the operator made it the meeting model.

Prefer the Settings model menu. Finished meetings are unchanged. For a closed-app local-default edit, back up `config.json` and set both `meeting_transcription_backend` and `meeting_transcription_model` to the chosen `BackendOption`'s exact backend and model. Set `meeting_final_hosted_model` to `""`. For the hosted default, set that key to the exact `MeetingFinalModel.mistralID` value `"mistral:voxtral-small-transcribe-3-1"` while retaining the local fallback pair and required consent. Do not edit `custom_meeting_templates` for this setting. `selectMeetingTranscriptionBackend` calls `updateActiveMeetingBackend` for a running meeting only when `finalSource == .standard`. A meeting with its own pick keeps that pick. Stored and during-meeting choices use `meeting_model_choices`, whose targets and live choices are in [`cli-capabilities.md`](./cli-capabilities.md) §4.

### Repair Microphone Bleed

Use this when the microphone route repeats the far side of a call under "You", or when one You line runs for minutes. The app's microphone bleed filter cleans new meetings; this procedure repairs a stored transcript without recording the meeting again. It is always the operator's yes, on a copy or a backup first, never automatic.

1. **Dry run first.** `transcriber-cli meetings repair-transcript ID --dry-run` prints the kept and dropped microphone line counts, dropped words and sentences with `applied: false` and writes nothing. Clean meetings return `applied: false` with nothing to change.
2. **Choose the mode.** `--mode filter` rewrites the stored transcript with the same trigram and time-window filter the live meeting uses. `--mode recording` transcribes a saved two-channel recording again and costs model time; it refuses a missing recording or a file with fewer than two channels. Filter mode works on a mic-only In person transcript and keeps its lines.
3. **Read the guards.** The apply refuses when it would drop more than 60 percent of microphone words unless `--force` is passed after reading the dry-run counts. It refuses a meeting that is being recorded or transcribed and a transcript that changed since it was read, and writes nothing. Never add `--force` without the operator's yes.
4. **Apply with the yes.** `transcriber-cli meetings repair-transcript ID --apply --mode filter` (or `recording`) writes one sidecar backup named `transcript-backup-ID-before-bleed-<date>.txt` in the support folder and one compare-and-swap change to `raw_transcript`. It never changes the recording or the summary. The printed `undo` names the backup path. Deleting that meeting in the app also deletes its `transcript-backup-ID-*.txt` files.
5. **Read back and record.** Run `transcriber-cli meetings get ID` and compare the transcript with the dry-run counts; a second apply is a no-op. If the summary disagrees with the repaired transcript, tell the operator and leave the summary alone unless they ask for a re-summary. Record a dated line in [`history-and-open-items.md`](./history-and-open-items.md).

Headphones remain the immediate prevention for new calls: a mic that cannot hear the speakers has no bleed to drop.

### Re-transcribe In The App

Only on the operator's yes and never for an imported meeting. It replaces the transcript and regenerates the summary; written notes are kept. Save the summary and the transcript first, as in §2, and take a database backup.

The meeting's header has a **Re-transcribe** menu that lists every model `supportsMeetingTranscription` accepts, plus the hosted Voxtral Small 3.1 row. See [`cli-capabilities.md`](./cli-capabilities.md) §4 for the model set. Picking one asks "Re-transcribe saved recording?" with **Re-transcribe** and **Cancel**. Processing takes about a minute for a half-hour meeting and continues while you navigate, but not after quitting Skilled Transcriber. `meeting_status` reads `processing` until it is done.

A session can do it without the operator's clicks, through Code Mode's `peekaboo` manual (Peekaboo, macOS accessibility). In one `call_tool_chain`, `see` the Skilled Transcriber window, click the meeting's "Open meeting" row by its date line, click **Re-transcribe** and then the model's menu item. Peekaboo's background mode will not press a button in a dialog, so confirm the sheet through System Events: `tell application "System Events" to tell process "Skilled Transcriber" to click (first button of sheet 1 of window 1 whose description is "Re-transcribe")`. Check the open meeting's date line before confirming, then poll the database until the status is back to `completed`.

Measured on 2026-12-03 on the 14 meetings recorded in the app since 2026-11-30, all re-transcribed with `parakeet-v3`:

- A live recording transcribes the microphone and the call audio separately, so a call heard through the laptop's speakers appears twice, under `Local speaker N` and `Speaker N` within seconds. Re-transcribing the saved recording, one mixed file, removes the doubles: word counts fell by a third to a half, evenly across the meeting, with nothing lost at the end.
- The timestamps change from clock time (`[16:52:03]`) to time into the recording (`[00:03:45]`), and the split between the operator's microphone and the call is lost: many lines read `Multiple speakers`.
- Re-transcribing writes no new export and does not run the post-meeting hook.

---

## 5. SPEAKER NAMES

Skilled Transcriber labels voices `Speaker N`, `Local speaker N`, `Multiple speakers` or `You`. The upstream project cannot rename them (roadmap issue #638). The fork names a label through the meeting's label menu in the app and through `transcriber-cli speakers`, the procedure under Name Speakers In Past Meetings below. A name in the summary still needs the transcript evidence of this section.

Create, rename, move or delete a folder only through transcriber-cli folders and only when the operator asks for it. A delete also needs a yes after the list of what will move.

### Name Lines In The Summary

Evidence that names a line:
- Direct address answered in the next turn: "<name>, the problem is X" names the speaker as someone other than <name>, and the earlier point as that person's.
- A reply by name: "replying to what <name> said about X" names the line it answers as that person's.
- Self-identification or a question addressed by name and answered: "back to you, [name]" after "can I finish this this week?".

Never evidence: the label number, the order people first speak, the calendar roster, the same label in another meeting, or a guess at a voice. One label often carries several voices, so name lines, not labels: write the name on the points the evidence ties to that person and leave the rest unnamed.

In the summary, add one sentence under Meeting Summary saying names come from the transcript and unproven lines stay unnamed.

### Name Speakers In Past Meetings

For "name the speakers in my past meetings". The commands, their output and the safety rules are in [`cli-capabilities.md`](./cli-capabilities.md) §3 and §5. A voice match is a suggestion, and the operator decides every name. Speaker writes may run while Skilled Transcriber is open, with the backups their commands take. Every other write still waits for a closed app and a dated backup.

1. **Check the build.** `transcriber-cli speakers --help` must list the commands. Without them the app build with `cli-speaker-assignment` is not installed: say so and stop.
2. **List people.** `transcriber-cli speakers people --query <first letters>` gives each person's `personID` and `voiceSamples`. A person with no voice sample cannot be suggested, so name one or two of their labels by hand first.
3. **Show a meeting.** `transcriber-cli speakers show ID` lists its labels with line counts, the applied name and the suggestions with their confidence. A label with no suggestion and transcript evidence from this section is named with `speakers assign ID --label L --person P`, after `--dry-run` and on the operator's yes. When the person is not in Skilled Transcriber yet, `speakers people --query` finds nobody and the assign exits 3. Then, on the operator's yes for adding that person, add `--create`: the dry run shows the name in `createdPerson` and makes nobody, and the real run adds the person to the meeting's people and names the label. `--create` uses a person who already has the name, refuses a name several people share and refuses an address or a phone number nobody has as a name (exit 4). A person who already has it as their name is used. Keep its printed `undo`, which also deletes the person when nothing else uses them. An open meeting in the app may list the new person among its people only after it is opened again. Adding the person, and removing them with the undo, resets an automatic chat title that cites the meeting to "New chat" and drops a rolling summary that draws on it, as the app's **Add person** does, so say so when the operator has chats about that meeting. A create refused because a person of that name was added meanwhile wrote nothing: run it again, and it names the label after that person.
4. **Count the review.** `transcriber-cli speakers review run --dry-run --limit N` counts the meetings that hold no voice sample and the seconds of audio it would listen to, and writes nothing. It is refused when voice memory is off in Skilled Transcriber's settings, and turning it on is the operator's. Report the counts and ask the operator for a yes. Leave out `--limit` only when the operator wants every meeting.
5. **Run the review.** `transcriber-cli speakers review run --limit N` listens to each kept recording, prints one progress line per meeting and stores suggestions as one batch. It names nothing. Keep the `batchID`, which starts with `review-`, and the printed `undo`, which already carries any `--db-path` or `--support-dir` the run was given. A run that stored nothing prints both as `null` with an `undoNote`, and exit 130 after Ctrl-C means nothing was kept. A failure that names `review undo BATCH` or `review show BATCH` in its fix means rows of the run may remain: show the operator that fix before anything else. A cancelled run and a run stopped by a store failure tell the running app to read again.
6. **Show the batch.** `transcriber-cli speakers review show BATCH` lists every suggestion with its meeting, label, name, score and confidence. Present it grouped by meeting, `high` first, with the line count of each label from `speakers show ID`.
7. **Decide per label or per batch.** For one label, `speakers accept ID --label L` or `speakers reject ID --label L`, with `--person P` when a label holds several suggestions. For the whole batch, `speakers review accept BATCH` or `speakers review reject BATCH`. Every decision runs with `--dry-run` first, then for real on the operator's yes for that change. Show the dry run's `undo` with it: when it is `null`, read its `undoNote` to the operator, since that is what the write cannot take back. Accepting a suggestion is such a write. A decision refused because the label was named meanwhile, or a batch row `skipped: the label was named meanwhile`, `skipped: the suggestion changed` or `skipped: already named`, means the label changed under you: run `speakers show ID` again and ask again. A batch decision that stopped on a store failure partway says how many it decided and names `review show BATCH` and `review undo BATCH`: report the count and ask before either.
8. **Undo when wanted.** When a label write printed an `undo` command, run that line, which restores the label exactly. The undo of a create carries `--remove-person`. When something else uses the person by then, such as another label, it still takes the label back but keeps the person, with `removedPerson: null` and a `meta.warnings` entry that says why: report that to the operator, and ask before clearing that use to delete the person. Pass `--remove-person` only as a printed undo hands it over, since it deletes a person and has no undo of its own. When `undo` was `null`, nothing restores it exactly: `speakers clear` takes a name back without the suggestion it came from, and a rejection is cleared by `speakers assign` to the same person, or by `speakers rename` when the label holds another name. `review accept` and `review reject` print `review undo BATCH` only when they changed something, and that command removes the whole review rather than restoring the suggestions. `speakers review undo BATCH` removes the whole batch, its names and the rejections made on its labels since it began, including a later rejection of the operator's on those labels. It has no undo, so dry-run it and say what it would remove first.
9. **Read back and record.** Run `speakers show ID` for each meeting that changed and compare it with the dry run. Record a dated line in the history file with the batch id and the counts, never the names.

---

## 6. SUMMARY REVIEW

1. Read `formattedNotes` and the transcript. Check each decision and action item against a line in the transcript; search the transcript for the key words of each.
2. Fix only what the transcript proves: names and spellings per the vocabulary, owners per §5, a decision that no line supports marked as unconfirmed. Keep the template's sections and their order.
3. Save the original, write with `transcriber-cli meetings update-notes ID --file NEW.md`, then read `formattedNotes` back and compare it with `NEW.md`. Confirm `rawTranscript` is unchanged.
4. Run `bash sk-cli--skilled-transcriber/scripts/status.sh` and record the change.

When the same weakness shows up in several meetings, such as owners never named, propose a change to the template prompt instead of fixing summaries one by one. The template procedure is [`templates-and-vocabulary.md`](./templates-and-vocabulary.md) §3, and the operator approves it.

Rollback for any summary edit: `transcriber-cli meetings update-notes ID --file "$HOME/Library/Application Support/Skilled Transcriber/notes-backup-ID-YYYY-MM-DD.md"`.
