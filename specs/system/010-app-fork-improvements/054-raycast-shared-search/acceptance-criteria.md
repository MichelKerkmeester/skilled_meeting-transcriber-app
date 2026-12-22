---
title: "Acceptance Criteria: Phase 54: raycast-shared-search"
description: "The criteria the shared search bar, match counts, excerpts and the fading search panel satisfy before the packet closes, each with evidence observed in the clone on 9d42410."
trigger_phrases:
  - "raycast shared search acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 54: raycast-shared-search

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/054-raycast-shared-search
**Level:** 2
**Status:** Complete
**Date:** 2026-12-13
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a list screen on main other than Dictionary, Models and Shortcuts, When its search line draws, Then it is `TranscriberSearchBar` with caret-only focus and the Escape rule | `~/transcriber-recovery/054/transcriber-app/native/sources/native-app/search-bar.swift:146`; call sites in meetings-view, meetings-column, timeline-view, dictations-view, people-view, settings-section-list and the Chat index field; `~/transcriber-recovery/054/transcriber-app/native/tests/transcriber-tests/search-bar-tests.swift:27` | Met | - |
| AC-002 | REQ-002 | Given a search, When results and list rows show, Then each shows its match count from one read per search, and Sort by matches reorders them | `~/transcriber-recovery/054/transcriber-app/native/sources/transcriber-core/global-search-index.swift:319`; tests at `~/transcriber-recovery/054/transcriber-app/native/tests/transcriber-tests/search-bar-tests.swift:34` and `~/transcriber-recovery/054/transcriber-app/native/tests/transcriber-tests/global-search-match-text-tests.swift:15`, with sort, people and store counts at lines 75, 100 and 130 of the first; renders `~/transcriber-recovery/054-work/sbs/global-search-counts.png` and `global-search-sort-matches.png` viewed | Met | - |
| AC-003 | REQ-003 | Given the global search panel, When it opens or closes, Then it fades by opacity only in 140 ms, at once with Reduce Motion, and its field shows only a caret | `~/transcriber-recovery/054/transcriber-app/native/sources/native-app/global-search-layout.swift:313` and `~/transcriber-recovery/054/transcriber-app/native/tests/transcriber-tests/search-bar-tests.swift:113` | Met | - |
| AC-004 | REQ-004 | Given the final tree, When the gate runs twice and the build runs, Then both pass | GATE_ROW | Met | - |
| AC-005 | REQ-005 | Given a match, When the excerpt is chosen, Then it is one sentence with the match marked and never an attendee or email line | `~/transcriber-recovery/054/transcriber-app/native/tests/transcriber-tests/global-search-match-text-tests.swift:32`, with the transcript, attendee and long-sentence cases at lines 43, 55 and 74 | Met | - |
| AC-006 | REQ-006 | Given the tests, When they run, Then counting, excerpt choice, sort and the transition settings are covered and counting cost is measured | Both suites in `~/transcriber-recovery/054/scripts/fork.sh:321`; `~/transcriber-recovery/054-work/bench.log:306`: 202 meetings of 54,000 characters, a 100-result page counted in 0.46 s of a 0.63 s search, on the search worker after the debounce | Met | - |
| AC-007 | REQ-007 | Given the renders, When they sit beside the mockup, Then the panel states and two list screens are shown | Seven images in `~/transcriber-recovery/054-work/sbs/`, all viewed; `~/transcriber-recovery/054-work/render-final3.log` wrote 123 pictures, all equal to the repo copies; `~/transcriber-recovery/054-work/checkset.txt:4` reads `RESULT: PASS` | Met | - |
| AC-008 | REQ-008 | Given the records, When the checkers run, Then catalog, playbook, user guide, READMEs and changelog follow and the checkers hold the baseline | `~/transcriber-recovery/054-work/checkers-final.txt:1` to line 4: anchors 7, playbook 0, convention 21 and 0, as at `9d42410`; changelog bullets in `transcriber-app/changelog/v0.8.6-fork.1.md` | Met | - |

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

Every criterion is met with cited evidence from the clone and its work folder. Nothing was waived. The loop's design reviewer still checks the images, and the orchestrator lands the patch.
<!-- /ANCHOR:closure -->
