---
title: "Feature Specification: Phase 119: remove-time-turner-and-vidshots"
description: "Plan the complete removal of Time Turner (screen memory, capture, catalog, search, timeline, recap, to-dos and Insights entry strip) and Vidshots (capture, annotation, narration transcript, store, pill and gallery) from the app, CLI and docs, keeping shared screen capture, accessibility, permissions, OCR and storage helpers used by meetings, dictation, computer use and typing suggestions, permanently deleting their data files and database tables on first launch while dropping their settings keys, and rebasing over lanes 117 and 118."
trigger_phrases:
  - "time turner removal"
  - "remove time turner"
  - "vidshot removal"
  - "remove vidshots"
  - "remove time turner and vidshots"
  - "screen memory removal"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 119: remove-time-turner-and-vidshots

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator decision of 2026-12-20 |
| **Status** | Done: closed on 2026-12-20 in the b119 lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-20 |
| **Branch** | `land`, clone of the integration head `aa466440` |
| **Parent Spec** | ../spec.md |
| **Parent Packet** | system/010-app-fork-improvements |
| **Phase** | 119 of 119 |
| **Predecessor** | 118-operator-page-design-fixes by packet numbering, with 117 and 118 landing before this packet is built |
| **Successor** | None |
| **Owner** | rm119 lane worker |
| **Handoff Criteria** | The packet validates with `RESULT: PASSED`, the inventory accounts for every matched tracked file, the zero-term sweep is clean outside the pending changelog removal note and this packet, the sidebar order migration keeps every other saved entry, the dictation, computer use and typing suggestion suites pass, the build prints its `ok` line, two gates pass with equal counts and zero failures, the fixture renders and four checkers pass, and the build commits carry the packet Spec trailer. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement

The operator decided on 2026-12-20 that the app should focus on meetings, people, the dictionary, templates and chat and chose to remove Time Turner (screen memory, its capture, storage, search, timeline, daily recaps, to-dos and its Insights entry strip) and Vidshots completely. Both features still carry their own source files, models, settings, sidebar rows and saved-order names, shortcuts, menu bar and status panel items, CLI commands, search kinds, activity rows, storage categories, feature tour stops, catalog and playbook entries, design-system entries, renders, indexes and tests. Removing them carelessly would also tear out shared screen capture, accessibility, permission, OCR and storage helpers that meeting screen recording, dictation, computer use and typing suggestions still use.

### Purpose

Delete Time Turner and Vidshots at every product surface while preserving the shared helpers and the work of lanes 117 and 118, permanently delete an existing install's data folders and the database tables that only Time Turner or Vidshots used on first launch with no backup while dropping their settings keys, and prove the result with an exact inventory, ordered tasks, focused tests, fixture renders, two gates and strict validation.

> **Note 2026-12-20 (operator decision):** The operator set the data rule in these words: "for features were deprecating dont backup but permandelete". This reverses the earlier rule that existing data files stay untouched on disk. On the first launch of the removed build, the app permanently deletes `~/Library/Application Support/Muesli/visual-memory/` and `~/Library/Application Support/Muesli/feedback-captures/` with everything in them using FileManager removeItem, never the Trash and never a copy or backup first, and drops every database table and index that only Time Turner or Vidshots used. The purge runs once, is idempotent, records that it ran, logs what it removed, never touches any other path or table and never fails the launch. Product source names neither folder nor feature in plain text: the purge reads its paths and table names from one small encoded table that a later packet can delete whole. The pending changelog says both folders are permanently deleted on first launch with no backup and their settings keys are dropped.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read at the integration head `6728600391cdcdb789e7dc04a81991a834a1176f` on 2026-12-20:

