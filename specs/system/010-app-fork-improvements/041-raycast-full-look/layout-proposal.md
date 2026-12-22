---
title: "Layout proposal: Raycast-style screens for Skilled Transcriber"
description: "A proposal, not built: which Skilled Transcriber screens could take the Raycast app's list, accessory, shortcut-hint, action bar and action panel layout, with effort, risk and open questions per screen and a recommended order."
trigger_phrases:
  - "raycast layout proposal"
  - "Skilled Transcriber action panel"
  - "compact list rows"
importance_tier: "normal"
contextType: "general"
---
# Layout proposal: Raycast-style screens for Skilled Transcriber

This is a proposal only. Nothing in it is built. Packet 041 changed the look (color, type, controls, the sidebar column) and kept every screen layout as it was; this document is about the layout step that would come next.

It is grounded in two sources:

- the Skilled Transcriber screens as the test harness draws them, in `transcriber-app/assets/screenshots/screens/dark/` (01 meetings list, 02 coming up, 04 notes, 05 transcript, 12 people, 14 timeline, 15 dictations, 19 chat, 26 to 30 settings, 31 to 35 models, 46 global search) and `components/dark/` (meeting-row, dictation-row, sidebar, buttons, segmented-switch, settings-rows);
- how the Raycast macOS app is built: one window with a search field on top, a keyboard-driven list of rows below it (icon, title, subtitle, right-aligned accessories), section headers in small gray capitals, one selected row, an action bar along the bottom edge that names the selected row's primary action with its key (`↵`) and opens an action panel (`⌘K`) listing every action with its shortcut. Lists can show a detail pane on the right. Forms end in the same bottom bar with a submit shortcut. `Esc` goes back. Feedback appears as a toast in the bottom bar, not a banner.

Effort is in working days for one engineer, including tests and screenshot updates. Risk is what could break for the person using Skilled Transcriber.

---

## 1. WHAT RAYCAST'S LAYOUT WOULD CHANGE, IN ONE PARAGRAPH

Today Skilled Transcriber's pages are documents: a big page title, cards of stats and promotions, then a list whose rows are 56 to 110 points tall and carry their actions as small icons on the right (the folder icon on every meeting row, the copy box on every dictation row). Raycast's pages are lists: no page title beyond the search field, rows of one fixed height around 40 points, everything about a row on one line, and every action reachable from the keyboard through `↵`, `⌘K` and a visible shortcut. Moving Skilled Transcriber that way makes the library denser and faster to drive by keyboard, and it removes most per-row icon buttons. It also changes muscle memory, so it is worth doing screen by screen.

---

## 2. SHARED PIECES TO BUILD ONCE

These are needed by every screen below. Build them first and behind the screens that use them.

| Piece | What it is | Effort | Risk |
| --- | --- | --- | --- |
| `TranscriberListRow` | One-line row: 16 point icon, title (14/500), optional subtitle (13, secondary), right-aligned accessories (tags, counts, time, a shortcut hint), 40 point height, Mist selection plate | 1.5 | Low: a new view; old rows stay until each screen switches |
| Keyboard list selection | Up and down move a selection, `↵` runs the primary action, the selection survives a refresh | 2 | Medium: focus fights with the chat composer and text fields; needs care with `FocusState` |
| `TranscriberActionBar` | A 36 point strip along the bottom edge: left the screen's name or a toast, right the primary action label with `↵` and "Actions `⌘K`" | 1 | Medium: the docked chat composer already owns the bottom edge (see open question 1) |
| `TranscriberActionPanel` | A `⌘K` popover listing actions with icons and shortcuts, filterable by typing, sectioned (primary, item, destructive in coral) | 2 | Low to medium: must not steal the shortcuts menu items already own |
| Shortcut hint chip | The Raycast key cap: Graphite fill, white glyph, 4 point radius, the inset highlight | 0.5 | Low |

---

## 3. PER SCREEN

### 3.1 Meetings list (01, 02, 03)

