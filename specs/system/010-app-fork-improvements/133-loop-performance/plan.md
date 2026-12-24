---
title: "Implementation Plan: Phase 133: loop-performance"
description: "One agent leads the loop, workers research, build and review, and each round ends in a measure of ten pages with five runs each."
trigger_phrases:
  - "loop performance plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 133: loop-performance

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit under `app/native` |
| **Framework** | One lead agent with workers through the Vibe command line |
| **Storage** | Measures, round records and state in the lane folder `B` beside the worktree |
| **Testing** | A test that fails without each repair, the touched suites, `validate.sh --strict` |

### Overview
One agent leads the loop from start to end. Workers research narrow questions, build one repair each in their own worktree and review the diff. Every finding gets a second look before it is built. A round keeps at most three repairs whose files do not overlap, then measures ten pages with five runs each. A repair is kept only when its number moved beyond the spread and no other page got worse.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `validate.sh --strict` on this packet prints `RESULT: PASSED`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
One lead, many workers, one measure per round.

### Key Components
- **Lead**: plans the round, weighs the findings, takes the second look, joins the repairs and keeps `B/run/state.json`
- **Workers**: each takes one narrow question or one repair in its own worktree, with a fixed answer form
- **Measure**: ten pages, five runs each, medians in `B/measures/<name>/medians.tsv`

### Data Flow
Findings go to the lead, repairs go to worktrees, joined repairs go to `perf-loop` by cherry-pick, and the medians go to `B/rounds/<NNN>/result.json` and `B/run/rounds.tsv`.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Each repair carries a test or counter that fails without it. After a join the touched suites run plus `WindowResize|PerformanceBudget|DesignSystem`, then ten pages are measured with five runs each. Memory work has its own measure, the peak footprint before and after in a test process. `validate.sh --strict` on this packet prints `RESULT: PASSED`.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

The Vibe command line with a valid sign-in, the compile and measure scripts of the lane, and the shared heavy place for suites and measures.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a kept repair moves its number the wrong way or breaks a suite. Procedure: revert its cherry-pick, take the measure again and write down why. A repair that never moved its number is already out.
<!-- /ANCHOR:rollback -->

---