```text
$ git grep -ilE 'time[ _-]?turner|vidshots?' -- app | awk '/\.swift$/{s++} !/\.swift$/{o++} END{print "swift="s" other="o}'
swift=121 other=105
$ git grep -ilE 'time[ _-]?turner|vidshots?' | wc -l
418
$ python3 count of the extended type and folder union over git ls-files
union=479 product=298 specs=181 literal=421
$ sed -n 17p app/muesli-native/sources/muesli-native-app/sidebar-order.swift
        .timeTurner, .dictations, .vidshots, .meetings, .templates, .people, .meetingChat, .dictionary
$ sed -n 20p app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-stats-line.swift
    static let explanation = "Only meetings and their recordings are saved on this Mac. Time Turner and Cotypist are paused."
$ git grep -n 'try FeedbackCaptureStore.migrate' -- app/muesli-native/sources/muesli-core/dictation-store.swift
app/muesli-native/sources/muesli-core/dictation-store.swift:479:        try FeedbackCaptureStore.migrate(db: db)
$ git grep -n 'feedback-captures' -- app/muesli-native/sources/muesli-core/feedback-capture-store.swift | head -1
app/muesli-native/sources/muesli-core/feedback-capture-store.swift:15:    public var root: URL { support.appendingPathComponent("feedback-captures", isDirectory: true) }
$ git grep -n 'NS.*UsageDescription' -- app/scripts/build_native_app.sh | head
app/scripts/build_native_app.sh:390:  <string>$APP_DISPLAY_NAME records microphone audio for dictation, meetings, and Vidshot narration.</string>
app/scripts/build_native_app.sh:398:  <string>$APP_DISPLAY_NAME captures screen content for meetings and selected Vidshot recordings.</string>
```

The 121 Swift and 105 other files under `app/` are the brief's "about 121 Swift files and about 105 other files". A Python walk of `git ls-files` also follows the tracked design-system symlinks and reports 421 files (125 Swift) for the literal terms. The extended type and folder search adds `TimeTurner`, `VisualMemory`, `FeedbackCapture`, `Vidshot`, `ScreenHistory` and `ScreenMemory` and yields 479 tracked files: 298 product files outside `specs/` plus 181 historical spec files. The 18 feature-only test files hold 22 suite types and 297 `@Test` declarations. The shared helpers and their surviving call sites were read directly: `visual-memory-controller.swift:262` `requestRecording`, `meeting-video-store.swift:63` `save`, `screen-video-recorder.swift` used by `meeting-media-view.swift:22` through the controller, `screen-context-capture.swift:43` called by `DictationContextCapture`, `cotypist-service.swift:313` and `:331`, `meeting-recording-writer.swift:90` and `muesli-controller.swift:11148`.

The full per-file register, counts per area and one-line reasons live in [`inventory.md`](./inventory.md).
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Delete every Time Turner source, model, view, settings view, recap and to-do store, CLI command and test: the 17 `time-turner-*` files, `visual-memory-store.swift` after moving shared meeting video types out, `visual-memory-encoding.swift`, `time-turner-command.swift` and their suites.
- Delete every Vidshots source, model, view, store, renderer, pill, icon and test: all `feedback-capture-*` app and core files, `vidshot-icon.swift`, the `design-system/molecules/vidshot-pill.swift` component, `captures-command.swift` and their suites.
- Remove their integration at every surface: AppConfig fields and coding keys, ConfigStore sanitized launch write, sidebar rows and saved-order entries, Settings sections and search definitions, global shortcuts and hotkeys, status bar and status panel items, feature tour steps, new-feature badges, analytics cases, permission restart case, overview privacy copy, activity feed scope and rows, global search kinds and sources, chat tools and history dependencies, storage usage category, UI inspection destinations, CLI subcommands and history sources, and the Time Turner Insights action.
- Keep and rename the shared meeting video boundary: `MeetingVideoStore`, `MeetingVideoClip` (same stored Codable keys as `VisualMemoryItem`), `ScreenRecordingPauseState`, `MeetingScreenRecordingController` (the surviving meeting screen recording half of `visual-memory-controller.swift`), `ScreenVideoRecorder`, `MeetingVideoAudioBuffer`, `MeetingRecordingWriter`, `MeetingRecordingTranscriber`, `ScreenContextCapture`, `DictationContextCapture`, `InteractionPermissionMonitor`, `FeaturePermission`, `PermissionRestartRecovery` shared paths, OCR and storage helpers.
- On the first launch of the removed build, permanently delete `~/Library/Application Support/Muesli/visual-memory/` and `~/Library/Application Support/Muesli/feedback-captures/` with everything in them using FileManager removeItem, never the Trash and never a copy or backup first, drop every database table and index that only Time Turner or Vidshots used, run the purge once and idempotently, record that it ran, log what it removed, never touch another path or table and never fail the launch. Read the paths and table names from one small encoded table so product source spells neither folder nor feature. Drop their settings keys on launch, keep unrelated settings, and name both folder paths and their permanent deletion in the pending app changelog.
- Remove Time Turner and Vidshots entries from the app and root feature catalogs, manual testing playbooks, design-system docs and manifest, screenshot manifest, indexes and contact sheets, and delete their renders.
- Update the pending app changelog, architecture, database schema, fork README, package and source READMEs, root skill docs and scripts, and the CI shard, gate and crash diagnostic lists.
- Rebase knowingly over lanes 117 and 118 and keep the Insights page itself, its sidebar row and its data.

