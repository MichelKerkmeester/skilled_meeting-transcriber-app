---
title: "Acceptance Criteria: the local-skilled-transcriber sk-code surface planned and wired"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "sk code Skilled Transcriber local mode acceptance criteria"
  - "local-skilled-transcriber acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: the local-skilled-transcriber sk-code surface planned and wired

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A waived or superseded row
> names its reason. Operator-only wiring, proof, alignment and push steps are
> listed in `implementation-summary.md` and in the open tasks, not as acceptance rows.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `077-sk-code-transcriber-local-mode`
**Level:** 2
**Status:** Closed on 2026-12-18 in the l077 lane: mode scaffold, rule migration and pointer edits landed locally, machine-global wiring, advisor proof, routing playbook run, closing alignment and push deferred to the operator, manual checks in the running app deferred to the operator
**Date:** 2026-12-18
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the packet, When spec section 2 is read, Then the operator request is quoted verbatim and the A. Nobel reference path is named | `spec.md` section 2 read against the request | Met | - |
| AC-002 | REQ-002 | Given spec section 2, When the local-webflow study is read, Then its structure, the Skilled symlink and ignore rule, `SPECKIT_PRIVATE_SKILL_ROOTS`, the runtime links, the `surface_detection` block and the advisor and sk-code routing contracts are each cited to a file and line | Re-read each citation in the A. Nobel folder and the Skilled checkout | Met | - |
| AC-003 | REQ-003 | Given spec section 4, When the proposed mode is read, Then the path, structure, detection markers, reference map, workflow doctrine, playbook, changelog at 0.1.0.0, benchmark and graph metadata are complete, and the markers cover native and flattened paths without a bare `.swift` | Section 4 read against the mode files and graph-metadata.json | Met | - |
| AC-004 | REQ-004 | Given spec section 5, When the migration table is read, Then every source (AGENTS.md, CONTRIBUTING.md, the 059 scripts, the skill references, code-conventions, app docs) has a move-or-stay verdict with citations and a Status per row | Section 5 read against each source file and line range at `2a15bfa9` | Met | - |
| AC-005 | REQ-005 | Given spec section 6, When the wiring plan is read, Then each runtime present here is covered (`.claude`, `.opencode`, `.pi`, `.vibe`, absent others), with the symlink, the trusted root and the Vibe exception | Section 6 read against the observed runtime links and the as-built status | Met | - |
| AC-006 | REQ-006 | Given `plan.md` and `tasks.md`, When the phases and first tasks are read, Then phase 0 waits for 075 Track A, 074, 078 and 076, phases 1 to 5 are scaffold, migrate, wire, validate and docs, every phase names DeepSeek and every task has a verify line | `plan.md` section 4 and `tasks.md` read end to end | Met | - |
| AC-007 | REQ-007 | Given spec section 10, When the open questions are read, Then Q1 covers the name and Q2 covers the Swift rules' home, each with the wiring reason and a proposed default, Q3 to Q7 cover the rest, and all seven answers are recorded | `spec.md` section 10 and its recorded answers | Met | - |
| AC-008 | REQ-008 | Given any citation, When its file and line are opened, Then it matches the quoted fact, and observations (advisor probe, compiled-route probe, runtime links) are separated from inference. Drifted citations name the pre-migration head `2a15bfa9` or the current line | Spot-check of section 2, section 4.4, section 5 and section 6 citations | Met | - |
| AC-009 | REQ-009 | Given the final packet, When `validate.sh --strict` runs, Then it prints `RESULT: PASSED`, local validators pass, the mode and pointer files exist and nothing is pushed or installed | Validator output, `implementation-summary.md` and `git status --short` | Met | - |
| AC-010 | REQ-003 | Given spec section 4.2 and `scripts/done-check.sh`, When the mode folder is read, Then `local-skills/local-skilled-transcriber/` holds SKILL.md, README.md, graph-metadata.json, the references, both checklists, four templates, the changelog, the playbook and the benchmark layout | File listing, `validate_document.py`, `check_changelog_shape.py` and JSON parse in `implementation-summary.md` | Met | - |
| AC-011 | REQ-004 | Given the migrated rules, When the references are read, Then the Swift, SwiftUI, testing, build and land, privacy, docs alignment, python and shell, app internals, debugging and verification rules are present with citations and no generic copy | `local-skills/local-skilled-transcriber/references/` read against `2a15bfa9` sources | Met | - |
| AC-012 | REQ-004 | Given the slimmed sources, When `app/AGENTS.md`, `app/CONTRIBUTING.md`, `references/code-conventions.md`, `app/fork/README.md`, `references/system-map.md` and `references/history-and-open-items.md` are read, Then they point at the mode, the contributor contract and legal notices stay intact and the timeline has one dated row | Git diff and read of each file | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires a reason in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires a reason in the Waiver cell. |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is `Met`. Machine-global wiring, the advisor and workspace routing proof, the
routing playbook run, the closing alignment report and the push are operator steps recorded
as open tasks and operator items in `implementation-summary.md`. They are not acceptance
rows and are never ticked as done. The mode scaffold, the rule migration, the pointer edits
and the validator records landed in this clone in the l077 lane on 2026-12-18 with no push
and no install.
<!-- /ANCHOR:closure -->
