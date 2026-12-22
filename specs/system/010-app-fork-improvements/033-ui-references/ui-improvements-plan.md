# UI improvements plan from the reference library

Plan only. Nothing in it is built. Written on 2026-12-10 from the screenshots in this folder and a read of Skilled Transcriber's source and docs.

---

## 1. Summary

The biggest gaps, ordered by how often the operator meets them:

1. **A finished meeting hides your own notes.** Notes typed during a meeting feed the summary, then vanish from view. Only the AI notes show.
2. **The transcript reads as a two-sided chat.** "You" sits on the right and everyone else on the left. Names and times are 10 pt grey text. Nothing links a line to the audio.
3. **Review tools are thin.** There is no find inside a transcript, no skip or speed on the player, and a search hit opens the meeting at the top instead of at the match.
4. **Changing the template takes two trips through nested menus.** Pick a template in one submenu of "...", then run Re-summarize from another.
5. **During a meeting, notes and the live transcript are tabs.** One always hides the other.
6. **The meetings list is one flat list.** It has no day headers and no quick title filter.

Skilled Transcriber is already ahead of most references on the notch and floating indicators, meeting chat with citations, the People page, the Dictionary page and window zoom. This plan leaves those alone.

---

## 2. How to read this plan

- **Evidence labels.** "Source" means read in the code, with `file:line`. "Inferred" means not confirmed, and the line says what would confirm it.
- **Paths.** Source files sit in `transcriber-app/native/sources/native-app/` unless the path says otherwise. Reference images are full repo-relative paths.
- **Value.** High removes friction from a daily task. Medium helps weekly or occasional work. Low is rare.
- **Effort.** S is one or two view files and no data change. M is several files or a new shared model, still no schema change. L needs a schema, pipeline or model-output change.

### Rules every item follows

- Sizes come from theme tokens or `rem(_:)`. Check each new layout at 67, 100 and 200 percent with the window at its minimum (`transcriber-app/design-system/README.md` lines 41 to 73).
- Buttons use `TranscriberButtonStyle`. Two-way choices use `TranscriberSegmentedSwitch`. Hit targets are at least 28 pt. Honor Reduce Motion. Check Light, Dark and Ultra Dark (README lines 203 to 282).
- No text below the 11 pt metadata role (README lines 22 to 32).
- Each upstream file touched adds a line to `transcriber-app/fork/conversion/fork-delta.txt`, moves catalog anchors and raises the cost of the next upstream merge. Bundle changes per file (section 4).
- A persistence change first needs `transcriber-app/database-schema.md` (`transcriber-app/AGENTS.md`, SQLite and Local Data).
- Not re-proposed, because phase 032 shipped or decided them: the People page layout, the Dictionary page, the shared segmented switch, window zoom, the speaker picker keyboard and Add-person row, the label chevron and the "Voice samples" heading (`032-design-pass/implementation-summary.md`, `032-design-pass/decision-record.md` Q001 to Q019).
- Settled facts that bind this plan (`references/history-and-open-items.md`): Time Turner stays off (line 55). Imported transcripts name the operator instead of "You" (line 58). Re-transcription loses clock times and the microphone and call split (line 73). The Live tab shows the newest captions on top (design system README lines 160 to 164).

---

## 3. Improvements by surface

### 3.1 Meeting notes (finished meeting)

#### N1. Show my own notes next to the AI notes

