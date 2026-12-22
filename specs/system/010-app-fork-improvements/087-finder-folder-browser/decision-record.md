---
title: "Decision Record: Phase 87: finder-folder-browser"
description: "Operator decisions and their verbatim answers for this packet."
trigger_phrases:
  - "087-finder-folder-browser operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/087-finder-folder-browser"
    last_updated_at: "2026-12-18T08:58:19.219Z"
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
# Decision Record: Phase 87: finder-folder-browser

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Size table columns from the content they show rather than fixed minimum widths and fractions, so Latest gets spare room in a folder list and Name keeps long meeting titles readable. | Not stated. | The default to leave the Name and Latest minimum widths unchanged | TranscriberInlineTableLayout, FolderBrowserLogic.listColumns, brief builds/q110.md |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The options are included so the record preserves the full offered choice set.

### Q001
<!-- source: claude:3e922f94-7bcc-47e1-9118-cb61a11b68b5:toolu_01RXTqLB5bJfo7g7RNmPqAjM:0 -->

Question:
```text
Folder browser list view: at a 1225 pt window the Latest column (title of a folder's newest meeting) cuts off. Fixing it means moving minimum width from the Name column to Latest, which makes long meeting titles cut off sooner inside a folder. Hovering already shows the full Latest text. What should happen?
```

Options:
```text
Keep as is (Recommended)
Widen Latest
Latest only for folders
```

Answer:
```text
Cant we make this more smart and dynamix without relying on hardcode values
```

<!-- /ANCHOR:operator-answers-verbatim -->
