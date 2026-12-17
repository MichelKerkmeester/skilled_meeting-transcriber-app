---
title: "Implementation Summary"
description: "A processing meeting keeps the Notes and Transcript tabs with a waiting state, and the finished transcript becomes one message bubble per turn with a clickable speaker chip, handed back as a patch on main db2ba09."
trigger_phrases:
  - "transcript bubbles implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/063-transcript-bubbles"
    last_updated_at: "2026-12-14T12:00:00Z"
    last_updated_by: "claude-opus"
    recent_action: "Built, gated twice, release-built and handed back as a patch"
    next_safe_action: "Coordinator review, a manual native check of the chip popover, then landing"
    blockers: []
    key_files:
      - "muesli-app/native/muesli-native/sources/muesli-native-app/transcript-turns.swift"
      - "muesli-app/native/muesli-native/sources/muesli-native-app/transcript-bubble.swift"
      - "muesli-app/native/muesli-native/sources/muesli-native-app/meeting-detail-view.swift"
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 063-transcript-bubbles |
| **Completed** | 2026-12-14, for the hand-back; review and landing are the coordinator's |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Phase 63: transcript-bubbles

A meeting being processed now shows the Notes and Transcript tabs of a finished one, on the same 28 point inset, with Show notes and Show transcript in Command-K and their Option-Command keys. Notes keeps the editor. Transcript shows the shared empty state: a waveform, "Transcribing…", the line "muesli is writing the transcript from the recording. It appears here when processing finishes." and a small spinner. When processing ends the page switches to the finished document and keeps the chosen tab, so it fills in place.

The finished transcript is one message bubble per turn, in the live transcript's look: your lines on the right in the faint accent tint, everyone else's on the left on the chip fill, 14 point text. Both bubbles draw through one shared surface and one hover copy button (`transcript-bubble.swift`), and the live bubble renders pixel-identical to before. The speaker is a chip above the first bubble of each run (the Badge Tag of the style reference): the applied name, the label itself when unassigned, or "Unknown speaker". A numbered label's chip carries a chevron and opens the existing person picker straight away; once named, "Not <name>" and "Clear name" sit above the list. Each bubble keeps its time beside it, a play link when the recording is saved. Find tints the matched words inside the bubbles and outlines the current match; the speaker filter lists display names.

### Where the inline names came from, and how turns split

The app's own writers (`TranscriptFormatter.merge`, the live checkpoints in `dictation-store.swift`, re-transcription) stamp only generic labels and apply names at display time through `SpeakerNameLayer`. The line parser accepted only those generic labels, so a line labelled with a written name parsed with no speaker. Consecutive unnamed lines then grouped under one "?" monogram with one visible time, the names inline in the text: what the user saw. No app writer puts a name into stored text, so the names reached that meeting another way, such as a Granola import, a hand edit or a model that wrote names in its output. Which one is UNKNOWN: confirming it means reading the meeting, which this task was not allowed to do. Fixing at the source was therefore not possible, and the stored transcript is never edited, so the split is display-only.

`TranscriptTurns.turns` takes the parsed lines, then:
1. On a timestamped line with no generic label, a name before `: ` becomes the speaker. A name is up to four words of at most 32 characters, each capitalized, with particles such as "van" allowed between them.
2. On an untimestamped line, a name counts only when it already speaks elsewhere.
3. Inside a line, a name that opens a sentence (start of text, or after `. ` `? ` `! ` `… `) starts a new turn when it is a known speaker, opens turns more than once in the transcript, or shares its line with a second such opening. A lone "Note: …" stays text.
4. Words before the first opening stay with the line's own speaker. No word is dropped or reordered. Each turn keeps its line's time and the ordinal of the line it came from, so citations still find their passage.

A one-entry memo keeps the split to once per transcript change, and the turns stay in the existing `LazyVStack`.

### Original muesli
Upstream v0.8.6 (`fad49d6`) drew every line as a bubble, yours right with an accent tint, with "speaker time" above the text. The fork had replaced that with monogram rows. This step brings back the bubbles and the right-hand alignment, keeps the fork's per-speaker grouping and moves the speaker out of the text into a clickable chip.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

