---
title: "Decision Record: Fork Skilled Transcriber so a detected Slack huddle starts recording without a click"
description: "Operator decisions and their verbatim answers for this packet."
trigger_phrases:
  - "006-slack-call-auto-record operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/006-slack-call-auto-record"
    last_updated_at: "2026-12-09T06:48:44.600Z"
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
# Decision Record: Fork Skilled Transcriber so a detected Slack huddle starts recording without a click

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Fork Skilled Transcriber so a detected Slack call records automatically, instead of relying on the built-in pop-up or a click-bot watcher. | Not stated. | None | REQ-001, spec.md |
| Q002 | Install the fork on 2026-12-04 once the operator had quit Skilled Transcriber, with the app and config backed up first. | Not stated. | None | REQ-009, tasks.md |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The options are included so the record preserves the full offered choice set.

### Q001
<!-- source: claude:fdd43528-3dfa-4258-9726-d44998576624:toolu_01PkMQJDA7f8NTHhc53xD6Mx:1 -->

Question:
```text
Skilled Transcriber 0.8.6 already detects Slack huddles: meeting detection is on by default and Slack is on its app list. But a detected call only shows a 'Meeting detected' pop-up for about 15 seconds, and recording starts only when you click it. No setting records automatically. 'Auto-record' covers calendar events only. Upstream turned down an opt-in auto-record request (#666) because of false positives, and a newer request (#801) is still open. Which route?
```

Options:
```text
Built-in pop-up (Recommended)
Fork Skilled Transcriber
Click-bot watcher
```

Answer:
```text
Fork Skilled Transcriber
```

### Q002
<!-- source: claude:fdd43528-3dfa-4258-9726-d44998576624:toolu_0146srwdPQ3HBEkQocYFW5fD:0 -->

Question:
```text
Install the Skilled Transcriber fork? It needs Skilled Transcriber quit, so it waits until after 13:40. Steps: status check, quit Skilled Transcriber, move the current app to ~/Developer/backups/Skilled Transcriber-0.8.6-upstream-2026-12-04.app, back up config.json as config-backup-2026-12-04.json, copy the fork into /Applications, add "auto_record_detected_meeting_platforms": ["slack"], relaunch, read the setting back, rerun the status check. macOS will ask once more for microphone, screen and audio recording, accessibility and the other permissions, because the signature changes. To undo: quit Skilled Transcriber, move the backup app back into /Applications and restore the config backup.
```

Options:
```text
Yes, at 13:40 (Recommended)
Yes, I'll say when
Not yet
```

Answer:
```text
i quit it, go ahead
```

<!-- /ANCHOR:operator-answers-verbatim -->
