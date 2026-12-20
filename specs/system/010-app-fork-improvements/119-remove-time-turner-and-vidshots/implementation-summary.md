---
title: "Implementation Summary: Phase 119: remove-time-turner-and-vidshots"
description: "Planning record for the Time Turner and Vidshots removal packet at head 67286003: complete inventory of 298 product files, 181 historical spec records and 7 deleted renders, shared-code boundary with proving call sites, user data handling, 117 and 118 overlap, ordered build tasks, expected test delta and acceptance criteria. Build not started."
trigger_phrases:
  - "time turner removal implementation summary"
  - "remove time turner implementation summary"
  - "vidshot removal implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/119-remove-time-turner-and-vidshots"
    last_updated_at: "2026-12-20T12:00:00Z"
    last_updated_by: "rm119"
    recent_action: "Authored the Level 2 planning packet, inventory, tasks and acceptance criteria"
    next_safe_action: "Build lane reads the landed 117 and 118 heads, reconciles the inventory and starts T001"
    blockers: []
    key_files:
      - "inventory.md"
      - "spec.md"
      - "plan.md"
      - "tasks.md"
      - "acceptance-criteria.md"
      - "checklist.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "rm119-plan-2026-12-20"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions:
      - "Shared meeting video boundary: rename VisualMemoryItem to MeetingVideoClip with the same Codable keys, keep ScreenRecordingPauseState, rename the surviving half of visual-memory-controller.swift to MeetingScreenRecordingController and move VisualMemoryCursor to GlobalSearchHistoryCursor"
      - "User data: leave visual-memory and feedback-captures untouched on disk, stop reading them, drop removed settings keys on launch, keep old SQLite tables untouched and unread, and name both folders in the pending changelog"
      - "Overlap: keep 117 Insights row, folder tree, Settings page and dropdown fixes and 118 People, Templates and page-header action bar while removing Time Turner and Vidshots"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary: Phase 119: remove-time-turner-and-vidshots

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 119-remove-time-turner-and-vidshots |
| **Completed** | 2026-12-20 |
| **Level** | 2 |
| **Status** | Planned: planning docs authored in the rm119 lane on 2026-12-20, build not started |
| **Head** | Integration head `6728600391cdcdb789e7dc04a81991a834a1176f`, branch `land` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

This is a plan-only packet. No app source, test, doc, render or script outside the 119 packet folder changed. The packet plans the complete removal of Time Turner and Vidshots from the app, the CLI and their docs while preserving shared screen capture, accessibility, permission, OCR, voice and storage helpers used by meetings, dictation, computer use and typing suggestions.

### Planning Packet Files

