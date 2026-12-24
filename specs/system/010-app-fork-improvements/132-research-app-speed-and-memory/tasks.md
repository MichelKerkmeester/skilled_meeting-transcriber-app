---
title: "Tasks: Phase 132: research-app-speed-and-memory"
description: "The tasks of the research run, from the seed questions to the checked synthesis."
trigger_phrases:
  - "research app speed and memory tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 132: research-app-speed-and-memory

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

- [x] T001 Place the run as the next child and seed six questions (`research/frontier-seed.json`). Verify: `phased-folder.cjs resolve` prints `use`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T002 Run the three lineages (`research/lineages/`). Verify: 30 iteration files stand on disk, at most 30.
- [x] T003 Check the strongest claims against the code and correct the wrong ones (`research/research.md`). Verify: the section Corrections names them.
- [x] T004 Write the synthesis (`research/research.md`). Verify: `rg -n "^## Supported Claims" research/research.md` prints one line.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T005 Validate the packet. Verify: `validate.sh --strict` prints `RESULT: PASSED`.
- [x] T006 Check that no app file changed. Verify: `git status --short app` prints nothing.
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



