---
title: "Tasks: Clear section headings in Models and Shortcuts and a conflict button that acts"
description: "Tasks for clear section headings in Models and Shortcuts and a conflict button that acts."
trigger_phrases:
  - "settings section headings and conflict button tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Clear section headings in Models and Shortcuts and a conflict button that acts

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`. When `spec.md` declares a Watch Set, a `[x]` task appends `[VERIFIED_AT:<sha>]` naming the commit its Verify ran at, plus `:<digest12>` copied from the `expected_digest` detail EVIDENCE_STATE_FINGERPRINT prints with `--digests`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Join round 14 layer 2 and read what it left in Models (`app/native/sources/native-app/models-view.swift`). Verify: `git status --short` prints nothing. [VERIFIED_AT:99fd6721b:2f6c1d53ce96]
- [x] T002 Record the operator's answer on the default keys (`spec.md`). Verify: `rg -n "OPEN, for the operator" spec.md` prints nothing. [VERIFIED_AT:e1f0e2e30:d7878d98e26f]
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Add the prominent form to the shared heading (`app/native/sources/native-app/design-system/molecules/section-header.swift`). Verify: the molecule suite prints `issues 0`. Evidence: `DesignSystemMoleculeTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:a3a82dd3e887]
- [x] T004 Use it in Models and let the line leave with its heading (`app/native/sources/native-app/models-view.swift`). Verify: `rg -n "TranscriberListSectionHeader" app/native/sources/native-app/models-view.swift` prints the prominent call. [VERIFIED_AT:e1f0e2e30:15deaf18246b]
- [x] T005 Use it in Shortcuts under the pinned column names (`app/native/sources/native-app/shortcuts-view.swift`). Verify: `rg -n "TranscriberListSectionHeader" app/native/sources/native-app/shortcuts-view.swift` prints the prominent call. [VERIFIED_AT:e1f0e2e30:a66d0c0ec778]
- [x] T006 Add the rule for the next conflict (`app/native/sources/native-app/shortcuts-table-layout.swift`). Verify: `ShortcutsTableTests` prints `issues 0`. Evidence: `ShortcutsTableTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:bd4dd3a9a749]
- [x] T007 Let the button start Replace shortcut or go to the next conflict, with true help and VoiceOver words (`app/native/sources/native-app/shortcuts-view.swift`). Verify: the test with one selected conflict passes. Evidence: `ShortcutsTableTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:1328124cb66f]
- [x] T008 Give one of the two actions other default keys, and leave keys a person chose alone (`app/native/sources/native-app/models.swift` or `app/native/sources/native-app/meeting-detail-chrome.swift`). Verify: the test on default settings counts zero conflicts. Evidence: `ShortcutsTableTests` counts no conflict on default settings [VERIFIED_AT:e1f0e2e30:f1a2d6ff9181]
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T009 Run the suites of the changed files (`app/native/tests/transcriber-tests/`). Verify: the run prints `issues 0`. Evidence: molecule, Shortcuts, menu and key suites print `issues 0` [VERIFIED_AT:e1f0e2e30:ab050423e283]
- [x] T010 Draw both pages at 100 and 150 percent, narrow, wide and low, and look at them (`app/assets/screenshots/`). Verify: each picture is named with what it shows. Evidence: pictures 22, 22-small, 22-wide, 22e, 22e-small, 31, 31-narrow, 31-small and 31-wide at 100 and 150 percent show clear section names and the conflict button [VERIFIED_AT:e1f0e2e30:a1a671cae355]
- [x] T011 Update component page, manifest, catalog, playbook and changelog (`app/`). Verify: `scripts/checks/convention_check.py app` prints `violations=0`. [VERIFIED_AT:e1f0e2e30:826edf14682c]
- [x] T012 Validate this packet (`spec.md`). Verify: `validate.sh --strict --quiet` prints `RESULT: PASSED`. Evidence: `validate.sh --strict --quiet` prints `RESULT: PASSED` [VERIFIED_AT:e1f0e2e30:46593d96a5a3]
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
<!-- /ANCHOR:cross-refs -->

---
