---
title: "Goal: Phase 68: today-card-click-actions"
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
    packet_pointer: "system/010-app-fork-improvements/068-today-card-click-actions"
    last_updated_at: "2026-12-16T04:56:43Z"
    last_updated_by: "create-goal"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-068-today-card-click-actions"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Phase 68: today-card-click-actions

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Make the Today band's action rows real buttons that run Stop or the armed join action with hover and pressed feedback, while the card body stays selection and the capture mode control keeps its own hit area, and prove the action chosen for every card state.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Both Today action rows are real buttons on the shared `.Skilled Transcriber(.quiet, shape: .rounded(rem(5)))` style: Stop on a live card, the armed `TodayEventPrimary` action on an upcoming card. The card body stays selection only, a double click and Return keep today's per-state activation, and there is no card-wide button. |
| D2 | Stop from the row and from Command-period opens one warning sheet that names the meeting and says the recording will be finalized; Confirm calls `stopMeetingRecording()` once, and Cancel or Escape changes nothing. A join is not guarded. |
| D3 | The capture mode control keeps its own hit area and is not edited (`meeting-capture-mode-control.swift`); the action row, the capture control and the card body resolve to separate hit targets. |
| D4 | VoiceOver names one action per card with its shortcut in words ("Stop recording, Command-period", "Join Only, Return") and the visible row is not read twice. No new shortcut, setting or stored field is added; `listShortcuts` gains no key, and the row adds no coral or bespoke hover color. |
| D5 | Open questions Q1 and Q3 to Q7 take the packet's recommended defaults; Q2 is answered as "Stop should give warning modal" (operator, 2026-12-14). This packet holds no one-way decision: it rewrites no history, changes no bundle ID, renames no repository or folder, and deletes no user data. |
| D6 | The packet runs inside the 010 parent's `/deep:loop` graph loop. Done means the build, both gate runs from the final tree, strict packet validation and the closing `/local-skilled-alignment` report-only run pass. It lands by commit, push to the public repository, AI Systems mirror and push, and a hidden install with `open -g -j` after `transcriber-cli` shows nothing recording. No real meeting is joined, stopped or read; manual passes use disposable dev-lane fixtures. |
| D7 | Tests live in the already-filtered `TodayOverviewTests` and `ScreenshotReferenceRenderTests`; no suite is added and `scripts/fork.sh` `TEST_FILTERS` is unchanged. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] The `TodayOverviewTests` resolver test passes and returns `.stop` for a live card, `.join(.joinOnly)` for an upcoming card with a link while a recording is busy, `.join(.joinAndRecord)` for the same card idle, `.addToMeetings` for a card without a link and for a transcribe-only default, and `.none` for a recorded card, each with its label and spoken shortcut.
- [ ] The `TodayOverviewTests` routing test maps `.actionRow` to the row action, `.captureMode` to the mode switch and `.body` to `.select`, no body or capture path returns Stop or a join, and `meeting-capture-mode-control.swift` is unchanged in the packet diff.
- [ ] The presenter test returns `.cancel` then `.confirm` with `stopMeetingRecording()` called exactly once on confirm, and `scratch/manual-after.md` records that the Stop row and Command-period each open one warning sheet, Confirm stops once, and Cancel or Escape leaves the recording running.
- [ ] `ScreenshotReferenceRenderTests` passes in both gate runs and the render log writes rest, hover and pressed pages for both rows (or Q5's recorded fallback); `scratch/manual-after.md` records the hover, press, focus and disabled states, one VoiceOver action per card named "Stop recording, Command-period" or "Join Only, Return" with the visible row not read twice, and `listShortcuts` still excludes `stopShortcut`.
- [ ] `bash scripts/fork.sh build` prints its `ok` line into `scratch/build.log`; two runs of `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` from the final tree into `scratch/gate1.log` and `scratch/gate2.log` pass with zero failures, both including `TodayOverviewTests` and `ScreenshotReferenceRenderTests`, and the catalog anchor, playbook and convention checker counts equal `scratch/baseline.txt`.
- [ ] The two catalog entries, the catalog line, the playbook scenario and the pending changelog name the action row and its two actions; strict validation of this packet prints `RESULT: PASSED`; and `implementation-summary.md` records the closing `/local-skilled-alignment` report-only report path after landing, with every P0 and P1 finding fixed or recorded.
- [ ] The packet's commit is pushed to the public repository, mirrored and pushed to the AI Systems repository, and the app was installed hidden with `open -g -j` after `transcriber-cli` showed nothing recording.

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
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-16 with operation `child`, from the packet's `spec.md`, `plan.md`, `tasks.md`, `checklist.md` and `acceptance-criteria.md` |
| Build and verification | Pending | Not started |

### Deviations and findings

| Item | Note |
|------|------|
| None yet | - |
<!-- /ANCHOR:log -->
