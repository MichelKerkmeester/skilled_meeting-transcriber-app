---
title: "Implementation Plan: Phase 57: raycast-shortcuts-table"
description: "How Shortcuts becomes decision 4A: pure table and conflict logic in a new layout file, the page rebuilt as search bar, table, Options group and action bar around the existing recorder and setters, then tests, records, renders beside the mockup and the patch."
trigger_phrases:
  - "raycast shortcuts table plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 57: raycast-shortcuts-table

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS, Swift Testing |
| **Clone** | `~/transcriber-recovery/057` at `d81a564` (rebased from `40385e5`); `~/transcriber-recovery/057-applycheck` is a clean checkout for the patch check |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-057`, seeded from the 053 SwiftPM cache (matching `Package.resolved`) |
| **Work folder** | `~/transcriber-recovery/057-work`: scripts, gate, build and render logs, the 4A mockup render, before and after renders, comparison images |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the screenshot render |

### Overview
The recorder and the verified setters keep every behavior, so the page is rebuilt around them: the table reads entries built from the five assignments, the app's main menu and the list-key enums; the recorder cell starts the same capture the "Change…" button started; Reset to default saves through the same verified setter as a recording.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Baseline at `40385e5`: 2089 tests in 194 suites (coordinator)
- [x] Checker baseline on the clean tree: anchors 42, playbook 0, convention 21 and 0
- [x] Before picture: the committed `22-shortcuts.png` of `40385e5`

### Definition of Done
- [x] The gate passes twice from the final tree
- [x] `fork.sh build` prints `ok`
- [x] Checkers at the baseline
- [x] Changed screens redrawn and set beside the mockup
- [x] `scratch/057.patch` applies on `d81a564`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `shortcuts-table-layout.swift` (new): `ShortcutsArea`, `ShortcutsTableEntry`, `ShortcutsTableLogic` (rows from the assignments, the main menu and the list keys; search with spelled chords), `ShortcutConflictLogic`, `ShortcutsTableMetrics` (36 point rows, column split) and the table titles, switches and defaults of `ShortcutAssignment`.
- `shortcuts-view.swift`: search bar, pinned column header, table rows, recorder cell, Options group, action bar, Command-K, key routing, the menu source and the harness-only preview value.
- `hotkey-shortcut-recorder.swift`: additive `heldModifiers` and an optional `clear` action for Delete pressed alone.
- `list-components.swift`: additive `closeLabel` on `TranscriberActionBar` (default "Close").
- `ActivityListModel`, `TranscriberActionPanel`, `TranscriberKeyCap`, `TranscriberSelectionPlate`, `TranscriberListSectionHeader` and the shared search pieces reused unchanged.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Setup and baseline
Clone, cache, checker baseline, mockup render of 4A.

### Phase 2: Table
Layout logic, page rebuild, recorder additions, Options group, tests, renders, catalog and playbook.

### Phase 3: Verify and hand back
Gate twice, build, checkers, render and review, packet docs, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `ShortcutsTableTests`: every menu key and global shortcut is a row, areas from the menus, list keys free of the menu bar, cap text, column split, search by name, glyph and spelled chord, conflict notes (menu item, other global shortcut, list key, Spotlight, none while off), Delete clears and held modifiers while recording, Delete stays ordinary without a clear action.
- `ComputerUseSettings` keeps its rule that `shortcuts-view.swift` builds settings controls only through `TranscriberSettingControl`.
- The full gate twice with a delta against the baseline.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- None beyond the base commit. No worker agents were used.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/057.patch` restores `d81a564`. No config key or stored data changes.
<!-- /ANCHOR:rollback -->
