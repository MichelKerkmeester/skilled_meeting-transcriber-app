---
title: "Goal: Deep review of the shipped Skilled Transcriber fork patches 0003 to 0008"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "fork patch deep review goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/011-fork-patch-deep-review"
    last_updated_at: "2026-12-05T18:40:12Z"
    last_updated_by: "scaffold"
    recent_action: "Amended the durable directive for the fix phase"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-05"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Deep review of the shipped Skilled Transcriber fork patches 0003 to 0008

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Produce one ranked, evidence-backed list of defects in the six shipped Skilled Transcriber fork patches 0003 to 0008, then fix the one P1 and the verified P2 findings that need no operator decision inside those six patches and scripts/fork.sh, each proven by a test that fails without the fix, and record every other finding as a note.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The review run was read-only. The fix phase changes only patches 0003 to 0008 and the tree files they own, `scripts/fork.sh`, `transcriber-app/fork/README.md`, `transcriber-app/fork/markers.json` and two documents in `references/` |
| D2 | Scope is patches 0003 to 0008 at commits 9d2a4aa, 676216e, 894d601, c19495c, a475be8 and 99562c2. Patch 0009 and the phase 007 working-tree edits are out of scope |
| D3 | Four lineages ran five iterations each, two on LLM Gateway through cli-pi and two on Mistral Vibe through cli-mistral-vibe. The review run ran neither `fork.sh` nor `swift test`. The fix phase runs both, one fork command at a time |
| D4 | Each finding is ranked P0, P1 or P2 and carries its patch, file:line evidence and a fix proposal. By the operator's decision of 2026-12-05 the fix phase lives in this packet, starts after phase 007 of packet 010 is committed and saves its fixes into the six patches, so no patch is added |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `review/review-report.md` names a verdict and one merged, deduplicated finding list whose rows each hold a severity, a patch, a file:line, a defect and a fix proposal, and `review/orchestration-summary.json` lists four lineages with five iterations each
- [ ] All P0 and P1 findings in `review/review-report.md` are marked verified or refuted against `git show 99562c2:<path>`
- [ ] `git status --short` lists no path outside this packet, `transcriber-app/`, `scripts/fork.sh` and `references/` that a snapshot of before the fix phase did not list, and `ls transcriber-app/fork/patches | wc -l` prints the count of before the fix phase
- [ ] Every row of `acceptance-criteria.md` is `Met`
- [ ] `gate "$(gate_list)"` ends in `passed` with `gate exit=0`
- [ ] `bash scripts/fork.sh build` ends with its `ok` line
- [ ] `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/011-fork-patch-deep-review --strict` prints `RESULT: PASSED`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Scaffold of goal.md | Done | create.sh wrote the file before authoring |
| Goal authored as top-level | Done | spec.md REQ-001 to REQ-003 and SC-001 and SC-002, plan.md and tasks.md |
| Deep review run (T003 to T005) | Pending | Owned by the deep-review run that writes `review/`, not by this goal |
| Strict validation (T007) | Pending | Runs after the report exists |
| Goal amended | Done | `/create:goal` operation `amend` run 2026-12-06 on the operator's approval A+B: objective, D1, D3, D4 and the criteria |

### Deviations and findings

| Item | Note |
|------|------|
| acceptance-criteria.md | The packet is Level 2. The file holds AC-001 to AC-025 and closes the packet |
| Criteria in the objective | The one-sentence objective does not repeat the criteria, matching the sibling phase goals. The chat slice carries the section 3 criteria |
<!-- /ANCHOR:log -->
