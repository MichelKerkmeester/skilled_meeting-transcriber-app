---
title: "Acceptance Criteria: component-library-reference"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "component manifest acceptance criteria"
  - "phase 107 acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: component-library-reference

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/107-component-library-reference` |
| **Scope** | The research phase, then step 3 of `research/architecture-analysis.md` section 5.1, the contract scaffold |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, the tests named below |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001, REQ-002, REQ-003 | Given the research phase, When read, Then the libraries are recorded, nothing third-party is tracked and 18 families are referenced | `research/libraries.md`, `research/component-reference.md`, done-check leg 11 | Met | - |
| AC-002 | REQ-004, REQ-005 | Given the decision, When read, Then each wave packet has its changes and the architecture is adopted | `decision.md` section 3 and Operator decisions | Met | - |
| AC-003 | REQ-006 | Given the app source, When the unlisted check runs, Then every shared Skilled Transcriber view is a listed component, part or internal | `unlistedViews` prints 0 findings, done-check leg 2 | Met | - |
| AC-004 | REQ-007 | Given the manifest, When parity runs, Then every type, part, model and axis matches Swift | `manifestParity` report, `checkersFindDrift` | Met | - |
| AC-005 | REQ-008 | Given the Swift theme, When it and `tokens.json` differ, Then the gate fails with the regenerate command | `committedFileMatchesTheme`, `everyTokenIsExported`, the canary run | Met | - |
| AC-006 | REQ-009 | Given drift between the manifest and the docs, When the guards run, Then they print and pass | `enforced = false`, the report lines in both gate logs | Met | - |
| AC-007 | REQ-010 | Given the code commit, When diffed against the base, Then no app source changed | done-check leg 1 | Met | - |
| AC-008 | REQ-011 | Given the design-system docs, When read, Then a template with five headings and a written Badge entry exist | done-check leg 5 | Met | - |
| AC-009 | REQ-012 | Given the docs, When read and checked, Then they describe the contract and the checkers keep their baselines | done-check legs 6 and 7 | Met | - |
| AC-010 | REQ-013 | Given the final app tree, When built, gated twice and checked, Then the build prints `ok`, both runs pass at or above 2928 tests and `check_set.py` passes | done-check legs 8 to 10 | Met | See `implementation-summary.md` |
| AC-011 | REQ-008, REQ-011 | Given a Figma file and the installed app, When the operator imports the tokens, reads the entry and runs VoiceOver on a badge | `scratch/manual.md` three rows | Deferred to the operator | No Figma file exists yet, and the entry is the operator's to accept |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Rows AC-001 to AC-010 are met with the evidence named. AC-011 is the operator's: the template review now, the VoiceOver row after any install, and the Figma import once a Figma file exists.
<!-- /ANCHOR:closure -->
