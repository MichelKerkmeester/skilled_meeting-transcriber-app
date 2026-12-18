---
title: "Checklist: veil-feature-port"
description: "The working checklist for phase 86: what had to be true before the research is called closed, and how each line is proven."
trigger_phrases:
  - "veil feature port checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: veil-feature-port

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The research closed on 2026-12-18 in the r086 lane. No app code changed.

## Research

- [x] CHK-001 The Veil inventory covers every feature group with a Veil file cited per row. Met: `research/research.md` section Q1, 53 rows.
- [x] CHK-002 The token mapping names our token or component or the new one needed, per row. Met: `research/research.md` section Q2.
- [x] CHK-003 The gap table classifies present, partial or missing and cites our files. Met: `research/research.md` section Q3.
- [x] CHK-004 Every conflict carries a recommendation. Met: `research/research.md` section Q4, seven conflicts.
- [x] CHK-005 The port plan names ten phases with scope, files, tests, screenshots and risks. Met: `research/research.md` section Q5.
- [x] CHK-006 Every Veil citation was line-verified against the external tree before writing. Met: the citations were read at the external path on 2026-12-18.

## Scaffolding and registration

- [x] CHK-010 Ten child packets 097 to 106 exist with all seven files each. Met: `ls` of each folder.
- [x] CHK-011 Each child done-check passes its planning legs and fails its build legs with the planned, not built message. Met: one run per child, outputs in the lane summary.
- [x] CHK-012 The parent phase map rows 86 and 97 to 106, the children_ids entries and the goal log line are written. Met: the parent diff in the r086 lane commits.
- [x] CHK-013 `validate.sh --strict` prints `RESULT: PASSED` for this packet, each child and the parent with `--no-recursive`. Met: the validator outputs in `implementation-summary.md` and the lane summary.

## Operator rows, deferred to the operator

- [ ] CHK-020 The six product decisions in `research/research.md` section 6 are answered.
- [ ] CHK-021 The three runtime checks in `research/research.md` section 6 are run on real hardware and a signed build.
- [ ] CHK-022 The written licence grant from the Veil owner arrives and is recorded in the 097 provenance record.
