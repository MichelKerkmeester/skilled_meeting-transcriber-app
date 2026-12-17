---
title: "Decision Record: Phase 10: meeting-chat-cap-stop-words"
description: "The operator decision of 2026-12-05 that changed this phase's scope, with the option that was not taken."
trigger_phrases:
  - "decision record"
  - "architecture decision"
  - "decision rationale"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/010-meeting-chat-cap-stop-words"
    last_updated_at: "2026-12-05T15:00:00Z"
    last_updated_by: "plan-amendment"
    recent_action: "Recorded the operator decision of 2026-12-05"
    next_safe_action: "Implement the phase against the amended plan"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "plan-amendment-2026-12-05"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Decision Record: Phase 10: meeting-chat-cap-stop-words

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:adr-001 -->
## ADR-001: Keep the stop words by language and drop the excerpt cap disclosure

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-05 |
| **Deciders** | The operator |

---

<!-- ANCHOR:adr-001-context -->
### Context

The phase was planned with two halves: a disclosed excerpt cap in meeting chat and stop words for the language of the question. The final review found that the cap half would flag almost every ordinary question, and that the first stop-word design changed the tokens of an English question.

### Constraints

- The operator asks chat questions in other languages, Dutch among them
- An English question must keep exactly today's tokens
- `MeetingChatClient.swift` is changed by upstream PRs #644 and #648 and stays out of the patch
<!-- /ANCHOR:adr-001-context -->

---

<!-- ANCHOR:adr-001-decision -->
### Decision

**We chose**: Build the stop words by language, keep English byte-identical and drop the cap disclosure.

**How it works**: Patch 0012 turns the literal stop-word set into two static functions. English and undetected questions use today's 28 words and today's expression. Another detected language adds its list from the existing table, which gains Dutch. The selection loop, the coverage flag and the limit get no hunk.
<!-- /ANCHOR:adr-001-decision -->

---

<!-- ANCHOR:adr-001-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Stop words only, English unchanged** | Helps every Dutch question, one small hunk in a file upstream does not touch | The folder and patch names still say cap | 9/10 |
| Both halves as planned | An omission would be stated | The flag would be set for almost every question and no chat view shows it | 2/10 |
| Drop the phase | No patch to carry | Dutch questions keep matching on function words | 3/10 |

**Why this one**: The stop words fix a problem the operator has in daily use, and the cap disclosure would have been noise.
<!-- /ANCHOR:adr-001-alternatives -->

---

<!-- ANCHOR:adr-001-consequences -->
### Consequences

**What improves**:
- A Dutch question loses its function words before the search
- The patch shrinks to one hunk plus the table entry

**What it costs**:
- An English question that the recognizer assigns to another language loses that language's function words. Mitigation: a corpus of 12 English questions is tested against today's expression

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| The operator later wants the omission stated | L | REQ-001 and REQ-002 stay in `spec.md` as dropped rows and can become a new phase |
<!-- /ANCHOR:adr-001-consequences -->

---

<!-- ANCHOR:adr-001-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The operator named the languages in use |
| 2 | **Beyond Local Maxima?** | PASS | The review compared both halves and the option to drop the phase |
| 3 | **Sufficient?** | PASS | Two functions and one table entry |
| 4 | **Fits Goal?** | PASS | Meeting chat is one of the 18 researched items |
| 5 | **Open Horizons?** | PASS | The cap disclosure can return as its own patch |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-001-five-checks -->

---

<!-- ANCHOR:adr-001-impl -->
### Implementation

**What changes**:
- `spec.md`: REQ-001, REQ-002 and REQ-007 dropped, REQ-003 and REQ-004 restated
- `acceptance-criteria.md`: AC-001, AC-002 and AC-007 superseded, AC-003 to AC-005 restated
- `plan.md` and `tasks.md`: cap task and cap tests removed, the English test strengthened

**How to roll back**: Restore the dropped requirements and criteria from this record and plan the cap disclosure as a new phase with its own patch.
<!-- /ANCHOR:adr-001-impl -->
<!-- /ANCHOR:adr-001 -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Keep the stop words of phase 010 and drop the excerpt size-cap warning half. English behavior stays byte-identical, with a test proving it | The operator asks chat questions in other languages, Dutch among them | Question 3 of the final review | REQ-003, REQ-004, AC-003 to AC-005 and ADR-001 |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The options are included so the record preserves the full offered choice set.

- **Q001.** Question 3 of the final review: keep the cap half of phase 010, and in which language are chat questions asked? Options: both halves, stop words only or no phase at all when questions are always English. Answer of 2026-12-05: KEEP the stop words, the operator asks chat questions in other languages, Dutch among them, and DROP the excerpt size-cap warning half.
<!-- /ANCHOR:operator-answers-verbatim -->

---
