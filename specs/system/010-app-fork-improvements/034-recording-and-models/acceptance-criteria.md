---
title: "Acceptance Criteria: Phase 34: recording-and-models"
description: "The criteria this phase meets before it closes: two-channel lossless recordings, an explicit M4A bitrate, an automatic full pass that keeps edits, and every requested model either working or recorded as blocked."
trigger_phrases:
  - "recording and models closure"
  - "phase 34 acceptance"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "010-app-fork-improvements/034-recording-and-models"
    last_updated_at: "2026-12-11T06:00:00Z"
    last_updated_by: "claude-opus-5-5"
    recent_action: "Met every criterion against the gated clone state"
    next_safe_action: "Operator applies scratch/034.patch to the main tree and commits it"
    blockers: []
    key_files:
      - "scratch/034.patch"
      - "scratch/decisions.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "034-recording-and-models"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
# Acceptance Criteria: Phase 34: recording-and-models

<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** 010-app-fork-improvements/034-recording-and-models
**Level:** 2
**Status:** Complete
**Date:** 2026-12-11
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one. `W` is `~/muesli-recovery/034-work`.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a config without `meeting_recording_file_format`, When it is decoded, Then the format resolves to WAV, and a config holding `m4a` keeps M4A | `MeetingRecordingFormatDefaultTests` passes in both final gates. Before the stage it failed: `Test run with 57 tests in 2 suites failed ... with 6 issues` (`W/logs/red.txt`). Mutants m5 and m15 caught | Met | - |
| AC-002 | REQ-002 | Given a meeting writer built with two channels, When microphone and system samples arrive, Then the WAV holds them interleaved on channels 0 and 1 with zeros where a side is silent | `MeetingRecordingStereoWriterTests` and the updated `MeetingMicrophoneDeliveryTests` pass in both gates. Mutants m3, m6 and m6b caught | Met | - |
| AC-003 | REQ-003 | Given an old mono recording, When it is replayed, diarized, repaired or re-transcribed, Then it reads as before, and a two-channel file reads as mono or as one chosen channel | `MeetingRecordingChannelTests`, `WavWriterChannelTests`, `MeetingRecordingTranscriberTests` and `MeetingRecordingWriterTests` pass. Mutants m1, m2, m4, m7 to m11 and m10b caught | Met | - |
| AC-004 | REQ-004 | Given an M4A export, When the encoder lists its rates, Then it asks for the highest rate at or below 64 kbps per channel, keeps the channel count and falls back to the preset export on failure | `MeetingRecordingAACBitrateTests` passes. The probe `W/probe/aac2.swift` measured 48 kbps mono and 96 kbps stereo as the 16 kHz maximum. Mutants m12 to m14 caught | Met | - |
| AC-005 | REQ-005 | Given a meeting that ended with a saved recording and the setting on, When the stop flow completes, Then one full pass starts, and it writes nothing when the transcript or notes changed after the meeting ended | `MeetingFullPassPolicyTests` passes. Before the stage: `error: cannot find 'MeetingFullPassGuard' in scope`. Mutants m22 to m25 caught. The hook sits after the processing count is released, read at `muesli-controller.swift` near line 10087 | Met | - |
| AC-006 | REQ-006 | Given a two-channel recording, When it is re-transcribed, Then microphone lines read "You" or local speakers and system lines read by diarized speaker, with one naming route per channel | `StereoRecordingFullPassTests` and `SpeakerRetranscriptionRoutesTests` pass. Before the stage: `error: extra argument 'routes' in call`. Mutants m16 to m21 caught | Met | - |
| AC-007 | REQ-007 | Given the final clone state, When the gate runs twice and the build runs, Then both gates pass with every baseline test name present and the build prints `ok` | `W/logs/gate-final-1.log` and `gate-final-2.log`: `Test run with 1853 tests in 151 suites passed`, `gate exit=0`, `missing=0` against the 1785-test baseline. `W/logs/build-final.log`: `ok ... fork markers, Shortcuts metadata`, `build exit=0` | Met | - |
| AC-008 | REQ-008 | Given the three requested models, When each is checked on this Mac, Then it is selectable and transcribes, or it is recorded as blocked with evidence | Granite Speech 4.1 and Voxtral Mini are selectable and transcribed in the smoke run (`scratch/models-research.md`). `MLXSpeechBackendTests` and `MLXSpeechWiringTests` pass, mutants m26 to m31 caught. Canary-Qwen 2.5B is recorded as blocked: no Swift or Core ML port exists (`scratch/decisions.md` D12) | Met | - |
| AC-009 | REQ-009 | Given the behavior changes, When the doc checkers run, Then catalog, playbook and convention checks pass and the bookkeeping names each new fork feature | `check_catalog_anchors.py`: `entries=267 anchors=810 violations=0`. `check_playbook_scenarios.py`: `scenarios=267 entries=267 violations=0`. `convention_check.py`: `violations=0`. Features `two-channel-recording`, `automatic-full-pass`, `mlx-speech-models` carry markers found in the staged binary | Met | - |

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
`decision-record.md`.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is met against the gated clone, and what remains is the operator's apply, commit and install of `scratch/034.patch`.
<!-- /ANCHOR:closure -->
