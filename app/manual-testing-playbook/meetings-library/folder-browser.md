---
title: "MUE-257 -- Folder browser"
description: "This scenario checks Folder browser for MUE-257: the merged meetings browser with column 1, the width-driven default view, the one-row path header, date-grouped rows, the avatar stack and person card, back and forward returning to the same folder and selection, the retired meeting column, the view keys, the icon-size slider and per-place memory."
version: 1.0.0.0
---

# MUE-257 -- Folder browser

---

## 1. OVERVIEW

This scenario checks the merged meetings browser. Column 1 always lists All meetings, Unfiled and the top-level folders. All meetings shows every meeting in day groups with a folder chip, and a folder shows its subfolders and then its meetings in week and month groups. Columns is the default on a wide window and List on a narrow one. One header row holds back and forward, the full path, the meta figure and the view switch. Meeting rows show their people as initials avatars, and a hover opens a person card. It also checks that opening a meeting no longer shows a date meetings column and that Escape returns to the same folder and selection, the view keys Control-Command-1, 2 and 3, the sort keys, the icon-size slider and the per-place memory with Use as defaults. A wrong default view, a native menu, a second path bar or a person card that runs the wrong person's actions misleads every later step.

Design wave check: at compact width the browser drops to one title-first list level beside the 243 point preview, the preview hides before titles squeeze, the path keeps the whole scope and the footer shows the total with Open meeting, Ask and Actions while an explicit Columns choice keeps horizontal navigation.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is open on the Meetings page.
- The library holds at least three folders, one of them with a subfolder and one with no meetings, and at least one meeting in no folder.
- The fixture recording is in the library with the title `Lantern Orchard check-in` and sits in a folder.
- The fixture meetings have people attached, at least one meeting with four or more people.
- The window is at least 1200 points wide at the start.

