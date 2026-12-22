---
title: "Acceptance Criteria: Phase 22: feature-catalog"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "feature catalog acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/022-feature-catalog"
    last_updated_at: "2026-12-06T19:00:00Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the acceptance criteria for this packet"
    next_safe_action: "Meet, waive or supersede the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-022-feature-catalog"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 22: feature-catalog

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/022-feature-catalog
**Level:** 2
**Status:** Built, unstaged
**Date:** 2026-12-06
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate`, `gate_list` and `slice_check` are the functions in the `tasks.md` notation block. `$S`, `$T`, `$C`, `$A`, `$W` and `$K` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the inventory, When its columns are read, Then all 16 categories, 21 CLI commands and every fork feature appear | `cut -f2 specs/system/010-app-fork-improvements/022-feature-catalog/scratch/inventory.tsv \| sort -u \| wc -l` prints 17. prints 17. 21 command-line rows, and all 13 rows of kind `feature` are named | Met | - |
| AC-002 | REQ-002 | Given the inventory and the catalog, When the checker runs with `--inventory`, Then no row lacks a file and no file lacks a row | The checker prints no line that ends with `no entry` or `no inventory row`. With `--inventory` the checker prints the one line `entries=229 anchors=510 violations=0` | Met | - |
| AC-003 | REQ-003 | Given the landed catalog, When the validator runs, Then it passes | The validator named in `scratch/validator.txt` reports no violation. The package validator prints `PASS: 0 violations (all enforced catalog checks).` | Met | - |
| AC-004 | REQ-004 | Given every entry, When the checker runs, Then each has a true `line N: <symbol>` anchor | `python3 -I transcriber-app/fork/conversion/check_catalog_anchors.py --catalog transcriber-app/feature-catalog --root transcriber-app \| tail -1` ends with `violations=0`. Observed: `entries=229 anchors=510 violations=0` | Met | - |
| AC-005 | REQ-005 | Given the entries and the feature list, When the checker runs with `--features`, Then each row of kind `feature` is named by an origin line | `python3 -I transcriber-app/fork/conversion/check_catalog_anchors.py --catalog transcriber-app/feature-catalog --root transcriber-app --features transcriber-app/fork/features.tsv \| tail -1` ends with `violations=0`. Observed: `entries=229 anchors=510 violations=0` | Met | - |
| AC-006 | REQ-006 | Given the landed diff, When the tree is tested and built, Then both pass and no code file changed | `gate` prints `gate exit=0`, `delta_check` prints `delta=same` and the build ends with `ok`. Observed after the review fixes: 906 tests in 43 suites, `gate exit=0`, 904 equal names. `delta=same files=70`. The build ends with `ok` | Met | - |
| AC-007 | REQ-007 | Given the catalog, When it is searched for an email pattern, Then none is found | `grep -rEc '[A-Za-z0-9._-]+@[A-Za-z0-9-]+\.[a-z]{2,}' transcriber-app/feature-catalog \| grep -vc ':0$'` prints 0, and the review reads for names. Observed: prints 0. The gate reviewer and both lineages found no name | Met | - |
| AC-008 | REQ-008 | Given the catalog prose, When the review reads it, Then no measured count or dated snapshot stands in it | `review-report.md` names no such finding. No review names such a finding. The gate reviewer searched the 230 files for it | Met | - |
| AC-009 | REQ-009 | Given the checker tests, When they run, Then five cases or more pass | `cd transcriber-app/fork/conversion && python3 -I -m unittest discover -p 'test_check_catalog_anchors.py'` ends with `OK`. Observed: `Ran 19 tests`, `OK` | Met | - |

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

**Closeable:** Yes, apart from the commit. Every row is Met on 2026-12-08 with evidence observed in the build session.

Every row was Unmet on 2026-12-06. The operator answered questions Q1 to Q8 of `../spec.md` on 2026-12-06. The operator answered questions N1 to N5 of `../spec.md` and the five decisions of the second report that day as well. The commit of this phase waits for the operator's go-ahead.
<!-- /ANCHOR:closure -->
