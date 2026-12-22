---
title: "Feature Specification: Phase 63: transcript-bubbles"
description: "A processing meeting keeps the Notes and Transcript tabs with a calm waiting state, and the finished transcript becomes one message bubble per turn with a clickable speaker chip, in the look of the live transcript."
trigger_phrases:
  - "transcript bubbles"
  - "phase 63 transcript"
  - "speaker chip"
  - "processing transcript tab"
  - "transcript turn splitting"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 63: transcript-bubbles

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the recC lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-14 |
| **Branch** | main, built on branch `transcript-bubbles` in the clone `~/transcriber-recovery/tr`, from `db2ba09`, handed back as `scratch/transcript-bubbles.patch` and landed in the fresh public history `6ebeae95` |
| **Parent Spec** | ../spec.md |
| **Phase** | 63 of 63 |
| **Predecessor** | 062-capture-mode-switch |
| **Successor** | None |
| **Handoff Criteria** | The patch passes `git apply --cached --check` on a temp index of main, the gate passes twice, `fork.sh build` prints its `ok` line and the screenshot set passes `check_set.py` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the meeting page (`meeting-detail-view.swift`, `meeting-detail-chrome.swift`), the transcript views (`live-transcript-view.swift`, `meeting-speaker-assignment-view.swift`, the new `transcript-bubble.swift`, `transcript-turns.swift` and `transcript-pending-view.swift`), their tests, the screenshot harness, `scripts/fork.sh` filters, the catalog, playbook, user guide and the pending app changelog. Other workers hold `theme.swift` (token tiers), the Today band (Command-T) and the recording pipeline (capture mode), so none of those is touched.

**Dependencies**:
- Main of the nested repo at `db2ba09`.
- The live transcript bubble (`LiveTranscriptBubble`) as the visual reference, and upstream v0.8.6's original `TranscriptChatBubble` (`fad49d6`) for what "original Skilled Transcriber" meant.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request (verbatim)

> "Meeting in processing mode needs to have the notes and transcripts tabs too. Transcripts will show a empty state placeholder / loader in that case. As for Transcripts. The ui UX of transcript conversation degraded compared to original Skilled Transcriber. Each person (name), speaker needs but a clickable button or label where you can assign people, seperate from the message. I think the live transcription you see during active meeting is actually better UI of how its like message bubbles. I want that for the finished meeting transcript tab too"

### Problem Statement
A meeting being processed showed only a bare notes editor, with no Notes and Transcript tabs. A finished transcript drew rows beside a monogram, and a transcript whose labels were written names (not the generic `Speaker 1`) parsed as one unnamed block under a "?" monogram with one time, the names inline in the text, so the speakers were neither separate nor assignable.

### Purpose
Give a processing meeting the same tabs with an honest waiting state, and draw the finished transcript as one bubble per turn in the live transcript's look, with the speaker as a separate chip that opens the existing person picker.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ swift build (clean clone at db2ba09)
Build complete! (161.12s)   exit=0
$ screenshot render (db2ba09, base shots)
05-meeting-transcript: monogram rows, speaker label in a header line
10-meeting-processing: the notes editor only, no Notes or Transcript tabs
$ gate (final tree, twice)
Test run with 2278 tests in 208 suites passed.   gate exit=0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Processing meetings: Notes and Transcript tabs over the document, with keys and Command-K actions; Notes keeps the editor; Transcript shows "Transcribing…", an honest status line and a small spinner, and fills in place when processing ends.
- The finished transcript as message bubbles sharing one bubble surface and copy button with the live transcript.
- Turn splitting for display: written names as labels, several `Name: text` turns in one line, never losing or reordering text.
- A speaker chip above each speaker's run: the applied name, the label when unassigned, or "Unknown speaker"; a numbered label opens the person picker.
- Timestamps per turn with click-to-seek, find with tinted words and an outlined current match, the speaker filter, copy and Option-Command-2 kept.
- Tests, screenshots, catalog, playbook, user guide and changelog.

### Out of Scope
- Rewriting stored transcripts: splitting is display-only.
- A processing stage or percent the pipeline does not expose to the page; exposing one would touch the recording pipeline, held by another worker.
- The People page's "Use Who is this on a speaker label" empty-state line (`people-view.swift`), outside the meeting page.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | A processing meeting shows the Notes and Transcript tabs; Transcript shows a waiting state with no fake content and fills in place |
| REQ-002 | The finished transcript draws one bubble per turn in the live transcript's look, through a component both share |
| REQ-003 | Each turn's speaker is a chip apart from the text; a numbered label's chip opens the person picker, and naming it renames every turn of that voice |
| REQ-004 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | Turn splitting has unit tests (no prefix, several prefixes, a colon in speech, names with spaces) and the processing tab state has tests, both in `TEST_FILTERS` |
| REQ-006 | Find, the speaker filter, copy, click-to-seek and Option-Command-2 keep working; a transcript of over 1,000 turns stays in a lazy stack |
| REQ-007 | Screenshots re-rendered from fixtures and `check_set.py` passes; catalog, playbook, user guide and changelog follow |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `05-meeting-transcript`, `10-meeting-processing`, `10b-meeting-processing-transcript` and the `transcript-bubbles` component show bubbles, chips (an unassigned one among them) and the waiting state.
- **SC-002**: `git apply --cached --check` of `scratch/transcript-bubbles.patch` exits 0 on a temp index of main.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A colon in speech read as a speaker | Words move into a chip | A mid-line name opens a turn only when it is a known speaker, repeats, or shares its line with a second opening; tested |
| Risk | Splitting renumbers turns | A citation lands on the wrong bubble | Each turn keeps its source line; citations map line to first turn; tested |
| Risk | A menu label on macOS drops custom chip styling | The chip would not look like a chip | The chip is a plain button that opens the picker popover; Not and Clear name sit above the list |
| Dependency | Patch on main `db2ba09` | Applies only there | `git apply --cached --check` on a temp index of main |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:context -->
## 9. CONTEXT

The four screenshots sit in `context/`, which is local-only: they show a real meeting's
title and transcript and must never be copied into app docs, tests, fixtures, a screenshot
set or the public repository. `context/README.md` describes each one.

| File | What it shows |
|------|---------------|
| `context/CleanShot 2026-12-14 at 11.21.28.png` | A finished meeting with the Notes and Transcript tabs and a markdown summary; the reference for the tabs |
| `context/CleanShot 2026-12-14 at 11.21.42.png` | A Processing meeting with only a bare notes editor and no tabs; the problem |
| `context/CleanShot 2026-12-14 at 11.22.04.png` | The old transcript, one "?" avatar, one timestamp and many turns merged with inline "Name:" prefixes; the problem |
| `context/CleanShot 2026-12-14 at 13.55.02.png` | The new bubble transcript with a speaker suggestion banner; the column stopped at a reading width, corrected before this packet closed |

<!-- /ANCHOR:context -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Still open: where the user's named, inline labels were written is not confirmed because the app's own writers emit only generic labels and the library was not read in this packet. See `implementation-summary.md`. The split is display-only either way and the stored transcript is never edited.
- Closure note (recC lane, 2026-12-18): the code is at HEAD under `app/`, the earlier patch file `scratch/transcript-bubbles.patch` was retired with the patch workflow by `014-fork-model-switch` and the work landed in the fresh public history `6ebeae95`.
<!-- /ANCHOR:questions -->