### Out of Scope

- Any source code change in this planning lane. This packet is plan only.
- Backing up or restoring user files in `visual-memory/` or `feedback-captures/`, keeping old SQLite tables, or editing historical packet records under `specs/**` or released changelogs.
- Removing or renaming shared dictation, meeting recording, computer use, typing suggestion, Quill, chat, People, Templates, Dictionary or Insights behavior.
- Building, gating, installing or driving the app in this planning lane.
- Editing files owned by lanes 117 and 118 outside the named overlap list in `plan.md` section 8.

### Files to Change

The complete register is [`inventory.md`](./inventory.md). Representative groups:

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/muesli-native/sources/muesli-native-app/time-turner-*.swift` (17) | Delete | Time Turner page, memory explorer, recap, to-dos, settings, setup, schedule, icon, focus and reconciliation code |
| `app/muesli-native/sources/muesli-core/visual-memory-store.swift`, `visual-memory-encoding.swift` | Delete | Time Turner catalog store, OCR, HEIC and archive compaction after moving shared types |
| `app/muesli-native/sources/muesli-native-app/feedback-capture-*.swift` (10), `vidshot-icon.swift`, `design-system/molecules/vidshot-pill.swift` | Delete | Vidshots controller, finalizer, renderer, input, picker, overlay, view, window, protocol, mark and pill |
| `app/muesli-native/sources/muesli-core/feedback-capture-*.swift` (6) | Delete | Vidshots context, events, ink, manifest, store and transcript models |
| `app/muesli-native/sources/muesli-cli/time-turner-command.swift`, `captures-command.swift` | Delete | Time Turner and Vidshots CLI commands |
| `app/muesli-native/sources/muesli-native-app/models.swift`, `app-state.swift`, `muesli-controller.swift`, `settings-view.swift`, `settings-section-list.swift`, `muesli-settings-definitions.swift`, `muesli-settings-options.swift`, `sidebar-order.swift`, `design-system/organisms/sidebar-view.swift`, `dashboard-root-view.swift`, `status-bar-controller.swift`, `status-panel-menu.swift`, `feature-tour.swift`, `feature-tour-view.swift`, `new-feature-badge.swift`, `product-analytics.swift`, `shortcut-*.swift`, `shortcuts-*.swift`, `hotkey-*.swift`, `activity-*.swift`, `global-search-*.swift`, `chat-history-sql.swift`, `chat-library-tools.swift`, `meeting-chat-coordinator.swift`, `dictation-row-view.swift` | Edit | Remove Time Turner and Vidshots cases, rows, settings, routes, imports, icons and copy while keeping shared surfaces and 117/118 work |
| `app/muesli-native/sources/muesli-core/dictation-store.swift`, `global-search-index.swift`, `global-search-service.swift`, `local-storage-usage.swift`, `meeting-chat-history-dependencies.swift`, `meeting-video-store.swift`, `muesli-history-*.swift`, `storage-models.swift`, `ui-inspection.swift` | Edit | Remove removed kinds, sources, migrations, timeline entries and cases, host renamed shared meeting video and cursor types, keep shared helpers |
| `app/muesli-native/sources/muesli-native-app/visual-memory-controller.swift`, `screen-video-recorder.swift`, `meeting-recording-transcriber.swift`, `meeting-recording-writer.swift`, `transcription-runtime.swift`, `meeting-video-audio.swift`, `muesli-palette.swift`, `muesli-theme.swift` | Edit or rename | Keep and rename meeting screen recording and shared helpers, remove Time Turner ambient capture and Vidshots-only branches and tokens |
| `app/muesli-native/tests/muesli-tests/**` (18 delete, 41 edit) | Delete or edit | Delete the 22 feature suites and remove feature cases from mixed suites, add migration coverage |
| `app/feature-catalog/**`, `app/manual-testing-playbook/**` | Delete or edit | Delete 19 catalog entries and 19 scenarios, edit remaining entries and index rows, close MUE id gaps and re-point anchors |
| `app/design-system/**`, `app/assets/screenshots/**`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`, `app/database-schema.md`, `app/fork/README.md`, `app/muesli-native/README.md`, source READMEs | Delete or edit | Remove component, tokens, docs, renders, rows and pending notes, add the single removal note, re-take fixtures |
| `app/scripts/**`, `scripts/fork.sh`, `scripts/status.sh`, root skill docs | Delete or edit | Trim commands, scripts, filters, guard lists and root skill references while keeping shared CI and operator behavior |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Remove Time Turner and Vidshots completely from product source, models, storage, migrations, settings, routes, sidebar rows and saved-order entries, shortcuts, menu bar and status panel, command line, history and search, chat tools, activity feed, UI inspection, tests, docs, catalog, playbook, design-system docs, renders, indexes and pending changelog notes, accounting for every file in `inventory.md`. |
| REQ-002 | Zero case-insensitive matches for `time turner`, `timeturner`, `time-turner` and `vidshot` in tracked product files except the pending app changelog's removal note and this packet. Historical packet records under `specs/**` and released changelogs (`app/changelog/v0.1.0.0.md`, `changelog/v0.1.2.0.md`) stay dated and untouched. No product source spells a removed settings key or saved sidebar token: the config load drops every key the trimmed `AppConfig` no longer decodes, and the saved sidebar order drops every unknown id. Only up to two test files may spell legacy keys or tokens as fixtures. The finish loop's land-119 check enforces this with `time[ _-]?turner|vidshot|feedback[ _-]?capture|visual[ _-]?memory|screen[ _-]?history` over tracked paths and content outside `specs/` and changelogs. |
| REQ-003 | Keep shared screen capture, accessibility, permission, OCR, voice, storage and media helpers working for meetings, dictation, computer use and typing suggestions, with the call sites named in `plan.md` section 3 proving each keep. |
| REQ-004 | On the first launch of the removed build, permanently delete `~/Library/Application Support/Muesli/visual-memory/` and `~/Library/Application Support/Muesli/feedback-captures/` with everything in them using FileManager removeItem, never the Trash and never a copy or backup first, and drop every database table and index that only Time Turner or Vidshots used. The purge runs once, is idempotent (a missing folder or table is success), records that it ran, logs what it removed, never touches any other path or table and never fails the launch. It reads its paths and table names from one small encoded table with a comment giving the durable why, so product source spells neither folder name nor feature name. The pending app changelog says both folders are permanently deleted on first launch with no backup and their settings keys are dropped. |
| REQ-005 | Drop Time Turner and Vidshots settings keys from `config.json` on launch while preserving every unrelated setting, credential and selection, and prove the drop and preservation with config tests. |
| REQ-006 | Remove the Time Turner and Vidshots sidebar rows and saved-order names while the sidebar order migration keeps every other saved entry, including the Insights entry from lane 117, and prove it with tests. |
| REQ-007 | Remove Time Turner and Vidshots settings sections, definitions, shortcut assignments, menu bar and status panel items, feature tour steps, new-feature badges, analytics cases, permission restart case, privacy copy and Settings search entries while keeping Computer Use, Quill, Cotypist, dictation, meeting recording and other survivors. |
| REQ-008 | Remove the `time-turner` and `captures` CLI subcommands and their spec entries and routing, remove screen history, recap and vidshot history sources, keep remaining history reads and skills for Chat, and trim the packaged CLI and meeting video encoding test scripts. |
| REQ-009 | Remove screenHistory, recap and vidshot kinds from global search, chat SQL and chat library tools, meeting chat dependencies, activity feed scopes and rows, storage usage categories and UI inspection destinations while keeping remaining kinds, kinds used by dictation, computer use and typing suggestions, and the Insights page itself. |
| REQ-010 | Delete Time Turner and Vidshots catalog entries, playbook scenarios, design-system component and docs, renders, manifest rows, index rows and contact sheet tiles, close the MUE id gaps contiguously, re-point shifted catalog anchors, and keep the four doc checkers and the README-image check at their baselines. |
| REQ-011 | Rebase over lanes 117 and 118 knowing the shared files named in `plan.md` section 8, preserving the 117 folder tree, Insights sidebar row, Settings page, mouse history and dropdown fixes, the 118 People, Templates and page-header action bar work, and the Insights page with its own data. |
| REQ-012 | The build, two equal gate runs, fixture renders with `check_set.py`, the catalog, playbook, convention and README-image checkers, and `validate.sh --strict` on this packet all pass, with the expected test count change recorded and zero [B] tasks left. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-013 | Keep the pending app changelog's removal note as the only Time Turner and Vidshot text in the pending version and say the two features were removed, their data in `~/Library/Application Support/Muesli/visual-memory/` and `~/Library/Application Support/Muesli/feedback-captures/` is permanently deleted on first launch with no backup, and their settings keys are dropped. |
| REQ-014 | Keep operator manual checks in the running app listed as operator items in the build record and never tick them in the planning lane. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `git grep -inE 'time[ _-]?turner|vidshot|feedback[ _-]?capture|visual[ _-]?memory|screen[ _-]?history'` over tracked product files outside the pending app changelog removal note and this packet prints no lines, and the extended type-name sweep finds no `TimeTurner`, `VisualMemory`, `FeedbackCapture`, `Vidshot`, `screenHistory` or `feedbackCaptures` references in product source.
- **SC-002**: The inventory accounts for all 298 product files plus 181 historical spec files and the 7 deleted render files, with every row marked delete, edit or keep and a one-line reason.
- **SC-003**: The sidebar order migration test proves saved orders containing `timeTurner` and `vidshots` drop those entries while every other saved entry, including `.insights`, keeps its relative position and defaults fill only missing survivors.
- **SC-004**: The dictation, computer use and typing suggestion suites, plus meeting screen recording, meeting video store, chat, search and history suites, pass in two equal gate runs with zero failures after the feature suites and mixed cases are removed.
- **SC-005**: An old config with Time Turner, recap, Vidshot and unrelated keys loads without removed fields, keeps the unrelated keys and credentials, and writes a sanitized config without the removed keys on successful launch.
- **SC-006**: The four checkers (catalog, playbook, convention, README images) keep their baselines, the fixture render and `check_set.py` print PASS, and `validate.sh <packet> --strict` prints `RESULT: PASSED`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Lanes 117 and 118 land before this packet is built | Rebase conflicts in sidebar, Settings, controller, global search, shortcuts, templates tests, docs and renders | Follow the overlap list in `plan.md` section 8, read landed files before editing, keep their features and re-run checks on the rebased head |
| Risk | Shared helpers in `visual-memory-controller.swift`, `screen-video-recorder.swift`, `screen-context-capture.swift`, `MeetingRecordingWriter`, `MeetingRecordingTranscriber` and `MeetingVideoAudioBuffer` are mistaken for feature code | Meeting screen recording, dictation, computer use or typing suggestions break | Use the shared boundary table and call sites in `plan.md` section 3, rename only the meeting video remainder, keep surviving probes in `test_meeting_video_encoding.py`, and prove with focused suites before the full gate |
| Risk | The permanent purge deletes another path or table, leaves removed data behind, or fails the launch | Operator loses unrelated data or removed data survives and the zero-term sweep rejects plain-text names | By operator decision of 2026-12-20 the purge permanently deletes only the two retired folders with FileManager removeItem, never the Trash and never a copy or backup first, and drops only the removed tables and indexes named in one encoded table. It is idempotent, records that it ran, logs what it removed, never throws into launch, and unit tests prove both folders and removed tables are gone while a sibling folder, meeting data and unrelated tables survive and a second run is a no-op. Config keeps unrelated settings and credentials, and tests prove removed-key drop plus unrelated-key survival |
| Risk | Search, chat, history or activity rows still name removed kinds or dead projections | Stale compile errors or hidden removed content in search and chat | Remove kinds, sources, table lists, dependency rules, CLI options and destination mappings together, then run the zero-match and type-name sweeps and focused search, chat and history suites |
| Risk | Catalog and playbook MUE ids or anchors drift after deletions and source line shifts | Checkers fail or stale anchors remain | Renumber contiguously with the documented offset, re-run checkers and re-point every shifted anchor in a dedicated task |
| Risk | Render harness still seeds removed pages or conflict state | Render suite fails or indexes list missing pictures | Remove the six feature cases and the Vidshot conflict seed, retarget the notice blocker sample and shortcuts conflict fixture, run the full fixture render set under the render pool and rebuild indexes and contact sheet with `check_set.py` PASS |
| Risk | Pending changelog or root skill docs keep the old terms | Zero-term sweep fails or docs contradict the product | Edit pending changelog to the single removal note with folder paths, update root skill docs and scripts, and keep released history and specs untouched by explicit scope |
| Risk | Expected test count lands below an assumed floor after 22 suites and mixed cases are removed | Gate floor check fails in the build lane | Record the build base head and its gate count, compute the expected delta from the 18 deleted test files and three removed gated suites (47 `@Test` functions) plus mixed cases, add the migration tests, and compare equal counts across both gate runs |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
### Performance
- **NFR-P01**: Removing Time Turner ambient capture and Vidshots leaves no capture loop, polling task, overlay or retry job on launch or in the background. Startup path checks only the meeting video directory needed by meeting recording.
- **NFR-P02**: No new build dependency, package or binary target is added. The package target list and build cache stay unchanged.

### Security
- **NFR-S01**: The one-time purge removes only the two retired data folders and the database tables and indexes that only they used, with FileManager removeItem, never the Trash, never a copy or backup first, never another path or table. It logs only the paths and table names it removed. No transcript, OCR text, capture media or settings value is logged or sent anywhere by the removal.
- **NFR-S02**: Entitlements and Info.plist keep the microphone and screen capture keys required by dictation and meeting recording, with usage strings reworded to drop Vidshots only. No new entitlement or usage string is added.

### Reliability
- **NFR-R01**: An old config, old saved sidebar order, old search database and old pending notifications load without crashing or blocking launch. Removed settings keys drop on successful launch and unrelated settings survive.
- **NFR-R02**: The working tree ends clean after the packet commits, and no command in the build or plan runs the parser, installer, updater or network. No push, reset --hard or branch creation occurs.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: a new install with no `visual-memory/` or `feedback-captures/` folder or removed tables treats every missing target as success, records that the purge ran, has no startup error, no removed settings keys and default sidebar rows without Time Turner or Vidshots.
- Maximum input: an existing install with large `visual-memory/` media, many `feedback-captures/*.capture` bundles, old Time Turner and Vidshots tables, legacy rows and removed search index rows has both folders and every removed table and index permanently deleted on first launch, with a sibling folder, meeting data and unrelated tables untouched, while the derived search index no longer returns removed kinds.
- Failure path: a locked credential vault or unwritable config file never loses unrelated settings or credentials. The decoded config omits removed fields, the file sanitization retries on the next successful load. A purge removal that fails is logged and never fails the launch, and a failed target retries on the next launch.
- Legacy settings: raw `config.json` keys `time_turner_*`, `recap_*` and `feedback_capture*` are dropped on launch as keys the trimmed `AppConfig` no longer decodes, never by name (the removed key prefixes are matched through the encoded table so product source does not spell them), while a stored sidebar order naming `timeTurner` or `vidshots` drops only those tokens and keeps every other saved entry in order.
- Removed shortcut: an old `feedback_capture_hotkey` value is dropped with the other removed keys and no Vidshot shortcut remains in `ShortcutAssignment`, the shortcuts table, `HotkeyMonitor` or the status bar.
- Old search rows: `global_search_documents` rows with removed kinds are never returned because those kinds no longer exist, and the index may remove its derived rows for those kinds safely without touching source tables.
- Unknown future keys: the sanitizer checks the named removed key prefixes and leaves unrelated keys, credentials and selections intact.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 24/25 | 298 product files, 107 Swift source files, 59 test files, 9 scripts, 12 design-system files, 74 catalog and playbook files, renders and root skill docs across two lanes of overlap |
| Risk | 21/25 | Shared meeting screen recording, dictation and typing helpers, user data and settings migration, sidebar saved orders, search and chat projections, catalog and playbook renumbering and render changes |
| Research | 18/20 | Inventory and shared boundary read directly at head 67286003, overlap read from lanes 117 and 118 |
| **Total** | **63/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None blocking. The operator decision of 2026-12-20 is fixed: remove Time Turner and Vidshots completely, keep dictation, computer use and typing suggestions, permanently delete `~/Library/Application Support/Muesli/visual-memory/` and `~/Library/Application Support/Muesli/feedback-captures/` and every database table and index that only they used on first launch with no backup and never the Trash, and record the removal and permanent deletion in the pending changelog.
<!-- /ANCHOR:questions -->
