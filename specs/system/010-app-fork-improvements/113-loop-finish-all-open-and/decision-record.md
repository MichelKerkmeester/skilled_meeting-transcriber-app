---
title: "Decision Record: Phase 113: loop-finish-all-open-and"
description: "Operator decisions and their verbatim answers for this packet."
trigger_phrases:
  - "113-loop-finish-all-open-and operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/113-loop-finish-all-open-and"
    last_updated_at: "2026-12-20T14:13:14.735Z"
    last_updated_by: "decision-record-writer"
    recent_action: "Recorded operator decisions"
    next_safe_action: "Review the recorded operator decisions"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "decision-record-writer"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Decision Record: Phase 113: loop-finish-all-open-and

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Astra medium draws mockup boards for all four scopes: Veil overlay surfaces, Settings as a page, Header bar edit states and Sidebar after removals. | Mockup runs touch no code, so all four could run beside the lanes. | None | specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/loop.md |
| Q002 | Packet 119 permanently deletes the removed features' data (visual-memory, feedback-captures and their tables) on first launch, with no backup and no Trash. | Not stated. | None | specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/loop.md |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The options are included so the record preserves the full offered choice set.

### Q001
<!-- source: claude:af811587-b0ef-4e68-8879-8227d0030be7:toolu_01JK6s76NJ4mxam5NsGofW3S:0 -->

Question:
```text
Which of today's design-heavy requests should Astra medium draw mockup boards for? They'd use the same flow as the 2026-12-19 batch: boards first, you pick, then a build lane. The mockup runs touch no code, so they can start now beside the lanes that are running.
```

Options:
```text
Veil overlay surfaces (Recommended)
Settings as a page
Header bar edit states
Sidebar after removals
```

Answer:
```text
Veil overlay surfaces (Recommended), Settings as a page, Header bar edit states, Sidebar after removals
```

### Q002
<!-- source: chat:af811587-b0ef-4e68-8879-8227d0030be7:permanent-delete-119 -->

Question:
```text
Packet 119 removes Time Turner and Vidshots: should their user data be backed up before removal?
```

Options: none

Answer:
```text
Btw for features were deprecating dont backup but permandelete
```

<!-- /ANCHOR:operator-answers-verbatim -->
