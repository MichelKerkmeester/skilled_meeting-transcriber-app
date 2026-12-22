---
title: "Audit: Phase 57: raycast-shortcuts-table"
description: "The Shortcuts screens beside decision 4A: matched numbers, remaining differences with their reasons and the comparison images."
trigger_phrases:
  - "raycast shortcuts table audit"
importance_tier: "normal"
contextType: "general"
---
# Audit: Phase 57: raycast-shortcuts-table

Mockup: decision 4A of `specs/system/context/screenshots/decision-pages/next-wave-decisions/index.html` (section 4, option A), its window drawn alone with headless Chrome at 1225 by 560 into `~/transcriber-recovery/057-work/mock/optA-4.png`. Before: the committed `22-shortcuts.png` of 40385e5, copied to `~/transcriber-recovery/057-work/before/`. After: `~/transcriber-recovery/057-work/after-final/` from the final tree, 1225 by 800 points at 1x.

## Comparison images

Mockup, before and after at one height, in `~/transcriber-recovery/057-work/sbs/`: `1-default.png`, `2-recording.png`, `3-conflict.png`, `4-search.png`.

## Matched numbers (measured on the renders, in points)

| Item | Mockup | After |
|------|--------|-------|
| Search bar | 48, plain "Search shortcuts…", count chip "1 conflict" right | 48, the shared bare field in `transcriberListSearchBar()`, a 22 point chip with a raised fill, Slate edge and 6 point radius |
| Column header | Action, Shortcut, Scope, 28 high, 11 tertiary | the same three labels, 28 high, 11 medium tertiary, hairline under |
| Column split | 1.3 : 1.5 : 0.5 | `ShortcutsTableMetrics.columns`: shortcut column starts at 38 percent of the page, scope at 82 percent (mockup 40 and 84) |
| Rows | 32 in the sketch | 36, the repo's list row height |
| Group headings | 10.5 gray, by area | `TranscriberListSectionHeader` (11 medium Ash): Recording, Dictation, Quill and Computer Use, Chat, Meetings, Meeting page, Lists, People, Navigation, Editing, App and window |
| Key cap | one cap per glyph in the sketch | one cap per shortcut (`TranscriberKeyCap`), as the fidelity pass set |
| Recording cell | 24 high, radius 6, light edge, coral dot, "Press keys…", held caps | 24 high, radius 6, `textSecondary` edge, 7 point coral dot, "Press keys…", one cap per held modifier |
| Conflict note | amber "▲ Conflicts with …" beside the keys | `warningText` 11 point "▲ Conflicts with Ask about meetings in Chat" beside the cap |
| Selected row | the selected gray | `TranscriberSelectionPlate`, radius 7 |
| Recording bar | "Recording: press the new keys", Save ↵, Clear ⌫, Cancel esc | 38 high, "Recording: press the new keys", Clear ⌫, Actions (no key cap, since ⌘K would be captured), Cancel esc |
| Scope | Global, While typing, In app | Global, In app, In lists, On a meeting |

## Remaining differences and reasons

- No "Save ↵" while recording: the recorder saves as soon as the keys are released, so a Save button would do nothing.
- The bar keeps Actions while recording, without its ⌘K cap: a press of ⌘K would be captured as the new shortcut, so the button stays a click target only.
- Rows are 36 points, not 32: the repo's list rows and the brief say 36.
- One cap per shortcut ("⌃⌥R"), not one per glyph: the landed fidelity pass sets one cap per shortcut.
- Fixed rows carry a gray "Fixed" after the cap and global shortcuts that are off carry "Off": the brief asks for fixed keys marked as fixed, and a shortcut that is off keeps its key.
- No dashed "Record shortcut" empty cell: a global shortcut always has a key; clearing turns it off instead.
- The sketch's rows Pause recording, Paste last dictation, Open Quill on ⌃⌥Q, Accept Cotypist suggestion and New note do not exist in the app; the table lists the app's real shortcuts, 56 rows at the defaults.
- The sketch sits in the Settings section list; Shortcuts stays a sidebar destination of the dashboard.
- An Options group under the table holds the switches, Recording mode, Hands-free mode, activation delays and Reset all, which the sketch does not draw; they have no other home and the repo requires `TranscriberSettingControl` for them.
- In the pictures the Options switches show "Review access" with the permission line, because the render host lacks the permissions; a Mac with them granted shows the switch alone.
