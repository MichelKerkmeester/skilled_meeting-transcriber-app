---
title: "Decision Record: Phase 80: public-history-privacy-scan"
description: "Operator decisions and their verbatim answers for the public history privacy scan, plus the packet decisions that supersede or reshape a criterion."
trigger_phrases:
  - "080-public-history-privacy-scan operator decisions"
  - "history rewrite option chosen"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/080-public-history-privacy-scan"
    last_updated_at: "2026-12-16T16:45:00Z"
    last_updated_by: "claude-opus"
    recent_action: "Recorded the scanner install, the decide-after-report answer and the option (b) choice"
    next_safe_action: "Ask the operator for the go-ahead before any backup, rewrite or force push for option (b)"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "decision-record-writer"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Q6 answered 2026-12-16: option (b), rewrite history"
---
# Decision Record: Phase 80: public-history-privacy-scan

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Install gitleaks with Homebrew for the read-only scan (spec Q1). | Not stated. | None | spec.md section 11 Q1, scratch/tool-check.txt |
| Q002 | Choose the history option after the sanitized report exists. | Not stated. | None | spec.md section 11 Q6 |
| Q003 | Option (b): rewrite history with git filter-repo or BFG. The rewrite itself waits for its own go-ahead. | Not stated. The packet recommended option (c). | The recommendation of option (c) | spec.md section 11 Q6, scratch/handoff.txt |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:packet-decisions -->
## Packet Decisions

| ID | Decision | Why |
|----|----------|-----|
| ADR-001 | AC-011 is superseded. The packet now adds `decision-record.md` and `implementation-summary.md` beside its seven planning files. | AC-011 was written for the planning stage. The scan stage needs the decision record that a Superseded row names and the summary the loop's landing check mirrors. No scan, install inside the repository, rewrite, archive or repository change ran. |
| ADR-002 | The main session ran the scans with count-only scripts instead of DeepSeek workers. | A worker that runs the scan reads raw hits through its own provider. The count-only scripts kept every raw name, title, address and secret in temp files outside the repository, so no model, including this one, read a raw secret value. D4 names DeepSeek as owner, so this is a recorded deviation. |
| ADR-003 | The run-time blocklist stays in its temp folder outside the repository until the option (b) post-change scan, then it is deleted. | Q3 deletes it after sign-off. Option (b) needs the same blocklist to prove the rewritten history has zero private hits. |
<!-- /ANCHOR:packet-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision.

### Q001

Question:
```text
May I install gitleaks with Homebrew
```

Answer:
```text
Install gitleaks (Recommended)
```

### Q002

Question:
```text
Which history option should 080 take
```

Answer:
```text
Decide after the report (Recommended)
```

### Q003

Question:
```text
I ran the q080 scan over the public fork's whole history. It found no live secret and no personal email. It did find three private groups: 7 colleague first names in older fork docs, an internal meeting title that exists only in history, and that same title in an orphan commit. GitHub still serves 52 of 67 old orphan commits by id, so rewriting the branches alone cannot remove them. Which option should 080 record?
```

Options:
```text
(c) Fresh repo (Recommended)
(a) Accept history
(b) Rewrite history
```

Answer:
```text
(b) Rewrite history
```

<!-- /ANCHOR:operator-answers-verbatim -->
