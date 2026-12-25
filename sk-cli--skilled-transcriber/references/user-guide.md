---
title: "Skilled Transcriber Meetings User Guide"
description: "The operator's own steps in Skilled Transcriber: keyboard screens, the filing rules, what runs automatically and what to check when something looks wrong."
trigger_phrases:
  - "Skilled Transcriber user guide"
  - "Skilled Transcriber steps"
  - "Skilled Transcriber keyboard shortcuts"
  - "meeting filing rules"
  - "Skilled Transcriber help"
importance_tier: normal
contextType: general
version: 1.0.0.0
---

# Skilled Transcriber Meetings User Guide

Open this when you need the steps you take in Skilled Transcriber yourself; a session in this folder handles the rest of the work.

---

## 1. OVERVIEW

### Purpose

Tells the operator how to drive Skilled Transcriber from the keyboard, how meetings are filed into folders and what happens on its own after a meeting.

### When to Use

- Walking through a task in the app yourself: a template, playback, re-transcription, folders, the dictionary, models or zoom.
- Checking the operator's filing rules or what runs automatically after a meeting.
- Checking what to do when something looks wrong.

Meeting data and recordings are stored on this Mac, but content can leave through a configured remote summary backend or approved hosted Mistral transcription/check. Local summary backends keep their calls on this Mac. Model and catalog downloads are inbound fetches, not outbound meeting-content exceptions. Type each command on one line in the Terminal, from this folder. Set `CLI="/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli"` once, then use `"$CLI"` for every CLI invocation.

| What | Where |
|---|---|
| The app | Skilled Transcriber, in the menu bar and `/Applications` |
| Your meetings, notes and audio | `~/Library/Application Support/Skilled Transcriber/` (never edit by hand) |
| Your templates | Skilled Transcriber's meeting templates: **Meeting** (default) and **Daily** |
| Your vocabulary | Skilled Transcriber's Dictionary tab: 35 names and terms |

---

## 2. THE EASIEST WAY: ASK CLAUDE

Open Claude Code in this folder (the one that holds `sk-cli--skilled-transcriber/`) and say what you want: "daily recap", "weekly recap", "what's open for me", "file my new meetings", "status" or "send the to-do list". To improve things: "label the speakers in today's meeting", "check the notes of <meeting>", "which transcription model is best", "review my vocabulary" or "review my folder structure". To manage folders, ask for `transcriber-cli folders` by name. Create, rename, move or delete a folder only through transcriber-cli folders and only when the operator asks for it. A delete also needs a yes after the list of what will move.

The same tasks have commands: `/transcriber:recap`, `/transcriber:actions`, `/transcriber:file`, `/transcriber:improve`, `/transcriber:vocabulary` and `/transcriber:folders`. Start with `/transcriber:doctor` when something looks wrong. `/transcriber:local-skill` teaches Claude your own names and folders. The full list is in [`commands/README.md`](../../commands/README.md).

When a write other than folders or speakers needs Skilled Transcriber closed, Claude quits and relaunches the app itself and tells you. Don't record a meeting during that minute. Folder and speaker writes may run while the app is open, with the backups their commands take.

---

## 3. YOUR OWN STEPS IN SKILLED TRANSCRIBER

