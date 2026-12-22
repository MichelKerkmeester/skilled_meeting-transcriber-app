---
title: "Goal: Phase 82: today-finished-meetings-collapse"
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
    packet_pointer: "system/010-app-fork-improvements/082-today-finished-meetings-collapse"
    last_updated_at: "2026-12-16T05:03:43Z"
    last_updated_by: "create-goal"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-082-today-finished-meetings-collapse"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Phase 82: today-finished-meetings-collapse

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Collapse the finished meetings of the Today band into one quiet Finished (N) disclosure with compact single-line rows when expanded, so live and upcoming meetings keep full card size and visual priority, and prove the state, keyboard and VoiceOver behavior, edge cases, 059 and 068 compatibility, renders, docs and records.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Q1, Q2 and Q5 take the packet's recommended defaults: finished means `.completed` and `.noteOnly` only, while `.live`, `.upcoming`, `.processing` and `.failed` keep full `TodayCardView` cards; expansion is local `MeetingsView` state keyed to the day and collapsed by default, with no `@AppStorage`, setting or stored field; expanded rows show at most the five most recent finished meetings in time order plus one quiet overflow line naming the rest. |
| D2 | Q3, Q4, Q6, Q7 and Q8 take the packet's recommended defaults: active full cards render first in time order, then one quiet full-width `Finished (N)` disclosure and the day line; a zero-upcoming day keeps the header, count line, `Next: ...` line when a later event exists and the collapsed disclosure, and never shows "Nothing today yet"; a just-ended meeting stays a full processing card and then joins the finished group on completed or note-only, with no grace timer; Command-T keeps 059's live and next-not-ended targets and "next meeting" hint, else expands the finished group and selects its latest finished row; active card size, grid and header count wording stay, and finished day-line spans draw quieter. |
| D3 | This packet runs inside the one `/deep:loop` graph loop owned by `010-app-fork-improvements`. It holds no one-way decision: it rewrites no history, creates no new public repo, changes no bundle ID, renames no repository or folder, and deletes no user data. Those stop the loop for the operator. |
| D4 | The upstream project is never repinned again, and this packet carries no repin decision. |
| D5 | Done means `bash scripts/fork.sh build` prints its `ok` line, both runs of `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` pass from the final tree, strict packet validation prints `RESULT: PASSED`, and the closing `/local-skilled-alignment` report-only run is recorded in `implementation-summary.md`. Landing is the commit, its push to the public repository, the AI Systems mirror and push, and a hidden install with `open -g -j` after a `transcriber-cli` no-recording check shows nothing recording; a live recording defers the install and records it. |
| D6 | Scope is the Today band's finished group only. 059's next-meeting target rule and "next meeting" wording are preserved and only its last-card fallback changes; 068 action rows, Stop warning and hit routing stay intact; 062 capture control and 064 overlay are untouched; no stored field, setting, schema, migration or data change; `transcriber-app/design-system/` stays untouched, including `styles/raycast/DESIGN.md` and `styles/mapping.md`. |
| D7 | Fixtures and privacy: renders use invented meetings only, with synthetic `CFFIXED_USER_HOME` and `TRANSCRIBER_SCREENSHOT_RENDER=1`; no real meeting, person, email or local screenshot enters a fixture, log, image, doc or commit; no read of `meeting-notes/`, `config.json`, `local-settings.json` or the Skilled Transcriber and CleanShot Application Support folders. |
| D8 | Tests live in the already-filtered `TodayOverviewTests`, `TranscriberListSelectionTests` and `ScreenshotReferenceRenderTests`; no new suite is added and `scripts/fork.sh` `TEST_FILTERS` is unchanged. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `transcriber-app/native/sources/native-app/today-finished-group.swift` exists and holds the pure grouping rule with no SwiftUI view, controller or stored state; `swift test --package-path transcriber-app/native --filter TodayOverviewTests` passes for every `MeetingStatus`, active-first time order, no disclosure when no meeting is finished, zero upcoming, seven finished giving count 7 with five rows and two remaining, the live to processing to completed or note-only transition, and Command-T for live, upcoming and only-finished days.
- [ ] `swift test --package-path transcriber-app/native --filter TranscriberListSelectionTests` passes for collapsed and expanded selection order (active cards, disclosure, expanded finished rows only while open, then list rows), disclosure toggle by click, Return and Space, Return on a finished row opening the meeting, selection reconciliation and focus return when a row collapses, Command-T with the 059 rule, and 068 resolver and hit-routing tests with unchanged expectations; no finished row exposes Stop, a join action or a capture control.
- [ ] `meetings-today-overview.swift` draws active full cards first and one quiet full-width `Finished (N)` disclosure below them, with no disclosure when nothing is finished and no full-size finished card; expanded rows are compact single-line rows with time, title, duration and a neutral badge, no card surface, border or action row; the disclosure is one combined accessibility element named `Finished, N meetings` with collapsed or expanded value, hint and default toggle action, visible rows read title, time, duration and state in order, hidden rows are absent, and focus returns to the disclosure when a focused row collapses; `scratch/manual-after.md` records the keyboard and VoiceOver pass with invented disposable data, including zero-upcoming and many-finished days never showing "Nothing today yet".
- [ ] `ScreenshotReferenceRenderTests` runs with synthetic `CFFIXED_USER_HOME` and `TRANSCRIBER_SCREENSHOT_RENDER=1` and writes the five non-blank pages `02e-meetings-today-finished.png`, `02f-meetings-today-finished-expanded.png`, `02g-meetings-today-finished-only.png`, `02h-meetings-today-finished-many.png` and `02i-meetings-today-finished-narrow.png` under `transcriber-app/assets/screenshots/screens/dark/`, every changed existing Today page has a named reason, and `transcriber-app/assets/screenshots/screens/index.md` and `contact-sheet.html` list the new pages and counts from the manifest with `check_set.py` passing.
- [ ] `bash scripts/fork.sh build` prints its `ok` line into `scratch/build.log`; two runs of `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` from the final tree into `scratch/gate1.log` and `scratch/gate2.log` pass with zero failures and the same suite and test totals, both including `TodayOverviewTests`, `TranscriberListSelectionTests` and `ScreenshotReferenceRenderTests`; the catalog anchor, playbook and convention checker counts equal `scratch/baseline.txt`.
- [ ] The Today overview catalog, meetings list keyboard catalog, playbook scenario MUE-268 and one pending changelog line under `transcriber-app/changelog/` name the finished collapse and upcoming priority; `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/082-today-finished-meetings-collapse --strict` prints `RESULT: PASSED`; every `acceptance-criteria.md` row is `Met`, `Waived` or `Superseded`; every `tasks.md` task is `[x]`; no em dash, real meeting, person, email, secret or local screenshot appears in the packet, fixtures, logs, images, docs or commits; and no forbidden path was read.
- [ ] After landing, `/local-skilled-alignment` report-only runs from the repository root on the landed commits, `implementation-summary.md` names its report path and every P0 and P1 finding outcome, the packet's commits are pushed to the public repository, they are mirrored and pushed to the AI Systems repository `AI Systems/Skilled Transcriber Meeting Transcriptions`, and the app was installed hidden with `open -g -j` after `transcriber-cli` showed nothing recording.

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
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-16 with operation `child`, from this packet's `spec.md`, `plan.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md` and the operator runbook `wednesday-queue.md` |
| Build and verification | Pending | Not started |

### Deviations and findings

| Item | Note |
|------|------|
| Source documents | Authored from the planning packet as it stands on 2026-12-16; no `decision-record.md` is present. Amend this goal if the packet documents change. |
<!-- /ANCHOR:log -->
