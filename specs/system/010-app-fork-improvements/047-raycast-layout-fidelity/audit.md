---
title: "Raycast layout fidelity audit"
description: "The approved Raycast mockups measured against what Skilled Transcriber draws, a ranked gap list, and the Phase 2 result with mockup, before and after comparisons."
trigger_phrases:
  - "raycast fidelity audit"
  - "Skilled Transcriber mockup gap list"
importance_tier: "normal"
contextType: "research"
---
# Raycast layout fidelity audit

Phase 1 of the fidelity pass: the approved mockups against what Skilled Transcriber draws at d5120de, plus the step 4 draft (search and sidebar). No source was changed.

## 1. How this was measured

- **Mockups.** Each mock in the approved layout page was rendered alone at its native 980 by 640 point size, 2x, with headless Chrome: `~/transcriber-recovery/047-work/mock/{meetings,detail,dictations,people,search,settings,optA}.png`. Sizes, colors and radii below come from the page CSS.
- **Real app.** `screencapture -l` of the running main window worked (screen recording is allowed). The window was showing a real meeting, so the capture stays at `~/transcriber-recovery/047-work/real/main-now.png` and never goes in the repo. Nothing was clicked, so only the meeting detail screen of the real app was seen.
- **Harness.** A fresh render of d5120de from the scratch clone `~/transcriber-recovery/047` into `~/transcriber-recovery/047-work/before/` (103 pictures, `Test run with 1 test in 1 suite passed after 289.625 seconds`). The step 4 draft was applied in a side worktree (since removed) to read its pictures; the side by side images keep what it showed.
- **Side by side** (mockup left, app right, same height): `~/transcriber-recovery/047-work/sbs/`.

| Screen | Side by side |
| --- | --- |
| Meetings list with Today band | `sbs/meetings-today.png`, `sbs/meetings-list.png` |
| Action panel | `sbs/meetings-action-panel.png`, `sbs/detail-action-panel.png` |
| Meeting detail (harness) | `sbs/detail.png` |
| Meeting detail (real app) | `sbs/detail-real.png` (real content, local only) |
| Dictations | `sbs/dictations.png` |
| Timeline | `sbs/timeline.png` |
| Global search (step 4 draft) | `sbs/search-046.png` |
| Sidebar (step 4 draft) | `sbs/sidebar-046.png` |

## 2. Harness against the real app

These are why a harness picture can look closer to the mockup than the app a person sees.

1. **Title bar band.** The real window has an opaque 32 point system title bar, `#1d1d1d`, with the traffic lights, across sidebar and content. The harness draws the content only, so it never shows. The mockup has no title bar at all: the sidebar and the search field start at the top edge. The window sets `titlebarAppearsTransparent = false` on purpose (a comment says the transparent bar followed the OS theme), which predates the Dark-only appearance.
2. **Wide windows.** The real window is 1753 points wide. The detail document is a centered column of about 720 points with wide empty gutters; the harness is 1225 wide and the column fills it. The mockup's document runs full width at 28 point padding.
3. **Greeting.** The real sidebar shows a two-line greeting under the logo; the harness has none. The mockup has none.
4. **Audio player.** A real meeting with audio adds a 56 point player under the header, so the header block is about 200 points tall before the first line of notes. Harness 04 has no audio.
5. **Committed screenshots are partly stale.** 20 of 103 committed pictures differ from a fresh d5120de render (settings, people, insights, shortcuts, about, time turner, 46 global search: the 46 layout shifts by 17 points). The pictures for 01, 02, 04, 14 and 15 match exactly.
6. Colors agree between harness and real: content `#07080a`, sidebar `#040506`, action bar `#111214`, selected sidebar row `#252628`.

## 3. Gap list, most visible first

"Mock" is the approved mockup, "App" is d5120de (or the step 4 draft where noted).

### Everywhere

