---
title: "Implementation Summary"
description: "The microphone route drops sentences that repeat call audio through a default-on trigram filter with a threshold menu, every transcript line is capped at 600 characters and 90 seconds, the echo reference is anchored to host time and the delay estimate applies to the active processor, and a guarded transcript repair is offered in the app and transcriber-cli. The landing is one commit, the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator, the hidden install and manual checks are deferred to the operator and the voice-processing listening verdict stays open."
trigger_phrases:
  - "mic bleed transcript implementation summary"
  - "phase 66 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/066-mic-bleed-transcript"
    last_updated_at: "2026-12-17T03:40:00Z"
    last_updated_by: "worker"
    recent_action: "Closed the 066 mic-bleed-transcript packet records from the landing evidence"
    next_safe_action: "The operator decides the deferred hidden install and runs the manual checks in scratch/manual.md"
    blockers:
      - "Hidden install deferred to the operator (2026-12-17 overnight directive)"
      - "Manual checks in the installed app deferred to the operator"
      - "Voice-processing listening verdict open in references/history-and-open-items.md item 20"
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/manual.md"
      - "scripts/done-check.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q066-closing-records-2026-12-17"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions:
      - "Q1 headphones first: default taken under the overnight directive, 2026-12-17, headphones as immediate mitigation with the code fixes for new meetings and the back catalogue"
      - "Q2 default-on filter: default taken under the overnight directive, 2026-12-17, on by default with threshold 0.6, word floor 4 and per-meeting counts"
      - "Q3 text filtering principle: default taken under the overnight directive, 2026-12-17, accepted with the word floor, time window and ratio as guard rails and recorded in the skill history"
      - "Q4 repair default: default taken under the overnight directive, 2026-12-17, filter mode is the default in the app and transcriber-cli, recording mode stays available for a saved two-channel capture"
      - "Q5 repaired transcript location: default taken under the overnight directive, 2026-12-17, overwrite raw_transcript after a timestamped sidecar backup with no schema change"
      - "Q6 In person diarization: default taken under the overnight directive, 2026-12-17, In person defaults mic diarization on for that meeting only while the stored global setting stays unchanged"
      - "Q7 which echo processor ran: default taken under the overnight directive, 2026-12-17, no stored snapshot read by a session, the diagnostics carry the fields and the operator reads a new fixture recording in scratch/manual.md"
      - "Q8 summary impact: default taken under the overnight directive, 2026-12-17, leave the summary alone and say so"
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
| **Spec Folder** | 066-mic-bleed-transcript |
| **Completed** | 2026-12-17 |
| **Level** | 2 |
| **Status** | Closed, hidden install and manual checks deferred to the operator, voice-processing listening verdict open as item 20 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

A microphone sentence that repeats call audio no longer prints again under **You**. `MicrophoneBleedFilter` is a pure module that splits a microphone turn into sentences when a system segment overlaps it, builds word trigrams inside one system segment only, and drops a sentence with at least 4 words and at least 2 shared trigrams when the shared share of its trigrams is at or above the overlap threshold. The default is on, with threshold 0.6, 0.75 second padding on both sides and a 4-word floor. A short backchannel, an unrelated local interruption, a far-away match and a mixed turn's local half all survive. The normaliser `MicrophoneBleedFilter.normalizedText` is now the single normaliser the reconciler uses as well. The reconciler logs `[meeting] bleed filter dropped N mic sentences (M words)` when it drops a sentence and carries the sentence, word and character counts in the meeting diagnostics payload with no schema change.

Every transcript line is capped at 600 characters and 90 seconds. `TranscriptFormatter.consolidate` flushes a line before it would pass either cap and splits a single oversized segment with the shared `SentenceTimeline.split`, on sentence boundaries when there is one and on word chunks otherwise, with monotonic interpolated starts. Joining the split lines equals the input text. The cap is speaker agnostic, so a long system line is capped too. `MicTurnNormalizer` now calls the same `SentenceTimeline.split` instead of its private splitter, with unchanged behavior.