- **For the user:** A finished meeting with typed notes gets a small "AI notes / My notes" switch above the notes. My notes shows what you wrote during the meeting. The switch hides when you wrote nothing.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/web/granola-r-01.webp` (a notes view switch beside "Enhanced")
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/humla-tree-01.png` (own notes in the main pane, AI summary beside them)
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-03.png` (a "My notes" panel)
- **Skilled Transcriber today:**
  - Source: a completed meeting shows `formattedNotes`. Manual notes show only for note-only meetings, Granola imports or a chat citation of manual notes (`meeting-detail-view.swift:2009-2015`, `2039-2042`).
  - Source: only Granola imports get a disclosure with the original manual notes (`meeting-detail-view.swift:804-808`).
  - Source: manual notes go to the summary as `manualNotesToRetain` (`meeting-summary-client.swift:294-300`). They shape the AI notes but are not shown.
- **Touches:** `meeting-detail-view.swift:800-851` (content branch), `854-865` (reuse the 032 switch style), `2009-2049` (notes source and export override).
- **Value / effort:** High / S.
- **Risks:** Export follows the shown source (`notesExportOverride`, `meeting-detail-view.swift:2046-2049`), so decide whether Export follows the switch (section 7). Inferred: the auto exporter does not read this view state, so the post-meeting export keeps the AI notes. Confirm in `meeting-markdown-auto-exporter.swift`. A second switch may crowd the compact header at 200 percent.

#### N2. Template picker and Regenerate on the notes toolbar

- **For the user:** Above the notes sits a "Template: Meeting" menu and a "Regenerate" button. Pick a template, press Regenerate, done. The "..." menu keeps the same items for keyboard users.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/meeting-notes/otter-ai-0686bdfe.jpg` ("Template: General" beside the tabs)
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/web/fathom-03.png` ("Change Template" beside the Summary heading)
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/transcript/fireflies-2ce22b6e.jpg` (a template menu right above the notes)
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-01.png` (template and language menu under the title)
- **Skilled Transcriber today:**
  - Source: after the meeting, Template and Re-summarize are two separate submenus of "..." (`meeting-detail-view.swift:1426-1474`).
  - Source: picking a template only stores `pendingTemplateID`. The summary runs from the second submenu (`meeting-detail-view.swift:1146-1157`, `936-958`).
  - Source: the notes toolbar holds only Copy (`meeting-detail-view.swift:1210-1238`).
  - Source: the inline template menu shows only while recording or processing (`meeting-detail-view.swift:1129-1144`).
  - `USER-GUIDE.md` line 30 lists this as the operator's first manual step.
- **Touches:** `meeting-detail-view.swift:1210-1238` (toolbar), `1129-1144` (show the inline menu after the meeting too), `1159-1207` (menu items, unchanged).
- **Value / effort:** High / S.
- **Risks:** Regenerate replaces the AI notes with no undo, so ship N5 with it. Keep the provider and model submenus in "..." so the toolbar stays short. Name the provider in the button's help text.

#### N3. Tick action items in the AI notes

- **For the user:** Checkboxes in the notes work. A click turns `- [ ]` into `- [x]` and saves.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/meeting-notes/otter-ai-0686bdfe.jpg`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/web/fathom-03.png`
- **Skilled Transcriber today:**
  - Source: checkbox lines render as static symbols (`meeting-notes-view.swift:65-68`).
  - Source: the renderer works line by line with a line index (`meeting-notes-view.swift:16-21`), so a click can map to one markdown line.
- **Touches:** `meeting-notes-view.swift:65-68`, `94-122` (a tappable row), `meeting-detail-view.swift:2020` (`saveNotes`).
- **Value / effort:** Medium / M.
- **Risks:** A regenerate resets every tick. The skill's recaps read the notes, so ticks start to mean something there (section 7). The tap target must not break text selection in the notes.

#### N4. Edit AI notes in the rich editor

- **For the user:** Edit opens the AI notes formatted, like your own notes, instead of raw markdown in a monospaced box.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/web/granola-r-01.webp`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/humla-tree-01.png`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/transcript/otter-ai-d45e2241.jpg` (inline edit with Done)
- **Skilled Transcriber today:**
  - Source: editing AI notes uses a plain `TextEditor` in 13 pt monospaced (`meeting-detail-view.swift:761-779`).
  - Source: manual notes already use `MarkdownRichTextEditor` with a formatting toolbar (`meeting-detail-view.swift:742-754`, `495-511`).
- **Touches:** `meeting-detail-view.swift:761-779`.
- **Value / effort:** Medium / S to M.
- **Risks:** Inferred: the rich editor keeps headings, lists and checkboxes, but may not keep every form the summary emits, such as tables. Test on real Meeting and Daily notes first. Keep the raw editor as an item in "...".

#### N5. Undo a regenerate

- **For the user:** After Regenerate, a quiet "Restore previous notes" action stays until you leave the meeting.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/humla-tree-01.png` ("Version history" under the notes)
- **Skilled Transcriber today:**
  - Source: Re-summarize from the menu runs at once, with no confirmation (`meeting-detail-view.swift:1438-1441` calls `beginSummary` at `936-958`).
  - Inferred: no notes history exists. A search for history and previous-version fields found none. Confirm in `transcriber-app/database-schema.md`.
- **Touches:** `meeting-detail-view.swift:936-958` (keep the old text in view state), the notes toolbar for the action.
- **Value / effort:** Medium / S for an in-session undo. L for a stored history.
- **Risks:** In-session only, so a relaunch loses it. The label must not promise more. A stored history is a schema change.

#### N6. Times on summary lines (later)

- **For the user:** Each summary point shows the time it came from. A click opens the transcript at that line.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-01.png`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/web/fathom-03.png`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/transcript/fireflies-2ce22b6e.jpg`
- **Skilled Transcriber today:**
  - Source: the chat citation path already highlights and scrolls to a range in notes or transcript (`meeting-detail-view.swift:192-204`, `828-843`).
  - Inferred: summaries carry no times. The templates would have to ask for them.
- **Touches:** the summary templates, `meeting-notes-view.swift`.
- **Value / effort:** Medium / L.
- **Risks:** It changes the notes text that the export, the post-meeting hook and the skill's recaps read. Model-written times can be wrong. Do it only after T3.

### 3.2 Transcript

#### T1. Speaker rows instead of chat bubbles

- **For the user:** Each turn starts with a small monogram, the speaker's name and the time, then the text, left-aligned in the reading column. Back-to-back lines from one speaker share one header. Unnamed speakers keep the "Who is this" menu on the name.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-02.png`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/transcript/otter-ai-d45e2241.jpg`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/transcript/grain-7cb848ca.jpg`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/refero/speakers-people/limitless-8852cc8c.jpg`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/meetily-03.png`
- **Skilled Transcriber today:**
  - Source: lines render as bubbles. "You" is right-aligned with an accent tint, all others left (`meeting-detail-view.swift:2667-2716`, `isUser` at `2468-2470`).
  - Source: name and time are 10 pt tertiary text (`meeting-detail-view.swift:2682-2693`), below the 11 pt metadata role.
  - Source: the parser accepts You, Others, Multiple speakers, Unknown speaker, Speaker N and Local speaker N as labels (`meeting-detail-view.swift:2529-2541`).
  - Inferred from the `isUser` test: imported transcripts, which name the operator by settled decision, put the operator's lines on the left with everyone else.
