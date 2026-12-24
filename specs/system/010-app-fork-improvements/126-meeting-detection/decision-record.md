---
title: "Decision Record: Phase 126: meeting-detection"
description: "Decision record for the meeting detection packet, holding the operator decision that dropped the standalone room-gone end after three review rounds could not prove it safe."
trigger_phrases:
  - "meeting detection decision record"
  - "room gone end decision"
  - "call end detection ADR"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/126-meeting-detection"
    last_updated_at: "2026-12-21T19:30:00Z"
    last_updated_by: "lane-w126"
    recent_action: "ADR-001 recorded for the operator decision of 2026-12-21"
    next_safe_action: "Operator live capture settles Q6, the closed-tab case"
    blockers: []
    key_files:
      - "app/native/sources/native-app/meeting-call-end-policy.swift"
      - "app/native/sources/native-app/browser-meeting-activity-collector.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "lane-w126"
      parent_session_id: null
---
# Decision Record: Phase 126: meeting-detection

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->

---

<!-- ANCHOR:adr-001 -->
## ADR-001: Drop the standalone room-gone end and keep the room signal corroborating only

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-21 |
| **Deciders** | The operator, on the r126c review evidence |

---

<!-- ANCHOR:adr-001-context -->
### Context

The first round of this packet added a standalone room-gone end so a browser call whose call tab closed while the browser process kept the mic for other tabs would still stop the recording. The second round made the room presence read tab aware so a background meeting tab kept the call alive, and the third round walked the accessibility tab groups first so a denied Automation prompt could not blind the closed-tab end. The r126c review of the third-round range then found that the accessibility walk reports a false gone for windows whose tabs it never enumerates, which can stop a live call, that no test executes the production walk, and that the walk blocks a cooperative thread for O(tabs) synchronous IPC every poll with no deadline. Three review rounds could not produce a room-gone end that is provably safe against both failure directions, a false gone that stops a live call and an inconclusive read that never ends an ended call.

### Constraints

- The lane rules forbid driving the installed app, so no live capture can settle which failure direction the operator actually hits
- The room signal must stay available as corroboration for the corroborated class
- The pre-lane tree at `1cdab970` carries the corroborating-only policy, so removal is a revert to a known state rather than a new design
<!-- /ANCHOR:adr-001-context -->

---

<!-- ANCHOR:adr-001-decision -->
### Decision

**We chose**: drop the standalone room-gone end entirely and keep the room signal a corroborating signal only, restoring the pre-lane policy.

**How it works**: the fourth round removed `roomGoneEnd` from `meeting-call-end-policy.swift`, restored `decide` to the pre-lane decision function, removed the accessibility tab walk, the all-tab ScriptingBridge enumeration, their probes and their tests from `browser-meeting-activity-collector.swift` and its test file, and restored `openRoomPresence` to the pre-lane front-document read. A closed call tab whose browser process keeps the mic for other tabs no longer stops the recording, and that case stays an open item for the operator live capture (packet question Q6).
<!-- /ANCHOR:adr-001-decision -->

---

<!-- ANCHOR:adr-001-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Drop the end, corroborating only (chosen)** | Returns to the proven pre-lane state, removes every false-gone path, ends the review loop | The closed-tab-while-the-browser-keeps-the-mic case no longer stops the recording | 8/10 |
| Repair the walk's completeness rule | Keeps the closed-tab end | A fourth repair round with no live capture to prove safety, and the O(tabs) IPC cost every poll remains | 4/10 |
| Veto the room-gone end in the policy unless the mic client is also gone | Simple policy change | Both layouts present as room gone with input running, so the veto cannot distinguish a tab switch from a closed tab, which is why round 2 moved the distinction into the read | 3/10 |

**Why this one**: every repair path needs a live capture to prove safe, the lane rules forbid that capture, and the pre-lane corroborating-only state is already proven in production.
<!-- /ANCHOR:adr-001-alternatives -->

---

<!-- ANCHOR:adr-001-consequences -->
### Consequences

**What improves**:
- Every false-gone path that could stop a live call is gone, because nothing reads a gone room as an end any more
- The O(tabs) synchronous IPC walk every poll is gone, and the reader never enumerates tabs
- The policy and the collector test file are byte-identical to the pre-lane tree, so the review surface shrinks to the kept paths

**What it costs**:
- A closed call tab whose browser keeps the mic for other tabs no longer stops the recording. Mitigation: the case is named as packet question Q6 and an operator item, and the operator live capture decides whether the mic client release covers the real closed-tab cases or a new signal is needed

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A real closed-tab call keeps recording until the silence net | M | Named open item Q6, operator capture decides, the 600 second silence net still bounds the recording |
| A future session re-adds the room-gone end without the review evidence | M | This ADR, the settled decision in `history-and-open-items.md` and the superseded REQ and AC rows name the evidence bar any re-add must meet |
<!-- /ANCHOR:adr-001-consequences -->

---

<!-- ANCHOR:adr-001-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The r126c P1 found a false gone that stops a live call, and no repair was provable without a live capture |
| 2 | **Beyond Local Maxima?** | PASS | Three alternatives weighed, including two repair paths and a policy veto |
| 3 | **Sufficient?** | PASS | Removal is a revert to the pre-lane state, the smallest change that removes every false-gone path |
| 4 | **Fits Goal?** | PASS | The packet goal is honest end signals, and a corroborating-only room signal cannot produce a false end |
| 5 | **Open Horizons?** | PASS | Q6 keeps the closed-tab case open for the operator capture instead of closing it by assumption |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-001-five-checks -->

---

<!-- ANCHOR:adr-001-impl -->
### Implementation

**What changes**:
- `app/native/sources/native-app/meeting-call-end-policy.swift`: `roomGoneEnd` removed, `decide` restored to the pre-lane function, byte-identical to `1cdab970`
- `app/native/sources/native-app/browser-meeting-activity-collector.swift`: the accessibility tab walk, the all-tab ScriptingBridge enumeration and their probes removed, `openRoomPresence` restored to the pre-lane front-document read
- `app/native/tests/transcriber-tests/browser-meeting-activity-collector-tests.swift`: restored byte-identical to `1cdab970`
- `app/native/tests/transcriber-tests/meeting-call-end-policy-tests.swift`: the room-gone and tab-aware tests removed, the assertion-clear guard kept

**How to roll back**: revert the round-4 removal commit on `w126`. That restores the room-gone end only together with its review-round hardening, and any re-add must meet the evidence bar this ADR names, a live capture that proves the end safe in both failure directions.
<!-- /ANCHOR:adr-001-impl -->
<!-- /ANCHOR:adr-001 -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q6 | Drop the standalone room-gone end and keep the room signal corroborating only | Three review rounds could not prove the end safe against a false gone, and the lane rules forbid the live capture that would settle it | REQ-004, REQ-005, REQ-013, REQ-015, REQ-016, REQ-017, AC-005, AC-006, AC-016, AC-018, AC-019, AC-020 | ADR-001, commit `67ccd06d` |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Q6, 2026-12-21: "Drop tab-gone end". The operator chose to remove the standalone room-gone end entirely, return the room signal to corroborating only, remove the accessibility tab walk, the all-tab ScriptingBridge enumeration, their probes and their tests, restore `openRoomPresence` to pre-lane behavior, and record the closed-tab-while-the-browser-keeps-the-mic case as an open item for the operator live capture in the packet spec, catalog, playbook and summary.
<!-- /ANCHOR:operator-answers-verbatim -->

---