| Change | Where |
|--------|-------|
| Turn splitter | `transcript-turns.swift` (new) |
| Shared bubble surface and copy button | `transcript-bubble.swift` (new), `live-transcript-view.swift` |
| Tabs policy and waiting state | `transcript-pending-view.swift` (new), `meeting-detail-chrome.swift` |
| Finished bubble, turns, citations, processing branch, find rule | `meeting-detail-view.swift` |
| Speaker chip | `meeting-speaker-assignment-view.swift` |
| Tests and gate filter | `transcript-turns-tests.swift` (new), `meeting-detail-chrome-tests.swift`, `scripts/fork.sh` |
| Render shots | `screenshot-reference-render-tests.swift` |
| Records | catalog (`transcript-view`, `name-a-speaker`, `meeting-detail`, `speaker-labels`, root), playbook (MUE-085, MUE-233 and every step that named the old menu), `USER-GUIDE.md`, `changelog/v0.8.6-fork.1.md`, screenshots |
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Command | Result |
|-------|---------|--------|
| SwiftPM build | `cd muesli-app/native/muesli-native && nice -n 10 swift build` | exit 0, `~/muesli-recovery/tr-work/build2.log` |
| Gate 1 | `gate.sh ~/muesli-recovery/tr ~/muesli-recovery/tr-work/gate1.log ~/Library/Caches/muesli-fork-recovery-tr` | `gate exit=0 seconds=163`, 2278 tests in 208 suites passed |
| Gate 2 | the same into `gate2.log` | `gate exit=0 seconds=44`, 2278 tests in 208 suites passed |
| Screenshot set | `check_set.py muesli-app/assets/screenshots` | 144 pictures, `RESULT: PASS` |
| Patch | `git apply --cached --check` on a temp index of `db2ba09` | exit 0 |
| Release build | `MUESLI_FORK_CACHE=~/Library/Caches/muesli-fork-recovery-tr bash scripts/fork.sh build` | the `ok` line, `~/muesli-recovery/tr-work/release-build.log` |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:decisions -->
## Decisions

- The chip is a plain button that opens the picker, not a menu: a macOS menu label drops custom chip styling, and the picker is the assign flow the user asked for. "Not" and "Clear name" moved above the picker list.
- Only four pictures were copied into the set (`05`, `10`, new `10b`, `transcript-bubbles`). The full render differs from the repo copies in 136 of 143 pictures, including screens this change never touches, so the committed set already lags main's look; copying all of it would fold that drift into this patch. A base render confirmed the live bubble and the notes page unchanged.
- The waiting state names no stage or percent: processing keeps its stage inside the controller, and exposing it would touch the recording pipeline another worker holds. A running re-transcription's own step and percent are shown when present.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:tests -->
## Tests

- `TranscriptTurnsTests` (11 tests): no prefix, no label, several prefixes, every word kept in order, a colon in speech, names with spaces and particles, untimestamped names, a lone mid-line name, label shapes, citation mapping, 1,500 turns.
- `TranscriptProcessingTabsTests` (5 tests): the tabs policy, the waiting state, a running re-transcription's progress, the processing panel actions and find, the speaker chip.
- `MeetingDetailActionPanelTests`: the processing panel expectation now includes Show notes and Show transcript.
<!-- /ANCHOR:tests -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- The source of the written names in the user's meeting is unconfirmed (see above).
- A one-off mid-line name that speaks nowhere else stays inside the text, by design, to keep a colon in speech from becoming a speaker.
- The People page's empty line "Use Who is this on a speaker label in a meeting…" (`people-view.swift`) still names the old menu item; it is outside this step's files.
- On a processing page the tabs sit 10 points lower than on a finished one, because the header differs; the tab and its content fill in place but the row moves once.
- The chip popover, hover and focus were not checked in a running app, only in renders and tests: a manual native check remains.
<!-- /ANCHOR:limitations -->