- **Touches:** `meeting-detail-view.swift:2616-2730` (transcript view and row). Reuse `PeopleMonogram` (`people-view.swift:550-574`).
- **Value / effort:** High / M.
- **Risks:** Leave the Live tab bubbles for now. The design system fixes only their order (README lines 160 to 164). Use neutral monograms, not a colour per speaker (section 5). The chat citation highlight targets one message id (`meeting-detail-view.swift:2660-2663`), so grouping must keep one id per line.

#### T2. Find in this transcript

- **For the user:** A search field above the transcript. It shows "3 of 12", steps with Return and Shift-Return, and tints each match. An "All speakers" menu narrows the view to one person.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/transcript/grain-7cb848ca.jpg` ("Search transcript")
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-02.png` (search plus a speaker filter)
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/transcript/fireflies-2ce22b6e.jpg` ("Find or Replace")
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/help/macwhisper-help-01.png` (Find and Replace as its own pane)
- **Skilled Transcriber today:**
  - Inferred: no find exists inside a meeting. A search for find fields, `searchable` and `NSTextFinder` in the meeting views found none.
  - Source: Command F opens global search (design system README lines 464 to 474).
  - Source: the transcript can already scroll to and tint one message (`meeting-detail-view.swift:2641-2663`).
- **Touches:** `meeting-detail-view.swift:2616-2664`, and the context row (`589-610`) for the field.
- **Value / effort:** High / M.
- **Risks:** Command F belongs to global search. Either keep the field mouse-first, or let Command F focus it when a transcript is open (section 7). Use a native text field for IME and dictation (README line 466).

#### T3. Play from a transcript line

- **For the user:** Hover a line and its time becomes a play link. A click plays the recording from there. While audio plays, the current line is tinted.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/transcript/fireflies-2ce22b6e.jpg` (linked times)
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/transcript/otter-ai-d45e2241.jpg`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-02.png` (the playing row tinted)
- **Skilled Transcriber today:**
  - Source: transcript times are clock times, meeting start plus the segment offset, written as `HH:mm:ss` (`transcript-formatter.swift:67-75`).
  - Source: a seconds-of-day parser for that prefix exists (`transcriber-app/native/sources/transcriber-core/speaker-backfill-service.swift:182-192`).
  - Source: the player keeps its `AVAudioPlayer` in private view state (`meeting-recording-player-view.swift:325-334`), so nothing else can seek it.
  - Source: the time text is selectable, not clickable (`meeting-detail-view.swift:2682-2687`).
- **Touches:** `meeting-recording-player-view.swift:325-479` (lift playback into a small shared model), `meeting-media-view.swift:82-84`, `meeting-detail-view.swift:2667-2716`.
- **Value / effort:** High / M. Needs P1 first.
- **Risks:**
  - The offset is the line time minus the meeting start. Inferred: pauses and resumed sessions shift it. The re-transcribe alert already warns that a resumed meeting's recording may cover only its latest session (`meeting-detail-view.swift:296`). Hide the link when the offset falls outside the audio.
  - Re-transcribed meetings lose clock times (history line 73). No time, no link.
  - A meeting that crosses midnight needs the date, not only the time of day.

### 3.3 Recording player

#### P1. Skip, speed and Space

- **For the user:** Back 15 seconds, forward 15 seconds and a speed menu (1x, 1.25x, 1.5x, 2x) beside play. Space plays or pauses when no text field has focus.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/transcript/otter-ai-d45e2241.jpg`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/transcript/fireflies-2ce22b6e.jpg`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/transcript/grain-7cb848ca.jpg`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-01.png` (a "1x" menu)
- **Skilled Transcriber today:**
  - Source: the player has play, a waveform scrubber and a time label (`meeting-recording-player-view.swift:337-385`).
  - Source: the player is created without rate support (`meeting-recording-player-view.swift:438-439`).
  - Inferred: no play shortcut exists. A search for play actions and keyboard shortcuts in the meeting views found none.
- **Touches:** `meeting-recording-player-view.swift:337-479`.
- **Value / effort:** High / S.
- **Risks:** `AVAudioPlayer` needs `enableRate` set before `prepareToPlay`. Space must not steal input from the notes editor or the chat composer. Keep the player in the header (section 5).

### 3.4 Live recording

#### L1. Notes and live transcript side by side

- **For the user:** In a wide window your notes and the live transcript sit side by side. In a narrow window the Notes and Live tabs stay as they are.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-03.png`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/live-recording/notion-c34214cd.jpg` (Notes and Transcript in one card)
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/humla-tree-01.png`
- **Skilled Transcriber today:**
  - Source: notes and Live share one space and swap by opacity (`meeting-detail-view.swift:657-733`).
  - Source: the switch is a custom underline tab pair (`meeting-detail-view.swift:876-894`).
  - Source: a wide and compact layout helper exists (`ResponsiveHorizontalLayout`, `meeting-detail-view.swift:60-76`).
- **Touches:** `meeting-detail-view.swift:650-733`, `876-894`.
- **Value / effort:** High / M.
- **Risks:** Scale the width breakpoint with `rem` (README lines 62 to 63). The Live rules stay: newest on top, a held snapshot while reading, a "New messages" action (README lines 160 to 164). The window minimum is 520 by 600 at 100 percent, so side by side is for wide windows only.

#### L2. Mark this moment

