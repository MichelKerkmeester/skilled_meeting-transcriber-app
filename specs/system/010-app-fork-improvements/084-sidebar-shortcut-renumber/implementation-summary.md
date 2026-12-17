---
title: "Implementation Summary"
description: "The sidebar keys now count the rows from the top, so a moved row takes the number of its new place and the View menu follows."
trigger_phrases:
  - "sidebar shortcut renumber implementation summary"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/084-sidebar-shortcut-renumber"
    last_updated_at: "2026-12-16T16:50:00Z"
    last_updated_by: "claude"
    recent_action: "Code, tests and docs written; 11 sidebar tests pass"
    next_safe_action: "Operator drags a sidebar row and confirms the hint and View menu follow it"
    blockers: []
    key_files:
      - "muesli-app/native/muesli-native/sources/muesli-native-app/sidebar-order.swift"
      - "muesli-app/native/muesli-native/sources/muesli-native-app/app-delegate.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "fa537b32-b68f-43f1-ad68-a0a218887a3c"
      parent_session_id: null
    completion_pct: 70
    open_questions: []
    answered_questions:
      - "Number the top nine rows, Settings keeps Command-comma (operator, 2026-12-16)"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 1 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 084-sidebar-shortcut-renumber |
| **Completed** | 2026-12-16 |
| **Level** | 1 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Each sidebar row's key is now its place from the top. Drag a row and its number moves with it, and the View menu renumbers at once.

### Phase 84: sidebar-shortcut-renumber

You get Command-1 on the first row and the rest in order down to Command-9 on Shortcuts. Settings keeps Command-comma and About has no key. The hover hint, the tooltip and the View menu read from one function, so they never disagree.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `sources/muesli-native-app/sidebar-order.swift` | Modified | Keys from the saved order |
| `sources/muesli-native-app/sidebar-view.swift` | Modified | Hints and tooltips read the saved order |
| `sources/muesli-native-app/app-delegate.swift` | Modified | View menu rebuilds on an order change |
| `tests/muesli-tests/sidebar-layout-tests.swift` | Modified | Position and renumber tests |
| `tests/muesli-tests/meetings-activity-tests.swift` | Modified | Command-3 belongs to the third row only |
| `tests/muesli-tests/zoom-menu-tests.swift`, `standard-menu-shortcut-tests.swift` | Modified | Dictations and Meetings keys follow the saved order |
| Catalog, playbook, design-system note, changelog | Modified | Describe the new numbering |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The targeted sidebar suites ran first, then the build and two gate runs, then a hidden install for the operator to check.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Number the top nine rows | The operator chose it, so the numbers run unbroken from the top |
| Rebuild the menu on the defaults change notification | The menu is AppKit and is built once at launch. The notification is the one signal a sidebar drag already sends |
| Command-3 is bound again | It was kept free after the Timeline left. Position numbering needs every digit |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Sidebar suites | PASS, 11 tests in 3 suites |
| `fork.sh build` | PASS, `ok` with signature, markers and Shortcuts metadata |
| Gate, first two runs | FAIL, both on `zoom-menu-tests.swift:86-87`, which pinned Dictations on 1 and Meetings on 2. Fixed with `standard-menu-shortcut-tests.swift`, which pinned the same keys outside the gate filter |
| Gate, runs 3 and 4 | Not valid: `gate.sh` tests the `~/Library/Caches/muesli-fork/src` copy, which only `fork.sh build` refreshes, so both ran the old zoom test |
| Rebuild, then gate run 5 | PASS, 2317 tests in 212 suites, `gate exit=0` |
| Gate run 6 | FAIL on the dictionary relay tests in `dictionary-external-change-tests.swift` and `dictionary-cli-write-tests.swift`. `gate.sh --rerun` passed that suite alone, 10 of 10, `gate exit=0`. The same known parallel flake as commit `80af3d2` |
| `StandardMenuShortcutTests` alone | One failure, "meeting commands are blocked while a confirmation sheet is attached". It fails the same way on the committed HEAD before this change, and the gate filter does not run it |
| Installed app | Installed hidden 2026-12-16 19:07 local, after a no-recording check. codesign passed, the binary matches the staged build and the CLI answers. Backups stamped 2026-12-16-1907. The drag check in the app is the operator's |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Only nine rows get a key.** The rows past the ninth have none. Today the sidebar has nine numbered rows, so none is left out.
<!-- /ANCHOR:limitations -->

---
