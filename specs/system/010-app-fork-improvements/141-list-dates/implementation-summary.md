---
title: "Implementation Summary"
description: "Every list writes its dates in one form. Tests run."
trigger_phrases:
  - "list dates implementation summary"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/141-list-dates"
    last_updated_at: "2026-12-25T11:50:00Z"
    last_updated_by: "claude-session"
    recent_action: "Closed the packet on the tested head"
    next_safe_action: "None"
    blockers: []
    key_files:
      - "app/native/sources/native-app/date-formatting.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-141-list-dates"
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
| **Spec Folder** | 141-list-dates |
| **Completed** | 2026-12-25 |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Commit `56e100635` gives every list the form `25.12.2026`. Rows of a folder moved from the time column to the date column, which has one fixed width for a date and for "Yesterday", so the faces stay on one line.

List dates found and changed: folder rows, Folders column, tiles, folder list and its Latest column, dated meeting rows, People and its samples, Dictionary, search results, speaker picker, Review older meetings, failed recordings, import preview, meetings of a person, chat history, chat mentions, chat sources and the chat scope picker.

No list, unchanged: day headings, Today band, charts, milestones, task chips, calendar, menu bar, meeting page, exports and file names.

### Files Changed

| File | Action | Purpose |
|---|---|---|
| `app/native/sources/native-app/date-formatting.swift` | Modified | The shared functions |
| `app/native/sources/native-app/design-system/molecules/list-row.swift` | Modified | Width and place of the date column |
| 16 view and layout files | Modified | Use the shared functions |
| 10 test files | Modified | The new form |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Written by hand in one worktree and forwarded to `d129-rel`.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|---|---|
| "Today" and "Yesterday" stay | They say more than a date, and the request was about day and number |
| Fixed form instead of the region | The operator gave the exact form |
| Rows with date and clock change too | They stand in the same kind of list |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|---|---|
| Compile of app and tests | `exit=0` |
| Suites of the lists | `issues 0` |
| Pictures 01n, 01o, 01v, 01x and 05p at 100 and 150 percent | Looked at, right |
| Convention, catalog and playbook checkers | `violations=0` |
| Test shard guard | Exit 0 |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Less room for the title** In a narrow column the date moves under the title, so the row is taller there.
<!-- /ANCHOR:limitations -->

---
