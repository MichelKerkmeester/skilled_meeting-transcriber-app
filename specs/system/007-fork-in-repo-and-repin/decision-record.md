---
title: "Decision Record: Move the Skilled Transcriber fork source into this repo with a one-command repin to the latest upstream release"
description: "Operator decisions and their verbatim answers for this packet."
trigger_phrases:
  - "007-fork-in-repo-and-repin operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/007-fork-in-repo-and-repin"
    last_updated_at: "2026-12-09T06:48:45.451Z"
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
# Decision Record: Move the Skilled Transcriber fork source into this repo with a one-command repin to the latest upstream release

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | The full Skilled Transcriber source lives in the public repo under transcriber-app/, with its license files kept. | Not stated. | None | REQ-001, spec.md |
| Q002 | The older uncommitted work goes in too, as two commits beside the fork. | Not stated. | None | REQ-009, tasks.md T029 |
| Q003 | Push the commits to main on GitHub after committing. | Not stated. | None | REQ-009, tasks.md T039 |
| Q004 | Delete the separate clone at ~/Developer/Skilled Transcriber and its build leftovers once the commit holds its patch. | Not stated. | None | spec.md Files to Change |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The options are included so the record preserves the full offered choice set.

### Q001
<!-- source: claude:fdd43528-3dfa-4258-9726-d44998576624:toolu_01GNE177BigpU9xcDQguegtV:1 -->

Question:
```text
How should the fork live inside meeting-transcription-agent-cli-skill (public, 73 files, about 150 KB today)? Skilled Transcriber is MIT-licensed, so either way is allowed with its license files kept.
```

Options:
```text
Full source in repo (Recommended)
Patch and pin only
```

Answer:
```text
Full source in repo (Recommended)
```

### Q002
<!-- source: claude:fdd43528-3dfa-4258-9726-d44998576624:toolu_014PacSeirAfA1Cwp9M5bY7R:1 -->

Question:
```text
The repo also has older uncommitted work that isn't the fork: the export tree, export_notes.py, filing hook changes, the removed context/ folder and changelog v1.1.3.0. Four docs mix those edits with mine. What goes in?
```

Options:
```text
Two commits, all of it (Recommended)
Fork only
```

Answer:
```text
Two commits, all of it (Recommended)
```

### Q003
<!-- source: claude:fdd43528-3dfa-4258-9726-d44998576624:toolu_014PacSeirAfA1Cwp9M5bY7R:2 -->

Question:
```text
Push to GitHub after committing? The fork adds about 34 MB and 1,021 files to the public repo.
```

Options:
```text
Yes, push to main
No, local only
```

Answer:
```text
Yes, push to main
```

### Q004
<!-- source: claude:fdd43528-3dfa-4258-9726-d44998576624:toolu_014PacSeirAfA1Cwp9M5bY7R:3 -->

Question:
```text
Delete the separate clone ~/Developer/Skilled Transcriber once the commit holds its patch? Its build leftovers go too (~/Developer/transcriber-build, ~/Developer/LocalVQE, ~/Library/Caches/transcriber-spm/fork). The upstream app backup in ~/Developer/backups stays.
```

Options:
```text
Yes, delete after commit (Recommended)
Keep it for now
```

Answer:
```text
Yes, delete after commit (Recommended)
```

<!-- /ANCHOR:operator-answers-verbatim -->
