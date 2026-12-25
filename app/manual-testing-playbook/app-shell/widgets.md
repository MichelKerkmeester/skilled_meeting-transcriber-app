---
title: "MUE-262 -- Widgets"
description: "This scenario checks the in-app widget board in the Appearance pane: sample and live widget kinds render including the Bluetooth audio device list, the gallery adds every kind, the inspector edits and resizes, placement persists across a relaunch and adapts to the window size, and the Bluetooth permission is asked only from Allow."
version: 1.0.0.0
---

# MUE-262 -- Widgets

---

## 1. OVERVIEW

This scenario checks the **Widgets** section of the **Appearance** pane in Settings. It confirms that the board shows the clock, calendar, up next, reminders, system stats, dictation, weather, music and Bluetooth audio widgets on the design tokens, that the gallery adds each kind, that the inspector changes the look and options and resizes the widget on the grid, and that placement survives a relaunch and adapts across window sizes. It also confirms that legacy weather and music widgets show a clear not-configured state when their setup is missing, that the Bluetooth audio widget lists paired devices with connected and output state and switches output from its device buttons, that Bluetooth permission is asked only from Allow, and that no WidgetKit or network call to a Veil service is involved.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open, and setup is finished.
- Settings opens on the Appearance tab. The Widgets section sits below Themes.
- For a Weather tile, the operator leaves the Open-Meteo lookup off unless they choose to test it. Weather stays offline until the toggle in the Weather inspector is on, and that row names Open-Meteo and the city it sends.

- Feature ID: MUE-262
- Feature Name: Widgets
- Feature Title: In-app widget board
- Scenario Objective: Confirm that every widget kind renders with sample and live data, the gallery adds kinds, the inspector edits and resizes, placement persists per screen across a relaunch and adapts when the window narrows, weather and music without data say why, and the Bluetooth audio widget lists paired devices, switches the sound output and asks permission only from Allow.
- Exact Prompt: `I want in-app widgets on the Appearance page that I can add, inspect, resize and place on each screen, and find them again after a relaunch and in a narrower window.`

### Exact Command Sequence

1. Open **Settings** and click **Appearance**. Scroll to the **Widgets** section.
2. Read the header row, the board well, the Add a widget panel beside it and the hint under the board.
3. Click the plus on the **Clock** row of the gallery, then on the rows for Calendar, Up next, Reminders, System, Dictation, Weather, Music and Bluetooth audio, clicking **Gallery** after each add to return to the list. Add the last one from a dashed **Add widget** tile on the board instead of the gallery.
4. Select the clock widget on the board and read the inspector. Change **Display** to Date, then switch **24-hour time** off and on, then click **+** on **Width** and on **Height**. Click **Move widget**, press the arrow keys, press Escape, then click **Move widget** again, press an arrow toward another widget, read the warning, and press Return. Press Tab until the dashed ring is on a widget, use the arrow keys, press Return, press an arrow key once more, then click **Done**. Select the clock again, click **Move widget**, **Finish moving** and **Done**.
5. Select the system widget, open **Rows**, switch CPU, Memory and Network on, and read the board. In live use the rows show a dash until real samples arrive.
6. Remove the Reminders widget, so one tile is free. Hover over Dictation, drag it onto another tile, then drag to a free space. Press a button inside a tile, such as Join or a reminder box. Click **Open Widgets** to go to the Widgets page, then **Edit widgets** to come back. Narrow the window and select Dictation. Read the music widget with Spotify and Music closed.
7. Select the Bluetooth audio widget and read its **Allow Bluetooth** action before pressing it. Press **Allow Bluetooth** once and read the macOS prompt. Choose Allow to see the paired devices. Press **Connect** on a disconnected device and **Use as output** on a connected device that is not the output. If you deny access, read the denied state.
8. Switch the screen picker to **Up next** and read the board and the gallery.
9. Add a Dictation widget on Up next, then switch the screen picker back to **Widgets**.
10. Quit Skilled Transcriber and reopen it, then open **Settings**, **Appearance** and scroll to **Widgets**.
11. Drag the window narrower and wider and read the board on both screens.
12. In a scratch profile only, quit the app, replace the stored `myWidgets` data with bytes that are no board (`defaults write` with `-data 00`), reopen the app and open the **Widgets** page. Click **Try again**, then **Start over…** and **Cancel**, then **Start over…** and **Start over**.

### Expected Signals