- **For the user:** A "Mark" button in the recording header adds a notes line that starts with the current time, such as "[14:03] ". You type after it.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-03.png` (a Bookmark button and timed note lines)
- **Skilled Transcriber today:**
  - Source: the recording header holds status, pause, stop and discard (`meeting-detail-view.swift:1292-1316`).
  - Source: the notes editor takes heading, bold, bullet and checkbox commands (`meeting-detail-view.swift:495-511`, `markdown-rich-text-editor.swift:16-18`).
  - Source: manual notes reach the summary (`meeting-summary-client.swift:294-300`), so marks become summary context.
- **Touches:** `meeting-detail-view.swift:1292-1316`, `markdown-rich-text-editor.swift:16-18` (a new command kind).
- **Value / effort:** Medium / S.
- **Risks:** Pick a shortcut that clashes with neither Bold nor the dictation hotkey. Write the same clock time the transcript uses, so T3 can link it later.

#### L3. Recording state in the sidebar

- **For the user:** While a meeting records, the Meetings row in the sidebar shows a red dot and the elapsed time. A click returns to the live meeting.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/help/otter-help-03.jpg` (a mini recorder at the bottom of the sidebar)
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/live-recording/notion-c34214cd.jpg` (a floating mini card)
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-03.png` (timer at the top, "Recording" in the list)
- **Skilled Transcriber today:**
  - Source: the Meetings row shows icon, label, expand and new-folder actions (`sidebar-view.swift:416-481`).
  - Inferred: nothing in the sidebar reflects recording. A search for recording state in `sidebar-view.swift` found none.
  - Source: the active-meeting banner shows only on the Meetings page (`meetings-view.swift:357-358`).
- **Touches:** `sidebar-view.swift:416-481`.
- **Value / effort:** Medium / S.
- **Risks:** The notch and floating indicator already show recording system-wide, so this gap is in-window only. The icon-only sidebar needs the dot too. No pulse: a static dot and a number keep Reduce Motion intact. Use `recording` for the dot only (README line 193).

### 3.5 Meetings library

#### M1. Day headers

- **For the user:** The list groups meetings under Today, Yesterday and dated days, like the Timeline does.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/meetings-library/fireflies-de4574c9.jpg`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/meetings-library/grain-5e5946ea.jpg`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/help/otter-help-03.jpg`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/refero/meetings-library/limitless-1dd8e4c3.jpg`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/Skilled Transcriber-01.png` (Skilled Transcriber's own Timeline with TODAY and YESTERDAY)
- **Skilled Transcriber today:**
  - Source: past meetings render as one flat `LazyVStack` (`meetings-view.swift:366-387`).
  - Source: Coming Up already groups by day with Today and Tomorrow labels (`meetings-view.swift:501-544`).
- **Touches:** `meetings-view.swift:366-387`, `MeetingBrowserLogic.presentation` (`meetings-view.swift:78-111`).
- **Value / effort:** High / S.
- **Risks:** Oldest-first sort must group in the same order. A locale change must redraw the headers (`localeChangeVersion`, `meetings-view.swift:403-405`).

#### M2. Filter by title

- **For the user:** A small field in the list header filters the meetings in view by title as you type. Global search stays on Command F.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/meetings-library/grain-5e5946ea.jpg` ("Filter by title")
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/meetings-library/fireflies-de4574c9.jpg`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-01.png`
- **Skilled Transcriber today:** Source: the header holds an origin picker, sort and a date filter, and no text filter (`meetings-view.swift:757-823`).
- **Touches:** `meetings-view.swift:757-823`, `78-111`.
- **Value / effort:** Medium to High / S.
- **Risks:** Two search boxes can confuse. Label it "Filter by title" so it reads as narrower than global search. Use a native text field.

#### M3. Participants on rows

- **For the user:** Each row shows up to three monograms and "+N" for the people in the meeting.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/help/otter-help-03.jpg`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/meetings-library/grain-5e5946ea.jpg` (participant count)
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/web/fathom-03.png`
- **Skilled Transcriber today:**
  - Source: rows show title, status, time, duration, folder and a preview (`meeting-list-item-view.swift:69-147`).
  - Source: participants load per meeting inside the detail view (`meeting-participants-view.swift:21`, used at `meeting-detail-view.swift:617-620`).
- **Touches:** `meeting-list-item-view.swift:94-122`, a batched read in the controller.
- **Value / effort:** Medium / M.
- **Risks:** One read per row would stall a long list. It needs one batched query off the main actor (`transcriber-app/AGENTS.md`, Ask Meetings, on main-actor work).

#### M4. Empty states that act

- **For the user:** When filters hide every meeting, the empty state offers "Clear filters". When there are no meetings, it offers Quick Note and Import audio.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/empty-states/lightfield-3df16f5a.jpg` (a filter chip with a clear button, and an action)
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/empty-states/grain-d28bd909.jpg`
- **Skilled Transcriber today:**
  - Source: the empty state is an icon, a title and a hint, with no button (`meetings-view.swift:1040-1083`).
  - Source: the hint says to start a recording from the menu bar, while a Quick Note button sits on the same page (`meetings-view.swift:1080-1082`, `422-475`).
- **Touches:** `meetings-view.swift:1040-1083`.
- **Value / effort:** Medium / S.
- **Risks:** None found beyond using `.Skilled Transcriber(.secondary)` buttons.

### 3.6 Coming Up

#### C1. Time until start

- **For the user:** Coming Up rows read "in 12 min" or "now" next to the time range.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/live-recording/notion-c34214cd.jpg` ("In 3 min")
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/help/tldv-help-01.png`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/web/granola-02.webp`
- **Skilled Transcriber today:** Source: rows show a title and an `HH:mm` range (`meetings-view.swift:583-592`, `649-656`).
- **Touches:** `meetings-view.swift:576-629`.
- **Value / effort:** Medium / S.
- **Risks:** A minute timer must not rebuild the list. Source: the time format is a fixed `HH:mm` (`meetings-view.swift:649-651`), so a 12-hour locale still sees 24-hour times. Fix it in the same pass if that matters.

