---
title: "Decision Record: Phase 55: raycast-dictionary-list"
description: "Records the supersession of this packet by 088-dictionary-inline-fields, which rebuilt the Dictionary page as an editable table on purpose."
trigger_phrases:
  - "055-raycast-dictionary-list operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/055-raycast-dictionary-list"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "recb-lane"
    recent_action: "Recorded the supersession by 088-dictionary-inline-fields"
    next_safe_action: "The operator may reverse ADR-001"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "recb-lane-055"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
# Decision Record: Phase 55: raycast-dictionary-list

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:adr-001 -->
## ADR-001: This packet closes as superseded by 088-dictionary-inline-fields

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, the operator may reverse it |
| **Date** | 2026-12-18 |
| **Deciders** | The recB lane session, closing the packet records and recording the replacement made by the later packet |

---

### Context

All six criteria of this packet were Met in the clone on 2026-12-12, rebased after review onto d81a564 (one full gate run clean at 2107 tests in 194 suites, the other failing only in timing suites that pass on rerun, and the build printing its `ok` line), and the work landed. 088-dictionary-inline-fields later rebuilt the same page as an editable table on the operator's request that fields be visible by default. At HEAD `DictionaryEditRow` has zero hits in sources and tests, the four-case `DictionarySort` became `DictionarySortKey` plus a key-and-direction sort, and the catalog describes an editable table. 088 names the shipped page as the Raycast list this packet built and defines its own done test as this packet's pieces being gone, so the supersession is deliberate on both sides.

### Decision

**We chose**: close this packet as superseded, keeping every criterion row Met with its observed evidence, and record the later packet and the code that replaced the area here instead of marking the rows Superseded.

**Why not mark the rows Superseded**: the rows record what was observed in the clone on 2026-12-12. Marking them Superseded would erase the evidence that the work was built, gated and reviewed, which 088 built on and named as its starting point.

**What survives**: the capabilities this packet introduced stay reachable in 088's evolved form, which 088 required to keep working (its REQ-007): the Command-K panel, the bulk bar, suggestions, import and export with Shift-Command-I and Command-E, the shortcut set with Shift-Command-M and Command-A, the threshold presets, the filter chip, the counting search placeholder and the menu collision test.

### Consequences

**What improves**:
- The records name the later packet and the code that replaced this packet's Dictionary list

**What it costs**:
- The patch artifact `scratch/055.patch` is gitignored and absent, so the hand-back check cannot re-run. The code is verified at HEAD instead

**Risks**: none known.

### Implementation

**What changes**: spec.md Status, the acceptance-criteria.md metadata and closure statement, implementation-summary.md, and this record.

**How to roll back**: set the Status rows back and remove this record.

**Operator items never ticked**: this packet's review.md manual checks (hover, Tab order, live focus ring) are moot for the replaced design. The live manual and VoiceOver checks belong to 088-dictionary-inline-fields, whose done-check.sh has five manual rows awaiting the operator.
<!-- /ANCHOR:adr-001 -->
