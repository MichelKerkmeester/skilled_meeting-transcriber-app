---
title: "Goal: Phase 70: chat-popover-redesign"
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
    packet_pointer: "system/010-app-fork-improvements/070-chat-popover-redesign"
    last_updated_at: "2026-12-16T04:58:27Z"
    last_updated_by: "create-goal-auto"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-auto-2026-12-16"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Phase 70: chat-popover-redesign

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Redraw the meeting chat, in its floating panel and new separate non-modal window, as one compact Raycast-style surface with a 44 point header, a gray question pill on plain streaming text, a 44 point composer that grows to six lines behind a plus menu, and a history sidebar in the window, retiring the Chat page as a destination.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The look: mimic Raycast chat 1:1 using only `TranscriberTheme` and `rem` values, SF Symbols or `AIIcon`, and Skilled Transcriber copy; no Raycast logo, icon, wordmark, font file or image is copied, and no new appearance, theme branch or color role is added. |
| D2 | The home: the Chat page retires as a destination; the sidebar Chat item and Command-J open one separate, non-modal chat window above Skilled Transcriber only, with the library reachable behind it and chat history in the window's sidebar. |
| D3 | Behavior and data: the coordinator, store, retrieval, providers, citations, scope rules, skills catalog, attachments, export, persistence and the chat history store and queries stay unchanged; no schema, config key or stored format changes and no capability is removed. |
| D4 | Loop and open questions: this packet runs inside the parent 010 `/deep:loop` graph loop; OQ-1 to OQ-9 take their recommended defaults; the loop stops for the operator only on one-way decisions, and this packet holds none (no history rewrite or new public repo, no bundle ID change, no repo or folder rename, no deletion of user data). |
| D5 | Done: `scripts/fork.sh build` prints its `ok` line, both gate runs through `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` pass from the final tree, `validate.sh --strict` prints `RESULT: PASSED`, and the closing `/local-skilled-alignment` report-only run on the landed commits is recorded in `implementation-summary.md`. |
| D6 | Landing: commit, push the public repo, mirror and push to AI Systems, and hidden install after the no-recording check (`transcriber-cli` shows nothing recording; if live, defer and record it), because this packet changes app code. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `bash scripts/fork.sh build` from the final tree prints its `ok` line in `scratch/build.log`, and two runs of `bash specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` from the final tree pass with `gate exit=0` in `scratch/gate1.log` and `scratch/gate2.log`.
- [ ] `ChatPopoverLayoutTests` passes inside the gate and is listed in `scripts/fork.sh` `TEST_FILTERS`, while `UIPolishConventionTests` passes with no new raw color, radius, shadow or unscaled point literal.
- [ ] The navigation test in `transcriber-app/native/tests/transcriber-tests/chat-popover-layout-tests.swift` passes, no sidebar item, command or deep link opens the retired Chat page, and the window sidebar lists the same sessions and item actions as the old index.
- [ ] Five render pages exist beside the reference (panel on the Meetings list, panel on a meeting page, window with its sidebar, panel at 200 percent, panel at the 520 point minimum), the render log names them, and the differences are listed in `scratch/images/notes.md`.
- [ ] `scratch/manual.md` records a result for all 46 feature-inventory rows and for the manual VoiceOver and Reduce Motion pass.
- [ ] The catalog, playbook, changelog, design system note and architecture note name the change, and the catalog anchor checker, playbook checker and three style suites match the baseline in `scratch/baseline.txt`.
- [ ] `validate.sh --strict` on this packet prints `RESULT: PASSED`, every row of `acceptance-criteria.md` reads `Met`, `Waived` or `Superseded`, and `implementation-summary.md` names the `/local-skilled-alignment` report path with every P0 and P1 finding fixed or recorded.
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
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-16 with operation `child`, from this packet's `spec.md`, `plan.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md` and the operator's `specs/system/010-app-fork-improvements/wednesday-queue.md` |

### Deviations and findings

| Item | Note |
|------|------|
| Planning-only line | `spec.md` says nothing is committed, pushed or installed while the packet was planning only; the operator's runbook of 2026-12-16 sets the landing rule recorded in D6. |
<!-- /ANCHOR:log -->
