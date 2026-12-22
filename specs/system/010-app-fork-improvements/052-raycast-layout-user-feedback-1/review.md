---
title: "Design review of the four user feedback changes"
description: "The Opus high review of the meetings pane, meetings column, player row and People heroes, with must-fix and should-fix items."
trigger_phrases:
  - "052 design review"
  - "meetings column review"
importance_tier: "normal"
contextType: "general"
---

# Design review: 052 raycast-layout-user-feedback-1

Reviewer: Opus, read-only design review, 2026-12-12.
Inputs: `scratch/052.patch` (53 files), the code tree `~/transcriber-recovery/052` at `40385e5` plus the patch, the five side-by-side images in `~/transcriber-recovery/052-work/sbs/`, the copied `12b-people-action-panel.png`, the Raycast Style Reference `transcriber-app/design-system/styles/raycast/DESIGN.md` and `styles/mapping.md`. Nothing was built, tested or launched. File and line references are to the code tree `~/transcriber-recovery/052/transcriber-app/native/` unless a path says otherwise.

## Verdict

**Land after fixes.** Requests 1, 2 and 4 are met in code and in the images, and the work stays inside the landed Raycast language: the column reuses `transcriberField(chrome: .bare)` in `.transcriberListSearchBar()`, `TranscriberListRow` and `TranscriberListSectionHeader`; the player speed menu is the scope chip; the People heroes use amber only as an eyebrow and dot, which the color ledger allows. Request 3 is met for contrast and layout but not for "more color" (see "Open with the user"). Five defects block landing: the patch no longer applies once Chat 050 lands, one key silently flips a stored preference, the column appears on Chat-sourced meeting pages and breaks their way back, a hidden column has no visible way back, and one reference picture no longer shows what its caption says.

## Requests against the build

| Request | Code | Image | Result |
| --- | --- | --- | --- |
| 1. Pane: full notes as markdown, no cut, long People folded | `MeetingsDetailPane.notesMarkdown` drops the 1,200 cut and the plain-line flattening; the pane uses `MeetingNotesView(alignsToPageEdge: true, compact: true)` (LazyVStack, so long text stays cheap); `peopleSummary` folds to two names and "+N" | `1-meetings-pane-notes.png`: headings, bold, italic, quote bar, nested bullet, checkboxes with the green done tick, numbered list; "Avery Quinn, Jordan Vale +6" | Met |
| 2. Meetings column beside an open meeting | `meetings-column.swift`, `meetings-view.swift:408-470`: 240 pt, ⌥⌘↑/↓, ⌥⌘L, `@AppStorage("meetings_column_hidden")`, steps aside under 900 pt | `2-meeting-column.png`, `3-audio-player.png`: column level with the 48 pt header, open meeting on the selection plate; narrow shot drops it | Met, with must-fix 2, 3, 4 |
| 3. Player: more color, contrast, better layout, no coral | `meeting-recording-player-view.swift`: transport group with a 30 pt Mist play circle, Mist played bars, white 20 percent unplayed, white/gray time, scope chip, hover line and time tag | `3-audio-player.png`, `3b-audio-player-row.png` | Layout and contrast improved; no hue added. Partly met |
| 4. People: named and unnamed separated by heroes, amber "Action needed" first | `PeopleListLogic.sections` puts unnamed first; `PeopleSectionHero` (`people-view.swift:914`) | `4-people-heroes.png`, `12b-people-action-panel.png` | Met, with should-fix items |
| Search fields: shared pieces, caret only, no focus ring | Column search is the same `transcriberField(..., chrome: .bare)` inside `.transcriberListSearchBar()` as the Meetings list (`meetings-view.swift:667-677`) | Unfocused only | Met in code; focused state not seen |

## Must-fix

