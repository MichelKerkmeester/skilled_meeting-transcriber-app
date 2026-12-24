---
title: "Implementation Summary"
description: "The Board is removed with its tasks, notes, editor and stored data, and the menus every page shares are scaled once and say when they scroll."
trigger_phrases:
  - "remove board implementation summary"
importance_tier: "normal"
contextType: "implementation"
status: "complete"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/131-remove-board"
    last_updated_at: "2026-12-22T20:00:00Z"
    last_updated_by: "no-board-session"
    recent_action: "Removed the Board with its stored data and repaired the shared menus"
    next_safe_action: "Draw the full picture set and run the full gate on the merged version"
    blockers: []
    key_files:
      - "app/native/sources/transcriber-core/retired-feature-cleanup.swift"
      - "app/native/sources/transcriber-core/identity-migration.swift"
      - "app/native/sources/native-app/design-system/organisms/action-panel.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "no-board-2026-12-22"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 131-remove-board |
| **Completed** | 2026-12-22 |
| **Level** | 2 |
| **Branch** | `no-board` from `96838c8d` |
| **Status** | Complete, not pushed or installed |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### The Board is gone

The operator wrote: "lets deprecate the tasks feature / view completely, not needed delete all of its code completely", and chose "Remove the whole Board" for its notes. The page, tasks, note cards, labels, editor, masonry, store and sidebar row are deleted with their tests, pictures and documents. Meetings keep their notes and action items. Widgets are untouched.

### Its data goes once

The first launch deletes `board.json`, its set-aside copies and three settings by exact name, without a question, a backup or the Trash. It takes regular files only, follows no link and does nothing in a support folder that is itself a link. A failed delete is tried again at the next launch. The copy of an earlier library leaves the same files and settings behind.

### Saved places keep working

A saved row order that names the Board opens without it and keeps every other place. The name `board` opens Meetings. Dictations, Insights and Chat move up to Command-5, 6 and 7.

### Menus of every page

At 150 percent the words of a row grow with the row and the panel stands where its window is. A list longer than its panel ends in a fade with a caret until its last row is in view. The ring of an open menu takes the corner of a Today card, the Up next row or a folder tile.

### Files Changed

| File | Change |
|------|--------|
| `native-app/board/` | Deleted, 12 files |
| `transcriber-core/retired-feature-cleanup.swift`, `identity-migration.swift`, `native-app/controller.swift` | Purge and library copy |
| `native-app/app-state.swift`, `sidebar-order.swift`, `dashboard-root-view.swift` | No Board row or page |
| `design-system/organisms/action-panel.swift`, `menu-panel.swift`, `item-context-menu.swift`, `molecules/list-row.swift` | Menu repair |
| `native-app/meetings-view.swift`, `meetings-today-overview.swift`, `design-system/organisms/meetings-folder-browser.swift` | Corner of the menu ring |
| Catalog, playbook, design system, changelog, README, gate filters, pictures | Follow the removal |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| The Board has a purge record of its own | An installation that finished the earlier pass would otherwise never run this one |
| `unlink` in place of `removeItem` | It removes one name, follows no link and refuses a folder |
| The taller menus of the stopped lane stay behind | Only the Board asked for them. A fade and a caret serve every menu |
| `popIn` and `popOut` stay as motion tokens | The design update draws with both |
| The last playbook scenario moved from MUE-264 to MUE-263 | The checker allows no gap in the ids, as at earlier removals |
| The keys follow the rows, default pending operator | A fixed number would need a rule of its own |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

Small commits on branch `no-board`. The menu repair and its catalog lines come first and can be taken over alone, together with the test and manifest commit `57ec155a`. Suites and pictures ran through the shared queue with a build cache of its own. Nothing was pushed or installed.

Two repairs followed after the merge. `fa3d6a063` checks every folder of an earlier library, also the one behind a file the copy leaves out, so no link back into that library goes unseen. On the repair release it is `ab807b953`. `4933ceb28` fitted the menu repair to that release.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Suites of the changed files | 1169 tests in 103 suites ran in one run and 1167 passed. The manifest test passes since the manifest names the new menu part. `meetingCommandsRespectModalCancellation` still fails, also alone, in code and a test this packet does not change |
| Menu tests at 150 percent | 2 tests in 1 suite passed, with the zoom at 150 percent |
| Checkers | convention `violations=0`, catalog `violations=0`, playbook `scenarios=263 entries=263 violations=0`, notices `notice_faults=0` |
| Pictures | seven pictures drawn and looked at: `sidebar`, `context-menu`, `context-menu-today` and `31h-models-language-chip-menu` at 100 percent, `01y1-browser-columns-root-150`, `context-menu-today-150` and `31h1-models-language-chip-menu-150` at 150 percent. Six were taken over, `context-menu` came out equal |
| Strict validation | `RESULT: PASSED` |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Full gate and full picture set** Not run here. Every picture with the sidebar still shows the Board row until the merged tree is drawn once.
2. **Release build** Not made here. The test build compiled the whole app in its debug form.
3. **The menu commit alone** It was compiled and tested together with the removal, not in a tree of its own.
4. **What the purge leaves** The earlier app's folder, the backup folder of the library copy and Time Machine keep their copies. Default pending operator.
5. **Four older pictures** The index names `01d-meetings-narrow-root`, `01q-folder-browser-path-hidden`, `01y2-browser-columns-renaming` and `01z-meetings-compact-rail-root`, whose files were already missing at the base. `check_set.py` and `check_readme_images.py` stay red until the whole set is drawn.
6. **One red test outside this packet** `meetingCommandsRespectModalCancellation` in `standard-menu-shortcut-tests.swift` ends a sheet in the test host and the sheet stays attached, also after five more seconds. An earlier lane met the same failure. The test, `app-delegate.swift` and the gate filter, which does not hold that suite, are unchanged here. Why the sheet stays is not known.
7. **Linked support folder** The settings go, the files stay and the pass says so in the log at every launch.
<!-- /ANCHOR:limitations -->
