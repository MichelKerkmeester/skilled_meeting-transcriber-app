---
title: "Acceptance Criteria: sk-code-alignment planned in two tracks"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "sk code alignment acceptance criteria"
  - "swift surface acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: sk-code-alignment planned in two tracks

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `075-sk-code-alignment`
**Level:** 2
**Status:** Draft, planning and scaffold only
**Date:** 2026-12-14
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the Skilled surface at 2.3.1.0, When a reader opens section 3, Then they see the six languages, the eight surface parts and the shared rules, each with a `file:line` that resolves | Every `file:line` in section 3 re-opened in the Skilled checkout on 2026-12-16 by a read-only DeepSeek pass (`scratch/w2/report.md`). Five drifted lines were corrected, for example `SKILL.md:192` now cites the Python checklist load and `SKILL.md:154` the drift-guard quote, both re-read by the orchestrator | Met | - |
| AC-002 | REQ-002 | Given this repository, When the gap table is read, Then each stack (Swift, SwiftUI state, Objective-C and C, Python, shell, JSON, YAML, JS/TS) has a count and a supported, partly supported or absent verdict | Section 4.1 rows carry counts with their commands. SwiftUI: 79 `*view*.swift` files and 107 files declaring `: View`. Python: 5 `.py` and 2 `.sh` checker files in `scripts/` on 2026-12-14, 7 and 2 today after a later commit | Met | - |
| AC-003 | REQ-003 | Given the Swift gap, When section 4.2 is read, Then style and naming, SwiftUI patterns, concurrency, swift-testing, one recommended lint tool and a checker with its five rules and exemptions are all specified | Section 4.2 read against a Swift source file in `scratch/w2/report.md`: style, SwiftUI patterns, concurrency, swift-testing, swift-format and the five checker rules are present | Met | - |
| AC-004 | REQ-004 | Given Track A, When it is read, Then it names `specs/sk-code/code-surfaces/008-sk-code-swift`, its deliverables, its validators, its playbook id, its changelog and its version bump, and states its blast radius | Section 5.1 row `Changelog and version` names `changelog/v2.4.0.0.md` and version `2.4.0.0`, with the playbook id and blast radius beside it | Met | - |
| AC-005 | REQ-005 | Given Track B, When it is read, Then it holds a per-rule inventory, a fix order by size and risk, a ratchet and an explicit wait for `061`, `074` and `078`'s app folder rename, with planned paths under `app/` | Section 5.2 and `plan.md` hold the per-rule inventory, fix order, ratchet, the wait for `061`, `074` and `078` and planned paths under `app/` (`scratch/w2/report.md`) | Met | - |
| AC-006 | REQ-006 | Given the plan, When the phases are read, Then Track A precedes Track B and every phase names DeepSeek, with no visual owner | `plan.md` section 4 runs Track A before Track B and all 13 phases name DeepSeek with no visual owner (`scratch/w2/report.md`) | Met | - |
| AC-007 | REQ-007 | Given the open questions, When they are read, Then Q1 to Q6 cover the lint choice, the Objective-C scope, vendored code, the repo document, the version and the checker's home, each with a proposed default; Q3 records that upstream-derived code is now our own code and follows the rules, with legal notices kept | Section 10 Q1 to Q6 each carry a default. Q3 records upstream-derived code as own code with legal notices kept. Q6 now also names the checker home, `assets/scripts/verify_swift_conventions.py` in `sk-code-skilled` | Met | - |
| AC-008 | REQ-008 | Given any count in the packet, When it is checked, Then the command that produced it is written beside it and re-running it on 2026-12-14 gives the same number | Every count now has its full producing command beside it, counts cited from `013` are marked as cited, and the lint-config `find` is scoped to `muesli-app`. Differences against today are explained by a named later commit | Met | - |
| AC-009 | REQ-009 | Given the final packet, When `validate.sh --strict` runs, Then it prints `RESULT: PASSED` and `git status` shows nothing changed outside this folder | `validate.sh --strict` printed `RESULT: PASSED` on 2026-12-16 after `repair-derived.cjs --apply`. `git status --short` shows changes only inside this folder for this packet | Met | - |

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

This is a planning and scaffold packet: its criteria are met by the documents being complete and
correct, not by the surface shipping. Q1 to Q6 are open, so AC-003 and AC-007 hold a proposal, not an
answer, and the row stays `Unmet` until the operator answers or accepts the default. Track A's own
packet decides when the Swift surface actually exists.
<!-- /ANCHOR:closure -->
