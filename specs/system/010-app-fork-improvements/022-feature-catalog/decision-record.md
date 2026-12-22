---
title: "Decision Record: Phase 22: feature-catalog"
description: "Operator decisions and their verbatim answers for this packet."
trigger_phrases:
  - "022-feature-catalog operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/022-feature-catalog"
    last_updated_at: "2026-12-08T09:30:00Z"
    last_updated_by: "decision-record-writer"
    recent_action: "Kept the decisions of this phase and moved the rest to the parent record"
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
# Decision Record: Phase 22: feature-catalog

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | The catalog checker and its tests, the Python files the spec names, are in this phase commit. No existing code line changes. | Not stated. | None | 022-feature-catalog |
| Q002 | `transcriber-app/fork/conversion/README.md` gains two rows for the checker and its tests. | Not stated. | None | 022-feature-catalog |
| Q003 | Phase 022 is committed and pushed although two later full gate runs failed `permitWaitDoesNotConsumeActiveBudget`, which passes alone. | Not stated. | None | 022-feature-catalog |
| Q004 | The conversion README names six tools and documents the checker before the commit. | Not stated. | None | 022-feature-catalog |
| Q005 | A full second read of the catalog entries that only one reader read, plus a pass over the 203 upstream entries against the old fork patch files, runs before phase 023. | Not stated. | None | 022-feature-catalog |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The options are included so the record preserves the full offered choice set.

### Q001
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01SHFa3njE3oedNFSr3WpdBR:2 -->

Question:
```text
Phase 022's spec names a new catalog checker and its tests, both Python files. My brief said documents only. No existing code line changes. Allow them in this phase's commit?
```

Options:
```text
Allow them (Recommended)
Documents only
```

Answer:
```text
Allow them (Recommended)
```

### Q002
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01SHFa3njE3oedNFSr3WpdBR:3 -->

Question:
```text
transcriber-app/fork/conversion/README.md lists every conversion tool. Should it gain two rows for the new checker and its tests in this phase?
```

Options:
```text
Add the two rows (Recommended)
Leave it
```

Answer:
```text
Add the two rows (Recommended)
```

### Q003
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:AskUserQuestion of 2026-12-08 -->

Question:
```text
Commit and push phase 022?
```

Options:
```text
Commit and push (Recommended)
Rerun the gate first
Hold
```

Answer:
```text
Commit and push (Recommended)
```

### Q004
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:AskUserQuestion of 2026-12-08 -->

Question:
```text
The conversion folder README still says five tools that convert the source. Should I fix that wording?
```

Options:
```text
Fix it in this commit (Recommended)
Leave it
```

Answer:
```text
Fix it in this commit (Recommended)
```

### Q005
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:AskUserQuestion of 2026-12-08 -->

Question:
```text
How should we catch the catalog sentences that are still wrong?
```

Options:
```text
Catch them in phase 023 (Recommended)
Second read now
Upstream pass only
```

Answer:
```text
Second read now
```

<!-- /ANCHOR:operator-answers-verbatim -->
