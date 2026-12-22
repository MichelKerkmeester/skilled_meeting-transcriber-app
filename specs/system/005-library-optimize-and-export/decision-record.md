---
title: "Decision Record: Skilled Transcriber library optimize and export"
description: "Why the summaries were reviewed by cli-codex behind a checker, how the app's meetings were re-transcribed without the operator's clicks, and the operator's answers that set the scope."
trigger_phrases:
  - "library optimize and export decision record"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/005-library-optimize-and-export"
    last_updated_at: "2026-12-03T13:10:00Z"
    last_updated_by: "claude"
    recent_action: "Recorded ADR-001 and the nine operator answers"
    next_safe_action: "None"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "79f207fb-0b22-4440-82c3-5ed5169ae8c0"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
# Decision Record: Skilled Transcriber library optimize and export

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:adr-001 -->
## ADR-001: A checker stands between the Codex review and every write

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-03 |
| **Deciders** | The operator, the session |

---

<!-- ANCHOR:adr-001-context -->
### Context

The operator chose to review all summaries with cli-codex (`gpt-6-luna`, xhigh reasoning, fast tier). A reviewer that names the wrong speaker or invents a decision would write that error into the library, with nobody reading 142 summaries line by line.

### Constraints

- `improving-meetings.md` §5 and §6: names only on transcript evidence, template sections and order kept, a saved original and a read-back for every `update-notes`.
- The reviewer may write only into `context/review-005/out/` and never touches Skilled Transcriber.
<!-- /ANCHOR:adr-001-context -->

---

<!-- ANCHOR:adr-001-decision -->
### Decision

**We chose**: the reviewer proposes, and a local checker decides what reaches Skilled Transcriber.

**How it works**: Codex writes the full revised summary and a change list in which every change quotes one transcript line. `check.py` refuses a summary whose headings differ, whose change lacks an exact transcript line, or whose text moved too far from the original. `apply.py` writes only checked summaries, after a backup, and confirms the read-back and an unchanged transcript hash.
<!-- /ANCHOR:adr-001-decision -->

---

<!-- ANCHOR:adr-001-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Checker before write** | Every applied change is traceable to a line; refusals are visible | A change list can disagree with the text, which needs handling | 9/10 |
| Apply Codex output directly | Fastest | An unproven name or decision lands unseen | 3/10 |
| Session reviews every summary itself | One lens the session controls | Hours of work, and the operator chose Codex | 5/10 |

**Why this one**: it keeps the operator's chosen reviewer and makes every write prove itself mechanically.
<!-- /ANCHOR:adr-001-alternatives -->

---

<!-- ANCHOR:adr-001-consequences -->
### Consequences

**What improves**:
- Misattributed points, wrong owners and misheard names are corrected wherever a transcript line proves it.
- Every applied change has a quoted line, kept in `context/review-005/out/`.

**What it costs**:
- Meeting content goes to OpenAI for this task. Mitigation: the operator's explicit one-task exception; inputs hold no email addresses; no web access.

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A transcript label itself is wrong, so evidence misleads | M | Imported labels come from the old recorder; spot checks; backups for every summary |
| The change list claims a change the text lacks | L | The checker drops a listed change whose original text is still present |
<!-- /ANCHOR:adr-001-consequences -->

---

<!-- ANCHOR:adr-001-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | 68 summaries carried hedges and 62 a misheard name before the review |
| 2 | **Beyond Local Maxima?** | PASS | Direct apply and a session-only review were weighed |
| 3 | **Sufficient?** | PASS | Four small scripts in a git-ignored folder, nothing added to the skill |
| 4 | **Fits Goal?** | PASS | The operator asked to optimize every summary |
| 5 | **Open Horizons?** | PASS | The same checker works for any later review run |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-001-five-checks -->

---

<!-- ANCHOR:adr-001-impl -->
### Implementation

**What changes**:
- `context/review-005/`: `prep.py`, `prompt-template.md`, `dispatch.sh`, `check.py`, `apply.py`, `orchestrate.py`.
- Skilled Transcriber: summaries through `update-notes` only.