#### C2. Last meeting with these people

- **For the user:** A Coming Up row, and a live meeting's header, offer "Last meeting with these people" when one exists. A click opens that meeting's notes.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/web/fathom-03.png` ("Previous call")
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/minutes-02.png` ("Related prior meeting loaded")
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/refero/permissions-onboarding/limitless-82fc2024.jpg` (meeting prep)
- **Skilled Transcriber today:**
  - Source: related meetings by shared people exist, but only as a footer under finished notes (`meeting-detail-view.swift:2547-2614`, used at `833`).
  - Source: calendar events carry attendees (`google-calendar-client.swift:9-22`).
- **Touches:** `meetings-view.swift:576-629`, `meeting-detail-view.swift:1092-1127` (recording context row).
- **Value / effort:** Medium / M.
- **Risks:** The design system says a calendar link means an invitation, not attendance (README lines 497 to 498). Word calendar rows as "Last meeting with these invitees". Inferred: matching attendees to participants may be loose.

### 3.7 Speakers and people

#### PP1. One look for both People surfaces

- **For the user:** The People list under Meetings uses the same monograms, cards and error lines as the People page. A person links to their voice samples, and a voice links back to its meetings.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-01.png` (People as one place)
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/refero/speakers-people/limitless-8852cc8c.jpg`
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/speakers-people/otter-ai-0f065cf5.jpg`
- **Skilled Transcriber today:**
  - Source: the Meetings People directory uses a rounded-border field, generic person icons and plain error text (`meetings-view.swift:1136-1137`, `1199-1213`, `1218-1223`).
  - Source: the People page has `PeopleCard`, `PeopleMonogram` and `PeopleErrorLine` (`people-view.swift:513-600`).
  - Source: global search person rows use the same generic icon (`global-search-panel.swift:410-425`).
  - Source: 032 changed only the switch above the directory (`meetings-view.swift:335-341`).
- **Touches:** `meetings-view.swift:1088-1250`, `global-search-panel.swift:410-425`.
- **Value / effort:** Medium / S for the look. M for the cross-links.
- **Risks:** Inferred: a calendar or contact participant and a voice person are not always one record, so the link may need a match step. The People page design belongs to 032. Reuse its parts and do not change them.

#### PP2. Listen before naming

- **For the user:** The "Who is Speaker 2?" picker has a play button that plays that speaker's first clear line.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/refero/speakers-people/limitless-8852cc8c.jpg` ("Listen to an audio preview")
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/speakers-people/descript-6f01d6e3.jpg`
- **Skilled Transcriber today:**
  - Source: the picker holds a title, a search field, a list and Cancel, with no audio (`meeting-speaker-assignment-view.swift:286-330`).
  - Source: a sample player exists, but only on the voice detail page (`person-voice-detail-view.swift:15`).
- **Touches:** `meeting-speaker-assignment-view.swift:286-330`, the shared playback model from T3.
- **Value / effort:** Medium to High / M.
- **Risks:** The same offset problems as T3. No recording, no button. Inferred: the microphone and call channels may be separate files.

### 3.8 Search

#### S1. Open a hit at the match

- **For the user:** Opening a meeting from search scrolls to the matching line and tints it, in notes or transcript.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/search/fireflies-1be334c3.jpg` (hits listed per meeting)
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/search/grain-10ec9c4f.jpg` (matches tinted in the transcript)
- **Skilled Transcriber today:**
  - Source: a meeting hit clears the document target and opens the meeting at the top (`global-search-panel.swift:506-514`).
  - Source: the detail view already highlights and scrolls for chat citations (`meeting-detail-view.swift:192-204`, `828-843`; `meeting-notes-view.swift:31-38`).
- **Touches:** `global-search-panel.swift:504-514`, `meeting-detail-view.swift:800-851`, the search result type.
- **Value / effort:** High / M.
- **Risks:** Do not reuse the chat citation target as it is. It shows a "Referenced passage" box (`meeting-detail-view.swift:192-204`) and a "Back to Chat" label (`meetings-view.swift:293-297`). Add a search target. If the text changed since indexing, open at the top, as citations do.

#### S2. Tint the query in excerpts

- **For the user:** Search excerpts tint the matched words. A meeting with several hits says "3 matches".
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/search/fireflies-1be334c3.jpg` ("2 instances", tinted words)
- **Skilled Transcriber today:** Source: the excerpt is plain text (`global-search-panel.swift:436-437`).
- **Touches:** `global-search-panel.swift:428-451`.
- **Value / effort:** Medium / S.
- **Risks:** Tint with a fill such as `surfaceSelected`, not accent-coloured text, to stay inside the contrast roles (README lines 183 to 199). Word stems may not match what the index matched.

### 3.9 Processing

#### PR1. Name the processing step

