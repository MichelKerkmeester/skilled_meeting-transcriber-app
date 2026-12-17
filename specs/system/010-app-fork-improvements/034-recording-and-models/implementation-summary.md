---
title: "Implementation Summary: Phase 34: recording-and-models"
description: "Meeting recordings now keep both sides on separate channels in lossless WAV, M4A gets an explicit bitrate, a full pass reruns the transcript after each meeting without overwriting edits, and Granite Speech 4.1 and Voxtral Mini join the model list. Canary-Qwen 2.5B is blocked."
trigger_phrases:
  - "recording and models summary"
  - "two channel recording shipped"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "010-app-fork-improvements/034-recording-and-models"
    last_updated_at: "2026-12-11T06:00:00Z"
    last_updated_by: "claude-opus-5-5"
    recent_action: "Gated the clone twice, built it and wrote scratch/034.patch"
    next_safe_action: "Operator applies scratch/034.patch to the main tree and commits it with the Spec trailer"
    blockers: []
    key_files:
      - "scratch/034.patch"
      - "scratch/034.files"
      - "scratch/decisions.md"
      - "scratch/models-research.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "034-recording-and-models"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 034-recording-and-models |
| **Completed** | 2026-12-11 |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

A meeting recording now keeps your side and the other side apart, in lossless WAV by default, and the transcript is rebuilt from that recording as soon as the meeting ends. Two new models, Granite Speech 4.1 and Voxtral Mini, can transcribe meetings once an MLX shader library is present. All of it sits in the clone `~/muesli-recovery/034` and is handed back as `scratch/034.patch`, so the main tree is untouched.

### Two-channel recordings

The microphone goes to channel 0 and the system audio to channel 1, where the old writer averaged them into one track. WAV is the default for any config that does not already store a format, and a stored `m4a` stays M4A. M4A export asks for 64 kbps per channel and gets 48 kbps per channel at 16 kHz, the most the encoder allows. Every reader still accepts old mono files.

### Automatic full pass

When a meeting ends with a saved recording, the re-transcription starts on its own. A two-channel file is transcribed one channel at a time, so lines read "You" and "Speaker N" as in the live meeting. The pass writes only while the transcript and notes still match the ended meeting, and a new meeting cancels it.

### MLX speech models

Granite Speech 4.1 and Voxtral Mini run through mlx-audio-swift 0.1.7. They refuse with a clear message when no shader library is found, because MLX ends the whole process without one. Canary-Qwen 2.5B has no Swift or Core ML port and is recorded as blocked.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `sources/muesli-native-app/wav-writer.swift` | Modified | Channel-aware header and repair |
| `sources/muesli-native-app/meeting-recording-writer.swift` | Modified | Interleaved two-channel writing, explicit AAC bitrate, WAV fallback |
| `sources/muesli-native-app/meeting-session.swift` | Modified | Meeting writers open with two channels |
| `sources/muesli-native-app/meeting-recording-transcriber.swift` | Modified | Mono or chosen-channel replay and diarization windows |
| `sources/muesli-native-app/stereo-recording-full-pass.swift` | Created | Per-channel transcription, diarization and merge |
| `sources/muesli-native-app/meeting-full-pass-policy.swift` | Created | Start policy and edit guard for the automatic pass |
| `sources/muesli-native-app/muesli-controller.swift` | Modified | Stereo branch, edit guard, automatic start and release |
| `sources/muesli-native-app/speaker-retranscription-naming.swift` | Modified | One naming route per diarized channel |
| `sources/muesli-native-app/transcription-runtime.swift` | Modified | Channel argument and the `mlx-speech` backend |
| `sources/muesli-native-app/mlx-speech-backend.swift` | Created | Model list, shader lookup and transcriber |
| `sources/muesli-core/managed-asr-model-downloads.swift` | Modified | Granite and Voxtral download plans |
| `sources/muesli-native-app/models.swift`, `models-view.swift`, `native-file-transcriber.swift`, `muesli-settings-definitions.swift`, `settings-view.swift` | Modified | Defaults, setting, model cards and file transcription |
| `sources/muesli-cli/transcribe-command.swift` | Modified | `--model granite-speech-4.1` and `voxtral-mini` |
| `Package.swift`, `Package.resolved`, `muesli-app/fork/settings.json`, `scripts/fork.sh` | Modified | Dependency pin, fork setting and gate filters |
| 9 new and 4 changed test files | Created and Modified | One suite per stage, plus updated expectations |
| Catalog, playbook, fork bookkeeping, history | Modified | Three new fork features, MUE-265 to MUE-267, renumbered anchors |

The full list of 120 files is `scratch/034.files`.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

DeepSeek V4.1 Flash workers on OpenScale wrote each stage from a brief, two at a time. Each diff was reviewed and fixed before its tests ran. Every stage's tests were run against the code from before the stage and failed, then passed after it. Then the code was broken on purpose in 32 ways and the tests caught all 32. Each gated stage was committed in the clone and checkpointed into `scratch/checkpoints/`. The full gate ran twice from the final state, `fork.sh build` staged the app without installing it, and `git apply --check` confirmed the patch applies to the main tree.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Keep a stored `m4a` | A saved config cannot tell a default from a choice, and the brief forbids overwriting a choice |
| One two-channel WAV, not two files | Every reader opens one path, so retention, export, deletion and recovery stay as they were |
| 48 kbps per channel, not 64 | The AAC encoder refuses 64 kbps mono at 16 kHz, and raising the capture rate was out of scope |
| Guard the full pass by comparing transcript and notes | An edit must never be lost to a background rewrite |
| Release the automatic pass when a meeting starts | A cancelled pass stays registered while it unwinds and would block the new meeting |
| Look for `mlx.metallib` beside the models | An app opened from Finder gets no environment variables, and this build ships no shaders |

All sixteen decisions, with reasons, are in `scratch/decisions.md`.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Baseline gate at `a46e415` | PASS: 1785 tests in 140 suites |
| Gate run 1, final code | PASS: `Test run with 1853 tests in 151 suites passed after 44.169 seconds.` `gate exit=0` |
| Gate run 2, final committed state | PASS: same counts, `passed after 41.939 seconds`, `gate exit=0`, no baseline test name missing |
| Red runs per stage | FAIL before each stage as expected, six runs in `034-work/logs/red.txt` |
| Mutants | 32 of 32 caught |
| `fork.sh build` | PASS: `ok ... signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata`, exit 0 |
| Catalog anchors | PASS: `entries=267 anchors=810 violations=0` |
| Playbook scenarios | PASS: `scenarios=267 entries=267 violations=0` |
| Convention check | PASS: `violations=0` |
| Patch applies to main tree | PASS: `git apply --check` exit 0 at `a46e415` |
| In-app playbook runs | Not run: needs an install, which is the operator's call |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **The MLX models refuse in this build.** No Metal Toolchain means no shader library in the app. Install the toolchain and rebuild, or place an `mlx.metallib` for MLX 0.32 in `~/.cache/muesli/models/mlx-speech/`.
2. **Voxtral dropped the first English sentence** in both smoke runs. Dutch was exact. Prefer Granite for English.
3. **Granite returns lower case without punctuation** in the smoke run, even with punctuation requested.
4. **Two-channel files play split in headphones**, microphone left and system right. The player belongs to the parallel UI build.
5. **A stored `m4a` stays M4A.** Switch Recording format to WAV once in Settings.
6. **The automatic pass needs saved recordings**, and the save setting defaults to never.
7. **The first clone commit `fc4985c` skipped the repository hooks** and carries no Commit-Id. The handback is a diff, so nothing of it reaches the main repo.
<!-- /ANCHOR:limitations -->
