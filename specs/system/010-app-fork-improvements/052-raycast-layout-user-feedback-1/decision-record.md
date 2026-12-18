---
title: "Decision Record: Phase 52: raycast-layout-user-feedback-1"
description: "The operator decision of 2026-12-18 that closes this packet as superseded, with the packet decisions that record the two elements later packets deliberately undid."
trigger_phrases:
  - "raycast layout user feedback decisions"
  - "phase 52 closure"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/052-raycast-layout-user-feedback-1"
    last_updated_at: "2026-12-18T21:00:00Z"
    last_updated_by: "recd-lane"
    recent_action: "Recorded the closure decision and the two supersession ADRs"
    next_safe_action: "None in this packet"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "recD-lane-2026-12-18"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Closure decided 2026-12-18: close as superseded, restore nothing"
---
# Decision Record: Phase 52: raycast-layout-user-feedback-1

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Close the packet as superseded on 2026-12-18. The People hero blocks stay removed and the player stays Mist. Restore nothing. | Packet 089 removed the heroes on purpose and a later pass reversed the player color on purpose. Restoring either would revert settled work that later packets made their own acceptance test. | The In Progress status and the open hand-back of the patch and the design review | spec.md Status and Closure rows, implementation-summary.md closure section |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:packet-decisions -->
## Packet Decisions

| ID | Decision | Why |
|----|----------|-----|
| ADR-001 | The People hero blocks of T014 and AC-001 are superseded. 089-people-inline-fields rebuilt People as an editable table and removed the heroes on purpose. Evidence at HEAD: `specs/system/010-app-fork-improvements/089-people-inline-fields/spec.md:61` makes the absence of the hero block and the detail pane its acceptance test and `:97` records the hero as gone, and a grep for PeopleSectionHero, mostHeard and ACTION NEEDED under `app/muesli-native/sources/` prints nothing. The unnamed-first order survives inside the new design at `app/muesli-native/sources/muesli-native-app/people-list-layout.swift:84-88`, the Name voice action at `:142` and the amber needs-action mark at `app/muesli-native/sources/muesli-native-app/people-view.swift:305-308`. | The later packet replaced the area on purpose and made the removal its own acceptance test, so the hero work is superseded, not open. |
| ADR-002 | The Info Blue player color of T013 and AC-001 is superseded. A later pass moved the played bars, the playhead and the play button from Info Blue to Mist. Evidence at HEAD: the comment and the value at `app/muesli-native/sources/muesli-native-app/meeting-recording-player-view.swift:551-555` (`playedInkHex = MuesliTheme.defaultAccentHex`, the comment says the player carries no hue), the test at `app/muesli-native/tests/muesli-tests/meeting-playback-model-tests.swift:79-80` asserts the played ink equals the default accent and is not the Info Blue hex, and the color ledger records the role at `app/design-system/styles/mapping.md:142,193` with the changelog line at `app/changelog/v0.1.0.0.md:193`. The player structure of T013 survives at `app/muesli-native/sources/muesli-native-app/meeting-recording-player-view.swift:546-583`. | The color choice was reversed on purpose and a test now asserts the opposite of the original choice, so restoring Info Blue would break a settled test and the ledger. |
| ADR-003 | The packet closes as superseded on 2026-12-18. The three changes that survive at HEAD stay as they are: the pane markdown notes at `app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift:669` with the compact renderer option at `app/muesli-native/sources/muesli-native-app/meeting-notes-view.swift:21`, the meetings column at `app/muesli-native/sources/muesli-native-app/meetings-column.swift:18,25,30`, and the player structure named in ADR-002. The acceptance rows stay Met as verified on 2026-12-12 and the closure statement records what later packets changed. | The packet's remaining work is real and landed. Only the two elements named in ADR-001 and ADR-002 were deliberately undone, and both undos are owned by later packets. |
<!-- /ANCHOR:packet-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: The Closure Dispatch

The closure decision reached this lane as the recD dispatch of 2026-12-18, quoted here as received:

```text
052: close as superseded. Packet 089 removed the People hero blocks on
purpose, and a later pass changed the player from Info Blue to Mist.
Record both with path:line evidence and restore nothing.
```

<!-- /ANCHOR:operator-answers-verbatim -->
