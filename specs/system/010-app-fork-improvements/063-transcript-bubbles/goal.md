---
title: "Goal: Phase 63: transcript-bubbles"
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
    packet_pointer: "system/010-app-fork-improvements/063-transcript-bubbles"
    last_updated_at: "2026-12-16T06:00:00Z"
    last_updated_by: "create-goal-auto"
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
# Goal: Phase 63: transcript-bubbles

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Give a meeting in processing the Notes and Transcript tabs with an honest waiting state, and draw the finished transcript as one message bubble per turn in the live transcript's look, with the speaker as a separate clickable chip.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Scope stays inside the meeting page (`meeting-detail-view.swift`, `meeting-detail-chrome.swift`), the transcript views (`live-transcript-view.swift`, `meeting-speaker-assignment-view.swift`, new `transcript-bubble.swift`, `transcript-turns.swift`, `transcript-pending-view.swift`), their tests, the screenshot harness, `scripts/fork.sh` filters, the catalog, playbook, user guide and pending app changelog; `muesli-theme.swift`, the Today band and the recording pipeline are not touched. |
| D2 | Turn splitting is display-only: stored transcripts are never edited and each turn keeps its source line; no stored format, schema or config key changes. Find, the speaker filter, copy, click-to-seek and Option-Command-2 stay, turns stay in the existing `LazyVStack`, and `TranscriptTurnsTests` and `TranscriptProcessingTabsTests` join `TEST_FILTERS` in `scripts/fork.sh`. |
| D3 | The speaker chip is a plain button that opens the existing person picker, not a menu, with Not and Clear name above the list; the waiting state shows "Transcribing...", an honest status line and a small spinner, and names no stage or percent. |
| D4 | Only four pictures are copied into `muesli-app/assets/screenshots`: `05-meeting-transcript`, `10-meeting-processing`, `10b-meeting-processing-transcript` and the `transcript-bubbles` component; unrelated drift in the full render is not folded into the commit. |
| D5 | Loop and open questions: this packet runs inside one `/deep:loop` graph loop owned by `specs/system/010-app-fork-improvements`; open questions take the packet's recommended default, and the loop stops for the operator on one-way decisions: a history rewrite or new public repo, the bundle ID change, repo and folder renames, and any deletion of user data. |
| D6 | One-way decisions this packet holds: none. It renames no repo or folder, changes no bundle ID, rewrites no history, creates no public repo and deletes no user data. |
| D7 | Done and landing: the packet is done when `scripts/fork.sh build` prints its `ok` line, `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` passes twice, `validate.sh --strict` prints `RESULT: PASSED` and the closing `/local-skilled-alignment` report-only run is recorded. Landing is a commit, push to the public repo, mirror and push to the AI Systems repo, and a hidden install with `open -g -j` after `muesli-cli` shows nothing recording. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `bash scripts/fork.sh build` prints its `ok` line, and two runs of `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` each exit 0 with `gate exit=0` and `Test run with 2278 tests in 208 suites passed`.
- [ ] `muesli-app/native/muesli-native/tests/muesli-tests/transcript-turns-tests.swift` holds `TranscriptTurnsTests` (11 tests) and `TranscriptProcessingTabsTests` (5 tests), both suites appear in `TEST_FILTERS` in `scripts/fork.sh`, and both pass in both gate runs.
- [ ] `LiveTranscriptBubble` and `TranscriptChatBubble` both draw through `transcriptBubbleSurface`, a finished transcript draws one bubble per turn, and a base render of `LiveTranscriptBubble` is pixel-identical.
- [ ] `transcript-bubbles` shows `Speaker 1` with a chevron, two written names and `Unknown speaker`; a numbered label's chip opens an existing person picker and naming it renames all turns of that voice; `TranscriptFindTests`, `TranscriptPlayFromLineTests` and `MeetingDetailActionPanelTests` pass, turns sit in an existing `LazyVStack`, and a 1,500-turn split test passes.
- [ ] `check_set.py` on `muesli-app/assets/screenshots` prints `pngs=144` and `RESULT: PASS`; `05-meeting-transcript`, `10-meeting-processing`, `10b-meeting-processing-transcript` and `transcript-bubbles` are in that screenshot set, and `git show --name-only HEAD` lists `muesli-app/feature-catalog/feature-catalog.md`, `muesli-app/manual-testing-playbook/manual-testing-playbook.md`, `USER-GUIDE.md` and `muesli-app/changelog/v0.8.6-fork.1.md`.
- [ ] `validate.sh` run with `--strict` on `specs/system/010-app-fork-improvements/063-transcript-bubbles` prints `RESULT: PASSED`, and the closing `/local-skilled-alignment` report-only run is recorded in the packet.
- [ ] Landing is complete: public repo and AI Systems mirror hold a pushed commit, and `Muesli.app` is installed hidden with `open -g -j` after `muesli-cli` confirms nothing is recording.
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
| Goal authored | Done | Written on 2026-12-16 through `create-goal-auto.yaml` from this packet's `spec.md`, `plan.md`, `tasks.md` and `acceptance-criteria.md` |
| Packet work | Pending | Execute against the completion criteria |

### Deviations and findings

| Item | Note |
|------|------|
| Source open question | `spec.md` records that where the user's named inline labels were written is unconfirmed; splitting is display-only either way |
<!-- /ANCHOR:log -->