1. **Pick the template for a meeting**: open the meeting, press Command T and choose a template, then press Command R to write the notes with it. **Daily** suits the dailies, **Meeting** everything else.
2. **Play the audio**: open a meeting and its recording plays in the bar under the title; Space plays and pauses.
3. **Re-transcribe**: open the meeting, press Command K and choose Re-transcribe. It replaces the transcript and regenerates the summary from the audio (your written notes are kept), so only do it when the old transcript is poor. In a meeting you resumed it replaces only the part its recording holds. When that part has no text yet, or the app cannot tell which part it is, the new text is added behind the others. **Transcribe this part** on the meeting page does this for a resumed part that was recorded without text. For the far side of a call repeated under You, wear headphones during calls and choose **Repair transcript** instead: it drops the repeated microphone sentences, keeps a backup, reports kept and dropped lines, and leaves the summary and recording as they were. Older meetings are repaired with `"$CLI" meetings repair-transcript <id> --dry-run` first and `"$CLI" meetings repair-transcript <id> --apply` on your yes. It cannot remove bleed from the saved recording and it does not rewrite the summary.
4. **Folders**: create, rename and nest folders in the sidebar. Tell Claude when you add a folder that needs its own filing rule.
5. **Add a word Skilled Transcriber mishears**: Dictionary tab, press Shift Command N, type the word and, if needed, press Tab and type what it should become, then press Return. Return on a listed word edits it in place and Command K lists everything else, from thresholds and tags to import and export. Tell Claude so the snapshot stays current. Skilled Transcriber applies these words to dictation and meeting transcripts. For a file, the complete dictionary command is `"$CLI" transcribe FILE --dictionary PATH`. A transcript stored before a word was added keeps its old spelling, so an older meeting gets the vocabulary through a re-transcription in the app or a reading copy.
6. **Work the meeting list from the keyboard**: on the Meetings page type in the search field at the top to narrow the list, and pick a folder or People in the menu right of it. The right end of the search row holds the Privacy switch and the date menu. The streak, words, WPM and meetings figures stand on the activity feed, on Dictations and on Insights. The Today band above the list shows today's meetings, the one recording and the calendar events still to come. Completed and note-only meetings fold behind "Finished (N)", while processing and failed meetings keep full cards. Expansion shows the latest five rows, or two in the compact band, and names any overflow as "N earlier in the meetings list below". The caret at the end of its header folds it to one line, and without calendar access it says what is missing with a button that mends it. Up and down move the selection, Return opens the meeting or joins the event, and Escape on a meeting goes back. Each coming-up card and the live one end their time line with a two-part control: the left half is Live meeting (the call and your mic, speakers split), the right half In person (only your mic, like a voice note). Click a half, or press Command L on the selected card, to switch. A meeting with a link starts as a Live meeting unless you switch it, and Settings > Meetings > Recording > Capture mode changes that default. Command K lists what you can do with the selection (rename, move to a folder with Command Shift M, delete) and the import and template commands. Command N, or the Start meeting button at the top of the sidebar on every page, starts a new meeting in the selected folder on Meetings or in Unfiled elsewhere. Shift Command N adds a word in Dictionary or creates a template in Templates. Drag a meeting to a folder or use Move to folder. A dedicated six-dot grip shows an open hand when you point at it and a closed hand while you drag it. A whole row that opens something keeps the arrow, even when that row can also be dragged. Undo restores its previous folder. Try again checks the destination after a failed move. While it records, that button becomes a live pill with the title and timer: click it to open the meeting or click Stop to open "Stop recording?". Cancel leaves the recording running. "Stop and process" ends it and starts processing. "Discard recording" deletes the audio and live transcript while written notes remain in Meetings. Command J opens the separate chat window. The Ask button in the action bar at the top opens the same chat as a floating panel in the lower corner, and Escape closes the panel and keeps what you typed. The pane on the right shows the whole notes, scrolling under the date, people and folder. The copy button beside its title, or Command Shift C, copies the meeting's summary (the whole notes when they have no summary heading). With a meeting open, a column of all meetings sits beside it: Option Command Up and Down open the one before or after, Option Command F searches it (Escape clears, then leaves, and in a window too narrow for the column it opens the search instead), and Option Command L or Command K hides or shows the column. A small button at the top left brings a hidden column back. Drag the line on the column's right edge to make it wider or narrower. Skilled Transcriber keeps the width, and a double-click on the line puts it back. A failed meeting shows an open coral ring in the column, where a recording shows a filled dot. The player above a recorded meeting draws the part you heard in a brighter gray. Hover over its waveform to see a time before you click. A folder shows the Today band too when it holds a meeting of today. While you search, each meeting shows how often the words appear in its title, notes and transcript, and the search bar shows the total. Escape or the x at the end of the field clears the search, and a second Escape leaves the field so the arrows move the list. Right-click or Control-click any row or card, or press Shift-F10 or the context-menu key on the selected item, to open that item's own actions in the shared panel anchored below it (above it near the bottom edge), with the search field, key caps and second-level pages. A selected text range keeps the system context menu, and a disabled row opens none. Command K labels the item group with the item's title and the page group with the page name.
7. **Work a meeting from the keyboard**: an open meeting has a slim header with the same action bar under its path. Return copies what the page shows (the notes or the transcript), the Notes and Transcript tabs over the document switch between them (or Option Command 1 and Option Command 2), and Escape goes back. A meeting that is still processing has both tabs too. Its Transcript tab says Transcribing… until the transcript is saved, then fills in. The transcript reads like a chat: one bubble per turn, yours on the right, with the speaker as a chip above it. Click a Speaker 1 chip to pick who it is, and every turn of that voice follows. Command K lists every action with its key: Resume recording (Command Shift R), Export (Command E), Regenerate summary (Command R, which reads Apply template when a chosen template is pending), Change template (Command T), Move to folder (Command Shift M), Edit people (Command Shift P), play or pause the recording (Option Command P) and Delete (Control X). During a recording Stop stays on the page and opens "Stop recording?". Cancel leaves the recording running. "Stop and process" ends it and starts processing. "Discard recording" deletes the audio and live transcript while written notes remain in Meetings. Command Shift M marks the moment in your notes. The Live meeting or In person control sits beside Stop and Command L switches it on the spot, without losing what was recorded. The recording tag names the mode, and if call audio cannot start the meeting stays In person and the action bar says so. A finished meeting names its mode in the header line. In the notes margin, the six-dot grip shows an open hand on hover and a closed hand during its own drag. The plus beside it keeps the arrow. Release or Escape returns the arrow.
8. **See all your activity, and work Dictations from the keyboard**: the Timeline page is gone; its list lives in Meetings. In the menu right of the Meetings search field, pick All activity for meetings, dictations, Cotypist and Quill in one list by day, or one kind; pick All meetings to go back. Command K on Meetings offers the same through Activity type (the submenu whose choices are Meetings, All activity, Dictations, Cotypist and Quill), and Open insights. That list and the Dictations page are one-line lists under a search field, with your streak, words, WPM and meetings as a gray line under it (click a figure for Insights). Up and down move the selection and Return copies the text, or opens a meeting. Command Return pastes the text into the app you were in before Skilled Transcriber, Command Y shows the whole text under the row and Control X deletes it after a check. Command K lists every action, Command J asks a question and Escape clears the search. While you search, each row shows how often the words appear in it and the search bar shows the total. The app formatting and iPhone sync invitations sit in the action bar until you close them.
9. **Search everything and move around from the keyboard**: Command F (or the Search row at the top of the sidebar) opens search across your dictations, meetings, chats, commands, Quill and Cotypist entries. On the Settings page Command F finds a setting instead, in the chat window it finds words in the open chat, and in the main window Command Shift F still searches everything. Pick All, one kind or People in the menu right of the field. The panel fades in over the window with the field ready to type, without a colored border. Results are one line each: up and down move the selection, Return opens it and Command K lists the actions, including the scope and date range. Each result shows how often the words appear in it and the sentence that holds them. A meeting counts its title, notes and transcript, never its attendee list, and a person shows how many meetings they are in. Within each kind, results with the words in their title come first, then the newest. Choose Sort by Matches in the menu right of the field to put the most matches first. Escape clears the field, and a second Escape closes the panel. The sidebar groups its pages under Library, Capture and App. Hold the pointer over a page to see its key. The number keys open the sidebar rows counting from the top as the sidebar draws them, Command 1 for the first row, so moving a row moves its number with it. Settings, Models, Shortcuts and About open together as the Settings page in the main window: Command-comma or the Settings row at the foot of the sidebar opens it on the section you left. Its search finds settings and shortcuts, Escape clears the search and a second Escape leaves the field, and any other sidebar row leaves the page. A page can be moved up or down within its own group. Drag a Library, Capture or App heading to move the whole section with its rows, or use Move section up and Move section down in the heading menu or a movable row's menu. The heading and the folder grip show an open hand on hover and request a closed hand when the system drag starts. macOS owns the pointer during that system drag and can replace the hand. Release, cancellation, a hidden grip and leaving the window restore the arrow. App carries Chat and Terminal, the model preparation card stays directly above App, and Settings stays at the foot. The number keys, View menu and icon rail follow the shown order, so Chat is Command 1 when App is first. Reset sidebar order restores the default rows and sections. VoiceOver offers the section moves on each heading.
10. **Name and tidy voices from the keyboard**: the People page is a sortable table with no right-hand pane. The unnamed voices come first under the amber `Needs a name` group with the hint `Play a sample to identify the speaker`, and their rows read `Who is Speaker 3?`. The menu right of `Search people or emails…` offers `Everyone`, `Named voices` and `Unnamed voices`. Space plays the selected row's voice. Return renames a person or, on an unnamed voice, opens its meeting where `Who is this` names the label. The Right Arrow folds a person's meetings out under the row and the Left Arrow folds them in. Command R renames a person (a Contacts name is changed in Contacts), Command Shift M merges two people who share a contact or email address, and Control X forgets a voice after a check. Command K lists every action, including Review older meetings and Voice settings and calibration. The speaker name switches stay in Settings, under Meetings, and that sheet has a button that opens them.
11. **Chat in the chat window**: the Chat row in the sidebar's App group opens the separate chat window, Command J opens it from the Meetings page, and the Terminal row opens the same window in terminal mode. The window's sidebar is the `Search chats…` field followed by day sections (Today, Yesterday, then each earlier day), with the message count and time on each row. Up and down move the selection, Return opens the chat, Command K lists Open chat, Rename and Delete chat, and the header's New chat button starts an untitled composer. In a chat the header carries the model chip with its thinking level and the scope, the settings button and the sparkle that opens the skills menu. The composer's bottom line holds the plus menu, with attachments, chosen meetings, @ and question presets, on the left and Send on the right. Command Return sends and Return starts a new line. Escape stops an answer while it streams and closes the window when idle. The Ask button in a list screen's action bar opens the same chat as a floating panel in the lower corner, and its clock button lists the same conversations.
12. **Choose models from one list**: the Models section of the Settings page lists every model in one list, grouped as Transcription, Live meetings, Cleanup, Quill and Cotypist. The category chip (`All categories` or one category) stands above the list, and the Settings search field reads **Search settings and models…**. Each row leads with its state in a fixed column before the glyph: Active in green, Update (with a green dot when the model is in use), Downloaded, Available for a model macOS provides, Not downloaded or the percent while it downloads. The glyph and name follow, then the Language, Precision or Output chips the model exposes, and the size at the right edge. The pane on the right holds the description, the variant, language and precision menus, the progress and the buttons. Return updates (after a check), sets active, downloads or pauses the selected model, Command Return sets it active when Return updates it, Control X deletes it after a check and Command K lists every action.
13. **Zoom the window**: Command = (or Command Shift =) zooms in, Command - zooms out and Command 0 returns to actual size, from the View menu too. Skilled Transcriber remembers the level.
14. **Know what stops a recording**: with **Stop recording when a meeting ends** on, a reliable source such as Slack desktop, Zoom, Teams or Webex releases its input and the recording stops at once with no prompt, then a **Meeting stopped** notice offers **Undo** for a short time; click **Undo** to record again at once, which reopens the meeting when it is already finished and otherwise starts a linked **Follow-up** meeting in the same folder. A browser call stops at once when its mic client was tracked, and otherwise a corroborated or unreliable source shows a countdown titled **Recording stops in 10 seconds** with the second line **Call ended · still recording** and two actions: **Keep recording** cancels the pending stop and extends the wait by one countdown period, **Stop now** stops at once. A source with no process, such as a call on a headset or an external device, also gets the silence safety net, which stops it after both streams stay quiet for 10 minutes (5 to 30 minutes in Settings). With the switch off only the old **Meeting signal lost** warning appears and the recording continues.
15. **Split one long recording that holds several calls**: open the meeting, press Command K and choose **Split recording**, or run `"$CLI" meetings split ID --at HH:mm:ss --dry-run` first to see the cuts, segment counts, moved line counts and estimated sizes. Add `"$CLI" meetings split ID --at HH:mm:ss --apply` (or run the action) to write it. The split makes one backup, keeps the original `.m4a`, moves transcript lines by their time, leaves the title and summary untouched and writes an undo record. **Undo** in the app restores the one meeting and deletes the later parts: their notes and summaries move to the end of it, and their speaker names and people move along, but their titles and transcript edits are lost. A speaker name you corrected in a later part replaces the old one. When you changed that name in the first part too, the first part wins and the other name is listed under the names that were not matched. A name you rejected or removed in the first part does not come back. When a part you transcribed again gave that speaker another number, the name is listed under the names that were not matched. It also removes the backup copy. Later on, choose **Split recording** again on the first part: a meeting holds one split at a time, so the app offers **Undo split** there before other cuts can be made. Undo is refused when a part was resumed after the split, and then every part stays as it is. Deleting every part of a split meeting also deletes the full original recording, the backup copy and the undo record. While one part is left, they stay. It refuses a meeting that is still being recorded, transcribed or split, a missing audio file, a one-line transcript, a resumed meeting (its recording holds one session, its transcript all of them), a transcript whose times do not fit the recording (as when the meeting was recorded in another time zone, then re-transcribe it first) and a cut that leaves under 60 seconds on a side without `--force`. What it cannot fix: audio that was never saved or was deleted, a recording whose transcript lines carry no times, or a live call that is still running. Stop the meeting first or restore the audio from backup before splitting.

