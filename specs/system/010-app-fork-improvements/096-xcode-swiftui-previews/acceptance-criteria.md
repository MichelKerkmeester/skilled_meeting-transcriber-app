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
**Status:** Planned, parked until 087 to 095 land
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the final tree, When a reader searches the app and test targets for the invented titles and template names, Then they exist only in `sample-library.swift` | `grep` over `A/sources` and `A/tests` | Pending | - |
| AC-002 | REQ-002 | Given renders before and after the library move, When compared pixel by pixel, Then no PNG differs | T007 comparison output | Pending | - |
| AC-003 | REQ-003 | Given any preview, When it builds its controller, Then it uses a temporary folder, an in-memory vault, empty calendars and reaches no home folder reader | T004 and T016 records, read of `sample-library.swift` | Pending | - |
| AC-004 | REQ-004 | Given a release build, When `fork.sh build` runs, Then it prints `ok` and every new block sits in `#if DEBUG` | T024 output and a read of each block | Pending | - |
| AC-005 | REQ-005 | Given a broken preview, When the gate runs, Then the preview leg fails the run | T019 gate log | Pending | - |
| AC-006 | REQ-006 | Given the final tree, When a reader opens the seven view files, Then each ends with one preview block | Read of the seven files | Pending | - |
| AC-007 | REQ-007 | Given the repository, When Xcode creates `.swiftpm/`, Then git ignores it | `git check-ignore app/muesli-native/.swiftpm/x` exits 0 | Pending | - |
| AC-008 | REQ-008 | Given the user guide, When the operator opens Xcode for the first time, Then the six setup steps are written down | Read of `references/user-guide.md` | Pending | - |
| AC-009 | REQ-009 | Given the setup is done, When the operator opens each of the seven files, Then each preview draws with the invented library | The operator canvas check in `checklist.md`, recorded here with a date | Pending, will be Deferred to the operator at landing | The canvas render runs only in Xcode's GUI |
| AC-010 | - | Given the final tree, When the gate, `convention_check.py` and `validate.sh --strict` run, Then two gate runs pass, counts equal baseline and the packet prints `RESULT: PASSED` | T025 to T027 | Pending | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Not closeable. The phase is planned and parked until 087 to 095 land. AC-009 can only be met by the operator in Xcode, and is the one row expected to close as Deferred to the operator if the operator has not yet run the check at landing.
<!-- /ANCHOR:closure -->
