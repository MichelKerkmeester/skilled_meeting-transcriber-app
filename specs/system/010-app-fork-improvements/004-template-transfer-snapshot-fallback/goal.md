---
title: "Goal: Template export and import, and snapshot fallback"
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
    packet_pointer: "system/010-app-fork-improvements/004-template-transfer-snapshot-fallback"
    last_updated_at: "2026-12-05T15:30:00Z"
    last_updated_by: "scaffold"
    recent_action: "Amended the durable directive"
    next_safe_action: "Operator runs the deferred manual checks in the running app"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-05"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
# Goal: Template export and import, and snapshot fallback

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE
<!-- FILL: Write one sentence: what the packet is for, not how. GOOD: Keep only the newest n archives on request. WEAK: Improve the script. -->

**Objective:** Let the templates manager export custom meeting templates to a JSON file and import them back, and make a re-summarize use a stored template prompt even when the stored name is missing, as fork patch 0006.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | An export is a JSON array of `name`, `prompt` and `icon` objects with sorted keys, pretty printing, a trailing newline and no `id`. An import also reads an app `config.json` that holds `custom_meeting_templates` |
| D2 | A merge matches by normalized name: a new name gets a fresh id, a changed one updates in place and keeps its id, an identical one is skipped and an entry with an empty name or prompt is skipped |
| D3 | `TranscriberController.swift`, `AppState.swift` and `Models.swift` get no hunk, and the default fallback for a meeting without a stored id stays as upstream tests it |
| D4 | The phase ends with a commit and push of its patch, which waits for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA
<!-- FILL: Write one command-checkable criterion per line. GOOD: `--keep 3` leaves 3 archives in `logs/archive` and exits 0. WEAK: The work is done. -->

- [x] `gate 'CustomMeetingTemplateCodecTests|MeetingTemplateFileOperationsTests|MeetingTemplatesDefaultFallbackTests'` exits 0 with a `passed` line, and the existing default fallback tests pass unchanged
- [x] Tests `encodeWritesVersion2EnvelopeWithoutIDs`, `roundTripKeepsNamePromptIcon` and `decodeAcceptsConfigShape` pass in `CustomMeetingTemplateCodecTests.swift` (the first test was renamed from `encodeWritesPortableArrayWithoutIDs` when packet 083 moved export to the version 2 envelope)
- [x] Test `mergeAddsUpdatesAndSkips` passes: one existing template plus a file holding it changed and one new template gives 1 new and 1 updated, and the existing id is unchanged
- [x] Test `importTemplatesReportsCounts` passes in `MeetingTemplateFileOperationsTests.swift`, and the message states the new, updated and skipped counts
- [x] Test `storedPromptSurvivesMissingName` passes: a stored id and prompt with no stored name returns the stored prompt, named after the resolved template or `Saved template`
- [x] Superseded by packet 076 on purpose: the patch file and its `TranscriberController.swift` hit count no longer apply, and packet 083 moved export to the version 2 codec at `app/native/sources/transcriber-core/custom-meeting-template-codec.swift:90`. The recA lane gates pass at HEAD and the build command stops at the baseline README image stale check
- [ ] Operator item: the export and import manual check in the running app stays with the operator. Deferred to the operator on 2026-12-18
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG
<!-- FILL: Record each step with its command output. Keep this table current. GOOD: T001 Done. `ls logs/archive | wc -l` printed 3. WEAK: Progress is good. -->

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-05 from this phase's spec.md, acceptance-criteria.md, plan.md and tasks.md |
| Goal amended | Done | `create-goal-auto.yaml` run 2026-12-05 with operation `amend`, from the amended spec.md, plan.md, tasks.md and acceptance-criteria.md |
| Patch 0006 implemented | Done | Saved 2026-12-05. `gate` printed `Test run with 20 tests in 3 suites passed` and `bash scripts/fork.sh build` ended with its `ok` line. Closed on 2026-12-18 in the recA lane: the feature is in the tree at HEAD, packet 083 replaced the bare-array export with the version 2 envelope and packet 076 retired the patch file and install point B. Manual checks in the running app are deferred to the operator |

### Deviations and findings

| Item | Note |
|------|------|
| Source docs | Amended on 2026-12-05 for the operator's decision of that day that each phase ends with a commit and push on the operator's go-ahead. Amend again if spec, plan, tasks or acceptance criteria change |
<!-- /ANCHOR:log -->
