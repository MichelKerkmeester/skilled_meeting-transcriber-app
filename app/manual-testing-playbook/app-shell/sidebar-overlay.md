---
title: "MUE-260 -- Responsive sidebar overlay"
description: "This scenario checks the responsive sidebar for MUE-260: a narrow window starts as the icon rail, opens the full sidebar as an overlay above the detail and closes it on each path."
version: 1.0.0.0
---

# MUE-260 -- Responsive sidebar overlay

---

## 1. OVERVIEW

This scenario checks the compact sidebar in a narrow dashboard window. The sidebar must start as the icon rail, open the full sidebar as an overlay above the detail without moving the detail, and close it on an outside click, the close button, Escape, Control-Command-S, a destination choice and the window growing past the breakpoint. The wide collapse choice must survive the round trip.

Design wave check: the overlay keeps its raised 196 point surface, shadow, scrim and unchanged detail geometry, its 26 point toggle target, Escape and outside click dismiss without activating the dimmed meeting, Tab stays inside, focus returns to the rail toggle and the remembered wide preference restores at 760 points.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is built from this branch and open on the Meetings page.
- The library has at least two folders and one meeting.
- Nothing is recording.
- The window is wider than 760 points at actual size and the sidebar is expanded.

- Feature ID: MUE-260
- Feature Name: Responsive sidebar overlay
- Scenario Title: Responsive sidebar overlay
- Scenario Objective: Confirm that a narrow window shows the rail by default, opens the full sidebar above the detail as an overlay and closes it on every path while the wide choice is remembered.
- Exact Prompt: `When it gets narrow the sidebar should start as the rail and open over the page, then close when I touch outside, press the close button, Escape or Control-Command-S, pick a destination or widen the window again.`

### Exact Command Sequence

1. Drag the window's right edge until the content width is about 600 points and read the left side and the page.
2. Click the expand toggle at the top of the rail. Its help text reads **Show sidebar ⌃⌘S**.
3. Click the dim detail beside the overlay. Then reopen the overlay from the rail.
4. Click the close button at the top right of the opened overlay. Its help text reads **Hide sidebar ⌃⌘S**.
5. Reopen the overlay from the rail and press Escape.
6. Reopen the overlay from the rail and click **Dictionary** in it.
7. Reopen the overlay from the rail and drag the window wider than 760 points.
8. In the wide window click the sidebar collapse toggle, close the overlay round trip by dragging narrow and wide again, and read the sidebar.
9. Drag the window narrow again. Press Control-Command-S, then press it again.
10. Press Control-Command-S to open the overlay, right-click a folder in it, choose **Rename**, type a letter and press Escape. Then press Escape again.
11. With Keyboard navigation on in the macOS settings, open a folder, press Control-Command-S and press Down. Press Tab until the ring comes round, press Escape, then open the overlay again and press Return on a row.

### Expected Signals

- Step 1: the sidebar is the 68 point icon rail with its icons and no labels, the detail sits beside it, and the rail is not the full sidebar.
- Step 2: the full 196 point sidebar opens over the page on a raised panel with a shadow and a dim scrim over the rest of the window. Its header shows an **esc** key cap and a close mark. The detail keeps its width and does not move or reflow.
- Step 3: clicking the dim detail outside the panel closes the overlay and returns the rail. The click closes the overlay instead of activating the detail under the scrim.
- Step 4: the close button closes the overlay and returns the rail.
- Step 5: Escape closes the overlay and returns the rail, and the page behind does not otherwise react.
- Step 6: the overlay closes and the Dictionary page opens.
- Step 7: the overlay closes and the regular inline sidebar returns. The detail sits beside the full column again.
- Step 8: the wide sidebar collapses to the rail, stays collapsed while the window is dragged narrow, stays collapsed across opening and closing the compact overlay, and comes back as the remembered rail when the window is dragged wide again.
- Step 9: the first Control-Command-S opens the overlay from the rail with the keyboard on the selected row when Keyboard navigation is on, and the second closes it and returns the rail. The wide collapse choice is unchanged.
- Step 10: the first Escape cancels the rename, the folder keeps its old name and the overlay stays open. The second Escape closes the overlay.
- Step 11: the ring starts on the open folder and Down moves it in the sidebar, while the covered list keeps its selection. Tab never leaves the panel. Escape puts the ring on the rail toggle. After Return the page opens and its list takes the arrows.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the compact window starts as the rail, the overlay opens above the detail without moving it, every close path returns the rail including Control-Command-S, a rename in the overlay takes Escape first, and the wide collapse choice is remembered across the round trip.
- FAIL when the compact sidebar starts expanded, the detail reflows when the overlay opens, any close path leaves the overlay open, the scrim is a VoiceOver stop or the wide choice changes after the round trip.

### Failure Triage

1. Check the window content width is under 760 points at actual size, and at other zoom steps that the unzoomed width is under 760.
2. Check no sheet or alert is attached to the window, because Escape is left to the sheet.
3. Check the window was not widened past the breakpoint during the close path.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker.
- Undo: drag the window back to its usual size and reopen the overlay if it is open.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/sidebar-overlay.md`](../../feature-catalog/app-shell/sidebar-overlay.md) | Feature catalog entry with the behavior, the source files and the tests |
| [`app-shell/sidebar.md`](../../feature-catalog/app-shell/sidebar.md) | Feature catalog entry for the sidebar rows and folders |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-260
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/sidebar-overlay.md`
