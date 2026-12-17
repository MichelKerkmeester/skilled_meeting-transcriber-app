---
title: "Acceptance Criteria: the local-skilled-transcriber sk-code surface planned and wired"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "sk code muesli local mode acceptance criteria"
  - "local-skilled-transcriber acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: the local-skilled-transcriber sk-code surface planned and wired

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `077-sk-code-muesli-local-mode`
**Level:** 2
**Status:** Draft, planning and scaffold only
**Date:** 2026-12-14
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the packet, When spec section 2 is read, Then the operator request is quoted verbatim and the A. Nobel reference path is named | `spec.md` section 2 read against the request | Unmet | - |
| AC-002 | REQ-002 | Given spec section 2, When the local-webflow study is read, Then its structure, the Skilled symlink and ignore rule, `SPECKIT_PRIVATE_SKILL_ROOTS`, the runtime links, the `surface_detection` block and the advisor and sk-code routing contracts are each cited to a file and line | Re-read each citation in the A. Nobel folder and the Skilled checkout | Unmet | - |
| AC-003 | REQ-003 | Given spec section 4, When the proposed mode is read, Then the path, structure, detection markers, reference map, workflow doctrine, playbook, changelog at 0.1.0.0, benchmark and graph metadata are complete, and the markers cover native and flattened paths without a bare `.swift` | Section 4 read against the 073, 061 and 075 packets | Unmet | - |
| AC-004 | REQ-004 | Given spec section 5, When the migration table is read, Then every source (AGENTS.md, CONTRIBUTING.md, the 059 scripts, the skill references, code-conventions, app docs) has a move-or-stay verdict with citations | Section 5 read against each source file and line range | Unmet | - |
| AC-005 | REQ-005 | Given spec section 6, When the wiring plan is read, Then each runtime present here is covered (`.claude`, `.opencode`, `.pi`, `.vibe`, absent others), with the symlink, the trusted root and the Vibe exception | Section 6 read against the observed runtime links | Unmet | - |
| AC-006 | REQ-006 | Given `plan.md` and `tasks.md`, When the phases and first tasks are read, Then phase 0 waits for 075 Track A, 074, 078 and 076, phases 1 to 5 are scaffold, migrate, wire, validate and docs, every phase names DeepSeek and every task has a verify line | `plan.md` section 4 and `tasks.md` read end to end | Unmet | - |
| AC-007 | REQ-007 | Given spec section 10, When the open questions are read, Then Q1 covers the name and Q2 covers the Swift rules' home, each with the wiring reason and a proposed default, and Q3 to Q7 cover the rest | `spec.md` section 10 | Unmet | - |
| AC-008 | REQ-008 | Given any citation, When its file and line are opened, Then it matches the quoted fact, and observations (advisor probe, compiled-route probe, runtime links) are separated from inference | Spot-check of section 2 and section 6 citations plus the recorded probe commands | Unmet | - |
| AC-009 | REQ-009 | Given the final packet, When `validate.sh --strict` runs, Then it prints `RESULT: PASSED` and `git status --short` shows nothing changed outside this folder and nothing staged | The validator output and `git status --short` | Unmet | - |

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
correct, not by the mode existing. Q1 to Q7 are open, and the mode, its wiring and its validation
belong to the later build described in `plan.md` after 075 Track A, 074 and 076 land.
<!-- /ANCHOR:closure -->
