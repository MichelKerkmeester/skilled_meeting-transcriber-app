---
title: "Goal: Phase 64: meeting-now-overlay"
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
    packet_pointer: "system/010-app-fork-improvements/064-meeting-now-overlay"
    last_updated_at: "2026-12-16T04:58:46Z"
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
# Goal: Phase 64: meeting-now-overlay

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Deliver a full-window Meeting Now overlay inside the Skilled Transcriber window that presents the meeting about to start or already running with its title, time, people, countdown, join and transcribe split action, capture switch, Dismiss and Snooze, appears at the configured lead time, and brings Skilled Transcriber to the front once per occurrence.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The overlay sits inside the Skilled Transcriber window and covers the whole dashboard window, including the sidebar and bottom edge. The rest of the Mac stays usable: no screen blocking, no separate always-on-top window and no menu bar countdown |
| D2 | The overlay is due at the configured lead time, default 1 minute, and stays until the person joins, transcribes, dismisses or snoozes it. It hides when the meeting ends, and the lead time is a setting |
| D3 | This packet runs inside the one `/deep:loop` graph loop owned by `010-app-fork-improvements`. Open questions take this packet's recommended defaults in `spec.md`. This packet holds no one-way decision; the loop stops for the operator only on a history rewrite or new public repo, the bundle ID change, repo and folder renames, or deletion of user data |
| D4 | The upstream project is never repinned again, and this packet carries no repin decision |
| D5 | Done for this packet requires `scripts/fork.sh build` to print its `ok` line, both runs of `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` to pass, strict packet validation to print `RESULT: PASSED`, and the closing `/local-skilled-alignment` report-only run to be recorded. Landing is a commit, a push to the public repo, an AI Systems mirror and push, and a hidden install after the no-recording check |
| D6 | The overlay never starts a recording, joins a call or changes capture mode without a person's action. Escape or Dismiss never stops an established recording. The packet adds no database write, migration or new permission |
| D7 | The Live meeting and In person capture switch uses packet 062's hook API. When the base lacks it, the overlay ships with the switch hidden behind a capability flag and adds it after the rebase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `bash scripts/fork.sh build` prints its `ok` line, and `bash specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` passes twice from `HEAD` with `MeetingNowOverlayLogicTests` in both gate logs and both logs print a test count equal to the `baseline` count plus new suite tests
- [ ] `MeetingNowOverlayLogicTests` passes, covering the 59-second and 61-second lead boundary, start and end labels, dismiss, 60-second snooze, all-day, hidden, links-only, running recording, no-link Transcribe only, overlap, back-to-back, reschedule, delete and attendee names, and Escape leaves an established recording running
- [ ] `meeting-notification-controller-tests.swift` passes, a manual run shows no duplicate scheduled-meeting panel for an owned occurrence and all other notifications unchanged, and `manual.md` holds a pass or named failure for all manual focus rows: hidden, minimized, closed, another Space, Full Screen, sheet, global search, VoiceOver, Escape, Reduce Motion and hit testing at normal and narrow widths
- [ ] `settings-definitions.swift` defines the `meeting_now_overlay` toggle and `meeting_now_lead_time` menu once under Meetings, both read back through `TranscriberSettingControl`, and `ComputerUseSettingsTests` passes
- [ ] Four render pages under `screens/dark/` for before start, started, no link and narrow are written from invented fixtures with `TRANSCRIBER_SCREENSHOT_RENDER=1` and reviewed beside the mock at `specs/system/context/screenshots/decision-pages/meeting-now-overlay/index.html`
- [ ] `app/feature-catalog/meeting-detection/meeting-now-overlay.md` and `app/manual-testing-playbook/meeting-detection/meeting-now-overlay.md` exist, a changelog note exists under `app/changelog/`, `implementation-summary.md` exists, catalog, playbook, convention and anchor checkers pass, and the closing `/local-skilled-alignment` report-only run is recorded in `implementation-summary.md`
- [ ] `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/064-meeting-now-overlay --strict` prints `RESULT: PASSED`, every row of `acceptance-criteria.md` is `Met`, `Waived` or `Superseded`, and the packet is landed as a commit, pushed to a public repo, mirrored and pushed in `AI Systems/Skilled Transcriber Meeting Transcriptions`, and installed hidden with `open -g -j` after a `transcriber-cli` no-recording check shows nothing recording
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
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-16 with operation `child` from this phase's `spec.md`, `plan.md`, `tasks.md`, `checklist.md` and `acceptance-criteria.md` |

### Deviations and findings

| Item | Note |
|------|------|
| Source documents | Authored from the planning packet as it stands on 2026-12-16; no `decision-record.md` is present. Amend this goal if the packet documents change |
<!-- /ANCHOR:log -->
