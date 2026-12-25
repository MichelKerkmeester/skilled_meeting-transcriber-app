---
title: "Implementation Summary"
description: "Library, Capture and App move as a whole in the sidebar."
trigger_phrases:
  - "sidebar sections draggable implementation summary"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/138-sidebar-sections-draggable"
    last_updated_at: "2026-12-25T09:24:23Z"
    last_updated_by: "claude-session"
    recent_action: "Closed the packet on the tested head"
    next_safe_action: "Ask the operator after the next install how a real drag feels"
    blockers: []
    key_files:
      - "app/native/sources/native-app/sidebar-order.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-138-sidebar-sections-draggable"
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
| **Spec Folder** | 138-sidebar-sections-draggable |
| **Completed** | 2026-12-25 |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Library, Capture and App move as a whole by their heading. Settings stays at the foot. The number keys, the View menu and the narrow rail follow the shown order. A menu on the heading and VoiceOver move a section without a pointer, and Reset sidebar order puts rows and sections back.

Readers of the order: the rows, the sections, the narrow rail, the number keys, the View menu, the Shortcuts page and the step that reads an older saved order. All read one value. Drop types: one for rows, one for sections and one for filing meetings.

### Files Changed

| File | Action | Purpose |
|---|---|---|
| `sidebar-order.swift` | Modified | Order of the sections, moves, drop rules, menu |
| `sidebar-view.swift` | Modified | Draws the sections in that order, wide and as a rail |
| `sidebar-section-order-tests.swift` | Created | The suite of the order |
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
| App moves too, Settings stays | The request names the categories, and Settings is a fixed row at the foot, not a category |
| Section names join the saved row order | Every reader follows one value, and an earlier version skips names it does not know |
| No drag in the rail | It has no section names to take hold of, and it follows the order |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|---|---|
| Compile of app and tests | `exit=0` |
| Sidebar, menu and Shortcuts suites | `issues 0` |
| Pictures 23aa to 23ad | Looked at, right |
| Convention, catalog and playbook checkers | `violations=0` |
| Test shard guard | Exit 0 |
| Held section at 150 percent | The picture shows no drag, on the list of the next design round |
| Drag with a real pointer | Not run, it would use the operator's screen |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Rows stay in their section** A row cannot be dragged under another heading.
<!-- /ANCHOR:limitations -->

---