1. **The patch does not apply on top of Chat 050.** `git apply --check --cached scratch/052.patch` against the main tree's staged index (Chat 050) exits 1: `USER-GUIDE.md:32`, `assets/screenshots/screens/index.md:20`, and the binaries `01c-meetings-chat-panel.png` and `04c-meeting-chat-panel.png` fail. Chat 050 also replaces the Notes/Transcript segments in `meeting-detail-view.swift` with `TranscriberKeyedSegments`, so every 052 picture of a meeting page (04, 04b, 04c, 04d, 05, 06, 07, 09, 10, and 01c) shows the old header after landing. Fix: once 050 lands, regenerate the patch on the new main, merge the two `USER-GUIDE.md` and `index.md` hunks by hand, re-render the whole set from the combined tree, then rerun the gate twice, `check_set.py` and the checkers. Recheck the header meta truncation (limitation 2) with the new segments and the column together.

2. **⌥⌘L flips the stored choice while the window is too narrow to show the column.** `sources/native-app/meetings-view.swift:461-462` toggles `columnHidden` whatever the width, while `shows(width:hidden:)` is decided at `:411` inside the GeometryReader. Under 900 pt the press does nothing visible but stores `hidden = true`, so the column is gone when the window widens. Fix: pass `proxy.size.width` (or a `fitsColumn` flag) into `handleColumnKey`, and when the page is below `minimumPageWidth` return `true` without toggling. Add a case to `columnStepsAndHides`.

3. **The column appears on meetings opened from a Chat citation, and using it loses "Back to Chat".** `showMeetingChatSource` (`controller.swift:6832-6835`) routes through `showMeetingDocument` into `MeetingsView`, so the column draws beside a page whose back label is "Back to Chat" or "Back to Time Turner". A click in the column or ⌥⌘↑/↓ calls `showMeetingDocument` again, which sets `meetingChatDocumentTarget = nil` (`:6768`), and the way back to the chat is gone. The spec says the column belongs to the Meetings list path only. Fix at `meetings-view.swift:411`: `let columnAllowed = appState.meetingChatDocumentTarget == nil`, use it in `showsColumn`, and make `handleColumnKey` return `false` for all three keys when it is false.

4. **A hidden column has no visible way back.** Implementation summary limitation 1: only ⌥⌘L restores it, and the hide button's tooltip is the only place that names the key. One click hides, and restoring takes a chord most people will never find. Proposed fix, in order of value:
   - Add "Show meetings list ⌥⌘L" (and "Hide meetings list" when shown) to the meeting page's action panel under ⌘K, the place every former header action moved to in the Raycast pass (04b). `MeetingsView` can hand the row to the page through an optional extra action, so the page's own action list and tests stay unchanged.
   - When the column is hidden by choice and the page is 900 pt or wider, draw a 24 pt `.Skilled Transcriber(.quiet)` button at the leading edge of the meeting header, before "Meetings ›", with the same glyph as the column's hide button and the help "Show the meetings list (⌥⌘L)". Do not draw it when the width hides the column: there it would do nothing (see must-fix 2).
   - Give the column's hide button a glyph that differs from the main sidebar toggle. Both are `sidebar.left` today (`meetings-column.swift:74`, `sidebar-view.swift:21`), so two identical icons 180 pt apart act on different columns. `rectangle.leadinghalf.inset.filled` or `sidebar.squares.left` keeps the meaning without the clash.

5. **The 12b reference picture no longer shows what its caption says.** Unnamed voices now come first, so People opens on "Speaker 3" and `12b-people-action-panel.png` shows the voice panel (Name in meeting, Ask, Review older meetings, Voice settings, Forget all voices). The caption still reads "action panel open for the selected person: play, rename, merge, meetings, samples and forget" (`tests/transcriber-tests/screenshot-reference-render-tests.swift:743`, `transcriber-app/assets/screenshots/screens/index.md:68`). The person panel now has no reference picture. Fix: select `person:a` in the 12b fixture before opening the panel so the picture keeps the person actions, or recaption it and add a separate person-panel picture.

## Should-fix

Meetings column

