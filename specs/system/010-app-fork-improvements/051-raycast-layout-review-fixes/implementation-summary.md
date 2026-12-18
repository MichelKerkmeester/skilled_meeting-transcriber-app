---
title: "Implementation Summary"
description: "The gaps an independent review found in the Raycast fidelity pass are closed at the mockup numbers: a one-line live card footer, content at the window's top edge, iCloud in Command-K, a 620 point fitted search panel, a 196 point sidebar, the mockup selection plate with Ash accessories, the notes rhythm, short search dates, the coral diamond and one tag per Timeline row, handed back as a patch on 855f64e, landed through later packets, and closed on 2026-12-18 in the recB lane as done."
trigger_phrases:
  - "raycast layout review fixes implementation summary"
  - "muesli design review fixes summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/051-raycast-layout-review-fixes"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "recb-lane"
    recent_action: "Closed the 051 records in the recB lane on 2026-12-18 as done"
    next_safe_action: "Operator runs the real-window titlebar strip check on macOS 14 and the side-by-side image review"
    blockers: []
    key_files:
      - "muesli-app/native/muesli-native/sources/muesli-native-app/dashboard-root-view.swift"
      - "muesli-app/native/muesli-native/sources/muesli-native-app/muesli-list-components.swift"
      - "muesli-app/native/muesli-native/sources/muesli-native-app/global-search-panel.swift"
      - "muesli-app/native/muesli-native/sources/muesli-native-app/meeting-notes-view.swift"
      - "muesli-app/native/muesli-native/sources/muesli-native-app/sidebar-view.swift"
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 051-raycast-layout-review-fixes |
| **Completed** | 2026-12-12 in the clone, landed through later packets, records closed on 2026-12-18 in the recB lane as done |
| **Status** | Done: closed on 2026-12-18 in the recB lane, the real-window titlebar strip check on macOS 14 and the side-by-side image review deferred to the operator |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Phase 51: raycast-layout-review-fixes

The live Today card keeps "● Recording" and "Stop ⌘." on one line at 1225 points; a narrower card shows "● Live" first and only then drops the word. The reference pictures are redrawn from the final code.

A screen whose first line is a 48 point bar (Meetings, Dictations, Timeline, People) and the meeting header now run to the window's top edge under the see-through titlebar, as the mockup draws them; every other screen keeps the titlebar's height clear as before. The lift needs a sidebar wide enough to keep the traffic lights off the bar, read from the window's zoom button, so a collapsed sidebar at a small zoom keeps the clearance. The sidebar always keeps it. The empty parts of the lifted bars and the cleared strips move the window through an AppKit strip that calls `performDrag`, on macOS 14.2 as on 15, and a double click there does what System Settings sets for a titlebar.

The iCloud ring button is gone from the Meetings, Dictations and Timeline search bars. Each screen's Command-K panel lists "Sync with iCloud", "Retry iCloud sync", "Set up iCloud sync…" or a disabled "Syncing with iCloud…", and a failed sync shows "iCloud sync failed" with Retry in the action bar of those screens until it syncs. The two iCloud views left with no callers are removed.

Global search is 620 points wide and as tall as its rows, from three rows up to 580. It holds the last settled height while a search loads, so typing does not pump it, and opening Command-K grows it only as far as the action panel needs (283 points in the reference picture). Dates read "9 Oct", with the year only outside the current year. An excerpt that repeats the title loses it. Sections follow Meetings, Dictations, Recaps and then the rest.

The sidebar is 196 points, with the coral diamond logo, a 14 point folder indent and 13 point folder labels, so "Client projects 2" fits. The selected row is `surfaceSelected` with a white 7 percent top line; row times, lengths, app names and section headers are Ash, 5.5:1 on the plate. The action panel has the same top line.

Notes on a meeting page follow the mockup rhythm: heading to paragraph 25, heading to first bullet 34, paragraph to heading 35, bullet pitch 22, list text 40 points in. Editing notes or the transcript keeps the read mode's full-width frame at 28 points. While recording, notes and transcript sit in two columns split by a hairline, the notes text on the 28 point inset.

Timeline rows carry at most one gray tag; the leading glyph names the kind, with a waveform for a voice note and a quote bubble for a Quill rewrite. The Privacy switch is a Slate track with an Ash knob. The Meetings pane shows its agenda as plain lines, and its facts step 24.5 points.

### Files Changed

See `scratch/051.patch.files.txt`. Code: 16 sources and 7 test files. Docs: 29 catalog entries (most are anchor line moves), one playbook file, the screen index and contact sheet. Pictures: 30 screens and 4 components. 89 files in all, against `855f64e`. Pictures: 59 screens and 4 components.

