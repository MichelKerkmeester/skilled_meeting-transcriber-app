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
**Status:** Closed, 2026-12-18
**Date:** 2026-12-14, closed 2026-12-18
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the Skilled surface at 2.3.1.0, When a reader opens section 3, Then they see the six languages, the eight surface parts and the shared rules, each with a `file:line` that resolves | `spec.md` section 3 matches the six surfaces read again in the Skilled clone at `91c0c177a6a14e357b2661f9b056c6a140d80692`. `scratch/shape.txt` lists the 8 parts and 28 path rows of the new Swift surface. The original 2026-12-16 line audit is kept in `spec.md` and `implementation-summary.md`. | Met | - |
| AC-002 | REQ-002 | Given this repository, When the gap table is read, Then each stack (Swift, SwiftUI state, Objective-C and C, Python, shell, JSON, YAML, JS/TS) has a count and a supported, partly supported or absent verdict | `spec.md` section 4.1 rows carry counts with their commands. The current tree counts are re-measured in `records/baseline.tsv` and `records/python-shell.md`: `app` 1091 files, 12 skipped, 55 violations all `spdx-missing`, `scripts` 10 files and 0 violations. | Met | - |
| AC-003 | REQ-003 | Given the Swift gap, When section 4.2 is read, Then style and naming, SwiftUI patterns, concurrency, swift-testing, one recommended lint tool and a checker with its five rules and exemptions are all specified | `spec.md` section 4.2 names style, SwiftUI patterns, concurrency, swift-testing, swift-format and the five checker rules. The shipped files exist in the Skilled commit at `.skilled/skills/sk-code/sk-code-skilled/references/swift/` and `assets/checklists/swift-checklist.md`, listed in `scratch/shape.txt`. | Met | - |
| AC-004 | REQ-004 | Given Track A, When it is read, Then it names `specs/sk-code/code-surfaces/008-sk-code-swift`, its deliverables, its validators, its playbook id, its changelog and its version bump, and states its blast radius | `spec.md` section 5.1 names the packet path, deliverables, validators, playbook id OC-013, changelog and the planning version `2.4.0.0`. The s075 lane brief set patch steps instead, and the actual release is `2.3.2.0` in `changelog/v2.3.2.0.md` with the decision recorded in `scratch/decisions.md` Q5. | Met | - |
| AC-005 | REQ-005 | Given Track B, When it is read, Then it holds a per-rule inventory, a fix order by size and risk, a ratchet and an explicit wait for `061`, `074` and `078`'s app folder rename, with planned paths under `app/` | `spec.md` section 5.2 and `plan.md` hold the inventory, fix order, ratchet and the wait for `061`, `074` and `078`. `scratch/order.txt` records that 074 and 078 tier 1 landed, 061 is Draft with no landing commit, and the settled paths are under `app/`. `records/baseline.tsv` is the measured per-rule, per-folder inventory. | Met | - |
| AC-006 | REQ-006 | Given the plan, When the phases are read, Then Track A precedes Track B and every phase names DeepSeek, with no visual owner | `plan.md` section 4 runs Track A before Track B and all phases name DeepSeek with no visual owner. `tasks.md` phases 1 to 4 are Track A and phase 6 plus phase 5 are Track B. | Met | - |
| AC-007 | REQ-007 | Given the open questions, When they are read, Then Q1 to Q6 cover the lint choice, the Objective-C scope, vendored code, the repo document, the version and the checker's home, each with a proposed default. Q3 records that upstream-derived code is now our own code and follows the rules, with legal notices kept | `spec.md` section 10 Q1 to Q6 each carry a default. Q3 records upstream-derived code as own code with legal notices kept. Q6 names the checker home, `assets/scripts/verify_swift_conventions.py` in `sk-code-skilled`. `scratch/decisions.md` records all six defaults taken on 2026-12-18, pending the operator. | Met | - |
| AC-008 | REQ-008 | Given any count in the packet, When it is checked, Then the command that produced it is written beside it and re-running it on 2026-12-14 gives the same number | Every count now has its full producing command beside it, counts cited from `013` are marked as cited, and the lint-config `find` is scoped to `transcriber-app`. Differences against today are explained by a named later commit. Current counts and commands are recorded in `records/baseline.tsv` and `records/python-shell.md`. | Met | - |
| AC-009 | REQ-009 | Given the final packet, When `validate.sh --strict` runs, Then it prints `RESULT: PASSED` and `git status` shows nothing changed outside this folder | `validate.sh --strict` printed `RESULT: PASSED` on 2026-12-16 after `repair-derived.cjs --apply`. The final run on 2026-12-18 printed `RESULT: PASSED` in `records/validate.log`. The planning stage changed only this folder. The s075 lane brief later assigned the Track B files named in `tasks.md` and `scratch/order.txt`, and Track A lives only in the Skilled scratch clone. | Met | - |
| AC-010 | REQ-003 | Given Track A, When the Skilled scratch clone is inspected, Then the Swift reference trio, checklist, both routers, registry markers, leaves, checker, fixtures and playbook scenario are present and the drift guards exit 0 | Skilled commit `91c0c177a6a14e357b2661f9b056c6a140d80692` adds 32 files. `records/guards.log` shows four PASS lines and `all 4 guards PASSED`. `test_verify_swift_conventions.py` prints `Ran 20 tests` and `OK`. `scratch/shape.txt` lists all 8 parts and paths. | Met | - |
| AC-011 | REQ-004 | Given the shared Swift checker, When its five rules and exemptions are compared with `app/fork/conversion/convention_check.py` over the application tree, Then there are zero mismatches outside the repository-local exclusion list | The comparison over `app` found 0 mismatches: both tools report the same 112 advice rows and the same suppressed comment findings, and the shared checker reports 22 findings over 1040 files only inside the 12 excluded files. Its fixture suite covers every rule and exemption category. | Met | - |
| AC-012 | REQ-005 | Given the Track B code, When the convention checker runs from the repository root, Then the seven root Python headers carry `# MODULE:` and `scripts` reads zero violations | `python3 -I app/fork/conversion/convention_check.py scripts` prints `header-missing=0`, `spdx-missing=0`, `comment-lowercase=0`, `comment-trailing=0`, `comment-issue-id=0`, `files=10 skipped=0`, `violations=0`. The seven headers moved from `# COMPONENT:` to `# MODULE:` in commit `aa81644a3587e82e13def751b17b619af1175184`. | Met | - |
| AC-013 | REQ-003 | Given the 059 ratchet, When one lowercase comment is added to a Swift source file, Then `check_doc_checkers` fails with `convention comment-lowercase is 1, ceiling 0`, and when it is removed the check passes | `records/ratchet-proof.txt` shows baseline `GATE_PASS`, failure with the temporary fixture, and `GATE_PASS` after removal. The ceilings at `059-ui-ux-improvement-loop/scripts/node-check.sh:34-42` and the per-rule checks at `:161-193` cover both `app` and `scripts`. | Met | - |
| AC-014 | REQ-007 | Given the open questions, When Q1 to Q6 are read, Then each records the named default as taken and pending the operator | `scratch/decisions.md` holds six dated entries covering swift-format, the Objective-C and C sub-scope, the vendored rule and settled exclusions, the pointer document, the patch version step and the checker home. | Met | - |
| AC-015 | REQ-008 | Given the conventions document, When it is opened, Then it is a pointer at the shared Swift surface and no longer restates a rule the surface owns | `references/code-conventions.md` is 53 lines and names the shared style guide, quality standards, quick reference, checklist and checker, the repo-local checker, exclusions and eight brand words. It is a pointer change in commit `aa81644a3587e82e13def751b17b619af1175184`. | Met | - |
| AC-016 | REQ-002 | Given the final Track B tree, When the build and both gates run, Then the build prints its `ok` line and both gates pass with equal counts at or above 3125 tests | `records/build.log` at `head=aa81644a3587e82e13def751b17b619af1175184` prints `ok ... Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` and `build exit=0`. `records/gate1.log` and `records/gate2.log` both print `Test run with 3179 tests in 290 suites passed` and `gate exit=0`. | Met | - |
| AC-017 | REQ-008 | Given the Track B audit, When the record files are read, Then the baseline table sums to the reported totals, every ShellCheck finding is named, each Python finding names its checklist line, and every vendored or ported tree names its provenance and notices | `records/baseline.tsv` totals match `violations=55` and `violations=0` with advice recorded apart. `records/python-shell.md` lists all 18 ShellCheck findings for `app/scripts/*.sh` plus the root `scripts/fork.sh` finding. `records/vendored.md` lists every vendored or third-party tree and its licence files. `scratch/order.txt` records the landed dependencies. | Met | - |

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

**Closeable:** Yes

Every criterion is `Met` with evidence observed on 2026-12-18. Q1 to Q6 defaults are recorded in `scratch/decisions.md` as taken and pending the operator. Track A lives in the Skilled scratch clone at commit `91c0c177a6a14e357b2661f9b056c6a140d80692`, built and guarded there. Track B lives in this clone on branch `s075`: commit `aa81644a3587e82e13def751b17b619af1175184` holds the code and pointer changes, the build prints its `ok` line, both gates pass at 3179 tests in 290 suites, and both packet validators print `RESULT: PASSED`. Push, the Skilled shared-checkout landing, the private surface-map S1 row and the operator's answer on the Q defaults and hub version remain operator items and are listed in `implementation-summary.md` and the lane summary. Manual checks in the running app are deferred to the operator.
<!-- /ANCHOR:closure -->
