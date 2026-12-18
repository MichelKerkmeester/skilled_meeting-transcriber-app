---
title: "Acceptance Criteria: Phase 63: transcript-bubbles"
description: "The criteria the transcript bubbles step satisfies before it closes, each with evidence observed in the clone on main db2ba09."
trigger_phrases:
  - "transcript bubbles acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 63: transcript-bubbles

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/063-transcript-bubbles
**Level:** 2
**Status:** Closed on 2026-12-18 in the recC lane, manual check in the running app deferred to the operator
**Date:** 2026-12-18
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a processing meeting, When it opens, Then the Notes and Transcript tabs show and Transcript waits with no fake content | Renders `10-meeting-processing` and `10b-meeting-processing-transcript`, viewed; `TranscriptProcessingTabsTests` pass in both gates | Met | - |
| AC-002 | REQ-002 | Given a finished transcript, When it shows, Then each turn is a bubble in the live look through a shared component | `05-meeting-transcript` and `transcript-bubbles` viewed; `LiveTranscriptBubble` and `TranscriptChatBubble` both draw through `transcriptBubbleSurface`; the live bubble render is pixel-identical to the base render | Met | - |
| AC-003 | REQ-003 | Given a turn, When it starts a speaker's run, Then a chip apart from the text names the speaker and a numbered label opens the picker | `transcript-bubbles` shows `Speaker 1` with a chevron, two written names and `Unknown speaker`; the chip test passes; names are applied per label, so every turn of that voice follows | Met | - |
| AC-004 | REQ-004 | Given the final tree, When the gate and build run, Then both pass | `tr-work/gate1.log` and `gate2.log`: `gate exit=0`, `Test run with 2278 tests in 208 suites passed`; `tr-work/release-build.log`: the `ok` line | Met | - |
| AC-005 | REQ-005 | Given the splitter and the processing state, When the tests run, Then they cover the named cases and sit in `TEST_FILTERS` | `TranscriptTurnsTests` (11) and `TranscriptProcessingTabsTests` (5) in `transcript-turns-tests.swift`, both listed in `scripts/fork.sh`, both pass in both gates | Met | - |
| AC-006 | REQ-006 | Given find, filter, copy, seek and the tab key, When used, Then they still work, and long transcripts stay lazy | `TranscriptFindTests`, `TranscriptPlayFromLineTests`, `MeetingDetailActionPanelTests` pass; the turns sit in the existing `LazyVStack`; a 1,500-turn split test passes | Met | - |
| AC-007 | REQ-007 | Given the change, When the set is redrawn and checked, Then it passes and the records follow | `tr-work/check_set.log`: 144 pictures, `RESULT: PASS`; catalog, playbook, user guide and changelog edited in the commit | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Closed on 2026-12-18 in the recC lane. Every criterion AC-001 to AC-007 is Met with the evidence recorded above. The code is at HEAD under `app/`: the tabs policy and waiting state sit at `app/muesli-native/sources/muesli-native-app/transcript-pending-view.swift:18,28-35`, the shared bubble surface and copy button at `app/muesli-native/sources/muesli-native-app/transcript-bubble.swift:38,60`, used by `LiveTranscriptBubble` at `live-transcript-view.swift:85` and `TranscriptChatBubble` at `meeting-detail-view.swift:3542,3737,3788`, the display-only splitter at `transcript-turns.swift:31,70,91`, the speaker chip at `meeting-speaker-assignment-view.swift:743,752,857`, find at `meeting-detail-view.swift:3292,3300`, the turns in the `LazyVStack` at `:3523`. `TranscriptTurnsTests` (11 tests) and `TranscriptProcessingTabsTests` (5 tests) at `app/muesli-native/tests/muesli-tests/transcript-turns-tests.swift` hold 16 `@Test` cases and both suites are listed at `scripts/fork.sh:280-281`, with `TranscriptFindTests`, `TranscriptPlayFromLineTests` and `MeetingDetailActionPanelTests` at `:282,284,299`. The four pictures `05-meeting-transcript.png`, `10-meeting-processing.png`, `10b-meeting-processing-transcript.png` and `transcript-bubbles.png` exist under `app/assets/screenshots/screens/dark/`, with the component render at `app/assets/screenshots/components/dark/transcript-bubbles.png`, indexed at `app/assets/screenshots/screens/index.md:89,98,99` and `app/assets/screenshots/components/index.md:47`, the catalog, playbook, user guide and changelog follow the change. The patch file `scratch/transcript-bubbles.patch` was retired with the patch workflow by `014-fork-model-switch` and the work landed in the fresh public history `6ebeae95`. Operator items remain unticked and are listed in `implementation-summary.md`: the manual native check of the chip popover, hover and focus in the installed app, a fresh build and both gate runs at current HEAD, landing per goal D7 and the missing closing alignment record. No build or gate was re-run in this docs-only lane.
<!-- /ANCHOR:closure -->
