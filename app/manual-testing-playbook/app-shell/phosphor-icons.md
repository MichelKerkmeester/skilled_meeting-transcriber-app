---
title: "MUE-258 -- Phosphor icons"
description: "This scenario checks Phosphor icons for MUE-258: every changeable glyph is a Phosphor vector in the right weight and size, composed badges keep the weak matches meaningful, stored template and menu bar names translate on read, the custom marks stay custom, and About credits Phosphor Icons."
version: 1.0.0.0
---

# MUE-258 -- Phosphor icons

---

## 1. OVERVIEW

This scenario checks that the app draws its glyphs from Phosphor instead of SF Symbols and Lucide. It looks at the sidebar, a menu panel row, an empty state, a state glyph, a weak match with a composed badge, the About notices and the menu bar icon choice. A wrong weight, a missing badge, a raw SF Symbol left on a shared surface or a missing licence credit fails the scenario.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is open on the Meetings page.
- The library has at least one meeting, or the empty state of a page is visible.
- A meeting template exists in Templates (the built-in templates count).

- Feature ID: MUE-258
- Feature Name: Phosphor icons
- Scenario Title: Phosphor icons across the app
- Scenario Objective: Confirm that line glyphs draw in the Bold weight, state glyphs in Fill, display glyphs in Regular, weak matches carry their composed badge, stored symbol names translate on read, the custom marks stay custom and About credits Phosphor Icons under MIT.
- Exact Prompt: `I want all the icons in the app to come from the Phosphor library, with bold line icons, filled state icons and the same meaning for the old badge icons.`

### Exact Command Sequence

1. Look at the sidebar: the Search row, Meetings, People, Dictionary, Dictations, Chat and Settings rows. Open Settings and inspect the Models and About sections there.
2. Press Command-K on the Meetings page and read the icon column of the actions panel.
3. Read the Settings toolbar tab icons, then open About and click **Third-party notices**.
4. In About, scroll the third-party notices list to the Phosphor Icons row.
5. Open **Settings**, choose **Appearance**, find **Menu bar icon** and pick **Microphone**. Then look at the status bar mark.
6. Open a meeting template in Templates and read its icon in the list and the editor.
7. Open an empty page, for example Search with no query result or an empty folder in the meetings browser.
8. Press the configured global dictation shortcut to start a dictation and read the recording control. Stop the dictation with its configured shortcut or the stop control.
9. Open the Meetings list and click the folder action, then look at the new-folder row.
10. Open Quill from Settings and read the Quill header and its mark.
11. Press Command-K and read the first row's icon on a row with a microphone action such as Attach a meeting.
12. Close the panel and look at the date filter glyph at the right end of the Meetings search row.

### Expected Signals

- Step 1: every row glyph is a Phosphor icon in the bold line weight at the sidebar's 16 point frame and no glyph is a raw SF Symbol.
- Step 2: the actions panel rows show their Phosphor glyphs at the small 14 point frame, with the check mark only on the chosen row.
- Step 3: the Settings toolbar tabs show Phosphor glyphs at the 16-point glyphMedium size. The About notices list opens with the Phosphor Icons row reading MIT and Copyright (c) 2023 Phosphor Icons, and no Lucide row exists.
- Step 4: the Phosphor Icons entry shows its MIT licence and the summary `SVG-to-SwiftUI converted icon artwork in the design system icon atoms.`
- Step 5: the menu bar icon choice draws as a template image at 18 points and follows the menu bar tint and the Skilled Transcriber logo choice keeps its own waveform mark.
- Step 6: a template icon stored as an SF Symbol name (for example sparkles) draws as its Phosphor glyph, and an imported template with an unknown SF Symbol name falls back to the system symbol without changing its stored name.
- Step 7: the empty state glyph is 32 points in the Regular weight, lighter than the Bold line glyphs beside it.
- Step 8: the recording control shows the filled play and pause state glyphs, and the stop control is the filled stop square.
- Step 9: the new-folder action shows a folder with a small plus badge at its lower trailing corner, with a clear gap between the plus and the folder.
- Step 10: the Quill mark is unchanged custom artwork, not a Phosphor glyph.
- Step 11: a weak match such as the microphone with a plus badge draws the microphone with a small plus at its lower trailing corner, set off by a clear gap so the plus does not cross the microphone.
- Step 12: the filter glyph reads clearly in the row's gray ink, as bright as the chevron beside it, not as a near-black mark.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when every shared icon surface draws Phosphor glyphs in the right weight and size, composed badges keep the weak matches meaningful, stored names translate on read with an SF fallback, the custom marks stay custom and About credits Phosphor Icons.
- FAIL when an SF Symbol or a Lucide glyph appears on a shared surface, a state glyph is drawn in Bold or a line glyph in Fill, a weak match has lost its badge or its badge runs into the main glyph, a menu label glyph is near black, the chevron of an accent split button such as Join and transcribe is not in the dark on-accent ink, a stored template or menu bar name is rewritten, a custom mark is replaced, or the About notices are missing the Phosphor entry.

### Failure Triage

1. Check the stored template icon name in Templates: an unknown SF Symbol name is meant to fall back to the system symbol.
2. Check whether the menu bar choice is the Skilled Transcriber logo, which stays the custom waveform mark.
3. Check the app version: a build before the Phosphor migration still draws SF Symbols.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting template exists.
- Undo: set the menu bar icon back to the value it had before step 5.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/phosphor-icons.md`](../../feature-catalog/app-shell/phosphor-icons.md) | Feature catalog entry with the behavior, the source files and the tests |
| [`app-shell/about-screen.md`](../../feature-catalog/app-shell/about-screen.md) | Feature catalog entry for the About notices sheet |
| [`app-shell/theme.md`](../../feature-catalog/app-shell/theme.md) | Feature catalog entry for the theme tokens |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-258
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/phosphor-icons.md`