16. **Arrange the Insights cards**: open Insights and point at a card to reveal its grip and Hide button. Drag the grip or the heading to move the card, or move the keyboard to the grip and use the arrow keys. The region you start from shows an open hand on hover and keeps a closed hand during its own drag, then restores the arrow on release or Escape. The Curiosities disclosure keeps the arrow because a click expands it. Move earlier, Move later and Hide are also VoiceOver and right-click actions. The Cards button stays in the Overview row at every width. Its menu marks every shown and hidden card, and a press hides or restores one. Reset layout stands at the end. Command Z and Shift Command Z undo and redo the changes, and Escape cancels a drag. The order and hidden cards are saved on this Mac at once and survive a relaunch. When every card is hidden, the message offers the same Cards menu.

---

## 4. YOUR FILING RULES

Your filing rules name your own folders and meeting titles, so they stay on your Mac in `local-settings.json` at the root of this folder, which git ignores. Start from the tracked example, which uses invented names:

```bash
cp local-settings.example.json local-settings.json
```

Then put your own names in it:

| Key | What to put there |
|---|---|
| `filing_rules` | One entry per rule, in the order they apply: a `rule` number, the `folder` it files into and how the title matches (`title_starts`, `title_contains`, `title_contains_all`, `title_search` or `title_match`) |
| `strategy_person` | The colleague whose meetings go to one folder, used by the entry with `"strategy_person": true` |
| `company_folder` | The folder for company-wide sessions such as `[Mandatory]` meetings and monthly wrap-ups, used by the entry with `"company_wide": true` |

