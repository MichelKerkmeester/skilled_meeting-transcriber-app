---
title: "Acceptance Criteria: the public release and licensing plan"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "public release and licensing acceptance criteria"
  - "public release plan acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: the public release and licensing plan

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `079-public-release-and-licensing`
**Level:** 2
**Status:** Implemented within the overnight directive; licence layout and SPDX pass applied 2026-12-17 at the operator's request; lawyer review L1-L12 and T062 parked (spec.md section 15)
**Date:** 2026-12-14
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the packet, When a reader checks the premise correction, Then it cites `app/LICENSE:1-3` (measured as `transcriber-app/LICENSE:1-3`), `UPSTREAM.json:2-4`, `NOTICE:1-17`, root `LICENSE:1-3` and the `PUBLIC` `gh` output with dates | Document read and `gh repo view` evidence in spec section 2 | Unmet | - |
| AC-002 | REQ-002 | Given the inventory tables, When a component is looked up, Then its path, license, obligations, modification status and evidence are present or an explicit phase 0 task is named | Inventory walk against the tracked license files and `Package.resolved` | Unmet | - |
| AC-003 | REQ-003 | Given the license layout, When the plan is read, Then root LICENSE with upstream notice, retained Apache LICENSE/NOTICE files, top-level `THIRD-PARTY-NOTICES` and SPDX rules including the comment-hygiene rule are specified | Spec section 5 and plan section 3 read | Unmet | - |
| AC-004 | REQ-004 | Given the originality analysis, When the blame table is read, Then it explains derivatives plainly, states the import baseline and classifies nineteen areas with line counts and class counts | Spec section 6 table and class counts | Unmet | - |
| AC-005 | REQ-005 | Given the rewrite table, When a candidate is checked, Then it is ranked by value over effort and tied to the Raycast redesign, `061`, `064` to `071` or `078`, with not-worth-it areas named | Spec section 7 | Unmet | - |
| AC-006 | REQ-006 | Given the release checklist, When checked against the seven requested areas, Then privacy/history (owned by 080), trademarks (Skilled Transcriber and `app/`), README credit, community files, release/signing/feed, About license display and CI each have concrete facts and actions | Spec section 8 walk | Unmet | - |
| AC-007 | REQ-007 | Given the plan and questions, When read, Then phases 0 to 6 have owner DeepSeek and concrete first tasks, Q1 to Q8 include vendored FluidAudio versus dependency, a lawyer list exists and the not-legal-advice disclaimer appears | Spec sections 9 and 13 and plan section 4 | Unmet | - |
| AC-008 | REQ-008 | Given the final tree, When the landed commits are read, Then the changes are the overnight implementation and review-fix files plus the 2026-12-17 operator-approved root `LICENSE` upstream block, complete root `THIRD-PARTY-NOTICES`, `app/NOTICE` path and label edits, SPDX headers and `spdx-missing` rule, while `app/LICENSE`, third-party license files and `DCO` stay unchanged and L1-L12 and T062 stay parked in spec section 15 | Commits `b074d23`, `0ccf614`, `e6d14270`; `bash scripts/check_licenses.sh` exit 0; `convention_check.py app` `violations=0`; `check_catalog_anchors.py` `violations=0` | Met | - |
| AC-009 | REQ-009 | Given the final packet, When `validate.sh <folder> --strict` runs after metadata repair, Then it prints `RESULT: PASSED` | `validate.sh` output | Unmet | - |
| AC-010 | REQ-010 | Given the live tree, When the recorded commands are rerun, Then visibility, counts, SPDX count and blame class counts match the spec | `gh repo view`, `git rev-list`, `git ls-files`, `git grep`, blame run | Unmet | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** No

The packet records the overnight implementation pass and the 2026-12-17 licence layout and SPDX pass applied at the operator's request in spec section 15; closure waits for the verification checklist to be marked from observed output, the operator answers to Q1 to Q8, the lawyer confirmation list L1-L12 to be scheduled and T062 to be released. The licence layout and SPDX rows cite observed output; the build and its evidence decide closure.
<!-- /ANCHOR:closure -->