Shared files other designers also read: `muesli-list-components.swift`, `muesli-theme.swift`, `dashboard-root-view.swift`, `sidebar-view.swift`, `markdown-rich-text-editor.swift`, `dashboard-icloud-sync-button.swift`, `window-appearance-tests.swift`, `muesli-color-roles-tests.swift`, `screenshot-reference-render-tests.swift`, the screen index and contact sheet. The People, Settings, Models and Chat pictures changed only through the sidebar width and logo.

Landed through later packets. Some areas were later replaced on purpose: 052-raycast-layout-user-feedback-1 replaced the plain-line pane agenda with markdown, 054-raycast-shared-search replaced the system-sheet search panel with a fading overlay, 061-component-library/002-atoms replaced `TimelineStatlineSwitchStyle` with shared `MuesliSwitchStyle`, and 053 plus the later palette moved surfaces to the warm ladder, which made the column-shade difference moot. 074 flattened the paths, 078 renamed the app and 076/108 retired the repin and rewrote history, so the 855f64e hand-back is stale.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Each review item was taken with its file and line, checked against the mockup CSS, fixed by hand in the clone and measured in the harness render at one point scale. Shared values went first, then screens in the review's order. No worker agents ran. Catalog anchors were moved only where this change shifted them; no anchor finding exists outside the `855f64e` set.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Detail ignores the top safe area only beside a sidebar | The traffic lights sit over the sidebar; without one they would cover the detail's first row |
| Titlebar height read from the layout, not a constant | It follows the window style and zoom; a titled window test checks it |
| `surfaceSelected` `#252628` for the plate | An existing token one step from the mockup's `#26272a`; no new token |
| One Ash token, People's `listAsh` | People landed its own Ash first; row accessories and headers read it too, now with a hex for the contrast test |
| Only bar screens lift to the top edge | Pages that open on a title or a picker would sit 8 points under the lights |
| Pictures copied by what the change touches, not by bytes | The renderer here is not byte-identical with the one that drew main, so every picture differs; screens 17 to 35 change only by the sidebar and include calendar and account screens that must not be recopied |
| Kind glyph instead of kind tag on Timeline | One gray tag per row, and the glyph already said the kind |
| Column shades left as they are | Twenty screens paint their own background, including screens other designers own |
| Band column cap left data-driven | A cap of five pushes a busy day onto two rows |
| Search sheet grows when Command-K opens | Only as far as its action panel needs |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Baseline gate at `855f64e` | Coordinator: 2068 tests in 191 suites |
| Final gate 1 | `Test run with 2078 tests in 191 suites passed after 50.834 seconds.` |
| Final gate 2 | `Test run with 2078 tests in 191 suites passed after 58.327 seconds.` (+10 new tests, none missing) |
| Build | `ok    .../muesli-fork-recovery-051/stage/Muesli.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` |
| Checkers | anchors 42 (no finding outside the `855f64e` set), playbook 0, convention 21 and 0 |
| Screenshot set | `check_set.py`: `RESULT: PASS`, 105 pictures, none blank |
| Render | `wrote 105 pictures`; 34 copied |
| Patch | `git apply --check` on a clean `855f64e`: exit 0 |
| RecB lane 2026-12-18 | The gate run on the current tree passed 3179 tests in 290 suites and the validator on this folder prints RESULT: PASSED |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- The real window is not captured. The top-edge layout is tested in a titled window; the drag area and the clicks in the top strip are judged from code.
- Screens 17 to 35 (Dictionary, Chat, Insights, Shortcuts, About, Time Turner, Vidshots, Settings, Models) still show the 240 point sidebar in their pictures until their owners re-render them.
- The feature tour dim and the People count from this packet's review are not done.
- The notes document sits 3 points higher than the mockup; every gap matches.
- The search panel is a system sheet: no 14 point radius of its own and no dim behind it.
- Still different, with reasons in Key Decisions and the spec's Out of Scope: column shades, the band column cap, the People count, 10.5 point key caps, zero-padded times, the meeting header meta wording.
- The patch artifact `scratch/051.patch` and its file list are gitignored and absent, and 855f64e is not an ancestor of HEAD, so the patch check cannot re-run.

### Operator items

1. The real-window check on macOS 14 of clicks and drag or double-click in the transparent titlebar strip (review 4.4 must-fix). Never ticked here.
2. The side-by-side image review in `~/muesli-recovery/051-work/sbs/` (SC-001, AC-001), which is outside the repo. Never ticked here.
<!-- /ANCHOR:limitations -->