- **Change:** drop the "All Meetings" heading block and the separate filter field; the page search field filters the list. Rows become one line: title, then accessories for status (a coral "Recording" or amber "Processing" tag), date and duration; the summary line moves to an optional detail pane on the right when the window is wide. The per-row folder icon goes into the action panel (`⌘K`, "Move to folder… `⌘⇧M`"). Day headers stay as Raycast section headers. Coming Up events become a section at the top with "Join and transcribe `↵`" as their primary action.
- **Why:** 01 shows four meetings in 450 points; a Raycast list shows ten to twelve. Keyboard users get open, rename, move and delete without the mouse.
- **Effort:** 4. **Risk:** medium. People who read the summary line in the list lose it in narrow windows; the floating new-meeting button would move into the action bar.
- **Open questions:** keep the summary line under the title as a second line (Raycast's subtitle sits on the same line), or move it to the detail pane only? Does the floating new-meeting button stay, or does "New meeting `⌘N`" in the action bar replace it?

### 3.2 Meeting detail: notes and transcript (04, 05, 06, 07)

- **Change:** keep the document; it is reading, not choosing. Replace the row of header buttons (Resume, Export, the ellipsis menu, Add to folder, the people chip, Copy, Template, Regenerate) with the action bar: primary action Resume or Copy with `↵`, everything else in `⌘K` with shortcuts (Export `⌘E`, Regenerate `⌘R`, Copy `⌘⇧C`). The Notes and Transcript switch stays as a segmented control, with `⌘1` and `⌘2` hints.
- **Why:** 04 spends 200 points on chrome above the first line of notes, with eight controls of four different shapes.
- **Effort:** 3. **Risk:** medium: discoverability for mouse users; the template menu and people chip are used often and would move one click further away.
- **Open questions:** which two actions must stay visible as buttons? Is `⌘R` free (it is the system refresh in some contexts)?

### 3.3 Timeline and Dictations (14, 15, 16)

- **Change:** move the stat tiles (streak, words, WPM, meetings) out of the list page into one compact line of accessories in the header, or into Insights. Turn the "Your words, formatted for each app" and "Sync with iPhone" cards into a dismissible toast in the action bar. Rows become one line: time as a gray accessory on the left in tabular figures, text as the title, app and kind as accessories on the right; the copy box becomes `↵` (copy) with "Paste to front app `⌘↵`" in the panel.
- **Why:** in 15 the first dictation starts 430 points down the page; Raycast's clipboard history shows the first row right under the search field.
- **Effort:** 3. **Risk:** low to medium: the stats tiles are a source of motivation for some users.
- **Open questions:** keep the stats on Timeline at all, or move them to Insights only?

### 3.4 People (12, 13)

- **Change:** a list with a detail pane: people as rows (name, number of meetings, voice samples as accessories), the right pane shows the person's samples and meetings. Actions in `⌘K`: Play sample, Rename, Merge, Forget voice (coral, with a confirmation).
- **Why:** this is the list-and-detail shape Raycast uses for contacts and extensions, and it removes the card grid.
- **Effort:** 3. **Risk:** medium: the speaker naming flows depend on the current controls and their tests.
- **Open questions:** should unnamed voices be a section of the same list or a filter?

### 3.5 Global search panel (46)

- **Change:** this panel is already closest to Raycast. Make the scope chips (All, Dictations, Meetings, People and so on) a dropdown accessory on the right of the search field, as Raycast does, and give results one-line rows with kind icons and an action bar.
- **Why:** the chip row wraps and scrolls sideways at 680 points (46 cuts off "Recap").
- **Effort:** 1.5. **Risk:** low.
- **Open questions:** should `⌘F` open this panel even inside a meeting, where it now opens find in transcript?

### 3.6 Chat (19, 20)

- **Change:** small: put the composer's model and skill pickers in the action bar style and show `⌘↵` as the send hint; keep the conversation layout.
- **Effort:** 1. **Risk:** low.
- **Open questions:** none.

### 3.7 Settings and Models (26 to 35)

- **Change:** Raycast's settings is a separate window with a list of sections on the left and a form on the right. Skilled Transcriber could keep settings in the main window but replace the segmented tab strip with a left list inside the page (General, Dictations, Meetings, Appearance, Experimental, then Models as its own group), with rows as Raycast form rows: label left, control right, one line, hairline between.
- **Why:** the segmented strip in 26 to 30 is the widest and most chromatic-looking control left on the page, and the five long pages scroll past 2,500 points.
- **Effort:** 3 for Settings, 2 more for Models. **Risk:** medium: Settings has many tested layouts (the 540 point breakpoint, stacked rows).
- **Open questions:** should Settings become its own window (`⌘,`), as on Raycast and most Mac apps?

### 3.8 Sidebar

- **Change:** keep it; Raycast has none, but Skilled Transcriber is a library with many destinations. Make it denser: 32 point rows, section headers in 11 point gray capitals ("Library", "Capture", "App"), counts as gray accessories, shortcut hints `⌘1` to `⌘9` on hover.
- **Effort:** 1. **Risk:** low.
- **Open questions:** do the "New" badges stay, or move into a "What's new" row?

---

## 4. RECOMMENDED ORDER

1. **Shared pieces (2) plus the Meetings list (3.1).** Highest gain: the list is the screen opened most, and it proves the row, the selection, the action bar and the panel together. About 10 days.
2. **Meeting detail (3.2).** Reuses the action bar and panel and removes the most chrome. About 3 days.
3. **Timeline and Dictations (3.3).** Same row; mainly removes cards. About 3 days.
4. **Global search (3.5) and the sidebar (3.8).** Small and low risk. About 2.5 days.
5. **People (3.4), then Settings and Models (3.7).** Larger reshapes with more tested layout; do them last, after the pattern has settled. About 8 days.
6. **Chat (3.6)** whenever convenient.

Total: about 27 working days if every screen moves.

---

## 5. QUESTIONS FOR THE OPERATOR

1. The docked chat composer ("What's on your mind?") owns the bottom edge of every page. An action bar needs that edge too. Should the composer move into the action panel as "Ask about this… `⌘J`", sit above the action bar, or stay and the action bar not exist?
2. Is keyboard-first the goal (then `↵`, `⌘K` and shortcut hints matter most), or is the goal density (then compact rows alone may be enough)?
3. Should the page titles go away, as in Raycast, with the search field as the top of every list screen?
4. Which screen should be the pilot? The recommendation is the Meetings list.