- Step 1: the **Widgets** section shows a header row with the **Widgets** and **Up next** picker, **Saved on this Mac** and **Undo**, the board in a dark well and the **Add a widget** panel beside it, or below it in a narrow window.
- Step 2: the board is empty with one invitation and **Add clock**, and no drag hint. The panel reads **Add a widget** with **9 types** and lists the clock, calendar, up next, reminders, system, dictation, weather, music and Bluetooth audio kinds, each with a glyph tile, a name, a short summary and a plus button. With calendar access off and no connected account switched on, the Calendar and Up next rows read **Calendar access is off** and show **Review** instead of the plus. The footer explains local calendar access.
- Step 3: each added widget appears on the board inside a card that opens with its glyph and a sentence-case caption, with the clock showing the time and date, the calendar showing today's list or nothing else today, the up next widget showing the next meeting or a countdown, the reminders widget showing sample reminders or its Allow Reminders state, the system widget showing its battery row, the Dictation widget showing the local weekly count beside a bar per day, the weather widget reading **No city yet**, the music widget showing its track, nothing playing or that macOS blocks control and the Bluetooth audio widget showing its Allow Bluetooth state or paired devices. Every kind has the same header line and its own picture below, and no text is cut off. A page holds nine widgets, or six on Up next. On a full page the plus buttons are off and the panel says **That is the most widgets a page can have.**
- Step 4: the inspector replaces the gallery and shows **Gallery**, **Display**, **Card** with None and Solid, **Text alignment** with Left, Centre and Right, the 24-hour switch, **Size** with **Reset size** and the width and height steppers in tiles, **Move widget**, the column and row line, **Remove** and **Done**. Choosing Date updates the widget on the board. In Move a free tile offers **Place** with the widget's name. The steppers change the tile counts and the widget stays on the board. In Move the well shows dotted guides and the inspector reads **Arrows move · Return places · Esc cancels**, Escape puts the widget back, a step onto another widget shows a warning naming it and leaves the widget where it was, and Return places it. The dashed keyboard ring goes to the nearest widget on the side of the arrow and Return opens its options, which gives that widget the solid ring and the grip. The next arrow moves only the dashed ring while the inspector stays on the selected widget. After **Done** no widget has a ring or a grip and the hint is back to dragging. The warning goes away with the next change on the board.
- Step 5: the system widget shows CPU, memory and network rows with their values and sparklines beside the battery row, the network row names the download and the upload speed, and the sampling starts only while the widget is on screen.
- Step 6: the handle appears on hover. A collision shows a warning and keeps the last free position. A press inside a tile only selects it. The page shows the same board at work, with the tiles answering a click, and narrow selection scrolls to the inspector. The music widget says that nothing is playing. After a refused macOS question it says that macOS blocks control of Spotify and Music and offers **Open Settings**. No network call is attempted.
- Step 7: before Allow the widget shows the **Allow Bluetooth** action and no prompt. With access allowed each row shows its status (**Connected** or **Disconnected**) and its button (**Use as output** on a connected device that is not the output, **Connect** on a disconnected one and **Cancel** while connecting). The current output has no button and shows the output check and, in the wide row, the word **Output**. Pressing **Connect** shows **Connecting…** then **Connected**. Pressing **Use as output** shows **Switching…** then moves the output check. A failure shows its reason with **Try again**. When denied the widget reads **Bluetooth is off for Skilled Transcriber** with **Review access**.
- Step 8: the Up next board keeps its middle column for the agenda, reading **Reserved for your agenda**, with the widgets on both sides, and the gallery leaves out the plain clock and today's list looks because Up next already shows them.
- Step 9: the added widget appears on the Up next board and not on the Widgets board.
- Step 10: every widget, its look, its options, its size and its screen placement are still there after the relaunch.
- Step 11: the widgets stay on the page and keep their distance from the edge they sat nearest as the window changes size.
- Step 12: the page reads **Couldn’t read your widgets** and says the saved boards are kept. **Try again** and **Cancel** change nothing. **Start over** gives empty boards and keeps the old value under `myWidgets.unreadable`.
- The countdown is called Up next and the agenda Calendar, on the page and on the tiles.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when every widget kind renders on the design tokens, the gallery adds kinds, the inspector edits, resizes and moves with the keyboard and refuses an overlapping step, placement persists per screen across a relaunch and adapts across window sizes, weather and music without data say why, and the Bluetooth audio widget lists paired devices, switches the sound output from its device buttons and asks permission only from Allow.
- FAIL when a widget kind draws nothing or hard-codes a colour or size outside the design tokens, the gallery misses a kind, an inspector change or resize does not persist, placement leaks between screens or disappears after a relaunch, a widget falls off the page when the window size changes, a native dropdown menu appears, a Bluetooth permission prompt appears before Allow or the widget reads without a live widget on screen, or a network call reaches a Veil service.

### Failure Triage

1. Check the packet gate suites WidgetDataTests, WidgetLayoutTests and BluetoothAudioTests for the same failure, because they render every kind and look at fixed sizes and cover the Bluetooth fake source, switch and permission states.
2. Check macOS reminder, calendar or Bluetooth permissions only when the live data is missing. The tests and previews use sample data and the fake Bluetooth source and never ask.
3. Check the build is from this branch, because the Widgets section, the Bluetooth audio widget and their design-system components come from the fork.
4. A real Bluetooth pairing and output switch needs paired hardware and the operator's runtime check, so record that row there rather than in a fixture-only run.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker.
- Undo: click **Remove** in each widget's inspector to clear the sample board, and set **Display** back if you changed a saved widget. Bluetooth access can be reset in System Settings, Privacy and Security, Bluetooth.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/widgets.md`](../../feature-catalog/app-shell/widgets.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-262
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/widgets.md`
