---
title: "Decision Record: Skilled Transcriber external-style README"
description: "Operator decisions and their verbatim answers for this packet."
trigger_phrases:
  - "004-external-style-readme operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/004-external-style-readme"
    last_updated_at: "2026-12-02T07:59:32.104Z"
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
# Decision Record: Skilled Transcriber external-style README

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | The README is written for a future public repository, naming nothing private, while publishing waits for the private files to be split out. | Not stated. | None | REQ-001, T003, README.md |
| Q002 | Scrub meeting details from every spec doc now and move the scratch copies of old references out of the packets. | Not stated. | None | T009, T010, spec.md scope |
| Q003 | Fix both: update the AI Systems gitignore line now and repoint the hook and export paths in Skilled Transcriber's settings once it is closed, after a dated backup. | Not stated. | None | T012, T013, history open item 3 |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The options are included so the record preserves the full offered choice set.

### Q001
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_01UhNnD4i1nUcAZeyBrDa8DD:0 -->

Question:
```text
Skilled Transcriber Meetings must never be published (AGENTS.md line 35), but the Product Owner, Prompt Improver and Media Editor READMEs are front pages for public GitHub repos. What is the new Skilled Transcriber README for?
```

Options:
```text
Same style, stays private (Recommended)
Prepare a public repo
```

Answer:
```text
Prepare a public repo
```

### Q002
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_01QmLA45TT6VcwC11gjsts5d:0 -->

Question:
```text
The home folder path is gone from AGENTS.md. The specs do mention meeting details: meeting titles, meeting ids, team first names, the counts of a misheard name, and your verbatim answers in two decision records. Several scratch folders also hold old copies of the filing rules and history. How should the specs be handled? (Titles and names in this question are left out of the record.)
```

Options:
```text
Scrub them now (Recommended)
Keep specs out of the public repo
Scrub titles and ids only
```

Answer:
```text
Scrub them now (Recommended)
```

### Q003
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_01YGEo2z5tqKnPP9y58AF86t:2 -->

Question:
```text
You renamed the Skilled Transcriber folder to 'Skilled Transcriber Meeting Transcriptions'. Now the AI Systems .gitignore no longer covers it (git shows it as untracked), and Skilled Transcriber's hook and notes export still point at the old path, so the next meeting won't file or export. Fix that?
```

Options:
```text
Fix both (Recommended)
Fix .gitignore only
Leave it
```

Answer:
```text
Fix both (Recommended)
```

<!-- /ANCHOR:operator-answers-verbatim -->
