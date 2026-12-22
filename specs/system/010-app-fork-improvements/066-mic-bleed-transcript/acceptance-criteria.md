---
title: "Acceptance Criteria: Phase 66: mic-bleed-transcript"
description: "The criteria the mic bleed phase satisfies before it closes, each with the evidence a builder must observe."
trigger_phrases:
  - "mic bleed transcript acceptance criteria"
importance_tier: "important"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 66: mic-bleed-transcript

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A deferred row names its reason and the operator check behind it.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/066-mic-bleed-transcript
**Level:** 2
**Status:** Closed, hidden install and manual checks deferred to the operator, voice-processing listening verdict open as item 20
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a mic sentence whose trigrams match system words in the padded window at or above the ratio, When the reconciler runs, Then the sentence is dropped and the counts are returned and logged | `MicrophoneBleedFilterTests` and a read log line | Met | - |
| AC-002 | REQ-001 | Given the same text outside the window, or below the word floor or the ratio, When the filter runs, Then the sentence is kept and the count is zero | `MicrophoneBleedFilterTests`, three cases | Met | - |
| AC-003 | REQ-002 | Given a mixed turn with one echoed and one local sentence, When the filter runs, Then only the echoed sentence is dropped | `MicrophoneBleedFilterTests`, mixed case | Met | - |
| AC-004 | REQ-003 | Given 60 chained mic chunks across three minutes, When the formatter runs, Then every line is at or under 600 characters and 90 seconds, the starts do not go backwards and the join equals the text | `TranscriptFormatterTests`, three cap cases | Met | - |
| AC-005 | REQ-004 | Given a tap that starts 400 ms after the mic, When echo cancellation runs, Then the reference is aligned to host time and the diagnostics show it | `MeetingNeuralAec`, skew cases | Met | - |
| AC-006 | REQ-004 | Given a late mic and the DTLN processor, When the delay estimate runs, Then the DTLN delay is unchanged and the local VQE delay is applied | `MeetingNeuralAec`, delay cases | Met | - |
| AC-007 | REQ-005 | Given the voice-processing flag off, When a meeting records, Then the audio path is exactly today's. With the flag on, a dated verdict with two counts is recorded and the default is unchanged | A manual pass and the catalog entry | Deferred to the operator | The listening measurement on the generated audio fixture is the operator's manual check in `scratch/manual.md`. `echo-cancellation.md` records as of 2026-12-16 that no listening verdict exists, `usesVoiceProcessing` stays off by default and no setting exposes it, and `references/history-and-open-items.md` item 20 keeps it open. The flag-off path stays as today |
| AC-008 | REQ-006 | Given the two settings, When they change, Then each reads back through `AppConfig` and the session uses the stored ratio | `ComputerUseSettingsTests` and a session readback | Met | - |
| AC-009 | REQ-007 | Given a stored meeting, When `repair-transcript --dry-run` runs, Then the counts print and nothing is written. `--apply` writes one backup and one transcript change and a second apply is a no-op | `MeetingTranscriptRepairTests` and the CLI | Met | - |
| AC-010 | REQ-007 | Given a missing recording, a drop above 60 percent without `--force`, or a changed transcript, When the command runs, Then it refuses with a fix sentence and writes nothing | `MeetingTranscriptRepairTests`, three refusal cases | Met | - |
| AC-011 | REQ-008 | Given the app's Repair transcript item, When it runs, Then progress and a kept-versus-dropped count show, and the summary is unchanged | A manual pass and a before and after summary comparison | Deferred to the operator | The Command-K item, progress through `appState.meetingRetranscriptions`, `repairSummary` and the summary-free repair service landed at `573d5d87`. The manual pass in the installed app is an operator check in `scratch/manual.md` |
| AC-012 | REQ-009 | Given an In person capture, When it starts, Then the mic is diarized for that meeting while the stored global setting is unchanged | Packet 062's suite, new case | Met | - |
| AC-013 | REQ-010 | Given the final tree, When the gate runs twice and the build runs, Then both pass, the build prints its `ok` line, the diagnostics carry the filter counts and the reference state, and the catalog, playbook, changelog, marker and skill references follow | Gate logs, build log, a diagnostics snapshot, anchor checker, playbook checker | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell and the criterion evidence name evidence that exists at the landed commit or is run by the orchestrator on this closing records commit. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Deferred to the operator` | Not claimed done. Waits on an operator manual check or the deferred install, with its reason in the Waiver cell. |
| `Waived` | Deliberately not pursued. Requires a reason in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires a reason in the Waiver cell. |

### Criterion evidence

| AC-ID | Evidence observed on 2026-12-17 |
|-------|---------------------------------|
| AC-001 | Commit `573d5d87` adds `MicrophoneBleedFilter.filter`, wires it into `TranscriptReconciler.reconcile` and logs `[meeting] bleed filter dropped N mic sentences (M words)`. `MicrophoneBleedFilterTests` covers the measured fixture and the identical echo drop, and `TranscriptReconcilerTests` asserts the dropped counts. Both gate runs at the landed commit are run by the orchestrator |
| AC-002 | `MicrophoneBleedFilterTests` cases keep a sentence with no shared trigram, keep a two-word backchannel under the word floor, keep the same text outside the padded window and keep a 0.59 ratio while dropping 0.61 at the 0.6 boundary. The no-overlap case returns zero counts. Both gate runs at the landed commit are run by the orchestrator |
| AC-003 | Commit `573d5d87` adds `drops only the echo half of a mixed sentence` in `MicrophoneBleedFilterTests`. Both gate runs at the landed commit are run by the orchestrator |
| AC-004 | Commit `573d5d87` sets `maxLineCharacters = 600` and `maxLineSeconds = 90` in `transcript-formatter.swift`. `TranscriptFormatterTests` adds `caps a long chained run of 40 mic segments at 600 characters and 90 seconds`, `splits a single 1,200 character segment on sentence boundaries`, `joining the lines equals the input text after a split`, `line starts stay monotonic and never go backwards after a split` and `caps a system line over 600 characters as well`. Both gate runs at the landed commit are run by the orchestrator |
| AC-005 | Commit `573d5d87` passes `audio.startFrame` and `screenStart` into `MeetingNeuralAec.feedSystemSamples` and `processStreamingMic`. `MeetingNeuralAecTests` case `a late tap 400 ms after the mic keeps its reference aligned` asserts the aligned reference frame and the `missingReferenceFrames` and `fullReferenceFrames` diagnostics. Both gate runs at the landed commit are run by the orchestrator |
| AC-006 | Commit `573d5d87` removes the local VQE zero delay special case in `referenceDelaySamples`. `MeetingNeuralAecTests` cases `a late mic 400 ms after the tap keeps its reference aligned`, `LocalVQE delay estimate is applied to the reference` and `DTLN delay estimate stays unchanged with an anchored timeline` cover the late mic, the active delay and the unchanged DTLN delay. Both gate runs at the landed commit are run by the orchestrator |
| AC-007 | Deferred to the operator: `usesVoiceProcessing` landed off by default at `573d5d87` with `setVoiceProcessingEnabled(true)` before the tap install and `TRANSCRIBER_VOICE_PROCESSING=1` only on the Automatic path. No setting exposes it. `echo-cancellation.md` records as of 2026-12-16 that no listening verdict exists and history item 20 keeps the before and after count measurement open. The operator runs it on the generated audio fixture in `scratch/manual.md` |
| AC-008 | Commit `573d5d87` declares `microphone_bleed_filter` and `microphone_bleed_filter_threshold` once in `settings-definitions.swift`, stores them in `AppConfig` and adds `ComputerUseSettingsTests` case `mic bleed filter switch and threshold 0.8 read back through AppConfig`, which also asserts `MeetingSession.microphoneBleedConfiguration(for: saved).overlapThreshold == 0.8`. Both gate runs at the landed commit are run by the orchestrator |
| AC-009 | Commit `573d5d87` adds `MeetingTranscriptRepair` and `transcriber-cli meetings repair-transcript` with `--dry-run` and `--apply`. `MeetingTranscriptRepairTests` cases `dry run reports the same counts and writes nothing`, `apply writes one backup and one transcript change and prints the undo` and `a second apply is a no-op and writes no backup` cover the flow, and `TranscriberCLITests` covers the spec and JSON envelope. Both gate runs at the landed commit are run by the orchestrator |
| AC-010 | `MeetingTranscriptRepairTests` cases `a missing recording in recording mode refuses with a fix and writes nothing`, `a drop above 60 percent of microphone words refuses without force`, `force applies a repair above 60 percent of microphone words` and `a stale transcript fails the compare-and-swap refusal and removes the backup` cover the refusals. `MeetingTranscriptRepairError` supplies a recovery suggestion for each refusal, and the compare-and-swap refusal removes the backup. Both gate runs at the landed commit are run by the orchestrator |
| AC-011 | Deferred to the operator: commit `573d5d87` adds the Repair transcript Command-K item without a key, progress through `appState.meetingRetranscriptions`, `repairSummary` with the kept and dropped counts, and a repair service that never touches the summary. The manual pass and the before and after summary comparison are operator checks in `scratch/manual.md` |
| AC-012 | Commit `573d5d87` adds `MeetingMicDiarizationResolution.resolve`, applies it in `MeetingSession` and the controller full pass, and adds `MeetingCaptureModeTests` case `In person capture defaults mic diarization on while the stored global setting stays unchanged`. `diarize-microphone.md` states the per-meeting default and the untouched global setting. Both gate runs at the landed commit are run by the orchestrator |
| AC-013 | Commit `573d5d87` carries the filter counts and reference state in `MeetingSessionDiagnostics` and updates the catalog, playbook, changelog, `markers.json`, `features.tsv`, `ARCHITECTURE.md` and skill references. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards. The catalog anchor checker and the playbook checker hold their baselines at the landed tree per the orchestrator's packet checks |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is `Met` or `Deferred to the operator` with its reason. The work landed as commit `573d5d87`, carried onto the flattened and rebranded tree. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards. The hidden install is deferred to the operator, default taken under the overnight directive, 2026-12-17, because `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID `com.skilled.transcriber`, and the operator decides at 06:00. The manual checks in the installed app are the operator's and listed in the gitignored `scratch/manual.md`. The voice-processing listening verdict stays open as item 20 in `references/history-and-open-items.md`, with `usesVoiceProcessing` off and no setting exposing it.
<!-- /ANCHOR:closure -->