- **The step keys walk a different order from the one on screen.** `handleColumnKey` builds the order from `scopedMeetings` with no query (`meetings-view.swift:466`, `meetings-column.swift:133`). The column filters by its own `@State query`, and the list's `selectedFilter`, `selectedSort` and `titleQuery` (still alive in `MeetingsView`) are ignored. After a filtered search, ⌥⌘↓ can jump to a row the column is not showing, and a list sorted oldest first is drawn newest first. Fix: lift the column query into `MeetingsView`, and build both the column groups and the step order from one presentation that takes the list's filter and sort plus the column query.
- **The column search field has no keyboard path.** Typing filters, but Return does nothing and the arrows do not move the plate. The landed lists open the first match on Return. Fix: `onSubmit` opens the first row of `groups`, and ↑/↓ in the field step like ⌥⌘↑/↓.
- **The column drops status.** `MeetingsColumnLogic.accessories` keeps only the time, so the live "Recording" chip (coral) and "Processing" chip (amber) vanish. The leading record icon remains, but processing has no cue at all. Fix: a 6 pt coral or amber dot before the time for live and processing meetings. The ledger allows dots, one status color per row.
- **Titles truncate hard at 240 pt**, at about 15 characters ("Halvik launch sta…", "Brennix Labs onbo…"). Options: 264 to 280 pt with the threshold moved to match, or a smaller 12 pt tertiary time accessory to give the title more room.
- **The placeholder ignores the folder.** The list says "Search Client projects…" in a folder (`meetings-view.swift:680-682`). The column always says "Search meetings…" (`meetings-column.swift:68`) while it lists only that folder. Reuse the same placeholder logic.
- **Reference pictures of the column render the wrong day headers.** `Fixture.open(meeting:)` (`screenshot-reference-render-tests.swift:479`) leaves `todayNow` nil, so the column groups against the real clock and shows "Thursday, 9 October" and "Wednesday, 8 October", where the app and the Meetings list show "Today" and "Yesterday". Set `todayNow` there as `showToday()` does.

Meetings list pane

- **The scroll position may carry over between meetings.** The pane's `MeetingNotesView` (`meetings-list-layout.swift:352`) has no identity per meeting, so arrowing from a long note scrolled halfway to a short one can open mid-document or clamp with a jump. Fix: `.id(meeting.id)` on the `MeetingNotesView`. This comes from reading the code: no live window was seen.
- **Negative padding to cancel the renderer's own inset.** `.padding(.top, -rem(10))` at `meetings-list-layout.swift:354` undoes part of the renderer's internal `spacing16` vertical padding. Give `MeetingNotesView` a `verticalInset` parameter (default `spacing16`) and pass 6 in the pane.
- **The "Notes" label competes with the first heading.** At `:336` it is 13/500 white, directly above a "## Summary" drawn at 14/600 white, which reads as two headings. Draw it like the fact keys (12 regular tertiary) or as the 11 pt section eyebrow.
- **"+6" is a 12 pt plain-text target with no hover feedback** (`.buttonStyle(.plain)`). The mapping's ghost link rule keeps Skilled Transcriber's fill feedback and 28 pt targets. Use the shared quiet or link button style.

Shared renderer (`meeting-notes-view.swift`)

- **Multi-line quotes draw a broken bar.** Each `>` line draws its own bar in an overlay (`:91-104`), and the page rhythm puts space between lines, so a three-line quote shows three dashes. Real summaries often quote more than one line. Fix: extend the bar by the line's rhythm spacing when the next line is also a quote, or group consecutive quote lines into one block. `>>` draws one bar with a literal `>`, which is fine for now.
- **What this means for the meeting page.** The quote branch is additive and sits after the headings and before the checkboxes. Checkbox toggling keys on `lineIndex`, which the quote branch does not touch, so toggles stay correct. Visible effect: existing notes that have lines starting with `>` now draw as quotes on every meeting page, and in page mode quote text keeps the body ink (`textSecondary`), so only the bar and the 12 pt inset mark it. That is acceptable. The renderer still has no `* ` or `+ ` bullets, `####`, `---` rules, fences or tables. The operator's template snapshot uses only `- `, `- [ ]` and `**`, so the risk is low, but notes that use those constructs will show literal markers in the pane now too.

Player

