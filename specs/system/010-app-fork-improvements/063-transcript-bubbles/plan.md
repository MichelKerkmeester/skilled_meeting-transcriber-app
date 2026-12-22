---
title: "Implementation Plan: Phase 63: transcript-bubbles"
description: "How the processing tabs and the bubble transcript are built: a display-only turn splitter, one bubble surface shared with the live transcript, a speaker chip over the existing picker, then tests, renders, records and the patch."
trigger_phrases:
  - "transcript bubbles plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 63: transcript-bubbles

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS, Swift Testing |
| **Clone** | `~/transcriber-recovery/tr`, branch `transcript-bubbles`, from main `db2ba09` |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-tr` |
| **Work folder** | `~/transcriber-recovery/tr-work`: build, unit, gate, render and release build logs, the render script |
| **Testing** | `nice -n 10 swift build`, the gate twice (`059-ui-ux-improvement-loop/scripts/gate.sh`), `fork.sh build`, the fixture render and `check_set.py` |

### Overview
The live transcript's bubble becomes a shared surface (fill, hairline, corner, hover copy button). The finished transcript reads its turns through a new display-only splitter and draws each turn on that surface, with the speaker as a chip above the run. A processing meeting reuses the finished page's tabs over the editor and a waiting state.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Baseline build of the clean clone passes (`tr-work/build0.log`)
- [x] Upstream's original transcript look read from `fad49d6`

### Definition of Done
- [ ] The gate passes twice from the final tree, timing flakes rerun alone
- [ ] `fork.sh build` prints `ok`
- [ ] Renders reviewed and `check_set.py` passes
- [ ] `scratch/transcript-bubbles.patch` applies on a temp index of main
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `transcript-turns.swift` (new): `TranscriptTurns.turns` reads written names as speakers and splits a line of several turns, keeping each turn's source line; a one-entry memo keeps a view initializer from splitting on every render.
- `transcript-bubble.swift` (new): `TranscriptBubbleStyle`, `transcriptBubbleSurface` and `TranscriptBubbleCopyButton`, used by both bubbles.
- `transcript-pending-view.swift` (new): `MeetingDocumentTabsPolicy`, `TranscriptPaneState` and `TranscriptPendingView`.
- `live-transcript-view.swift`: `LiveTranscriptBubble` draws through the shared surface and copy button, unchanged in look.
- `meeting-detail-view.swift`: `TranscriptChatBubble` rebuilt as a bubble with chip, time link and find tint; `MeetingTranscriptView` reads turns and maps citations through source lines; the processing branch adds the tabs; `TranscriptFind.offersFind` skips processing.
- `meeting-speaker-assignment-view.swift`: `MeetingSpeakerChip` and `MeetingSpeakerChipLabel` replace the text-only label menu.
- `meeting-detail-chrome.swift`: `showsDocumentTabs` puts Show notes and Show transcript in the processing panel.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Setup and reading
Clone, warm build and test cache, read the transcript view, the formatter, the name layer and the upstream bubble.

### Phase 2: Build
Splitter, shared bubble, chip, processing tabs, tests, renders, records.

### Phase 3: Verify and hand back
Build, gate twice, release build last, commit, patch with `git apply --cached --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `TranscriptTurnsTests` (new): no prefix, no label, several prefixes, word order kept, a colon in speech, names with spaces and particles, untimestamped names, a lone mid-line name, label shapes, citation mapping and a 1,500-turn transcript.
- `TranscriptProcessingTabsTests` (new): the tabs policy, the waiting state with and without a running re-transcription, the processing panel actions and find, the chip title and assignability.
- `MeetingDetailActionPanelTests`: the processing panel now lists Show notes and Show transcript.
- Both new suites added to `TEST_FILTERS` in `scripts/fork.sh`.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- Main at `db2ba09`. No worker agents were used.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/transcript-bubbles.patch` restores main. No stored format, schema or config key changes.
<!-- /ANCHOR:rollback -->