| # | Gap | Mock | App |
| --- | --- | --- | --- |
| G1 | Title bar | none, content to the top edge | opaque 32 pt gray `#1d1d1d` band (real app only) |
| G2 | Search field | borderless 48 pt bar: 13 pt ring lens, 14 pt ash placeholder, bottom hairline `#1b1c1e`, transparent | a boxed text field with a bright white 1.5 pt border and `#111214` fill inside a 54 pt band, plus a round cloud button on the right |
| G3 | Scope dropdown | small chip on the right of the search bar: 12 pt text, `#111214` fill, 1 pt `#2f3031` border, 6 pt radius, "All meetings ▾" | bigger button with an icon and up/down chevrons; Dictations has no scope chip, its "Apps" filter and a sort menu sit on the stat line |
| G4 | Key caps | one cap per shortcut: "⌘J", "⌘K", "⌘⇧M", 10.5 pt, `#1b1c1e` fill, 1 pt `#2f3031` border, 4 pt radius | one cap per glyph: "⌘" "J", "⇧" "⌘" "M" (twice as many boxes, wider hints everywhere) |
| G5 | Action bar left | the count or toast only ("9 meetings" in 12 pt ink medium; "Notes") | screen name plus count ("Meetings 9 meetings", "Notes 101 words") |
| G6 | Action bar right | primary label ink, "Ask" and "Actions" labels ash; 12 pt; separators 1 x 16 pt `#2f3031` | every label ink 13 pt medium |
| G7 | Action bar extra hints | Meetings: "Move ⌘⇧M"; Dictations: "Paste to front app ⌘↵" | missing |
| G8 | Sidebar divider | `#1b1c1e` | `#343435` in the real app, a white hairline in the harness |
| G9 | Sidebar and content shades | sidebar `#07080a`, content `#000` | sidebar `#040506`, content `#07080a` (inverted, small) |

### Meetings list with Today band

| # | Gap | Mock | App |
| --- | --- | --- | --- |
| M1 | Today band layout | one row of up to five cards, `repeat(5, 1fr)`, 8 pt gap | three columns that wrap: six cards make two rows and push the list down |
| M2 | Today card shape | time line on top (12 pt ash, "09:30 · 22m"), title (500, ink), status tag in a footer row; `#07080a` fill, 1 pt `#2f3031` border, 10 pt radius | status tag in the top right corner, duration as a third line; the selected card is a light gray filled plate; done cards gray the title |
| M3 | Live card | coral border `#7a2d2f`, fill `#1a0d0e`, footer "● Recording" tag and "Stop ⌘." | "Recording" tag top right, a gray or coral Stop button and split "⌘" "." caps |
| M4 | Coming up card | "15:00 to 15:30", footer "Join and transcribe ↵", border `#555` | "12:08–12:38" with an "in 45 min" pill, footer "Join Only" |
| M5 | Band header | "Today", the date, the counts, then "⌘T jump to today" on the right | counts on the right, no jump hint |
| M6 | Day line | 4 pt track with a coral now marker, no labels, band ends on a hairline | adds "8:00" and "18:00" labels under the line |
| M7 | Section headers | "Thursday, 9 October": 10.5 pt, 500, ash, sentence case, full date | "TODAY", "YESTERDAY", "TUESDAY, 7 OCTOBER": capitals, relative names |
| M8 | Selected row in the list | `#26272a` plate with inset highlight, 7 pt radius, on the first row | no plate in the list when the selection is a Today card |
| M9 | Row anatomy | 36 pt; 15 pt rounded square icon (`#454647`); title 13 pt 500; accessories 11.5 pt ash tabular | 38 pt; SF Symbol glyphs (waveform, hourglass, record); title 14 pt; accessories 13 pt soft |
| M10 | Durations and folder tag | "25m"; folder as a plain tag on `#1b1c1e` | "25 min"; folder tag with a folder glyph and border |
| M11 | Detail pane | 330 pt, title 15/600, a status line, key grid 12 pt with 80 pt labels between two hairlines, then the agenda | title about 18 pt bold, 13 pt grid with no top hairline, then the raw transcript |

### Action panel

| # | Gap | Mock | App |
| --- | --- | --- | --- |
| P1 | Filter field position | "Search actions…" at the top, a 34 pt header with a bottom hairline | at the bottom, as a boxed field with a bright focus border |
| P2 | Section titles | none in the detail panel | "Meeting", "Recording", "Notes" titles between groups |
| P3 | Primary row | "Copy notes ↵" first and selected | "Copy notes ⇧⌘C"; the return key is not shown on the primary row |
| P4 | Destructive row | "Delete meeting" in coral with a coral icon, last | "Delete meeting…" is in the detail panel but last of a long, scrolled list (out of view in 04b); on the Meetings panel it is gray when disabled, with split "⌃" "X" caps |
| P5 | Panel box | 330 pt wide, `#0d0e10`, 12 pt radius, `#2f3031` border, deep shadow, 14 pt from the right, 46 pt above the bottom | 340 pt, `#111214`, strong border, no shadow |

### Meeting detail

| # | Gap | Mock | App |
| --- | --- | --- | --- |
| D1 | Header height and shape | one 48 pt row: "Meetings ›" crumb (ash), title 14/600, meta "9 Oct · 25m · Avery Quinn +2" (ash), switch on the right; hairline below | three lines over about 110 pt: crumb with an "esc" cap, a 22 pt title, a meta line; about 200 pt with the real player |
| D2 | Notes and Transcript switch | hints inside the segments: "Notes ⌘1", "Transcript ⌘2"; on segment Mist `#e6e6e6` with dark text | hints outside as "⌥⌘1" "⌥⌘2" in split caps |
| D3 | Document type | headings 14/600 ink, body 13 ash-soft `#b4b4b5`, padding 18 by 28 | headings about 18 pt, body 14 to 15 pt pure white |
| D4 | Document width | full width | a centered column, wide gutters on a wide window (real app) |

