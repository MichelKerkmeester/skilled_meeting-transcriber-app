---
title: "Decision Record: Phase 29: app-intents-build"
description: "Operator decisions and their verbatim answers for this packet."
trigger_phrases:
  - "029-app-intents-build operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/029-app-intents-build"
    last_updated_at: "2026-12-09T00:34:16.384Z"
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
# Decision Record: Phase 29: app-intents-build

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Start speaker round 5, phase 024 and the App Intents phase plan. | Not stated. | None | spec.md phase map, 024-conversation-scenarios, 029-app-intents-build |
| Q002 | Phase 029 runs after phase 025 and before phase 026. | Not stated. | None | spec.md order notes, 029-app-intents-build/spec.md, 026-conversion-install/tasks.md T001 |
| Q003 | fork.sh build always uses the xcodebuild path and verify_app fails without Metadata.appintents. | Not stated. | None | 029-app-intents-build/spec.md, plan.md |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The options are included so the record preserves the full offered choice set.

### Q001
<!-- source: claude:c2a0d5b8-6ca1-43b3-9270-872970d69744oolu_01Hv86Z15fnxN86KYQby9M1v:1 -->

Question:
```text
What starts next?
```

Options:
```text
Speaker round 5 (headless)
Phase 024 (headless)
Plan App Intents phase
```

Answer:
```text
Speaker round 5 (headless), Phase 024 (headless), Plan App Intents phase
```

### Q002
<!-- source: claude:c2a0d5b8-6ca1-43b3-9270-872970d69744oolu_01NjYCCvng8iFyWArSYAtbaR:0 -->

Question:
```text
New App Intents phase in packet 010 (number 029): where should the phase run?
```

Options:
```text
Before 026 (Recommended)
After 026
After the speaker merge
```

Answer:
```text
Before 026 (Recommended)
```

### Q003
<!-- source: claude:c2a0d5b8-6ca1-43b3-9270-872970d69744oolu_01NjYCCvng8iFyWArSYAtbaR:1 -->

Question:
```text
How should fork.sh build choose the compile path after the phase?
```

Options:
```text
Always xcodebuild (Recommended)
xcodebuild by default, SwiftPM as fallback
```

Answer:
```text
Always xcodebuild (Recommended)
```

<!-- /ANCHOR:operator-answers-verbatim -->
