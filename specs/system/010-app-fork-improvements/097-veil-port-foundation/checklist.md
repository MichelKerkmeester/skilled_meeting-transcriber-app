---
title: "Checklist: veil-port-foundation"
description: "The working checklist for phase 097: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "veil port foundation checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: veil-port-foundation

One line per thing that has to be true before this phase is called done. Planning lines are ticked from the r086 lane on 2026-12-18. Build lines stay unticked until the build lane runs and reads its own evidence.

## Planning

- [x] CHK-001 Packet docs authored (spec.md, plan.md, tasks.md, checklist.md, description.json, graph-metadata.json, scripts/done-check.sh).
- [x] CHK-002 Registered in the parent phase map and the parent graph metadata children_ids.
- [x] CHK-003 Named in the 086 research phase plan at `../086-veil-feature-port/research/research.md` section Q5.

## Build

- [x] CHK-101 The provenance record exists at `D/styles/veil-provenance.md` and names the licence basis. Evidence: `app/design-system/styles/veil-provenance.md` sections 1 to 4 name the Veil source path, the 2026-12-17 owner permission, the missing `LICENSE`, the operator decisions, the provenance line and the ported file registry. `VeilProvenanceTests.recordNamesLicenceBasis` passed in `scratch/focused.log`.
- [x] CHK-102 mapping.md carries the Veil token rows and the token role tests pass. Evidence: `app/design-system/styles/mapping.md` holds the 15-row `veil-map` table and the 32-row `veil-tokens` table. `DesignTokenRoleTests` passed 5 tests and `DesignTokenExportTests` passed 5 tests in `scratch/focused.log`.
- [x] CHK-103 The provenance grep test fails when a ported file lacks the line. Evidence: `veil-provenance-tests.swift` `missingLineIsReported` asserts a registered file without the line produces `missing the Veil provenance line` and passes with a valid line. The suite passed 4 tests in `scratch/focused.log`.
- [x] CHK-190 The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`. Evidence: `scratch/focused.log` reports 14 tests in 3 suites passed, `scratch/gate1.log` and `scratch/gate2.log` each report 3235 tests in 301 suites passed and `gate exit=0`.
- [x] CHK-191 `fork.sh build` ends with `ok`. Evidence: `scratch/build.log` starts `head=e1311362cd311bf73b7dd2c4a41797c9cdbeece6` and ends with the signed staging `ok` line and `build exit=0`.
- [x] CHK-192 `validate.sh --strict` on this packet prints `RESULT: PASSED`. Evidence: the closing strict validator run printed `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED`.
- [ ] CHK-193 Operator rows, deferred to the operator. Operator items left unticked: the written licence grant from the Veil owner before any push, and the push go-ahead itself. No manual app check applies.
