---
title: "Acceptance Criteria: Phase 23: manual-testing-playbook"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "manual testing playbook acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/023-manual-testing-playbook"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "recb-lane"
    recent_action: "Closed the 023 records in the recB lane on 2026-12-18"
    next_safe_action: "Operator runs the 40-scenario sample at install point E"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-023-manual-testing-playbook"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 23: manual-testing-playbook

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/023-manual-testing-playbook
**Level:** 2
**Status:** Draft
**Date:** 2026-12-06
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate`, `gate_list` and `slice_check` are the functions in the `tasks.md` notation block. `$S`, `$T`, `$C`, `$A`, `$W` and `$K` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the catalog and the playbook, When the checker runs, Then every entry has one linked scenario | `python3 -I transcriber-app/fork/conversion/check_playbook_scenarios.py --playbook transcriber-app/manual-testing-playbook --catalog transcriber-app/feature-catalog \| tail -1` ends with `violations=0` . observed: scenarios=229 entries=229 violations=0 | Met | - |
| AC-002 | REQ-002 | Given every scenario, When the checker reads its sections and fields, Then none is missing and every `Needs:` value is known | The checker prints no line that ends with `missing field`, `missing section` or `unknown need` . observed: 0 such lines | Met | - |
| AC-003 | REQ-003 | Given every scenario, When its criteria are read, Then a `FAIL when` sentence stands there | `grep -rL 'FAIL when' transcriber-app/manual-testing-playbook --include='*.md' \| grep -vc 'manual-testing-playbook.md$'` prints 0 . observed: prints 0 | Met | - |
| AC-004 | REQ-004 | Given the playbook, When it is searched for address and key patterns, Then none is found | The checker prints no line that ends with `private pattern`, and the review reads for names . observed: 0 private pattern lines, two review lineages report no name | Met | - |
| AC-005 | REQ-005 | Given every step, When it is searched for the banned words, Then none is found | `grep -rlE 'sqlite3\|Skilled Transcriber\.db\|config\.json\|Application Support' transcriber-app/manual-testing-playbook \| wc -l` prints 0 . observed: prints 0 | Met | - |
| AC-006 | REQ-006 | Given the ids, When they are sorted, Then they are unique and without a gap | The checker prints no line that ends with `duplicate id` or `id gap` . observed: 0 such lines | Met | - |
| AC-007 | REQ-007 | Given the landed playbook, When the validator runs, Then it passes | The validator named in `scratch/validator.txt` reports no violation . observed: PASS violations=0 | Met | - |
| AC-008 | REQ-008 | Given the sample list, When it is counted, Then it holds 40 existing ids by the rule | `wc -l < specs/system/010-app-fork-improvements/023-manual-testing-playbook/scratch/sample.txt` prints 40 . observed: 40. The sample holds 20 of the 38 fork entries and all 14 fork features, and the operator chose this reading on 2026-12-08: "Keep the 40" | Met | - |
| AC-009 | REQ-009 | Given the landed diff, When the tree is tested and built, Then both pass | `gate` prints `gate exit=0`, `delta_check` prints `delta=same` and the build ends with `ok` . observed: gate exit=0, delta=same files=71, build ok | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes. Closed on 2026-12-18 in the recB lane.

All nine rows are `Met` with the evidence recorded at landing on 2026-12-08, and the scenario checker was re-run at the recB head on 2026-12-18 with `scenarios=281 entries=281 violations=0` (the playbook grew to 281 entries through later packets). The operator answered questions Q1 to Q8 and N1 to N5 of `../spec.md` on 2026-12-06. What stays open is the operator's: the 40-scenario sample run at install point E (packet 026 tasks T017 to T019), listed in `implementation-summary.md` and never ticked here. The sk-doc package validator and the build do not pass at the recB head for pre-existing reasons outside this packet, recorded in `implementation-summary.md` Known Limitations 6 and 7.
<!-- /ANCHOR:closure -->