With the example values the rules read like this:

| Meeting | Folder |
|---|---|
| Partnerships | Partnerships |
| The strategy person took part (except Partnerships) | Roadmap Planning |
| Daily - Platform team / Mobile team / Growth | Daily, in the matching subfolder |
| Roadmap syncs, priorities, weekly reviews | Roadmap Planning |
| Design and brand reviews | Design Review |
| Company-wide sessions | the company folder |
| Project kick-off meetings | Project Starts |
| Everything else | Random |

Without `local-settings.json` the hook files nothing and every new meeting waits for "file my new meetings". Say a new rule to Claude ("from now on, X goes to Y") and it is added to your `local-settings.json`. [`filing.md`](./filing.md) §2 lists every key.

---

## 5. WHAT RUNS BY ITSELF

| When | What |
|---|---|
| A calendar meeting starts | Skilled Transcriber records it (auto-record on) and stops when it ends |
| A Slack call starts (desktop app or browser huddle) | Skilled Transcriber records it without a click and stops when the call ends: a reliable release stops at once with **Undo**, an untracked browser source counts down 10 seconds with **Keep recording** and **Stop now**. Stopping it by hand keeps it stopped for that call |
| A call is followed by another after 60 seconds or more | The finished meeting transcribes first and a new meeting starts for the next call; a gap under 10 seconds stays in one recording |
| A recording ends | Skilled Transcriber transcribes it and writes notes with Meeting, through Claude Code |
| Right after that | The filing hook puts the meeting in its folder when a rule clearly decides it. The rest stay unfiled until you say "file my new meetings" |
| Right after that | Skilled Transcriber saves the meeting's notes as a Markdown file in `meeting-notes/` in this folder, and the hook moves it into the subfolder that matches the meeting's folder in Skilled Transcriber, such as `meeting-notes/Daily/D. Growth/`. Unfiled meetings stay at the top |

