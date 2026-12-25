---
title: "Tasks: See-through full screen meeting notice with Reduce transparency on"
description: "Tasks for a see-through meeting notice with Reduce transparency on."
trigger_phrases:
  - "see through meeting notice tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: See-through full screen meeting notice with Reduce transparency on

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

- [x] T001 Read the rule and its tests on the joined head (`app/native/sources/native-app/overlay-artwork/animated-backgrounds.swift`). Verify: `rg -n "reduceTransparency" app/native/sources/native-app/overlay-artwork/animated-backgrounds.swift` prints the rule. [VERIFIED_AT:e2eb79918:02130ac3328f]
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T002 Add the darkness token (`app/native/sources/native-app/design-system/tokens/theme.swift`). Verify: the token export suite prints `issues 0`.
- [ ] T003 Draw the see-through ground without a blur view (`app/native/sources/native-app/overlay-artwork/animated-backgrounds.swift`). Verify: the overlay artwork suite prints `issues 0`.
- [ ] T004 Replace the opaque case in the test (`app/native/tests/transcriber-tests/overlay-artwork-tests.swift`). Verify: the suite fails on the old code and passes on the new.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T005 Draw the notice over a white and a dark ground and look at both (`app/assets/screenshots/`). Verify: title, times and buttons read in both.
- [x] T006 Update design system, catalog and changelog (`app/`). Verify: `scripts/checks/convention_check.py app` prints `violations=0`. [VERIFIED_AT:e2eb79918:1ceef24cccfd]
- [ ] T007 Ask the operator to look at the live notice after the next install (`implementation-summary.md`). Verify: the answer is quoted there.
- [ ] T008 Validate this packet (`spec.md`). Verify: `validate.sh --strict --quiet` prints `RESULT: PASSED`.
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
<!-- /ANCHOR:cross-refs -->

---
