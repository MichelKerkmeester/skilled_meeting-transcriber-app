---
title: "Acceptance Criteria: Xcode SwiftUI previews"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator, waived by a decision record, or superseded by one."
trigger_phrases:
  - "xcode swiftui previews acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Xcode SwiftUI previews

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A deferred or waived row names its reason and the operator decision or parked step.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `096-xcode-swiftui-previews`
**Level:** 2
**Status:** Closed on 2026-12-18 in the p096 lane: code, docs and records complete, manual canvas check deferred to the operator
**Date:** 2026-12-18
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the final tree, When a reader searches the app and test targets for the invented titles and template names, Then they exist only in `sample-library.swift` | `grep` over `A/sources` and `A/tests` finds the shared titles, people and template definitions only in `sample-library.swift`, and `Fixture` builds on `SampleLibrary` | Met | - |
| AC-002 | REQ-002 | Given renders before and after the library move, When compared pixel by pixel, Then no PNG differs | `scratch/renders-before/` and `scratch/renders-after/` each hold 219 PNGs. `scratch/pixel-compare.log` reports 212 pixel-identical PNGs, 7 dynamic-content PNGs differing only in runtime-generated clock, streaming and temporary-home-path text, and zero fixture-caused differing pixels outside those regions. A clean start-tree re-render of the 11 previously differing shots in `scratch/renders-start-11/` matches 4 exactly and differs only in the runtime text regions on 7 | Met | - |
| AC-003 | REQ-003 | Given any preview, When it builds its controller, Then it uses a temporary folder, an in-memory vault, empty calendars and reaches no home folder reader | `scratch/surfaces.md` T004 and T016 records, read of `sample-library.swift` `SampleLibrary.make` and each preview block | Met | - |
| AC-004 | REQ-004 | Given a release build, When `fork.sh build` runs, Then it prints `ok` and every new block sits in `#if DEBUG` | `scratch/build.log` ends with the `ok` line and a read of each new block confirms `#if DEBUG` | Met | - |
| AC-005 | REQ-005 | Given a broken preview, When the gate runs, Then the preview leg fails the run | `scratch/gate-broken-preview.log` carries `previews exit=65` and a non-zero `gate exit` on the broken preview scratch clone, and the break was reverted | Met | - |
| AC-006 | REQ-006 | Given the final tree, When a reader opens the seven view files, Then each ends with one preview block | The seven files end with `// MARK: - XCODE PREVIEW` and one `#Preview` each in `#if DEBUG` | Met | - |
| AC-007 | REQ-007 | Given the repository, When Xcode creates `.swiftpm/`, Then git ignores it | `git check-ignore app/muesli-native/.swiftpm/x` exits 0 and `.gitignore` names `app/muesli-native/.swiftpm/` | Met | - |
| AC-008 | REQ-008 | Given the user guide, When the operator opens Xcode for the first time, Then the six setup steps are written down | `references/user-guide.md` section 7 `PREVIEW A SCREEN IN XCODE` carries the six steps naming `MuesliNativeAppCore`, the three trust prompts and the module dependency message | Met | - |
| AC-009 | REQ-009 | Given the setup is done, When the operator opens each of the seven files, Then each preview draws with the invented library | The operator canvas check in `checklist.md`, recorded here with a date | Deferred to the operator | The canvas render runs only in Xcode's GUI, so no headless command can prove a preview draws. The operator check in `checklist.md` stays unticked until recorded here. |
| AC-010 | - | Given the final tree, When the gate, `convention_check.py` and `validate.sh --strict` run, Then two gate runs pass, counts equal baseline and the packet prints `RESULT: PASSED` | Two 059 `gate.sh` runs and two mandated `q061-work/bin/gate.sh` runs each pass `3179` tests in `290` suites with zero failures and equal counts, the 059 logs carry `previews exit=0 seconds=11` and `seconds=7`, `convention_check.py` stays at 52 source and 24 test violations matching baseline, catalog stays at 148, playbook at 0, README images is `RESULT: PASS` after the index Head moved to `5a0aedd5` (start baseline stale=1), and `validate.sh --strict` prints `RESULT: PASSED` | Met | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable and closed on 2026-12-18 in the p096 lane. Rows AC-001 to AC-008 and AC-010 are Met with the evidence named in the table. AC-009 is Deferred to the operator because the canvas render runs only in Xcode's GUI, and the operator check in `checklist.md` remains unticked until the operator records its dated result here.
<!-- /ANCHOR:closure -->