Nothing else runs on a schedule: recaps happen when you ask. To see what the hook decided, read the last lines of `meeting-hook-filing.jsonl` in Skilled Transcriber's data folder.

**A new Skilled Transcriber release.** The app never updates itself. The fork's source is `app/`, edited directly, and the upstream project is an ideas reference only, so no command merges an upstream release. `bash scripts/app.sh status` shows the installed app and any staged build. To review an upstream change for an idea worth porting by hand, follow [`upstream-ideas.md`](./upstream-ideas.md).

**Testing the app by hand.** `app/manual-testing-playbook/manual-testing-playbook.md` holds one scenario per feature. Read its run rules and fixtures first. Then open one scenario, check its preconditions, follow its steps in Skilled Transcriber and finish with its undo line. Note `PASS`, `FAIL` or `SKIP` with one line of reason in `benchmark/reports/<date>--transcriber-app--<variant>/verdicts.csv` in this folder, with no meeting text and no names.

**Letting an agent check the app window.** An agent can look at the running Skilled Transcriber through `"$CLI" ui` instead of screen capture: Skilled Transcriber draws its own window into a picture and reports what is selected and what has the focus, so no window picker or recording prompt appears. It is off until you switch it on: quit Skilled Transcriber, run `defaults write com.skilled.transcriber TranscriberUIInspection -bool true` and open Skilled Transcriber again. Switch it off the same way with `defaults delete com.skilled.transcriber TranscriberUIInspection`. A picture can show your meetings, so it stays in a temporary folder and never goes into this repository.

