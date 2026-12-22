---
title: "Goal: Phase 65: meetings-folders-navigation"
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
    packet_pointer: "system/010-app-fork-improvements/065-meetings-folders-navigation"
    last_updated_at: "2026-12-16T05:01:09Z"
    last_updated_by: "create-goal"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-065-meetings-folders-navigation"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Phase 65: meetings-folders-navigation

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Give the Meetings page the chosen option C, a Group by Date or Folder switch that leaves the sidebar folders as filters and Date as the default, so the whole library can be scanned by folder without leaving Meetings.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Chosen option C (operator, 2026-12-14, "I like C"): the sidebar keeps folders as filters and the Meetings page gains a Group by Date or Folder toggle. Date is the default and the choice is remembered once changed. Options A and B are not built; their deltas stay recorded in `plan.md`. |
| D2 | Open questions 2 and 4 to 8 take the packet's recommended defaults or its recorded answer: the toggle lives in both the scope chip and the action panel View section, with the action panel as the discoverable home; empty folders show no section; nested folders render as flat full-path headers; the Today band stays above the folder sections unchanged; the folder filter and Folder grouping combine and the scope chip clears it; option C answers whether C or A is wanted. Q1 (C) and Q3 (Date default, choice remembered) are answered. |
| D3 | The folder model stays unchanged: no change to folder storage, tree, ordering, rename or delete behavior, or the move flow; no changes to transcripts, notes, search behavior, activity feed, capture engine or the overlay packet 064. No new data access, network call or folder write. Mockups, renders and fixtures use invented folders and meetings only; no live folder name, meeting title or person goes into a tracked file. |
| D4 | Runs as one item in the 010 parent's `/deep:loop` graph loop. One-way decisions held by this packet: none. Stop for the operator only if the work reaches a history rewrite or new public repo, the bundle ID change, a repo or folder rename, or deletion of user data. |
| D5 | The upstream project is never repinned again; this packet carries no repin decision and changes no upstream pin. |
| D6 | Done and landing: `scripts/fork.sh build` prints its `ok` line, both runs of `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` from the final tree pass, strict validation prints `RESULT: PASSED`, and the closing `/local-skilled-alignment` report-only run is recorded in `implementation-summary.md`. Landing is commit, push to the public repository, mirror and push to the AI Systems repository, and a hidden install with `open -g -j` after `transcriber-cli` shows nothing recording. |
| D7 | The grouping is a view preference stored with `@AppStorage`; no setting is added to `settings-definitions.swift`, no database or schema changes, and no new dependency is added. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `meetings-list-layout.swift` holds `MeetingsGrouping` with date and folder cases, `MeetingsListSection`, `MeetingsListLogic.sections(meetings:grouping:folders:now:calendar:)`, the `order(today:sections:)` overload, `folderAccessoryHidden` and `groupingUnavailable`; `meetings-list-layout-tests.swift` covers Date passthrough, folder sections in folder order with Unfiled last, flat full-path headers, duplicate names, folder filter, unknown folder ids and the unknown preference fallback, and `swift test --filter MeetingsListLayoutTests` passes.
- [ ] `meetings-view.swift` reads the grouping preference through `@AppStorage` with Date as the default, draws one `TranscriberListSectionHeader` per section, adds Group by Date and Folder in the scope chip and the action panel View section, hides or disables Folder when no folder exists, hides the path accessory inside its own section, keeps the Today band above the sections, and reconciles selection across a grouping change; `meetings-navigation-tests.swift` passes.
- [ ] `specs/system/context/screenshots/decision-pages/meetings-folders/` holds six PNG frames for A, B and C at 1120 x 790 and 520 x 600 drawn from invented folders and meetings, and `TRANSCRIBER_SCREENSHOT_RENDER=1` writes the four render pages: grouped by folder, Unfiled, grouped narrow, and the action panel with the Group by rows.
- [ ] `acceptance-criteria.md` has no `Unmet` row and marks each row `Met`, `Waived` or `Superseded` with evidence; `spec.md` section 4 gives A, B and C with pros and cons, the Raycast list recommendation and chosen option C dated 2026-12-14; `plan.md` names the C build files, functions and line anchors, counts, sidebar filters, scope chip, path accessory, move flow, Today band and keyboard order, the A and B deltas, and the catalog and playbook files.
- [ ] `feature-catalog/meetings-library/meeting-folders.md` and `meetings-screen.md`, one `manual-testing-playbook/meetings-library/` scenario and a changelog note describe the Group by Date and Folder behavior; the playbook records a verdict for the folder filter plus Folder mode, search plus Folder mode, deleted folder while grouped, narrow window and VoiceOver checks; `implementation-summary.md` lists any difference from the mock and whether the optional per-folder header line is built or deferred with a reason; the catalog, anchor, playbook and convention checker counts equal the baseline in `scratch/baseline.txt`.
- [ ] `bash scripts/fork.sh build` prints its `ok` line into `scratch/build.log`; two runs of `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` from the final tree into `scratch/gate1.log` and `scratch/gate2.log` pass with zero failures, both including the `meetings-list-layout-tests.swift`, `meetings-navigation-tests.swift` and `screenshot-reference-render-tests.swift` suites; strict validation of this packet prints `RESULT: PASSED`; and `implementation-summary.md` records the closing `/local-skilled-alignment` report-only run path after landing, with every P0 and P1 finding fixed or recorded.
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
| Operator runbook | Loop context, open-question defaults and landing rules read from `specs/system/010-app-fork-improvements/wednesday-queue.md`; this packet holds no one-way decision |
| Decision status wording | `acceptance-criteria.md` still says decision pending in the AC-001 row and closure statement, while `spec.md`, `tasks.md` and `checklist.md` record option C chosen 2026-12-14; the goal follows the recorded choice C |
<!-- /ANCHOR:log -->
