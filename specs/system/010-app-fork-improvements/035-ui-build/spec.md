---
title: "Feature Specification: Phase 35: ui-build"
description: "Builds the two approved plans of phase 033: the UI polish plan (components, layout, color) and the UI improvements plan (capabilities), in four gated phases, in a scratch clone, handed back as a patch."
trigger_phrases:
  - "ui build"
  - "phase 35 ui build"
  - "ui polish build"
  - "notes bundle regenerate my notes"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 35: ui-build

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-12-10 |
| **Branch** | none; built in the clone `~/transcriber-recovery/035`, handed back as `scratch/035.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 35 |
| **Predecessor** | 033-ui-references |
| **Successor** | None |
| **Handoff Criteria** | Each build phase passes the gate twice in the clone cache, `fork.sh build` prints its `ok` line, the catalog and playbook checkers stay clean, and `scratch/035.patch` applies to the main tree HEAD with `git apply --check` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the view, theme and control files the two plans in `../033-ui-references/` name, their tests, `scripts/fork.sh` test filters, and the catalog, playbook, history and fork bookkeeping those changes make stale. The recording writer, capture and ASR backends and the Models page belong to phase 034, which runs in parallel in `~/transcriber-recovery/034`; a shared file gets the smallest change that does the job. Nothing is installed, committed to the main repo or pushed.

**Dependencies**:
- The clone `~/transcriber-recovery/035` at `a46e415`, gated with its own cache `~/Library/Caches/transcriber-fork-recovery-035`
- DeepSeek V4.1 Flash max workers through cli-pi on OpenScale, inside the machine-wide two-slot lock shared with phase 034
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
Phase 033 found that many views draw their own controls instead of the shared ones, some labels fail contrast with common accents, pages do not share a frame, and the finished meeting hides the operator's own notes, makes a template change take two menu trips and offers no undo for a regenerate. The operator approved both plans on 2026-12-10 with answers to every open question.

### Purpose
Build the approved items in the operator's order, each phase gated before the next, and record any item that turns out wrong or blocked once the code is read.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh ~/transcriber-recovery/035 gate-baseline.log   (clone at a46e415, before any change)
Test run with 1785 tests in 140 suites passed after 45.254 seconds.
$ docchecks.sh ~/transcriber-recovery/035
anchors: entries=264 anchors=755 violations=1
playbook: scenarios=264 entries=264 violations=0
convention sources: violations=21
convention tests: violations=0
```
The one anchor violation is the `agent-terminal` line of `features.tsv`, which predates this packet. The 21 source convention violations predate it too.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Phase 1: the S items of `ui-polish-plan.md` except the spacing and opacity sweeps (L5, K5).
- Phase 2: the notes bundle of `ui-improvements-plan.md`: N2 template menu with Regenerate, N1 My notes / AI notes switch, N5 undo for Regenerate.
- Phase 3: the rest of the capability top 10 (M1, P1, M2, T1, T2, S1, L1, T3), then the next-in-line items the plan rates worth the effort.
- Phase 4: the M items of the polish plan, then the spacing and opacity sweeps last.
- Phase 5: a verify pass over phases 1 to 4 against both plans and the design rules, the fixes it calls for, and the field style with a placeholder role.

### Out of Scope
- Phase 034 work: two-channel recording, WAV default, M4A bitrate, the automatic full pass and new ASR models.
- Anything 032 shipped or decided, Time Turner (stays off), the notch and floating indicators.

### Operator answers that bind
- C3: the 16 prominent buttons switch to `.Skilled Transcriber(.primary)`, no render first.
- L1: capped page frame on every page except Settings, Timeline and Dictations.
- Sweeps are their own last phase.
- T2: Command F focuses the transcript find field when a meeting is open.
- N1: Export writes whichever notes are showing.
- N3: a ticked action item counts as done.
- L1 (capability): side by side is on by default in wide windows, tabs in narrow ones.
- Field style (2026-12-11): "Retry with a hint color". The packet closes after a verify pass (operator, 2026-12-11: "Yes, close both packets").
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | Each phase is gated before the next | The gate passes twice and `fork.sh build` prints `ok` with the phase's changes |
| REQ-002 | Behavior changes are test-first | A test fails before the fix, passes after, and catches a named mutant |
| REQ-003 | Visual changes keep the view tests green | The gate passes; the render harness shows the changed screens |
| REQ-004 | Skipped items carry evidence | `tasks.md` names the item, the reason and the file and line that show it |
| REQ-005 | Docs follow code | Feature catalog, playbook, history and fork markers are updated and their checkers are clean |
| REQ-006 | One field style whose placeholder never reads as a value | A test fails when the placeholder color equals the value color; the placeholder meets 4.5:1 on the field fill in Light, Dark and Ultra Dark; renders show the placeholder dimmer at the value's weight |
| REQ-007 | A verify pass closes what it finds | Each finding names a file and line and the evidence, and is fixed with a test or a render, or reported with its reason |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The full gate passes twice on the final tree and `names.sh` prints `missing: 0` both times.
- **SC-002**: `fork.sh build` in the recovery cache ends with its `ok` line, and nothing is installed.
- **SC-003**: The checkers match the baseline: anchors 1, playbook 0, convention 21 and 0.
- **SC-004**: `git apply --check scratch/035.patch` exits 0 on the main tree at `a46e415`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | The 034 clone changes recording, ASR and the Models page in parallel | A shared file conflicts at merge | Shared files get the smallest change; `settings-view.swift` stayed out of the sweeps |
| Risk | A render harness cannot reach the transcript tab, the recording layout or the player | Those views ship without a render check | Tests cover their rules; the live check in the running app stays open for the operator |
| Risk | AppKit draws a plain native field's text and title itself | An empty field reads as filled, a value draws heavier | The field style draws the resting text and the placeholder in SwiftUI, a convention test keeps native fields untitled |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None blocks closure. The live check in the running app (T045) is the operator's, because this run may not launch or quit Skilled Transcriber.
<!-- /ANCHOR:questions -->
