---
title: "Acceptance Criteria: Manage meeting folders from the command line"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "cli meeting folders acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/139-cli-meeting-folders"
    last_updated_at: "2026-12-25T09:24:23Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the acceptance criteria for this packet"
    next_safe_action: "Meet, waive or supersede the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-139-cli-meeting-folders"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Manage meeting folders from the command line

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `system/010-app-fork-improvements/139-cli-meeting-folders`
**Level:** 2
**Status:** Accepted
**Date:** 2026-12-25
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver | Verified-At |
|---|---|---|---|---|---|---|
| AC-001 | REQ-001 | Given a tree, When a command runs, Then only the named folder or meetings change | `FoldersCommandTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-002 | REQ-002 | Given a full folder, When delete runs without `--confirm`, Then nothing changes and the list is printed | `FoldersCommandTests` prints `issues 0`, and the run on a made-up library passed | Met | - | e1f0e2e30 |
| AC-003 | REQ-003 | Given a full folder, When delete runs with `--confirm`, Then its meetings are unfiled and its subfolders one level up | `FoldersCommandTests` prints `issues 0`, and the run on a made-up library passed | Met | - | e1f0e2e30 |
| AC-004 | REQ-004 | Given a wrong request, When a command runs, Then it fails with a code and a fix, and nothing changes | `FoldersCommandTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-005 | REQ-005 | Given an open app, When a folder or the order changes, Then the sidebar shows it and other settings stay | `FoldersCommandTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-006 | REQ-006 | Given a rule that names a folder, When it is renamed, Then the answer carries a warning | `FoldersCommandTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-007 | REQ-007 | Given the documents, When the checkers run, Then they print zero violations | All checkers print `violations=0` | Met | - | e1f0e2e30 |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is met. The commands reach the installed tool with the next install, and the rule of sessions goes live then.
<!-- /ANCHOR:closure -->