**Testing the agent by hand.** `manual-testing-playbook/conversations/` holds scripted chats with Claude in this folder.
Read the conversation run rules in `manual-testing-playbook/manual-testing-playbook.md`, then start each chat with `claude --permission-mode manual` and deny every change to the library and anything that sends data out.
Record the id, the verdict and one line of reason as those rules say, never the reply.

---

## 6. IF SOMETHING LOOKS WRONG

After an update from a build with the former name, the first launch copies your library, settings, sign-ins and models once and leaves the old ones where they are. macOS treats the renamed app as a new one, so grant the microphone, Accessibility, screen recording, calendar and contacts access again when it asks, and add the typing input source again in System Settings. If another program still uses the earlier library, the app names it and waits for **Try again**. If the app reports two libraries, nothing was changed: quit and look at both folders, or choose the current one.

Run `bash sk-cli--skilled-transcriber/scripts/status.sh` and read the `FAIL` lines, or ask Claude "status". Every change Claude makes leaves a dated backup in Skilled Transcriber's data folder, so it can be undone.

---

## 7. PREVIEW A SCREEN IN XCODE

Xcode's SwiftUI canvas draws each preview from the shared debug sample library over a temporary folder. It never opens your real meetings, config or Keychain.

1. Open `app/native/Package.swift` in Xcode.
2. Wait for package resolution to finish.
3. Trust `LLMMacrosImplementation`, `MLXHuggingFaceMacros` and `SwiftTermBuildInfoPlugin` when Xcode asks. Each is asked once. An Xcode update may ask again.
4. Pick the `TranscriberAppCore` scheme. Package resolution resets it to `TranscriberNative-Package`, so check it after every resolve.
5. Open one of the view files in `app/native/sources/native-app/` and show the canvas. The first preview build compiles the whole package and takes minutes. The previews live in `design-system/organisms/sidebar-view.swift`, `meetings-view.swift`, `dictionary-view.swift`, `people-view.swift`, `meeting-templates-view.swift`, `meeting-chat-view.swift` and `settings-page.swift`.
6. "Unable to resolve module dependency" means packages are not resolved yet. It is not a code error.
