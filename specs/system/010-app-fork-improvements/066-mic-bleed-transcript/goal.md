---
title: "Goal: Phase 66: mic-bleed-transcript"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
  - "goal binding"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/066-mic-bleed-transcript"
    last_updated_at: "2026-12-16T04:59:12Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-16"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Phase 66: mic-bleed-transcript

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Make the microphone route show what the room actually said, without the far side of the call printed twice under You, and give stored meetings a guarded repair path that needs no new recording.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | This packet runs inside one /deep:loop graph loop owned by specs/system/010-app-fork-improvements. Open questions Q1 to Q8 take the packet's recommended default. One-way decisions held here: none of the four loop stop categories (history rewrite or new public repo, bundle ID change, repo or folder rename, deletion of user data). A real stored meeting is repaired only by the operator after a backup, never by a session. |
| D2 | Filter guardrails: the sentence is the unit; default ratio 0.6, word floor 4, 0.75 second padding and shared trigrams built inside one system segment only. Drops are logged and added to the diagnostics payload with no schema change. The preserve configuration keeps the four original reconciler tests green without an edit. |
| D3 | Line cap: no transcript line exceeds 600 characters or 90 seconds; a split lands on a sentence boundary with monotonic interpolated starts, and joining the lines equals the text before the split. |
| D4 | Echo reference and voice processing: mic and system frame starts are anchored to host time and the delay estimate applies to the active processor with the DTLN delay unchanged. Voice processing stays behind a default-off flag with a dated verdict carrying two counts, and the default path changes only after the operator reads the verdict. |
| D5 | Repair: `transcriber-cli meetings repair-transcript` offers dry run, filter and recording modes, writes a sidecar backup before one compare-and-swap change to `raw_transcript`, refuses a missing recording, a drop above 60 percent without `--force` and a stale transcript, and never changes the recording or the summary. The app item shows progress and a kept-versus-dropped count. The In person diarization default waits for packet 062 and leaves the stored global setting unchanged. |
| D6 | Completion and landing: this packet changes app code, so done requires `bash scripts/fork.sh build` printing its `ok` line, two passing runs of `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` from the final tree, `validate.sh --strict` printing `RESULT: PASSED`, and the recorded `/local-skilled-alignment` report-only run. Landing is commit, push the public repo, mirror and push on the AI Systems repo, and a hidden install after the no-recording check. The upstream project is never repinned again; no repin decision belongs here. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `swift test --package-path transcriber-app/native --filter 'MicrophoneBleedFilterTests|TranscriptReconcilerTests|TranscriptFormatterTests'` exits 0: the bleed fixture drops all injected echo sentences and keeps all injected local sentences and two-word backchannels, counts are returned and logged, four original reconciler tests pass unchanged, no line exceeds 600 characters or 90 seconds, line starts do not go backwards and joining the lines equals the input text.
- [ ] `swift test --package-path transcriber-app/native --filter MeetingNeuralAec` exits 0 with the 400 ms late tap and late mic skew cases passing, the local VQE delay applied and the DTLN delay unchanged, and `grep -c MeetingNeuralAec scripts/fork.sh` prints 1.
- [ ] `swift test --package-path transcriber-app/native --filter ComputerUseSettingsTests` exits 0 with the filter switch and threshold read back through `AppConfig` and a session reporting a stored 0.8 ratio, and `MeetingCaptureModeTests` passes a case for In person capture defaulting mic diarization on while the stored global setting stays unchanged.
- [ ] `swift test --package-path transcriber-app/native --filter 'MeetingTranscriptRepairTests|TranscriberCLITests'` exits 0; `transcriber-cli meetings repair-transcript <id> --dry-run` prints counts with `applied: false` and writes nothing, `--apply` writes one backup and one transcript change, a second apply is a no-op, and a missing recording, a drop above 60 percent without `--force` and a stale transcript each refuse with nothing written.
- [ ] `transcriber-app/feature-catalog/meeting-recording/echo-cancellation.md` holds a dated voice-processing verdict with two counts while `usesVoiceProcessing` stays off by default, and `meeting-detail-view.swift` carries the Repair transcript item that calls the repair service with progress and a kept-versus-dropped count without regenerating the summary.
- [ ] Two gate logs from `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` end with `gate exit=0` from the final tree, `bash scripts/fork.sh build` prints its `ok` line, `python3 transcriber-app/fork/conversion/check_catalog_anchors.py` and `python3 transcriber-app/fork/conversion/check_playbook_scenarios.py` hold their baselines, and the diagnostics payload carries the filter counts and reference state.
- [ ] `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/066-mic-bleed-transcript --strict` prints `RESULT: PASSED`, `implementation-summary.md` records the closing `/local-skilled-alignment` report-only report path, and the landing is one commit pushed to the public repo, mirrored to the AI Systems repo and installed hidden after the no-recording check through `transcriber-cli`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-16 with operation `child` from `spec.md`, `acceptance-criteria.md`, `plan.md`, `tasks.md` and `checklist.md` |

### Deviations and findings

| Item | Note |
|------|------|
| Source documents | `spec.md`, `plan.md`, `tasks.md`, `checklist.md` and `acceptance-criteria.md` agree on scope and phase structure |
<!-- /ANCHOR:log -->
