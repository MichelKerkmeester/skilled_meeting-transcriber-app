---
title: "Feature Specification: Phase 6: Enforcement and migration"
description: "The 13 existing UI polish rules govern color well but no rule covers sizes, radii, padding, spacing or look-alikes, which is where 1,299 main-window literals sit. This phase adds those rules on a ratchet and sweeps the remaining screens to zero."
trigger_phrases:
  - "muesli design system convention tests"
  - "muesli raw value ratchet sweep"
importance_tier: "normal"
contextType: "planning"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 6: Enforcement and migration

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-19 in the z061 lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-13 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 6 of 6 |
| **Predecessor** | 005-catalog |
| **Successor** | None |
| **Handoff Criteria** | All P0 requirements pass and the screenshot render diff is empty or operator-approved |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 6** of the Muesli component library and design system setup specification. The audit, background research and full proposal are in `../research.md`.

**Scope Boundary**: Rules, the ratchet and the final sweep of main-window views. Exempt surfaces stay exempt unless the operator decides otherwise.

**Dependencies**:
- 001 baseline captured
- 005 catalog complete
- Operator decision on enforcement mode (open question 3)

**Deliverables**:
- `DesignSystemConventionTests` with raw-value and look-alike rules
- Ratchet over `design-system-baseline.tsv`
- Main-window sweep to zero per rule
- A recorded decision on a separate SwiftPM target

**Acceptance criteria** (all Met at evidence head `a40d22ebdb37eea69f9a9de6826b3a1d2c5ac44e`, see `implementation-summary.md`):
1. [x] Adding one raw `cornerRadius: 9` to a main-window view makes the convention suite fail and removing it passes. Evidence: the planted-radius test in `DesignSystemConventionTests` passes in both gate runs.
2. [x] Every raw-value rule reports zero main-window sites outside the allowlist. Evidence: both gate runs report `font: current=0 baseline=0`, `radius: current=0 baseline=0`, `padding: current=0 baseline=0`, `spacing: current=0 baseline=0` and `color: current=0 baseline=0`.
3. [x] A planted badge recipe and a planted card recipe each fail the suite. Evidence: both recipe tests in `DesignSystemConventionTests` pass in both gate runs.
4. [x] Every allowlist entry carries a reason string, and the suite prints the allowlist size. Evidence: the allowlist report prints `allowlist_entries=42 allowlist_plain_files=42`.
5. [x] A decision record names whether the layer moves to its own SwiftPM target, with reasons. Evidence: `decision-record.md` Q001 records the app-target default and its reasons, and Q002 answers the ratchet question.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
`UIPolishConventionTests` holds 13 rules, and they have kept raw colors in main-window views down to 30, but no rule covers font sizes, radii, padding, spacing or look-alike recipes. Main-window views carry 415 fixed font sizes, 75 radius literals, 335 padding literals and 444 spacing literals.

### Purpose
A design-system convention suite that fails on new raw values and look-alikes from day one through a ratchet, and a sweep that drives the main-window counts to zero.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
Run from `muesli-app/native/muesli-native/sources/muesli-native-app` at HEAD `dd126b6` on 2026-12-13, unless the command names a repo-relative path.
```text
$ grep -c "@Test(" muesli-app/native/muesli-native/tests/muesli-tests/ui-polish-convention-tests.swift
13
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Add raw text size, radius, padding, spacing and color rules, scoped to main-window views.
- Add private-style, plain-button, raw-divider, raw-field and look-alike recipe rules.
- Run every rule against the baseline so counts may fall but never rise, and switch a rule to a plain fail once it reaches zero.
- Sweep the remaining screens, worst offenders first: insights, settings, meeting chat, meeting detail, onboarding.
- Record whether to move the layer into its own SwiftPM target.

### Out of Scope
- Exempt surfaces - unless the operator brings them in
- Chart internals - named local constants on an allowlist

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `muesli-app/native/muesli-native/tests/muesli-tests/design-system-convention-tests.swift` | Create | Rules and ratchet |
| `muesli-app/native/muesli-native/tests/muesli-tests/design-system-baseline.tsv` | Modify | Counts fall as screens move |
| `muesli-app/native/muesli-native/sources/muesli-native-app/insights-view.swift` | Modify | Sweep |
| `muesli-app/native/muesli-native/sources/muesli-native-app/settings-view.swift` | Modify | Sweep |
| `muesli-app/native/muesli-native/sources/muesli-native-app/onboarding-view.swift` | Modify | Sweep |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | Ratchet holds | Adding one raw `cornerRadius: 9` to a main-window view makes `swift test --filter DesignSystemConventionTests` fail; removing it passes |
| REQ-002 | Main window at zero | Every raw-value rule reports zero main-window sites outside the allowlist |
| REQ-003 | Look-alikes caught | A planted badge recipe and a planted card recipe each fail the suite |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-004 | Target decision recorded | A decision record names whether the layer moves to its own SwiftPM target, with reasons |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: Main-window raw literal total falls from 1,299 to zero outside the allowlist.
- **SC-002**: `swift test` passes with the new suite enabled.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Recursive source readers from phase 001 | Rules miss subfolder files without them | Phase 001 REQ-003 proves the readers |
| Risk | False positives push people to allowlist everything | Med | Allowlist entries need a reason string and the test prints the allowlist size |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Answered 2026-12-19 in `decision-record.md` Q002: keep the ratchet form for all rules. A zero row in `design-system-baseline.tsv` already fails on any new literal, so no separate hard-fail switch is added.
<!-- /ANCHOR:questions -->

---