- Feature ID: MUE-257
- Feature Name: Folder browser
- Scenario Title: Merged meetings browser in column, list and icon views with people
- Scenario Objective: The browser opens in Columns on a wide window and List on a narrow one, column 1 lists All meetings, Unfiled and the folders, places open as date-grouped rows, the one header row carries the path with app-owned menus, and the person card opens from an avatar or a chip with working Open in People, Meetings with the person and Rename speaker.
- Exact Prompt: `I want to see all my meetings and my folders in one place, and see who was in each meeting.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar and read the header row, column 1, the next column and the preview pane. Read the sidebar under Meetings.
2. Click **All meetings** in column 1 and read the Up next line, the day headers and one meeting row from left to right.
3. Click **Unfiled**, then a top-level folder that holds a subfolder, then the subfolder, reading the columns each time.
4. Press Command-Up, then Command-[, then Command-], reading the header row each time.
5. Click each folder part of the path in the header, read the menu that opens, and pick a folder from it.
6. Press Control-Command-2, Control-Command-1 and Control-Command-3 and read the three views. In icon view drag the icon-size slider in the header to its ends.
7. Drag the window edge until the browser is narrower than two 220 point columns, then widen it again, reading the view each time. Then pick List with Control-Command-2, narrow and widen the window once more, and read the view.
8. In the list view, click the **Name** header twice, then the **Recorded** header, and read the arrow and the sort chip.
9. Rest the pointer on the second avatar of a meeting row for about half a second and read the card. Move the pointer away, then press Escape if the card is still open.
10. Select a meeting row with the keyboard and press Control-Command-P. Press Down and Return on **Meetings with** the person, read the browser and the chip beside the search field, then click the chip's x.
11. Rest the pointer on a person chip in the preview pane and pick **Rename speaker…**. Read the People page, press Escape to leave the name unchanged, and return to Meetings.
12. Click an avatar once without waiting for the card and read where it goes. Return to Meetings.
13. Press Command-K, read the View, Sort by, Order, Icon size and Use as defaults rows and confirm there is no Group by row. Pick **Use as defaults**, open another folder and read its view.
14. Turn VoiceOver on with Command-F5, move through a column row, a meeting row's avatar and a header path part, use the Actions rotor on the avatar to pick **Show person card**, then turn VoiceOver off.

### Expected Signals

- Step 1: the header is one 40 point row with back and forward, the path starting at Meetings, the meeting count and recorded time, and the Icons, List and Columns switch with Columns chosen. Column 1 lists All meetings and Unfiled with counts, a hairline, a Folders header with a plus button and the top-level folders. Nothing is drawn at the foot of the browser but the Move, Open meeting, Ask and Actions bar. The sidebar shows the Meetings row with the nested, collapsible folder tree under it, the selected folder highlighted, and column 1 still lists the folders.
- Step 2: All meetings opens as the next column. The Up next card names the next event with its full time range, a labeled Capture mode trigger, the event title, its Join only key and the sentence naming the active recording when joining will not transcribe, then Today, Yesterday and older day headers follow. A row is title-first: the meeting glyph, the title on the first line, the folder and any match count on the secondary line, status tags kept visible, up to three initials avatars that collapse to a count before the title shortens, the time and the length.
- Step 3: Unfiled lists only meetings with no folder, in day groups. A folder appends a column with its subfolders first and then its meetings under This week, Last week, Earlier in the month and month headers, never as tiles. Ancestor columns cap at 220 points and the root places column takes 268 points at the root, so the active level takes the remainder, a folder row shows its newest meeting and date under its name, and earlier columns keep the title and the date only on their meeting rows. The path in the header grows with each level and ends at the selection.
- Step 4: Command-Up returns to the enclosing place. Command-[ returns to the place left behind and Command-] goes forward again, and the forward chevron dims when there is nothing ahead. Mouse button 3 and a swipe right call `folderBrowserBack`, and mouse button 4 and a swipe left call `folderBrowserForward`.
- Step 5: each folder part opens the app's own Menu panel anchored under the header, with the places at that level and the current one checked, never a system menu. The Meetings part lists `Open library root`, then All meetings, Unfiled near the top with counts and the top-level folders.
- Step 6: Control-Command-2 draws the sortable list with All meetings and Unfiled first, then the folders, then the place's meetings as rows. Control-Command-1 draws the folder tiles with All meetings and Unfiled above them and the place's meetings as rows below. The slider in the header steps the tiles through 48, 96 and 144 points. Control-Command-3 returns to the columns.
- Step 7: before a view is picked, a browser opens in Columns only when the room holds the 268 point places column and a 220 point ancestor column beside the preview, and in List everywhere narrower. At the 68 point compact rail the preview drops out, List stays selected and Columns never returns by itself. After List is picked, the view stays List at every width.
- Step 8: the first click on Name sorts A to Z, the second Z to A, and the arrow moves with the active column. The sort chip names the same key and direction.
- Step 9: after a short rest the person card opens beside the avatar: initials, name, how many meetings together, the last meeting, up to three shared folders with counts, then Open in People with its Return key, Meetings with the person and Rename speaker. Escape or a click outside closes it. A pointer that only crosses an avatar opens nothing.
- Step 10: Control-Command-P opens the card for the selected row's first person, and the arrows walk its actions. Meetings with the person narrows every view to that person's meetings and shows a chip with their name beside the search field. The x removes the filter.
- Step 11: People opens on that person with their name field ready to edit. Escape leaves it unchanged.
- Step 12: a single click opens that person on the People page without showing the card.
- Step 13: the action panel has no Group by row. New folder sits in its own New group apart from the View choices. Inside a folder view the slider is named `Folder icon size`. Use as defaults makes the current place's choices the default for every folder.
- Step 14: VoiceOver reads a column row's name and count or spoken summary, an avatar as Open and the person's name in People with a Show person card action, and a header part as a button with the hint that it opens the folders at its level. The card's header reads as one element followed by its three actions.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the browser opens in Columns on a wide window and List on a narrow one until a view is picked, column 1 always lists All meetings, Unfiled and the folders, places open as date-grouped meeting rows with folder chips and avatars, the one header row carries back and forward, the full path with app-owned menus, the meta figure and the view switch, the sidebar lists the folder tree beside column 1, and the person card opens by hover, key and VoiceOver action with Open in People, Meetings with the person and Rename speaker working.
- FAIL when a native menu opens from the header or a card, a second path bar or location row appears, meetings inside a folder draw as tiles, the default view ignores the width before a pick or overrides a pick, a Group by choice remains, the person card names or filters the wrong person, a rename forks from the People page's rename, a click on an avatar shows the card instead of People, or VoiceOver cannot reach the card.

### Failure Triage

1. Check whether a view was picked for the place earlier: a picked view wins over the width, and Use as defaults spreads it.
2. Check the user defaults key `meetings.folderBrowser.v1` and its `.responsive` marker when old view choices seem to survive.
3. Check whether a search or a person filter is set, since both hide the Up next line and narrow the rows.
4. Check that the meeting's people have a person id on the People page when a card shows no meetings together.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example a library with no folder.
- Undo: clear the person filter, pick the view you started with, open Command-K and pick Use as defaults only if you meant to, and undo any rename on the People page.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/folder-browser.md`](../../feature-catalog/meetings-library/folder-browser.md) | Feature catalog entry with the behavior, the source files and the tests |
| [`meetings-library/meeting-folders.md`](../../feature-catalog/meetings-library/meeting-folders.md) | Feature catalog entry for the folder tree and the Move to folder flow |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-257
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/folder-browser.md`