The echo reference is anchored to host time. `MeetingSession` passes `audio.startFrame` with each microphone block and `screenStart` with each system block into `MeetingNeuralAec.processStreamingMic` and `feedSystemSamples`, and neither timeline starts at zero at its own first callback. The `localvqe` zero-delay special case in `referenceDelaySamples` is gone, so the delay estimate applies to the active processor for LocalVQE and DTLN alike, with the DTLN delay unchanged. `StreamingMicRecorder` gains an optional `usesVoiceProcessing` flag, off by default and covered by no setting. When it is on, `startEngineWithTapLocked` calls `setVoiceProcessingEnabled(true)` before the input format is read and before the tap is installed. Only the Automatic input path reads `TRANSCRIBER_VOICE_PROCESSING=1` for a measurement run. A chosen input device runs `AudioQueueInputRecorder`, which has no voice-processing unit.

The meeting page's Command-K panel gains **Repair transcript**, enabled for a completed meeting with a stored transcript when the app is not busy and taking no command key. It shows progress through `appState.meetingRetranscriptions` and ends on `Repair transcript: kept N of M mic lines, dropped N lines`. The action calls `MeetingTranscriptRepair`, which never changes the summary or the recording. `transcriber-cli meetings repair-transcript <id> (--dry-run | --apply)` offers `--mode filter|recording`, `--threshold 0.4-0.9` and `--force`. Filter mode reuses the live filter on the stored transcript. Recording mode re-transcribes a saved two-channel recording. The command refuses a missing recording, a file with fewer than two channels, a drop above 60 percent of microphone words without `--force`, and a transcript that changed since it was read, each with a fix sentence and nothing written. An apply writes one timestamped sidecar backup named `transcript-backup-ID-before-bleed-<date>.txt` in the support folder and one compare-and-swap write to `raw_transcript` through `DictationStore.updateRawTranscript(id:text:expected:)`, with `GlobalSearchIndex.stepSourceWrite` around the write. A failed compare-and-swap removes the backup and refuses as stale.

Two settings rows land in Settings > Meetings > Recording: the toggle **Filter speaker bleed from mic lines** (`microphone_bleed_filter`) and the menu **Mic bleed overlap threshold** (`microphone_bleed_filter_threshold`, 0.4 to 0.9). Both are declared once in `settings-definitions.swift`, stored in `AppConfig` as `microphone_bleed_filter_enabled` and `microphone_bleed_filter_threshold`, read back through `AppConfig`, clamped to 0.4 to 0.9 on decode, and the live session, the saved stereo full pass and the repair service read them from the stored config. An In person capture resolves `MeetingMicDiarizationResolution` with microphone diarization on for that meeting only while the stored global toggle stays as the operator set it, and the diagnostics record `micDiarizationDefaultApplied` when that per-meeting default applied.

### The landed commit

| Commit | Subject | Change |
|--------|---------|--------|
| `573d5d87` | `feat(app): filter microphone bleed and repair stored transcripts` | Bleed filter, shared sentence timeline and 600/90 line cap, host-time anchored echo reference and active-processor delay, default-off voice-processing flag, settings and In person mic diarization default, `MeetingTranscriptRepair` and `transcriber-cli meetings repair-transcript`, Repair transcript Command-K item, `DictationStore.updateRawTranscript`, tests, fixtures, catalog, playbook, changelog, fork marker and feature row, config snapshot, `ARCHITECTURE.md` and skill references. Carried onto the flattened and rebranded tree after the public docs, references move and renumber |

### Decisions recorded

| Decision | Recorded answer |
|----------|-----------------|
| Q1 headphones first | Headphones are the immediate mitigation for calls, with the code fixes aimed at new meetings and the back catalogue. Default taken under the overnight directive, 2026-12-17 |
| Q2 default-on filter | On by default, threshold 0.6, word floor 4, 0.75 second padding and a per-meeting count in the log and diagnostics. Default taken under the overnight directive, 2026-12-17 |
| Q3 text filtering principle | The first text-based filter on the microphone route is accepted with the word floor, the time window and the ratio as guard rails. The principle change and the tests that stay green by construction are recorded in the skill history. Default taken under the overnight directive, 2026-12-17 |
| Q4 repair default | Filter mode is the default in the app's Repair transcript item and in `transcriber-cli`. Recording mode stays available for a saved two-channel capture. Default taken under the overnight directive, 2026-12-17 |
| Q5 repaired transcript location | Overwrite `raw_transcript` after a timestamped sidecar backup, with no schema change and no versioned field. Default taken under the overnight directive, 2026-12-17 |
| Q6 In person diarization | In person defaults microphone diarization on for that meeting only and the stored global setting stays as the operator set it. Default taken under the overnight directive, 2026-12-17 |
| Q7 which echo processor ran | No stored meeting snapshot was read by a session. The code anchors both streams to host time and applies the delay estimate to the active processor, and the diagnostics carry `aec.processor`, the reference frame counters, the delay observations and the filter counts. The operator reads a new fixture recording in `scratch/manual.md`. Default taken under the overnight directive, 2026-12-17 |
| Q8 summary impact | Leave the summary alone and say so. The repair never changes the summary, and the docs tell the operator to ask separately if a re-summary is wanted. Default taken under the overnight directive, 2026-12-17 |

