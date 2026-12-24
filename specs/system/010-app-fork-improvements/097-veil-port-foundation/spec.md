---
title: "Feature Specification: Phase 097: veil-port-foundation"
description: "The foundation every later port phase reads: a provenance and licence record, the Veil token mapping written into our design system, new motion and artwork tokens, the per-ported-file provenance line and the test scaffolding."
trigger_phrases:
  - "veil port foundation"
  - "phase 097 veil port foundation"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 097: veil-port-foundation

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1, port phase 1 of the 086 Veil research |
| **Status** | Done: closed on 2026-12-19 in the veil lane, the written licence grant from the Veil owner before any push deferred to the operator |
| **Created** | 2026-12-18 |
| **Branch** | `veil` in the lane clone, no push |
| **Parent Spec** | ../spec.md |
| **Phase** | 097 |
| **Predecessor** | 086-veil-feature-port |
| **Successor** | 098-veil-port-calendar-accounts |
| **Handoff Criteria** | The phase builds on its own lane, the focused suites and two full gate runs pass at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 097** of the app fork improvements specification, port phase 1 of the Veil port planned in `../086-veil-feature-port/research/research.md` section Q5.

**Scope Boundary**: the design system docs and tokens, the provenance record, the new test suites and `scripts/fork.sh` filter registration. It changes no visible screen and no meeting content.

**Dependencies**:
- `R` section Q2, the token mapping this packet writes down
- D3 of `goal.md`: any new suite gets its filter in `scripts/fork.sh`
- The operator's written licence grant, held outside this packet

**Deliverables**:
- A provenance record at `D/styles/veil-provenance.md` naming the Veil source path, the owner's port permission of 2026-12-17, the missing LICENSE file and the notice each ported file carries
- The Q2 token mapping of `R` written into `D/styles/mapping.md` as Veil rows beside the existing role map at lines 33-54
- New motion and artwork tokens (durations, easing, glow, shader quality tiers) in `D/tokens/` and `S/design-system/tokens/`
- The per-ported-file provenance line convention, one comment line naming the Veil source file and line range
- Test scaffolding: a provenance grep test and token role tests on the `TranscriberModeStyleTests` pattern
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Every later port phase copies Veil behaviour into our app. Veil carries no LICENSE file at its root, and our design system has one dark appearance with a role map that Veil's themes would bypass. Before any feature port lands, the licence basis, the token mapping and the provenance convention must exist, or every later phase inherits an unrecorded licence and unmapped colours.

### Purpose
Give phases 098 to 106 a recorded licence basis, a single token mapping and a provenance line convention they all read, so no ported file lands without both.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
Veil source tree (read-only, external to this clone): 123 Swift files, 41742 lines.
Veil root holds no LICENSE file (ls of the tree root, 2026-12-18).
Veil bundled fonts: 6 OFL families under Resources/Fonts with OFL-*.txt texts.
Our design system: one Dark appearance, role map at app/design-system/styles/mapping.md:33-54.
Our component manifest: 44 components in app/design-system/components.json.
Our token files: theme.swift and palette.swift under app/native/sources/native-app/design-system/tokens/.
No app source changed by this packet yet: tree clean at head 2a15bfa9 on 2026-12-18.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
1. A provenance record at `D/styles/veil-provenance.md` naming the Veil source path, the owner's port permission of 2026-12-17, the missing LICENSE file and the notice each ported file carries
2. The Q2 token mapping of `R` written into `D/styles/mapping.md` as Veil rows beside the existing role map at lines 33-54
3. New motion and artwork tokens (durations, easing, glow, shader quality tiers) in `D/tokens/` and `S/design-system/tokens/`
4. The per-ported-file provenance line convention, one comment line naming the Veil source file and line range
5. Test scaffolding: a provenance grep test and token role tests on the `TranscriberModeStyleTests` pattern

### Out of Scope
- Any ported feature code. Phases 098 to 106 own that
- A licence grant in writing from the Veil owner. The operator holds that conversation
- Bundled font files. Phase 099 decides per theme, with OFL texts
- Any change to the visible screen

### Files to Change

Path note: `S` is `app/native/sources/native-app/`, `C` is `app/native/sources/transcriber-cli/`, `T` is `app/native/tests/transcriber-tests/` and `D` is `app/design-system/`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `D/styles/veil-provenance.md` | New | The provenance and licence record |
| `D/styles/mapping.md` | Modify | The Veil token rows beside the role map at lines 33-54 |
| `D/tokens/` | Modify | Motion and artwork token collections |
| `S/design-system/tokens/theme.swift` | Modify | The Swift side of the new tokens |
| `T/veil-provenance-tests.swift` | New | The provenance grep test |
| `T/design-token-role-tests.swift` | New | Token role tests on the TranscriberModeStyleTests pattern |
| `scripts/fork.sh` | Modify | The new suites registered in TEST_FILTERS per D3 |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | A provenance and licence record exists | `D/styles/veil-provenance.md` names the Veil source path, the owner permission of 2026-12-17 and the missing LICENSE file |
| REQ-002 | The Q2 token mapping is written into mapping.md | Every Q2 row of `R` has a mapping.md row naming our token or the new token |
| REQ-003 | Motion and artwork tokens exist and resolve through our roles | The token role tests pass and no new token bypasses the role map |
| REQ-004 | The per-file provenance line convention is written down and tested | The grep test fails when a ported file lacks the line and passes when it carries it |
| REQ-005 | The new suites are registered in the gate | `rg` prints both suite names inside TEST_FILTERS in `scripts/fork.sh` |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The provenance record exists and names the licence basis and the per-file line convention.
- **SC-002**: mapping.md carries the Veil rows and the token role tests pass.
- **SC-003**: The full gate runs twice at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Licence grant not yet in writing | Ported code could land without a recorded basis | Keep all ported code local until the grant arrives, and record the owner's permission now |
| Risk | Token mapping drifts from Q2 | Later phases map colours by hand | REQ-002 makes mapping.md the single source |
| Dependency | Phases 098 to 106 read these tokens | A late token change ripples through every phase | Land 097 first, as the order rationale in `R` states |
| Risk | New tokens bypass the dark-only decision | A light token set creeps in | Artwork tokens stay inside the overlay, chrome stays on our roles |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- The operator holds the written licence grant conversation with the Veil owner. This packet records the permission of 2026-12-17 in `app/design-system/styles/veil-provenance.md` and waits for the writing. Still an operator item.
- Resolved on 2026-12-19: the provenance record lives in `app/design-system/styles/veil-provenance.md`, beside `mapping.md`.
<!-- /ANCHOR:questions -->

---
