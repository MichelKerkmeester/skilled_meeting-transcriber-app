---
title: "Implementation Summary"
description: "Every drag handle shows an open hand, and a closed hand while it is dragged."
trigger_phrases:
  - "drag hand cursor implementation summary"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/140-drag-hand-cursor"
    last_updated_at: "2026-12-25T09:24:23Z"
    last_updated_by: "claude-session"
    recent_action: "Closed the packet on the tested head"
    next_safe_action: "Ask the operator after the next install how the hand looks"
    blockers: []
    key_files:
      - "app/native/sources/native-app/design-system/atoms/drag-hand-cursor.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-140-drag-hand-cursor"
      parent_session_id: null
    completion_pct: 100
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
|---|---|
| **Spec Folder** | 140-drag-hand-cursor |
| **Completed** | 2026-12-25 |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

One shared part shows an open hand on a handle and a closed hand while it is dragged, and puts the arrow back when the drag, the view or the window ends. Notes blocks, folder grips, Insights cards and the headings of the sidebar use it.

Places that can be dragged, with the hand: the grips of notes blocks, folders and Insights cards, and the headings of the sidebar sections. Without it: rows that open on a click, sliders, the player and moves of a window.

### Files Changed

| File | Action | Purpose |
|---|---|---|
| `drag-hand-cursor.swift` | Created | The shared part |
| `block-handle.swift`, `insights-card-editing.swift` | Modified | Use it on grips the app drags itself |
| `sidebar-view.swift`, `sidebar-order.swift` | Modified | Use it on folder grips and headings |
| `drag-hand-cursor-tests.swift` | Created | The suite of the states |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Built by one worker in a worktree of its own, read in full by the lead, joined and compiled together with the rest of the design version.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|---|---|
| Handles only, not whole rows | A row opens something on a click, and a hand there would promise the wrong thing |
| One owner | A pointer that several views set is the usual cause of one that stays |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|---|---|
| Compile of app and tests | `exit=0` |
| Notes, sidebar, Insights and hand suites | `issues 0` |
| Convention, catalog and playbook checkers | `violations=0` |
| Test shard guard | Exit 0 |
| The hand under a real pointer | Not run, the operator looks at it after the install |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Not tried with a real pointer** Tests cover the states. Only a person sees the hand itself.
<!-- /ANCHOR:limitations -->

---