### Review and landing

The work landed as one commit, `573d5d87`, on `main` in this clone with the packet Spec trailer. No push was performed by this records worker. The commit was carried onto the flattened and rebranded tree after the public docs, references move and renumber.

The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit in the live tree, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards. Baseline before this batch: Batch D's landed gates, Test run with 2329 tests in 218 suites passed.

The hidden install is **deferred to the operator** after the no-recording check, default taken under the overnight directive, 2026-12-17. `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID `com.skilled.transcriber`, and `~/bin/menubar-watchdog` matches `Skilled Transcriber.app` for its recording guard. The operator decides at 06:00. Manual checks in the running app are the operator's and listed in the gitignored `scratch/manual.md`. The voice-processing listening verdict stays open as item 20 in `references/history-and-open-items.md`, with `usesVoiceProcessing` off and no setting exposing it. No real meeting was read, repaired or re-transcribed by a session.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

| Stage | What happened |
|-------|---------------|
| Filter and line cap | Commit `573d5d87` adds `microphone-bleed-filter.swift` and `sentence-timeline.swift`, moves the reconciler normaliser into the filter, wires the filter into `TranscriptReconciler.reconcile` with the counts on `ReconciledTranscriptInputs`, and caps `TranscriptFormatter` lines at 600 characters and 90 seconds |
| Echo reference and voice experiment | Commit `573d5d87` passes host-time frame starts from `meeting-session.swift` into `MeetingNeuralAec`, applies the delay estimate to the active processor, and adds the default-off `usesVoiceProcessing` flag to `StreamingMicRecorder` with `setVoiceProcessingEnabled(true)` before the tap install |
| Settings, In person and repair | Commit `573d5d87` adds the two settings definitions and `AppConfig` keys, resolves In person mic diarization per meeting, adds `meeting-transcript-repair.swift`, `DictationStore.updateRawTranscript`, `transcriber-cli meetings repair-transcript`, the Repair transcript Command-K item and the controller progress and result summary |
| Records | Commit `573d5d87` updates the catalog entries and index, the feature catalog repair row, the playbook scenarios MUE-271 and MUE-272 and IMP-006, the changelog, `markers.json`, `features.tsv`, `assets/config-snapshot/meeting-recording.json`, `ARCHITECTURE.md` and the skill references. This closing records commit appends the 2026-12-17 landing row and adds the parent phase row |
| Verification | The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, which copies the three logs into `scratch/` and adds their counts in an evidence commit afterwards. This records worker ran no `status.sh`, `transcriber-cli`, app, build, test or `fork.sh` |
| Landing | One commit lands on `main` in this clone with the packet Spec trailer. No push was performed by this records worker |
| Deferred install and manual checks | Hidden install deferred to the operator with the two-copy and bundle ID reason. Manual app checks and the voice-processing listening measurement are deferred to the operator in `scratch/manual.md` |
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Landing commit | `573d5d87` `feat(app): filter microphone bleed and repair stored transcripts`, 148 files changed, 3106 insertions and 300 deletions. Carried onto the flattened and rebranded tree. Carries the packet Spec trailer. No push by this records worker |
| Bleed filter | Commit `573d5d87`: `microphone-bleed-filter.swift` holds `BleedFilterConfiguration`, `BleedFilterResult`, `MicrophoneBleedFilter`, `preserveAll`, `minimumSentenceWords`, `0.75`, `0.6`, `droppedSentences` and `droppedWords`. `transcript-reconciler.swift` calls `MicrophoneBleedFilter.filter` and logs the drop line. `microphone-bleed-filter-tests.swift` covers the measured fixture, no shared trigram, two-word backchannel, mixed sentence, far-away window, 0.59 and 0.61 boundary, punctuation and Devanagari normalisation, no overlap and `preserveAll`. `microphone-bleed-filter-fixtures.swift` holds `BleedFilterFixtures.measuredShape` with invented vocabulary. `TranscriptReconcilerTests` keeps the four original cases and adds three duplicate cases. Both gate runs at the landed commit are run by the orchestrator |
| Line cap | Commit `573d5d87`: `transcript-formatter.swift` sets `maxLineCharacters = 600` and `maxLineSeconds = 90` and splits with `SentenceTimeline.split` from `sentence-timeline.swift`. `TranscriptFormatterTests` adds five cap cases covering a 40-segment chained run, a single 1,200 character segment split on sentence boundaries, join equality, monotonic starts and a capped system line. `MicTurnNormalizer` shares the same splitter. Both gate runs at the landed commit are run by the orchestrator |
| Echo reference and delay | Commit `573d5d87`: `meeting-neural-aec.swift` takes `startFrame` in `feedSystemSamples` and `processStreamingMic`, `referenceDelaySamples` returns the estimate for the active processor with the local VQE zero special case removed, and `meeting-session.swift` passes `audio.startFrame` and `screenStart`. `MeetingNeuralAecTests` adds a 400 ms late tap case, a 400 ms late mic case, a LocalVQE delay case and a DTLN unchanged case, and updates the timestamp-aligned case to the anchored expectation. Both gate runs at the landed commit are run by the orchestrator |
| Settings and In person | Commit `573d5d87`: the two definitions in `settings-definitions.swift`, the `AppConfig` keys and clamped decode in `models.swift`, the two settings rows in `settings-view.swift`, `ComputerUseSettingsTests` reading the switch and threshold 0.8 back through `AppConfig` and `MeetingSession.microphoneBleedConfiguration`, and `MeetingCaptureModeTests` case `inPersonDefaultsMicDiarizationOn`. Both gate runs at the landed commit are run by the orchestrator |
| Repair service and CLI | Commit `573d5d87`: `meeting-transcript-repair.swift` with filter and recording modes, the 60 percent guard, `--force`, sidecar backup, compare-and-swap and stale refusal. `dictation-store.swift` adds `updateRawTranscript(id:text:expected:)` with `GlobalSearchIndex.stepSourceWrite`. `cli.swift` adds `meetings repair-transcript` with `--dry-run`, `--apply`, `--mode`, `--threshold` and `--force` plus the spec row and examples. `MeetingTranscriptRepairTests` adds nine cases and `TranscriberCLITests` adds the spec and JSON envelope cases. Both gate runs at the landed commit are run by the orchestrator |
| Catalog, playbook and references | Commit `573d5d87`: catalog entries `microphone-bleed-filter.md` and `bleed-filter.md`, updated `echo-cancellation.md` with the dated voice-processing note, `diarize-microphone.md`, `speaker-labels.md`, `forced-chunk-rotation.md` and the feature catalog index and fork list. Playbook MUE-271 and MUE-272 plus the root index and IMP-006. Changelog `app/changelog/v0.1.1.0.md` gains the Microphone Bleed and Transcript Repair section, `markers.json` gains `mic-bleed-transcript`, `features.tsv` gains its row, `assets/config-snapshot/meeting-recording.json` records the two defaults, `ARCHITECTURE.md` shows the filter and cap in the pipeline, and `references/improving-meetings.md`, `references/cli-capabilities.md`, `references/user-guide.md` and `references/history-and-open-items.md` follow. The catalog anchor checker and the playbook checker hold their baselines at the landed tree per the orchestrator's packet checks |
| Build, screenshot render and both gate runs at the landed commit | In the batch C records commit `f072aeeb` on 2026-12-17, pushed to `main`: `scripts/fork.sh build` printed its `ok` line (signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata) with `build exit=0`, and gate 1 and gate 2 each printed `Test run with 2713 tests in 246 suites passed` with `gate exit=0`. The baseline before the batch was Batch D's 2329 tests in 218 suites. `build.log`, `gate1.log` and `gate2.log` are in `scratch/`. The reference screenshots at the landed commit come from `05e8b8fd`, re-rendered for batch C with `28-settings-meetings-full.png` re-taken and the set check passing |
| Strict validation and packet checks | Run by the orchestrator on the closing records commit. This records worker ran no `status.sh`, `transcriber-cli`, app, build, test or `fork.sh` |
| Hidden install | Deferred to the operator after the no-recording check, default taken under the overnight directive, 2026-12-17. `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID `com.skilled.transcriber`, and the operator decides at 06:00 |
| Manual checks | Deferred to the operator. The fixture-only checklist is `scratch/manual.md`, gitignored and not committed. Every row stays unticked |
| Voice-processing verdict | Deferred to the operator. `echo-cancellation.md` records as of 2026-12-16 that no listening verdict exists, `usesVoiceProcessing` stays off by default and no setting exposes it, and `references/history-and-open-items.md` item 20 keeps the measurement open |
| Done-check landing count fix | The done-check single-landing leg now counts only commits whose Spec trailer names this packet alone, because the ten-packet batch C integration and records commits carry several packet trailers and the packet still landed in exactly one own commit |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Hidden install deferred to the operator after the no-recording check.** `fork.sh install` targets `/Applications/Skilled Transcriber.app` and leaves the old `/Applications/Skilled Transcriber.app` in place, which would give two copies with the same bundle ID `com.skilled.transcriber`, and `~/bin/menubar-watchdog` matches `Skilled Transcriber.app` for its recording guard. Default taken under the overnight directive, 2026-12-17, and the operator decides at 06:00.
2. **Manual checks in the running app deferred to the operator.** Focus, Return, Escape, progress and the kept-versus-dropped result of the Repair transcript Command-K item, the two settings rows at normal and narrow widths, the In person diarization default and the fixture recording and repair flows are listed in `scratch/manual.md` and stay unticked until the operator runs them in the installed app.
3. **Voice-processing listening verdict not recorded.** `usesVoiceProcessing` is off and no setting exposes it. `echo-cancellation.md` holds the dated note that no listening verdict exists as of 2026-12-16, and `references/history-and-open-items.md` item 20 keeps the before and after measurement open. The default path does not change until that verdict is read.
4. **The measured meeting's diagnostics snapshot was not read by a session.** Q7 takes the default: the code carries `aec.processor`, the reference frame counters, the delay observations and the filter counts, and the operator reads them on a new fixture recording in `scratch/manual.md`.
5. **Repair limits.** Recording mode needs a saved two-channel recording and a downloaded meeting model. Filter mode works on the stored transcript and on a mic-only In person transcript. The repair never removes bleed from the saved recording, never changes the summary and never touches a real meeting unasked. If a repaired transcript disagrees with the stored summary, the operator asks for a re-summary separately.
6. **Closing alignment battery waived.** The closing `/local-skilled-alignment` report-only run was waived by the overnight directive default, 2026-12-17, and no report path exists. The orchestrator runs the build, the screenshot render, both gates and the packet checks on the closing records commit.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:files -->
## Files Changed in the Closing Records Commit

