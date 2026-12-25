---
title: "Implementation Summary"
description: "Insights cards move and hide on the page itself, with a Cards button, Undo and Redo."
trigger_phrases:
  - "insights editable dashboard implementation summary"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/137-insights-editable-dashboard"
    last_updated_at: "2026-12-25T09:24:23Z"
    last_updated_by: "claude-session"
    recent_action: "Closed the packet on the tested head"
    next_safe_action: "Ask the operator after the next install how a real drag feels"
    blockers: []
    key_files:
      - "app/native/sources/native-app/insights-view.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-137-insights-editable-dashboard"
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
| **Spec Folder** | 137-insights-editable-dashboard |
| **Completed** | 2026-12-25 |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The Insights page has no editing mode. Each card has a grip and a Hide button that show on hover, and it moves by its grip or its heading. A Cards button at the top lists every card, brings a hidden one back and resets the layout. Undo and Redo work on the page, and arrow keys and VoiceOver do the same as the pointer. Only the order and the hidden names are stored.

### Files Changed

| File | Action | Purpose |
|---|---|---|
| `insights-layout.swift` | Created | Order, packing and store |
| `insights-card-editing.swift` | Created | Grip, Hide, menu, drag and keys |
| `insights-view.swift` | Modified | Draws the page from the layout |
| `insights-card-layout-tests.swift` | Created | The suite of the layout |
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
| No editing mode | The operator asked for no new edit page and for cards that can simply be dragged |
| Cards keep their width | The request names moving, adding and hiding only |
| An order in place of free positions | It fits every window width, where the free grid of Widgets needed a layout per page size |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|---|---|
| Compile of app and tests | `exit=0` |
| Insights suites and the page width suite | `issues 0` |
| Pictures 21aa to 21al at 100 and 150 percent | Looked at, right |
| Convention, catalog and playbook checkers | `violations=0` |
| Test shard guard | Exit 0 |
| Drag with a real pointer | Not run, it would use the operator's screen |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **No sizes** A card cannot be made wider or narrower.
<!-- /ANCHOR:limitations -->

---