- **For the user:** A meeting being processed says what is happening: "Transcribing", "Naming speakers", "Writing notes with Meeting".
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/live-recording/fireflies-7e30f94f.jpg` ("Your summary is being crafted")
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/refero/meeting-notes/krisp-03fec885.jpg` ("Preparing your action items")
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/help/fireflies-help-02.png` (a status per meeting)
- **Skilled Transcriber today:**
  - Source: the label is "Processing" (`meeting-status-display.swift:12-13`).
  - Source: the stages exist: stopping capture, transcribing, diarizing, cleaning audio, generating a title, summarizing (`meeting-session.swift:151-157`).
  - Source: the controller keeps them in a private dictionary (`controller.swift:996`, `11597-11610`).
- **Touches:** `controller.swift` (publish the stage per meeting), `meeting-status-display.swift`, `meeting-detail-view.swift:1267-1289` (status chip), `meeting-list-item-view.swift:294` (row badge).
- **Value / effort:** Medium / M.
- **Risks:** The filing hook runs outside the app, so "Filing" cannot be shown. Publish only on a real stage change, so views do not redraw for nothing.

### 3.10 Settings

#### ST1. Search settings

- **For the user:** A field at the top of Settings finds a setting by name and jumps to its pane and row.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/help/macwhisper-help-01.png` (search above the settings panes)
- **Skilled Transcriber today:**
  - Inferred: Settings has no search. A search of `settings-view.swift` for a query field found none.
  - Source: Settings is one view of 4,443 lines (`settings-view.swift:99` onward).
  - Source: persistent settings are defined once in a catalog with labels (`transcriber-app/AGENTS.md`, Finite Settings; `settings-definitions.swift`).
- **Touches:** `settings-view.swift`, `settings-definitions.swift` (read only).
- **Value / effort:** Low to Medium / M.
- **Risks:** Settings outside the catalog, such as free text and credentials, will not be found. Inferred: the operator changes settings rarely and mostly through the agent, which backs up first (`AGENTS.md`, Boundaries and Strict Sequence step 2). Reuse the cancellable tour scroll for the jump (`transcriber-app/AGENTS.md`, Finite Settings).

### 3.11 Chat

#### CH1. Catch me up during a meeting (check first)

