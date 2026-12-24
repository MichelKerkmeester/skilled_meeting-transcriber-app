---
title: "Tasks: Mistral transcription and model choice per meeting"
description: "The task list for the hosted Mistral models and the model control, with the live test as the one open task."
trigger_phrases:
  - "mistral transcription tasks"
  - "model choice tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Mistral transcription and model choice per meeting

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the documentation and record the shapes (`plan.md`). Verify: section 3 names each URL.
- [x] T002 Compare the code with the record (`mistral-transcription-client.swift`, `mistral-realtime-client.swift`). Verify: `a file request carries the documented fields and hides the file name` passes.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 File client, errors and retry rules (`app/native/sources/transcriber-core/mistral-transcription-client.swift`). Verify: `MistralTranscriptionTests` passes.
- [x] T004 Realtime client, dictation session and meeting stream (`app/native/sources/native-app/mistral-realtime-client.swift`). Verify: `MistralRealtimeTests` passes.
- [x] T005 Final transcript of a recording, one request per channel (`app/native/sources/native-app/mistral-recorded-transcription.swift`). Verify: `MistralRecordedTranscriptionTests` passes.
- [x] T006 Key in the vault and the Mistral section (`app/native/sources/native-app/mistral-connection-settings.swift`). Verify: `the key lives in the vault and never in the settings file` passes.
- [x] T007 CLI model and live check (`app/native/sources/transcriber-cli/mistral-command.swift`). Verify: `MistralCLITests` passes.
- [x] T008 Choice, precedence and event store (`app/native/sources/native-app/meeting-model-choice.swift`). Verify: `MeetingModelChoiceTests` passes.
- [x] T009 Shared control and its menu (`app/native/sources/native-app/meeting-model-menu.swift`). Verify: `MeetingModelMenuTests` passes.
- [x] T010 Meeting page, floating transcript, overview, Up next card and empty state (`app/native/sources/native-app/meeting-model-surfaces.swift`). Verify: the renders named in AC-006 exist.
- [x] T011 Transcript model column and Re-transcribe (`app/native/sources/transcriber-core/dictation-store.swift`). Verify: `a meeting keeps the model that made its transcript` passes.
- [x] T012 Catalog, playbook, design system, README, skills and changelog. Verify: the four document checkers print `violations=0` or PASS.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T013 Render every new state and look at it (`app/assets/screenshots`). Verify: `check_set.py` passes.
- [x] T014 Build the app (`scripts/app.sh`). Verify: the build log ends with `exit=0`.
- [x] T015 Run the gate twice at the same head. Verify: both logs name the same count and 0 failures.
- [B] T016 Run playbook MUE-267 with the operator's key. Verify: its pass criteria. Waits for the key.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [ ] No `[B]` blocked tasks remaining
- [ ] Manual verification passed
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Decisions**: See `decision-record.md`
- **Closure gate**: See `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in spec.md
- [x] CHK-002 [P0] Technical approach defined in plan.md
- [x] CHK-003 [P1] Documentation pages read and recorded with their URL
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] `convention_check.py app` prints `violations=0`
- [x] CHK-011 [P0] No native menu, picker or context menu in the new files
- [x] CHK-012 [P1] Every refusal has its own message
- [x] CHK-013 [P1] Comments keep the durable why and name no packet or task
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Two gates pass with equal counts
- [ ] CHK-021 [P0] The live test MUE-267 passes. Waits for the operator's key
- [x] CHK-022 [P1] Drop, resume, cancel and retry are tested
- [x] CHK-023 [P1] Each documented refusal is tested
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No key in the repository, the settings file, logs, errors or renders
- [x] CHK-031 [P0] Consent, key and Privacy mode are checked before each request
- [x] CHK-032 [P1] No test calls the real service or reads a key
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan and tasks agree
- [x] CHK-041 [P1] Catalog, playbook and design system follow the change
- [x] CHK-042 [P2] README names Mistral as optional
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Logs and render output stay outside the repository
- [x] CHK-051 [P1] No scratch file is left
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 7/8 |
| P1 Items | 10 | 10/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-22. The open item is the live test.
<!-- /ANCHOR:summary -->