| File | Action | Purpose |
|------|--------|---------|
| `spec.md` | Created | Level 2 specification with the operator decision, measured head 67286003 behavior, scope, requirements, success criteria, risks, NFRs, edge cases, complexity and open questions |
| `plan.md` | Created | Removal map, shared-code boundary with proving call sites, user data handling, 117 and 118 overlap, expected test delta, testing strategy, dependencies, rollback and phase dependencies |
| `inventory.md` | Created | Complete file and symbol register: 298 product files, 181 historical spec files and 7 deleted render files, grouped by area with delete, edit or keep and a one-line reason |
| `tasks.md` | Created | Ordered build tasks T001 to T053 with a Verify clause per task, completion criteria and verification checklist |
| `acceptance-criteria.md` | Created | Closure criteria AC-001 to AC-016 covering inventory coverage, zero-term sweep, shared helpers, user data, settings migration, sidebar order migration, CLI, search, docs, renders, 117 and 118 overlap, build and gates, strict validation, changelog note and operator manual row |
| `checklist.md` | Created | Planning checklist ticked from this lane and build checklist left unticked until the build lane reads its own evidence |
| `description.json` | Updated | Packet identity, keywords and level for the 119 packet |
| `graph-metadata.json` | Updated | Packet graph metadata with planned status and packet document hashes |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The planning lane read `/Users/michelkerkmeester/muesli-recovery/lanes/design-briefs/build-template.md` and the repository AGENTS.md, scaffolded the packet from the Level 2 spec templates with `create.sh --level 2 --path specs/system/010-app-fork-improvements/119-remove-time-turner-and-vidshots --skip-branch`, verified the template files were written on disk, and rewrote the packet documents. The inventory was built from `git ls-files` at head 67286003 with a literal search (`time[ _-]?turner|vidshots?`) and an extended type and folder search (`TimeTurner`, `VisualMemory`, `FeedbackCapture`, `Vidshot`, `ScreenHistory`, `ScreenMemory`), counted 298 product files and 181 historical spec files, and classified each file by reading the source, tests, docs, design system, scripts and lanes 117 and 118. Shared helpers were proved by reading their surviving call sites. No build, gate, render, install or app drive ran in this planning lane. The build lane follows `tasks.md` in order and commits with the packet Spec trailer.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Keep the shared meeting video boundary and rename its types | `MeetingVideoStore`, meeting screen recording, the writer, transcriber and audio buffer are meeting behavior. Renaming `VisualMemoryItem` to `MeetingVideoClip` with the same Codable keys, keeping `ScreenRecordingPauseState`, moving the cursor to `GlobalSearchHistoryCursor` and renaming the surviving controller to `MeetingScreenRecordingController` removes the old feature names without risking stored meeting video clips or breaking meeting recording |
| Leave user files untouched and sanitize settings on launch | The operator recommendation removes the feature without deleting user data. `visual-memory/` and `feedback-captures/` stay on disk, old tables stay untouched and unread, removed settings keys drop on a successful load, and the pending changelog names both folders |
| Delete 19 catalog entries and 19 playbook scenarios and renumber MUE ids contiguously | The playbook checker rejects id gaps. Closing the gaps after removing Time Turner and Vidshots entries keeps the checker's contiguous-id rule and leaves the remaining entries aligned |
| Retarget and trim shared fixtures instead of deleting shared suites | `test_meeting_video_encoding.py`, `MeetingRecordingWriterTests`, `screenshot-reference-render-tests.swift`, shared search, chat and history suites cover surviving behavior. Remove feature-only probes and cases, keep meeting and surviving coverage |
| Treat 117 and 118 overlap as known work | The sidebar, Settings, controller, search, shortcuts, templates tests, changelog, design-system docs and renders land from 117 and 118 first. Reading their landed files and keeping their features lets the builder rebase knowingly |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Planning scope | PASS: no source, test, doc, render or script outside the 119 packet folder changed. `git status --porcelain` lists only the packet folder and the planning summary file outside it |
| Inventory coverage | PASS: 298 product files, 181 historical spec files and 7 deleted render files classified with delete, edit or keep. Product areas include 81 muesli-native-app, 20 core, 6 CLI, 59 test, 4 app docs, 12 design system, 38 catalog, 36 playbook, 12 screenshots and manifest, 2 changelog, 10 scripts and 25 root skill files |
| Shared boundary | PASS: kept helpers and proving call sites recorded in `plan.md` section 3 for screen context OCR, meeting video store and controller, screen recorder, audio buffer, recording writer, transcriber reader, permission monitor, history reader and search kinds, theme roles, stats line, privacy copy, storage usage and meeting video encoding probes |
| User data handling | PASS: both data folders, old SQLite tables, removed settings keys, saved sidebar order and pending changelog removal note specified in `plan.md` User Data Handling |
| 117 and 118 overlap | PASS: shared source, test, script and doc files named in `plan.md` section 8 |
| Packet strict validation | PASS: `bash /Users/michelkerkmeester/MEGA/Development/Skilled/.skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/119-remove-time-turner-and-vidshots --strict` printed `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED` with Status planned |
| Build and gates | Not run: planning lane only. The build lane records base count, expected delta, build `ok` line and two equal gate runs |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Build not started** The packet is a plan only. All build and verification tasks stay unticked until the build lane lands over 117 and 118.
2. **Line numbers will drift** The source line numbers in `inventory.md` and `plan.md` describe head 67286003. The build lane reconciles the same paths and symbols at its landed head and updates anchors after rebasing over 117 and 118.
3. **Expected gate count is a range** The exact final test count depends on how many mixed-suite cases are removed and added at the landed head. `plan.md` section 1 states the deleted suites, deleted files, gated suites and expected delta, and the build lane records the measured base and final counts.
4. **Operator manual checks** Checks in the installed app are the operator's after an install and stay listed as operator items in the build record. The planning lane do not install or drive the app.
<!-- /ANCHOR:limitations -->