**How to roll back**: `transcriber-cli meetings update-notes ID --file "$HOME/Library/Application Support/Skilled Transcriber/notes-backup-ID-2026-12-03.md"`, or the `-before-review.md` file where one exists.
<!-- /ANCHOR:adr-001-impl -->
<!-- /ANCHOR:adr-001 -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| OD-001 | Re-transcribe the meetings recorded in the app, not the imported ones | Their transcripts came from the live recorder | none | `improving-meetings.md` §4, history |
| OD-002 | Review all summaries | The operator's scope | none | this packet |
| OD-003 | Review through cli-codex, `gpt-6-luna` xhigh fast, as a one-task exception to the outside-service boundary | The operator's choice after being told the boundary | none | history settled decisions |
| OD-004 | Move the flat exports into the mirrored tree and file future ones | The operator's choice | none | `filing.md` §5 |
| OD-005 | Record the work in a new packet 005 | The operator's choice | none | this packet |
| OD-006 | Run Code Mode on Node 24 beside 26 and add Peekaboo as a Code Mode manual | The operator wanted a tool usable through Code Mode; Code Mode cannot run on 26 | none | `plan.md` §6 |
| OD-007 | Re-transcribe all 14 meetings with audio | The operator's scope | OD-001's count of 19 | history |
| OD-008 | Continue after seeing the first result's trade-off | Fewer doubled lines outweigh lost clock times | none | `improving-meetings.md` §4 |
| OD-009 | Four review dispatches at once | About 1.5 hours instead of 6 | the cli-codex one-at-a-time default | this packet |
| OD-011 | Keep the brainstorm ideas document in `context/` and record it in this packet | The operator's choice | none | this packet |
| OD-013 | `context/` stays removed. Documents written from meetings go in `meeting-notes/` | The operator's instruction | OD-011's `context/` location | history settled decisions |
| OD-010 | Review the two dailies recorded after the review, without re-transcribing them | The operator's choice | none | this packet |
| OD-012 | Add the brainstorm ideas to five ClickUp product pages as ideas only: no names, quotes, meeting numbers or dates, and no "What was said". Discovery, Gamification, Loyalty and Value get them, Community gets none and the internal tools stay out | The operator's choice after being told the `AGENTS.md` boundary covers ClickUp | none | history settled decisions |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The options are included so the record preserves the full offered choice set.

- **OD-001** (2026-12-02): "Re-transcribe the 19 new ones".
- **OD-002** (2026-12-02): "go for 1".
- **OD-003** (2026-12-02): "lets use luna xhigh fast cli codex".
- **OD-004** (2026-12-02): "Move them, file future ones (Recommended)".
- **OD-005** (2026-12-02): "New 005 packet (Recommended)".
- **OD-006** (2026-12-03): "cant we install some form of computer use?", then "check online if there are tools for it", "we want something that can be used through code mode", "why cant code mode work on 26", "impossible to get work on 26?", and finally "Node 24 beside 26 (Recommended)". Offered: Node 24 beside 26; trial Node 26 in a scratch copy; neither.
- **OD-007** (2026-12-03): "All 14 with audio". Offered: the 8 old-model ones; all 14 with audio.
- **OD-008** (2026-12-03): "Do the other 13 (Recommended)". Offered: do the other 13; only the 8 old-model ones; stop and keep; stop and restore.
- **OD-009** (2026-12-03): "4 at once (Recommended)". Offered: 4 at once; 2 at once; one at a time.
- **OD-011** (2026-12-03): "context/, record in 005". Offered: context/ with no spec; context/ recorded in 005; somewhere else.
- **OD-012** (2026-12-03): "Ideas only (Recommended)" and "Use proposed (Recommended)". Offered: ideas only; as written. Placement offered: as proposed; also the internal tools on Value; merged into existing blocks.
- **OD-013** (2026-12-03): "i removed context folder btw, keep it that way", then "next time they go in .../Skilled Transcriber Meeting Transcriptions/meeting-notes". No options offered: an instruction.
- **OD-010** (2026-12-03): "Review only". Offered: re-transcribe, then review; review only; leave them as they are.
<!-- /ANCHOR:operator-answers-verbatim -->