| File | Action | Purpose |
|------|--------|---------|
| `specs/system/010-app-fork-improvements/066-mic-bleed-transcript/spec.md` | Modified | Closed metadata, recorded answers Q1 to Q8 with the 2026-12-17 defaults, updated branch and status |
| `specs/system/010-app-fork-improvements/066-mic-bleed-transcript/tasks.md` | Modified | Ticked every task with evidence from commit 573d5d87 or a named waiver, kept the operator-only manual checks open with Deferred to the operator, closed the verification checklist and corrected the verification summary to 13/13 P0, 11/14 P1 met with 2 deferred and 1 waived, and 1/1 P2 on 2026-12-17 |
| `specs/system/010-app-fork-improvements/066-mic-bleed-transcript/checklist.md` | Modified | Closed every checklist line with evidence from commit 573d5d87, a deferred operator manual check or a waiver with its reason |
| `specs/system/010-app-fork-improvements/066-mic-bleed-transcript/acceptance-criteria.md` | Modified | Every AC row Met or Deferred to the operator with its evidence and reason, metadata closed 2026-12-17 and closure statement `Closeable: Yes` |
| `specs/system/010-app-fork-improvements/066-mic-bleed-transcript/implementation-summary.md` | Created | Full closing summary with the landed commit, decisions, verification table, baseline, deferred install, deferred manual checks, open voice verdict, known limitations and continuity metadata |
| `references/history-and-open-items.md` | Modified | Appended one dated 2026-12-17 landing row after the last table row with commit 573d5d87, the change set, the orchestrator verification, the deferred install and the operator manual checks |
| `specs/system/010-app-fork-improvements/spec.md` | Modified | Added the 066 phase row to the Phase Documentation Map |

`specs/system/010-app-fork-improvements/066-mic-bleed-transcript/scratch/manual.md` is written in this packet's gitignored scratch folder and is not part of the commit.
<!-- /ANCHOR:files -->
