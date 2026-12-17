---
title: "Acceptance Criteria: Phase 42: auto-record-calendar-calls"
description: "The criteria the calendar call auto-record packet satisfies before it closes, each met with evidence observed in the clone and checked against 250fa18."
trigger_phrases:
  - "auto record calendar calls acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 42: auto-record-calendar-calls

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/042-auto-record-calendar-calls
**Level:** 2
**Status:** Complete
**Date:** 2026-12-11
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given calendar auto-record on and a detected call matching an event, When the detected path decides, Then it records without the prompt; with the toggle off or no match it prompts | "a detected call that matches a calendar event records without a prompt" passes in `gate-1.log` and `gate-2.log`; it failed to build on the old sources (`red-tests-first.log`) | Met | - |
| AC-002 | REQ-002 | Given the calendar-start path and a detected call in the event's room, When it decides, Then it records the call instead of asking | the decision table rows for `recordDetectedCall` pass in both gates | Met | - |
| AC-003 | REQ-003 | Given an event that started past the 600 second window and still runs, When a call in its room is detected, Then it records; after the event ends it does not match | "a call joined after the auto-record start window still matches" passes in both gates | Met | - |
| AC-004 | REQ-004 | Given a recording running, an attempt already made or a calendar prompt up, When a call is detected, Then no automatic start happens; a failed start shows the prompt | the detected-path table and the `keepCurrentRecording` rows pass in both gates; the fallback is in `muesli-controller.swift` | Met | - |
| AC-005 | REQ-005 | Given an Aside helper holding the microphone, When the resolver runs, Then it yields an Aside browser candidate, and Aside is in the detector and ScriptingBridge lists | "Aside is a meeting browser" passes in both gates; the existing allowlist alignment test still holds | Met | - |
| AC-006 | REQ-006 | Given the final tree, When the gate and build run, Then both pass | `Test run with 1961 tests in 167 suites passed` twice against a baseline of 1958 in 167; `build.log` prints the `ok` line | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is met in the clone at `250fa18` with the change uncommitted, handed back as `scratch/042.patch` (9 files), which `git apply --check` accepts on a fresh `250fa18` checkout. Nothing is applied on main or installed.
<!-- /ANCHOR:closure -->