### Dictations and Timeline

| # | Gap | Mock | App |
| --- | --- | --- | --- |
| T1 | Per-row glyph | none: time column, then the text | a microphone or people glyph on every row |
| T2 | App accessory | a tag chip ("Slack" on `#1b1c1e`) | plain gray text; Timeline adds a white-filled "Meeting" or "Dictation" chip, the brightest thing on the screen |
| T3 | Stat line | "0 day streak  93 words dictated  73 avg WPM", numbers ink 500, padding 8 by 16, hairline below | "0 day streak · 93 words · 73 WPM" in gray, with Apps, Privacy toggle and sort controls on the same line |
| T4 | Section headers | "Thursday, 9 October" | "THU, 9 OCT" |
| T5 | Time column | 56 pt, 12 pt ash, zero padded "09:23" | 64 pt, "9:23" |
| T6 | Tip toast | "Tip: format words per app", a bordered "Set up" button, "✕" | "Aa Your words, formatted for each app Set Up ×" after the screen name |

### Global search (step 4 draft)

| # | Gap | Mock | App |
| --- | --- | --- | --- |
| S1 | Kind sections | results grouped under "Meetings", "Dictations", "People", "Recaps" | one flat list |
| S2 | Extra filter row | none | "Any time" and "Filter by app" row under the field |
| S3 | Search field | 48 pt, 14 pt text, scope chip "All kinds ▾" | 64 pt with a 22 pt query and a close button |
| S4 | Bar | "5 results", "Open ↵", "Actions ⌘K", "Close esc" | "Search 3 matches", no Close hint, split caps |
| S5 | Context | a 620 pt panel over the dimmed main window | its own window, no dim |

### Sidebar (step 4 draft)

| # | Gap | Mock | App |
| --- | --- | --- | --- |
| B1 | Section headers | "Library", "Capture", "App": 10.5 pt, 500, sentence case | "LIBRARY", "CAPTURE", "APP" in capitals |
| B2 | Row height | 28 pt, 6 pt radius | about 34 pt |
| B3 | Order | Library: Meetings, its folders, People, Dictionary. Capture: Timeline, Dictations, Time Turner, Vidshots. App: Chat, Models, Settings | Chat sits in Library; Dictations after Time Turner; Shortcuts and About in App |
| B4 | Meetings entry | "Meetings 9" with folders indented under it | a disclosure row plus a separate "All Meetings 9" child |
| B5 | Counts | People 3, Dictionary 35, Dictations 6 | only All Meetings, folders and Dictations |
| B6 | App section placement | right after Capture | pushed to the bottom by a spacer |
| B7 | Search row | "Search ⌘F" with one cap | "Search" with split "⌘" "F" caps |
| B8 | Header block | coral diamond and "Skilled Transcriber" | waveform glyph, the sidebar toggle button, the greeting (real app) |

## 4. What the earlier claims missed

- The harness never shows the title bar band, the greeting, the player, or a wide window, so screen pictures read cleaner than the real window.
- The rows, bar and panel follow the mockup's structure but not its numbers: the key caps, the search field, the panel filter position, the Today band columns and every section header differ from the CSS.
- People and Settings mockups are out of scope (steps 5 and later) and were not audited.

## 5. Proposed fix order for phase 2

1. G4 one cap per shortcut, G2 and G3 search bar, G1 title bar.
2. M1 to M8 Today band and list rows; P1 to P5 action panel.
3. D1 to D3 detail header, switch and type.
4. T1 to T6 Dictations and Timeline.
5. S1 to S4 and B1 to B7 on top of step 4.
6. G5 to G9, M9 to M11, D4.

## 6. Phase 2 result

Built on `459bdae` in `~/transcriber-recovery/047`. The pictures below come from the harness render of the final views (`~/transcriber-recovery/047-work/after2/`, 105 pictures). The live card footer fallback was added after that render, so the after column of the Today band still shows "Sto p" wrapping in the narrow live card. That render was the last one, because the coordinator then stopped every run that may ask for screen access.

### Mockup, before and after

Each image is mockup left, before middle and after right, scaled to one height. "Before" is the screenshot committed at `459bdae`, since a fresh render of the base could no longer run. Some of those committed shots were already stale (section 1).

