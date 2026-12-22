---
title: "Acceptance Criteria: remove-time-turner-and-vidshots"
description: "The criteria this packet must satisfy before it may close, each met, deferred to the operator with a reason, or superseded."
trigger_phrases:
  - "time turner removal acceptance criteria"
  - "remove time turner acceptance criteria"
  - "vidshot removal acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Remove Time Turner and Vidshots from the app, the CLI and their docs

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/119-remove-time-turner-and-vidshots` |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-20 in the b119 lane, manual checks in the running app deferred to the operator |
| **Date** | 2026-12-20 |
| **Evidence** | `inventory.md`, `plan.md`, `tasks.md`, `spec.md` and the build lane logs named in each row |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the tracked tree at build head, When `inventory.md` is read against it, Then every tracked product file and historical spec file that matched the literal or extended search is accounted for with delete, edit or keep and a one-line reason, including the 298 product files, 181 historical spec files and 7 deleted render files | `inventory.md` counts and reconciliation log, T002 and T050 | Met | - |
| AC-002 | REQ-002 | Given all tracked product files after removal, When `git grep -inE 'time[ _-]?turner|vidshot|feedback[ _-]?capture|visual[ _-]?memory|screen[ _-]?history'` runs outside the pending app changelog removal note and this packet, Then it prints no line, and the extended type-name sweep finds no `TimeTurner`, `VisualMemory`, `FeedbackCapture`, `Vidshot`, `screenHistory` or `feedbackCaptures` reference in product source, while historical `specs/**`, `app/changelog/v0.1.0.0.md` and `changelog/v0.1.2.0.md` stay excluded records | T050 zero-term and type-name sweep logs | Met | - |
| AC-003 | REQ-003 | Given the shared helper boundary in `plan.md` section 3, When `screen-context-capture.swift`, `meeting-video-store.swift`, `meeting-screen-recording-controller.swift`, `screen-video-recorder.swift`, `meeting-video-audio.swift`, `meeting-recording-writer.swift`, `meeting-recording-transcriber.swift`, `transcription-runtime.swift`, `interaction-permission-monitor.swift`, `permission-restart-recovery.swift`, `transcriber-history-*.swift`, `local-storage-usage.swift`, `global-search-*.swift` and shared theme roles are read, Then each kept helper names its surviving call site and only feature-specific callers are removed | `plan.md` section 3 table and T004 and T051 focused runs | Met | - |
| AC-004 | REQ-004 | Given an existing install with `~/Library/Application Support/Skilled Transcriber/visual-memory/` and `feedback-captures/` files and removed database tables, When the removed build launches for the first time, Then both folders with everything in them are permanently deleted using FileManager removeItem, never the Trash and never a copy or backup first, every database table and index that only Time Turner or Vidshots used is dropped, the purge reads its paths and table names from one encoded table so product source spells neither folder nor feature, it runs once, is idempotent, records that it ran, logs what it removed, never touches another path or table and never fails the launch, while unit tests on a temporary support directory and database prove both folders and removed tables are gone, a sibling folder, meeting data and unrelated tables survive, and a second run is a no-op, and the pending changelog says both folders are permanently deleted on first launch with no backup and their settings keys are dropped | `plan.md` User Data Handling, `RetiredFeatureCleanupTests`, T021, T032 and T044 | Met | - |
| AC-005 | REQ-005 | Given a stored `config.json` with Time Turner, recap and Vidshot keys plus unrelated settings and credentials, When `ConfigStore.load()` runs successfully, Then the decoded config carries no removed feature, the stored file is written without the removed keys on that launch, and every unrelated key, credential, template and selection survives | `ConfigStoreTests.removedTimeTurnerAndVidshotKeysDropOnLoad`, T020, T031 and T032 | Met | - |
| AC-006 | REQ-006 | Given a saved sidebar order containing `timeTurner` and `vidshots` plus other saved entries including `.insights`, When `SidebarOrder.tabs(from:)` and sections resolve, Then both removed ids drop out, every other saved entry keeps its relative position, `.insights` remains in Capture as landed by 117, and only missing surviving defaults append | `SidebarSectionTests.savedSidebarOrderDropsRemovedRowsAndKeepsEveryOtherEntry`, T022, T031 and T032 | Met | - |
| AC-007 | REQ-007 | Given Settings, Shortcuts, menu bar, status panel, feature tour, new-feature badges, analytics and permission restart recovery, When they are searched, Then no Time Turner or Vidshots section, setting definition, search row, global shortcut, menu item, tour step, badge, analytics case, permission case or privacy explanation remains, and Computer Use, Quill, Cotypist, dictation, meeting recording, models and the four surviving global shortcuts still work | T024, T025, T026, focused settings, shortcuts, config and permission suites | Met | - |
| AC-008 | REQ-008 | Given `transcriber-cli` and its companion scripts, When the CLI runs `spec` and history commands, Then no `time-turner` or `captures` subcommand, spec entry, routing case, screen history source or vidshot history source remains, remaining history reads and skills still work for Chat, `test_time_turner_cli.py` is deleted, `test_packaged_cli.sh` passes, and `test_meeting_video_encoding.py` keeps its meeting probes passing | T028, T033, `TranscriberCLITests`, packaged CLI smoke and meeting video encoding script | Met | - |
| AC-009 | REQ-009 | Given global search, chat SQL, chat library tools, meeting chat dependencies, activity feed, storage usage and UI inspection, When each is searched and queried, Then `.screenHistory`, `.recap` and `.vidshot` kinds, tables, rules, actions, rows, the `feedbackCaptures` category and removed destinations are gone, remaining kinds and dictation, computer use and typing suggestion behavior still work, and the Insights page keeps its own data and layout | T026, T027, T028, `GlobalSearchTests`, `GlobalSearchWorkerTests`, `MeetingChat*`, `MeetingsActivity*`, `InsightsTests`, `UIInspectionTests` | Met | - |
| AC-010 | REQ-010 | Given the feature catalog, playbook and design system, When their checkers run, Then the 19 Time Turner and Vidshots catalog entries and 19 matching playbook scenarios are deleted, later MUE ids are contiguous, remaining entries and index rows are edited, shifted anchors are re-pointed, the Vidshot pill component folder, manifest entry, docs, tokens and feedback palette constants are gone, and `check_catalog_anchors.py` and `check_playbook_scenarios.py` print `violations=0` with counts down by 19 | T040, T041, T043, T046, checker output | Met | - |
| AC-011 | REQ-010 | Given the screenshot library and harness, When the fixture render set is run under the render pool, Then the six feature renders and the Vidshot conflict render are deleted, harness cases and fixtures are updated, the full fixture render set is re-taken with fixture data only, both indexes and contact sheets are rebuilt, `app/scripts/check_set.py app/assets/screenshots` prints `RESULT: PASS` with no blank or unlinked picture, and `check_readme_images.py --root .` prints `RESULT: PASS` | T045 render log and checker output | Met | - |
| AC-012 | REQ-011 | Given the landed 117 and 118 heads, When removal edits are rebased, Then the files named in `plan.md` section 8 were read first, the 117 folder tree, Insights row, Settings page, mouse history and dropdown fixes and the 118 People table, Templates layout and page-header action bar still pass their suites, the Insights page itself still keeps its own data and layout, and any new overlap is recorded in the build summary | `plan.md` section 8, `operator-navigation-tests.swift`, `people-table-tests.swift`, `action-bar-header-tests.swift`, `meeting-templates-page-tests.swift`, focused and gate runs | Met | - |
| AC-013 | REQ-012 | Given the final tree, When the focused suites and two full gate runs execute, Then the dictation, computer use and typing suggestion suites pass, the build log prints the fork `ok` line and `build exit=0`, both gates exit 0 with zero failures and equal test counts at or above the measured post-removal floor, and the recorded base-to-final delta matches the expected change from the 22 deleted suite types, 18 deleted test files, 3 deleted gated suites holding 47 test declarations, mixed cases removed and added migration tests | T051, T052 build and gate logs | Met | - |
| AC-014 | REQ-012 | Given the final tree and packet, When strict validation and git status run, Then `validate.sh <packet> --strict` prints `RESULT: PASSED`, the four checkers print zero violations and PASS, the convention checker prints `violations=0`, and `git status --porcelain` prints nothing | T053 validator, checker and status output | Met | - |
| AC-015 | REQ-013 | Given the pending app changelog `app/changelog/v0.1.1.0.md`, When it is read after editing, Then every Time Turner and Vidshot note is gone except one removal note saying both features were removed, that their data in `~/Library/Application Support/Skilled Transcriber/visual-memory/` and `~/Library/Application Support/Skilled Transcriber/feedback-captures/` is permanently deleted on first launch with no backup, and that their settings keys are dropped, while released `app/changelog/v0.1.0.0.md` and `changelog/v0.1.2.0.md` keep their history | T044 and zero-term sweep evidence | Met | - |
| AC-016 | REQ-014 | Given an installed build, When the operator checks the surviving sidebar, Settings, Shortcuts, Dictations, People, Templates, chat, meeting screen recording, dictation, computer use, typing suggestions and Insights by hand, Then the manual rows pass or are recorded as operator items | Build lane operator manual rows in its implementation summary | Deferred to the operator | Manual checks need the installed app and neither the planning lane nor the build lane drives or installs the app. |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

AC-001 to AC-015 are the automated closure gate and AC-016 is the operator manual pass. The build lane marked each automated row Met on 2026-12-20 with the cited evidence: the build log and both gate logs at code head `528f62a7eecbf39b062725fb817b59dcb6d18cbe`, the checker outputs, the render log and the sweeps named in `implementation-summary.md`. AC-004 was amended on 2026-12-20 for the operator decision that removed features are permanently deleted with no backup, and the purge and its tests implement that rule. AC-016 stays Deferred to the operator: the manual checks need the installed app, which neither the planning lane nor the build lane installs or drives, and they are listed as operator items in the build summary.
<!-- /ANCHOR:closure -->
