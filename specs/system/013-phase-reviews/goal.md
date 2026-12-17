---
title: "Goal: Short deep reviews of each fork improvement phase before its commit"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
  - "goal binding"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/013-phase-reviews"
    last_updated_at: "2026-12-05T19:40:00Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-05-013"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Short deep reviews of each fork improvement phase before its commit

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Produce one ranked, evidence-backed list of defects in the phase under review, each with a concrete fix proposal, before that phase's commit question, without changing any reviewed file. The first review covers phase 007, the uncommitted patch `0009-auto-export-overwrite-and-log-rotation.patch` and its changes in `MeetingMarkdownAutoExporter.swift` and `MeetingMarkdownAutoExporterTests.swift`.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The review is read-only. No reviewed file, patch or fork cache entry changes, and `git status --short` differs from the starting snapshot only inside `specs/personal/` |
| D2 | Each review is a short fan-out of two lineages, one `cli-pi` lineage on LLM Gateway and one `cli-mistral-vibe` lineage, three iterations each, with concurrency 2. A gateway credit failure is rerun on Vibe |
| D3 | Each finding is ranked P0, P1 or P2 and carries file:line evidence and a fix proposal. Fixes belong to the phase's own packet, so this run changes no code |
| D4 | This packet holds the reviews of all later phases, and a later review starts with `--restart` so the earlier report is archived rather than overwritten |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `review/review-report.md` exists, names a verdict and holds one merged, deduplicated finding list
- [ ] `review/orchestration-summary.json` lists two lineages with three iterations each
- [ ] Active Finding Registry rows in `review/review-report.md` name a severity, a file:line, a defect and a fix proposal
- [ ] All P0 and P1 findings in `review/review-report.md` are marked verified or refuted against the working tree
- [ ] `git status --short` lists no path outside `specs/personal/` that a pre-review snapshot did not list
- [ ] `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/013-phase-reviews --strict` prints `RESULT: PASSED`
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
| Scaffold of the packet | Done | create.sh wrote spec.md, plan.md and tasks.md |
| Goal authored as top-level | Done | spec.md REQ-001 to REQ-003 and SC-001 and SC-002, plan.md and tasks.md |
| Phase 007 deep review (T003 to T005) | Pending | Owned by the deep-review run that writes `review/`, not by this goal |
| Strict validation (T007) | Pending | Runs after the report exists |

### Deviations and findings

| Item | Note |
|------|------|
| No acceptance-criteria.md | Level 1 packet. The criteria come from spec.md REQUIREMENTS and SUCCESS CRITERIA, as the authoring standards allow |
<!-- /ANCHOR:log -->