| Screen | Image |
|---|---|
| Meetings with the Today band | `~/transcriber-recovery/047-work/sbs-final/meetings-today.png` |
| Meetings action panel | `~/transcriber-recovery/047-work/sbs-final/meetings-action-panel.png` |
| Meeting notes | `~/transcriber-recovery/047-work/sbs-final/detail.png` |
| Dictations | `~/transcriber-recovery/047-work/sbs-final/dictations.png` |
| Timeline | `~/transcriber-recovery/047-work/sbs-final/timeline.png` |
| Global search results | `~/transcriber-recovery/047-work/sbs-final/search.png` |

### Fixed, most visible first

- G4 and B7: one key cap per shortcut ("⌘K", "⇧⌘M", "⌘F"), 11 pt, Graphite fill, `#2f3031` edge, 4 pt radius.
- G2, G3 and S3: bare 48 pt search bars with a 14 pt query, a bottom hairline and a small scope chip on Meetings, Timeline, Dictations and global search.
- M1, M5 and M6: the Today band spans the page under the search bar in one row (five columns or more, 132 pt minimum card width), with "⌘T jump to today" and a 4 pt day line without hour labels.
- M2, M3 and M4: three-line cards (time, title, footer), 10 pt radius, `#2f3031` edge, a faint coral live card with "● Recording" and "Stop ⌘.", "12:08 to 12:38" with the action and a Return cap, a brighter edge on the next card only.
- D1, D4 and D3: one 48 pt header line (crumb, 14 pt title, meta right after it, switch on the right) and full-width notes with 14 pt headings and 13 pt soft body at a 28 pt inset.
- G1: the title bar is transparent with no separator and the sidebar and content shades run under it (not testable in the harness, see below).
- B1 to B6 and B8: 28 pt rows, sentence case headers, Chat in App right after Capture, counts on Meetings and Dictionary, no All Meetings row, no greeting.
- M7 and T4: sentence case day headers, "Today", "Yesterday", "Thursday, 9 October".
- M8: the list opens on its first row with the selection plate.
- M9 and M10: 36 pt rows, 13 pt medium title, 15 pt icon box, 11 pt gray accessories, "25m", the folder as a plain tag.
- P1 to P5: panel filter at the top under a hairline, no group titles, the Return cap on the highlighted row, 330 pt, 12 pt radius, deep shadow.
- G5, G6 and G7: the bar shows the count or toast only, gray Ask and Actions, 12 pt labels, `#2f3031` separators, "Move ⇧⌘M" on Meetings and "Paste to front app ⌘↵" on Timeline and Dictations.
- M11: 330 pt detail pane, 15 pt semibold title with a status line, 12 pt key grid between two hairlines.
- T1, T2, T3 and T6: no glyph on Dictations rows, app as a gray tag, "0 day streak  93 words dictated  73 avg WPM" with white figures, "Tip: format words per app" with "Set up".
- S1, S2 and S4: results grouped by kind, the date and app filters moved to Command-K ("Date range…", "Filter by app…"), "3 results", "Close esc".
- G8: dividers use `#1b1c1e`.

### Not fixed, and why

- G9: the content stays `#07080a`, not `#000`. It is a design token of the whole app and DESIGN.md pins it.
- B3 in part: Capture reads Timeline, Time Turner, Dictations, Vidshots. Moving Dictations up changes the default saved order, which existing saved-order tests pin.
- B5 in part: People shows no count, because app state holds no people count to show without a new query.
- T5: times stay "9:53", the locale's short time, not zero padded "09:53".
- D2 in part: the segments carry the real keys "⌥⌘1" and "⌥⌘2". Command-1 and Command-2 belong to the View menu.
- M4 in part: the next card reads "Join Only" while a recording runs. That is the join rule, not the label.
- T3 in part: the Timeline keeps the origin, Apps, Privacy and date controls on the figure line, and Dictations its source, date and voice note controls. They are working features.
- S5: global search stays its own window without a dim.
- The cloud sync button stays at the end of the Meetings search bar. Shortcuts and About stay in App. The Skilled Transcriber logo stays in place of the mockup's coral diamond.

### Real window, not tested again

After the capture stop, the final tree could not be checked in a real window. The only real capture is the earlier one of the installed `459bdae` app (`~/transcriber-recovery/047-work/real/main-now.png`, local only).
- The transparent title bar (G1) is in code only. The harness draws no title bar, so the traffic lights over the sidebar and the absence of the gray band are unproven.
- The real window is wider than the harness at 1225 points, so the band holds more columns (up to eight cards), the notes run wider and the detail pane stays at 330 points. The width math is tested, but the picture is not.
- The meeting player and banners sit under the header line only when present. The harness meeting has none, so their spacing in the real app is unproven.

### Screenshots

68 of 105 pictures were redrawn and copied, because the sidebar change touches every 1225 by 800 screen. That includes the 20 that were stale at `459bdae`. The 46 series (search panel windows) and component galleries changed where the key caps or rows did.