- **For the user:** While recording, a "Catch me up" chip asks chat for a short recap of the meeting so far.
- **References:**
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/ai-chat/zoom-98769eca.jpg` ("Catch me up")
  - `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/minutes-02.png`
- **Skilled Transcriber today:**
  - Source: quick actions are My next steps, Decisions, Draft follow-up and Weekly recap (`meeting-chat-quick-action.swift:14-17`).
  - Inferred: chat may not see a live transcript until it is saved. Confirm in `transcriber-app/docs/meeting-chat-architecture.md` before any design work.
- **Touches:** `meeting-chat-quick-action.swift`.
- **Value / effort:** Medium / M, if the live transcript is reachable.
- **Risks:** The chat rules forbid keyword routing and a new tool per question (`transcriber-app/AGENTS.md`, Ask Meetings). A quick action is a prompt preset with a scope, which fits those rules. The text goes only to the operator's chosen backend.

### 3.12 Surfaces with no change recommended

- **Dictionary.** The screen already adds, edits, tags, filters and deletes words (`transcriber-app/feature-catalog/feature-catalog.md` lines 2207 to 2211). 032 added the Suggestions section and the words table. The Krisp vocabulary page (`specs/system/010-app-fork-improvements/033-ui-references/screens/refero/dictionary/krisp-8dd8ef19.jpg`) adds only an A to Z index.
- **Dictation.** Most dictation references are marketing art. The Evernote sheet (`specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/dictation/evernote-85888496.jpg`) is a consent prompt. Skilled Transcriber's indicator rules go further (README lines 146 to 168).
- **Time Turner and screen history.** Time Turner stays off by settled decision (history line 55).
- **Onboarding and permissions.** One operator, onboarding done, and the permission recovery rules are already detailed (README lines 101 to 145).
- **Settings layout.** Grouped cards with aligned control columns already match the better references (`specs/system/010-app-fork-improvements/033-ui-references/screens/help/macwhisper-help-01.png`, `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/meeting-transcriber-11.png`).
- **Chat scope.** The scope picker in the Voicenotes reference (`specs/system/010-app-fork-improvements/033-ui-references/screens/refero/app-voicenotes/voicenotes-00608917.jpg`) already exists (README lines 521 to 532).

### 3.13 Seen in source, not from the references

Two design system misses, kept out of the ranking:

- Text below the 11 pt floor. Source: transcript name and time at 10 pt (`meeting-detail-view.swift:2684`, `2691`). Source: Coming Up weekday and "Add to folder" at 10 pt (`meetings-view.swift:570`, `614`). Source: the meeting row status badge at 10 pt (`meeting-list-item-view.swift:296`). T1 fixes the first.
- Source: Copy and Export draw their own accent fill instead of `TranscriberButtonStyle` (`meeting-detail-view.swift:1214-1235`, `1398-1415`), against README lines 205 to 209.

---

## 4. Ranked top 10

Score is value points divided by effort points. Value: High 4, Medium to High 3, Medium 2, Low 1. Effort: S 1, M 2, L 4. Ties go to the higher value, then to the more frequent task.

| Rank | Item | Value | Effort | Score | Why here |
|---|---|---|---|---|---|
| 1 | N2. Template picker and Regenerate on the notes toolbar | High | S | 4 | The operator's first manual step, cut from two menu trips to one click |
| 2 | M1. Day headers in the meetings list | High | S | 4 | Every visit to Meetings, and the grouping code already exists for Coming Up |
| 3 | N1. My notes next to AI notes | High | S | 4 | Your own notes come back after every meeting you typed in |
| 4 | P1. Skip, speed and Space on the player | High | S | 4 | Cheap, and it unblocks T3 and PP2 |
| 5 | M2. Filter by title | Medium to High | S | 3 | Finds a known meeting without opening global search |
| 6 | T1. Speaker rows instead of chat bubbles | High | M | 2 | Fixes how multi-speaker and imported transcripts read |
| 7 | T2. Find in this transcript | High | M | 2 | The main review task in a long meeting |
| 8 | S1. Open a search hit at the match | High | M | 2 | Reuses the citation highlight that already works for chat |
| 9 | L1. Notes and live transcript side by side | High | M | 2 | Ends the tab swap during every recorded meeting |
| 10 | T3. Play from a transcript line | High | M | 2 | Joins text and audio. Needs P1 first |

Next in line, all score 2 at Medium value: N5 (ship it with N2), L2, S2, M4, L3, C1.

Bundles that keep fork churn down, one file group per change:

- `meeting-detail-view.swift` notes: N1, N2, N5.
- Player and transcript: P1, T3, then T1 and T2.
- `meetings-view.swift`: M1, M2, M4, C1.
- `global-search-panel.swift`: S1, S2.

---

## 5. Patterns not to adopt

| Pattern | Seen in | Reason |
|---|---|---|
| A player bar docked along the bottom of the window | `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/transcript/fireflies-2ce22b6e.jpg`, `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-02.png` | The persistent chat composer owns the bottom edge (README lines 356 to 367). Keep the player in the header and give it P1's controls |
| A colour per speaker | `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/speakers-people/descript-6f01d6e3.jpg`, `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-02.png` | Accent-hued text must reach 6:1 and derives from the one saved accent (README lines 183 to 199). A speaker palette needs its own checks in three themes. Neutral monograms give identity without that cost |
| Talk-time lanes, coaching metrics and scorecards | `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/transcript/grain-7cb848ca.jpg`, `specs/system/010-app-fork-improvements/033-ui-references/screens/web/fathom-03.png` | Sales coaching for teams. Low value for one operator's own meetings |
| AI chapters on the waveform | `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-01.png` | Another model call and a new stored artifact per meeting. The template already structures the notes. Revisit after T3 |
| A mind map view | `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-01.png` | No task in the operator's flow needs it |
| Share links, Post to Slack, comments, invites, teammates | `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/meeting-notes/otter-ai-0686bdfe.jpg`, `specs/system/010-app-fork-improvements/033-ui-references/screens/web/granola-r-01.webp` | Meeting content stays in this folder, Skilled Transcriber and the chat (`AGENTS.md`, Boundaries) |
| A bot that joins the call | `specs/system/010-app-fork-improvements/033-ui-references/screens/help/tldv-help-01.png` | Skilled Transcriber records locally. A bot is a different product |
| Thumbs up or down on summaries and transcripts | `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/ai-chat/zoom-98769eca.jpg`, `specs/system/010-app-fork-improvements/033-ui-references/screens/refero/speakers-people/limitless-8852cc8c.jpg` | No one receives the signal in a local app |
| A "Get started" checklist with progress in the sidebar | `specs/system/010-app-fork-improvements/033-ui-references/screens/refero/permissions-onboarding/limitless-82fc2024.jpg` | Onboarding is done, and permission recovery has its own rules |
| A template builder made of checkable sections | `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/templates/fireflies-70a152a5.jpg` | The two meeting templates are prompts kept in `assets/config-snapshot/`. A builder changes the template model for no daily gain |
| A full week calendar | `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/calendar-upcoming/amie-6b0ca457.jpg` | Skilled Transcriber is not a calendar. Coming Up covers the need |
| Bulk select and move in the meetings list | `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/meetings-library/fireflies-de4574c9.jpg` | The post-meeting hook and "file my new meetings" do the filing (`USER-GUIDE.md` §5) |
| A mic level meter in the window | `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-03.png`, `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/meetily-03.png` | The notch and floating indicator carry a live waveform while dictating (README lines 146 to 155). Inferred: they also show audio activity during a plain recording. Confirm before ruling this out for good |
| Live copilot alerts and agent proposals | `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/minutes-02.png` | Constant model calls during a meeting. The chat rules bound retrieval to a captured turn (`transcriber-app/AGENTS.md`, Ask Meetings) |
| The newest live line at the bottom | `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/meetily-03.png` | The design system puts the newest captions on top in the Live tab (README lines 160 to 164) |
| Filler words underlined in the transcript | `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/speakers-people/descript-6f01d6e3.jpg` | A media editing aid. It adds noise to reading a meeting |
| Serif display titles | `specs/system/010-app-fork-improvements/033-ui-references/screens/web/granola-r-01.webp`, `specs/system/010-app-fork-improvements/033-ui-references/screens/oss/shiyin-01.png` | Nunito Sans is the app-wide family (README lines 15 to 20) |
| Upgrade bars, trial banners, many "New" labels | `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/meetings-library/fireflies-de4574c9.jpg`, `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/meeting-notes/zoom-22f5c268.jpg` | The design system allows one static New badge per major feature (README lines 534 to 544) |
| Illustrated empty states | `specs/system/010-app-fork-improvements/033-ui-references/screens/mobbin/empty-states/grain-d28bd909.jpg` | A symbol and two lines already do the job. Art adds weight, not information. M4's actions help more |

---

## 6. What was sampled and what was skipped

66 of the 538 image files were viewed.

**Viewed:**

- mobbin (20): transcript `otter-ai-d45e2241`, `fireflies-2ce22b6e`, `grain-7cb848ca`. Meeting-notes `otter-ai-0686bdfe`, `zoom-22f5c268`. Meetings-library `fireflies-de4574c9`, `grain-5e5946ea`. Live-recording `fireflies-7e30f94f`, `notion-c34214cd`. Speakers-people `descript-6f01d6e3`, `otter-ai-0f065cf5`. Search `grain-10ec9c4f`, `fireflies-1be334c3`. Ai-chat `zoom-98769eca`, `fireflies-49fbc99e`. Empty-states `grain-d28bd909`, `lightfield-3df16f5a`. Calendar-upcoming `amie-6b0ca457`. Templates `fireflies-70a152a5`. Dictation `evernote-85888496`.
- refero (12): transcript `krisp-7b9cdd52`. Speakers-people `limitless-8852cc8c`, `descript-944e2b76`. Settings `linear-068eb844`. Dictionary `krisp-8dd8ef19`. Permissions-onboarding `limitless-82fc2024`. Meetings-library `limitless-1dd8e4c3`. App-krisp `krisp-167ea6a6` (a help-center page, not app UI). App-voicenotes `voicenotes-00608917`. Templates `sana-ai-1ec751f0`. Screen-history `memotron-566af3d2`. Meeting-notes `krisp-03fec885`.
- oss (16): `Skilled Transcriber-01`, `transcriber-tree-01`, `transcriber-tree-03`, `transcriber-tree-05`, `minutes-02`, `anarlog-tree-01`, `anarlog-tree-02`, `meetily-03`, `meetily-07`, `shiyin-01`, `shiyin-02`, `shiyin-03`, `humla-tree-01`, `openwhispr-tree-01`, `meeting-transcriber-11`, `biscotti-01`.
- web (12): `transcriber-upstream-03`, `transcriber-upstream-04`, `granola-02`, `granola-03`, `granola-r-01`, `wispr-flow-02`, `wispr-flow-04`, `superwhisper-01`, `fathom-03`, `tldv-03`, `hedy-04`, `notion-meeting-notes-03`.
- help (6): `granola-help-01`, `superwhisper-help-03`, `macwhisper-help-01`, `otter-help-03`, `fireflies-help-02`, `tldv-help-01`. All nine `superwhisper-help` files share one size and one dimension, so they are one banner.

**Strongest sources:** Shiyin (a native Mac app, closest to Skilled Transcriber), Otter, Fireflies and Grain for notes, transcript and player, and Fathom for template and action items.

**Skipped, with reason:**

- `pages/` (16 files): full-page captures 4,256 to 15,492 px tall, unreadable at display size, and layout and copy context only.
- Marketing art: the Skilled Transcriber tree installer and background images, Anarlog art, upstream web logos, Wispr Flow, Superwhisper web, Hedy, tl;dv web and a Notion photo. Several of these were opened before they were recognised. The rest of the same sets were skipped.
- All 20 GIFs. Screen recordings too large to read as one frame: `oss/meetily-02.gif` (9 MB), `oss/meetily-04.gif` (15.5 MB), `help/krisp-help-03.gif` (16.7 MB), `help/krisp-help-02.gif`, `help/otter-help-13.gif`, `web/macwhisper-04.gif`, `oss/meeting-transcriber-01.gif`, `oss/minutes-01.gif`, `oss/meetily-tree-02.gif`. Small files under 5 KB, likely icons: `oss/meeting-transcriber-02.gif` to `-10.gif`. Also `oss/anarlog-01.gif` and `oss/transcriber-tree-12.gif`.
- Not sampled, judged to repeat patterns already seen: the mobbin `app-*` sets, the mobbin settings, dictionary and permissions-onboarding groups, the refero ai-chat, live-recording, search, calendar-upcoming, empty-states, dictation and app-limitless groups, most help images beyond one per product, the web sets for Bluedot, Circleback, Fellow, Fireflies, Jamie, Krisp, MacWhisper, Meetily, Notta, Otter, Read AI, Shiyin, Talat, Tactiq, Yogurt and OpenWhispr, and `oss/yogurt`.
- What that costs: a pattern found only in an unsampled set could be missing here. The heaviest surfaces (notes, transcript, library, live recording) each drew on at least three sources.

---

## 7. Open questions for the operator

1. In a meeting, should Command F focus the transcript find field, or stay with global search only? (T2)
2. When "My notes" is showing, should Export write your notes or the AI notes? (N1)
3. Should a ticked action item (N3) count as done in the agent's "what's open for me"? That changes how recaps read the notes.
4. Side by side during recording (L1): on by default in wide windows, or opt-in?

### Answers (operator, 2026-12-10)

1. Command F focuses the transcript find field when a meeting is open. Global search keeps its own shortcut.
2. Export writes whichever notes are showing. Whether the auto exporter reads view state is still unverified, so check it before building N1.
3. A ticked action item counts as done in open-items answers and recaps.
4. Side by side is on by default in wide windows. Narrow windows keep tabs.

Build order: the notes bundle first. That is the template menu with Regenerate, the My notes / AI notes switch, and an undo for Regenerate.