- **Unplayed bars are still faint.** White at 20 percent over the raised well is `#414143`: 1.84:1 against the well (it was 1.42:1). The waveform is the seek control, so 3:1 applies to its shape. White at 0.36 (`#676769`, the `borderStrong` alpha) reads 3.32:1 on the well and still 4.52:1 apart from Mist. Set `unplayedOpacity` to 0.36 (`meeting-recording-player-view.swift:555`) and the hover preview to 0.5 (`:614`; 5.30:1, 2.83:1 from Mist).
- The hover line (`:628`, white 70 percent, 1 pt) is close to the playhead (Mist, 2 pt). In `3b` they can still be told apart. A slightly lower alpha (0.5) or a 1 pt dash would separate "where I am" from "where I would go". Nit.

People

- **Hero counts ignore the search.** `hero(for:totalPeople:totalUnnamed:truncated:)` is given the totals (`people-view.swift:242`, `people-list-layout.swift:162-174`), so a search that leaves one person still reads "2 named voices" and can name a "Most heard" person who is not in the results. When a query is active, take the counts and the most-heard person from `section.items`, or write "1 of 2 named voices".
- **One action, three names, and a misleading key glyph.** The hero button says "Name next ↵" (`people-view.swift:951`), the action bar "Name voice ↵", the action panel "Name in meeting ↵". The ↵ in the hero is not a key cap and is true only while an unnamed voice is selected. Drop the ↵ from the hero button and use one verb across all three.
- **The copy is plural for one voice.** "1 unnamed voice" sits above "These voices were heard…" (`people-list-layout.swift:169`). Pick the copy by count.
- **A doc comment moved to the wrong struct.** The new `PeopleSectionHero` was inserted between `PeopleCard`'s comment and its declaration: `people-view.swift:910` ("The card every People section sits in…") now heads the hero, and `PeopleCard` at `:976` has none. Move the line back.
- Nits: the eyebrow tracking is 0.4 where Raycast's uppercase eyebrow is 0.8 px. The hero is a card-like block on `cornerMedium` (8): that matches the row plates and is defensible, but the mapping says cards are 16. Choose one and note it in the ledger.

## Search and Timeline: is leaving the column out right?

Yes, and the records should say what the code actually does. In-page Search and Timeline host their own `MeetingDetailView` (`dashboard-root-view.swift:522-547`), with "Back to Search" or "Back to Timeline". Their lists mix meetings with dictations, captures and search hits, so a library column there would disagree with the back target. A meeting opened from the global search panel (`global-search-panel.swift:774-781`) does go through `MeetingsView` with "Back to Meetings", so the column shows there, which is consistent. Chat-sourced pages are the exception to fix (must-fix 3). Correct the spec line "not from Search" to "not from in-page Search, Timeline or Chat; the search panel opens into Meetings and keeps it".

## Open with the user

- **"More color" on the player.** The build adds no hue: the ledger keeps hue off plain controls and coral was excluded. Contrast and layout clearly improved, but the user's word was color. Ask whether neutral Mist-on-dark meets the request. If not, a ledger row for played media is the only clean route (a status hue would claim a meaning it does not have), and it needs the operator's yes as amber did.

## Unconfirmed claims

- Gate twice at 2096 tests with only known flakes, `fork.sh build` ok, checkers at baseline, `check_set.py` PASS: from the packet's logs. Not rerun here (read-only brief).
- `git apply --check` exits 0 on a clean `40385e5`: not rerun. Against the staged Chat 050 index it exits 1 (run here, must-fix 1).
- Privacy: the five composites and `12b` show fixture names only (Avery Quinn, Jordan Vale, Speaker 3, example.com, invented titles). The other copied pictures were not opened.
- No focus ring on the column search field: inferred from the shared `.bare` chrome. No focused render was seen.
- Live hover scrubbing: only the preset-pointer render `06b` exists, as the summary says.
- Scroll-to-current on first appear in the column's `LazyVStack`, and the pane's scroll carry-over: read from the code, not observed.
- Two key monitors on one page: the page passes unknown keys and the column claims three. Inferred from the summary and `columnKeysAvoidMenuAndPage`, not exercised in a window.
