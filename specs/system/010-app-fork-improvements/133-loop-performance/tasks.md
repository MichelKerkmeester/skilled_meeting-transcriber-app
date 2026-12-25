---
title: "Tasks: Phase 133: loop-performance"
description: "The tasks of the loop, from the base measure to the report at the end."
trigger_phrases:
  - "loop performance tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 133: loop-performance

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

- [x] T001 Take the base measure of ten pages with five runs each on the head of `perf-loop` (`B/measures/base/medians.tsv`). Verify: `medians.tsv` holds ten pages, each with `median_instr` and `median_ms`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T002 Round 1: research by workers, a second look at each finding, at most three repairs, each with a test that fails without it, a review, the suites, then the measure (`B/rounds/001/result.json`). Verify: the record names kept and dropped with before and after. Evidence: three kept, none dropped, landed on 24 December.
- [ ] T003 Further rounds until the end (rounds 2 to 7 are done, fourteen kept), each on the same method as round 1 (`B/run/rounds.tsv`). Verify: two rounds in a row gain less than the bar, or the loop stands capped or no_progress.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T004 The end measures match the kept gains (`B/measures/` against `B/run/rounds.tsv`). Verify: every kept gain stands in the final medians.
- [ ] T005 The report is written (`B/run/report.md`). Verify: it holds a table of before and after per page, what was dropped and what the operator has to choose.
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
