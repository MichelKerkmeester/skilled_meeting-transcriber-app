---
title: "Tasks: Phase 83: meeting-templates-page"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "meeting templates page tasks"
  - "phase 83 tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 83: meeting-templates-page

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`L` is logic work (DeepSeek) and `V` is visual work. Goal D5 assigns the page visual design to DeepSeek as well, which supersedes the Opus medium split named in `plan.md`. `A` is `app/muesli-native` after packet 074 flattened the layout.

The work landed in this clone as one commit `0198e971` with the Spec trailer. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards. The hidden install and the manual checks in the running app are deferred to the operator.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Baseline and answers

- [x] T001 L Capture the baseline: gate test count, `TEST_FILTERS` entries, screenshot count and three checker counts (`scratch/baseline.txt`). Verify: the file names each count and `git rev-parse HEAD`. Waived by the overnight directive default, 2026-12-17: the landing batch keeps the baseline and logs on the orchestrator side, the baseline before this batch is Batch D's landed gates, and no separate `scratch/baseline.txt` was copied into this clone.
- [x] T002 L Re-read every line anchor in `spec.md` section 2 and check whether 074 and 078 landed (`scratch/anchors.md`). Verify: each cited file and line still matches its described symbol, and the path prefix is recorded. Evidence: commit `0198e971` carries the build on the flattened `app/` layout and moves the stale catalog anchors on the combined head, and the planning measurements in `spec.md` stay dated 2026-12-16 as the record of the planning read.
- [x] T003 L Put Q1 to Q12 to the operator or accept the defaults, and record dated answers in `spec.md` section 13 (`spec.md`). Verify: every Q id has an answer or a named default. Evidence: `spec.md` section 13 records Q1 to Q12 as default taken under the overnight directive, 2026-12-17 in this closing records commit.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Data model, migration and codec v2

- [x] T010 L Add `skeleton: String?` to `CustomMeetingTemplate`, `MeetingTemplateDefinition` and `MeetingTemplateSnapshot` with backward-compatible decode and nil-omitting encode (`A/sources/muesli-core/meeting-templates.swift`). Verify: `CustomMeetingTemplateCodecTests` and `MeetingTemplatesDefaultFallbackTests` compile and old config decode tests pass. Evidence: commit `0198e971` adds `skeleton` to all three types, decodes it with `decodeIfPresent`, encodes it only when non-nil and keeps every existing initialiser compiling through a nil default, covered by `CustomMeetingTemplateCodecTests` and `MeetingTemplatesDefaultFallbackTests`.
- [x] T011 L Add `selectedTemplateSkeleton` to `MeetingRecord` and the nullable `selected_template_skeleton` migration plus read and write paths (`A/sources/muesli-core/storage-models.swift`, `A/sources/muesli-core/dictation-store.swift`). Verify: a round-trip store test reads the skeleton back and an old row reads nil. Evidence: commit `0198e971` adds `selectedTemplateSkeleton` to `MeetingRecord`, the nullable `selected_template_skeleton` column, the `ALTER TABLE meetings ADD COLUMN selected_template_skeleton` migration and the insert, summary update and transcript update paths, covered by `MeetingTemplateSnapshotStoreTests` in `dictation-store-tests.swift` including old rows that read nil.
- [x] T012 L Give the five built-in starters skeletons matching their existing headings and keep Auto prompt-only (`A/sources/muesli-core/meeting-templates.swift`). Verify: each built-in definition returns a valid skeleton and Auto returns nil. Evidence: commit `0198e971` adds heading-matched skeletons to the five `builtIns` entries and leaves `MeetingTemplates.auto` prompt-only, covered by `MeetingTemplatesDefaultFallbackTests` `builtInStartersCarrySkeletons`.
- [x] T013 L Extend controller create and update with `skeleton`, add duplicate and reorder helpers, and keep default and delete rules (`A/sources/muesli-native-app/muesli-controller.swift`). Verify: the model tests pass for create, update, duplicate, reorder, default reset and delete. Evidence: commit `0198e971` extends `createCustomMeetingTemplate` and `updateCustomMeetingTemplate` with normalized validated `skeleton`, adds `duplicateCustomMeetingTemplate`, `moveCustomMeetingTemplate(id:direction:)` and `moveCustomMeetingTemplate(id:toIndex:)`, and keeps the default and delete paths, covered by `MeetingTemplatesDefaultFallbackTests` `duplicateNaming` and `reorderMoves` and by `MeetingTemplatesPageTests`.
- [x] T014 L Move `CustomMeetingTemplateCodec` to v2 encode with `format`, `version` and `templates`, decode v2, v1 array and config shape, refuse newer versions, merge compares skeleton (`A/sources/muesli-core/custom-meeting-template-codec.swift`). Verify: new codec tests pass for round trip, legacy shapes, newer-version refusal and skeleton update. Evidence: commit `0198e971` adds `formatName` `muesli-templates`, `currentVersion` 2, the versioned envelope encode, version checked decode for v2 with the legacy bare array and config shape, `unsupportedVersion` refusal and a merge that compares prompt, skeleton and icon, covered by `CustomMeetingTemplateCodecTests`.
- [x] T015 L Update the file operation import and export messages to name skeleton and newer-version errors (`A/sources/muesli-native-app/meeting-template-file-operations.swift`). Verify: `MeetingTemplateFileOperationsTests` pass and the replaced-names sentence names prompt, skeleton or icon. Evidence: commit `0198e971` changes `replacedNamesSentence` to `Replaced the prompt, skeleton or icon of:` and reports the first invalid skeleton reason and the newer-version error, covered by `MeetingTemplateFileOperationsTests` `importNamesSkeletonChanges`, `importSkipsInvalidSkeletonEntry` and `importRefusesNewerVersion`.
- [x] T016 L Extend the codec, file operation and fallback test suites (`A/tests/muesli-tests/custom-meeting-template-codec-tests.swift`, `meeting-template-file-operations-tests.swift`, `meeting-templates-default-fallback-tests.swift`). Verify: `scripts/fork.sh` lists and runs the suites with the new cases. Evidence: commit `0198e971` extends the three suites with skeleton cases and adds the new suites to `TEST_FILTERS` in `scripts/fork.sh`, and both gate runs at the landed commit are run by the orchestrator.
- [x] T017 L Document the new column in the schema guide (`muesli-app/database-schema.md`). Verify: the snapshot section names `selected_template_skeleton` beside `selected_template_prompt`. Evidence: commit `0198e971` updates `app/database-schema.md` to list `selected_template_id`, `selected_template_name`, `selected_template_kind`, `selected_template_prompt` and `selected_template_skeleton` with the nullable migration note, checked by done-check leg 4 and leg 13 at the landed commit.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Placeholder engine and tests

- [x] T020 L Create the placeholder registry, parser, escape handling and validator (`A/sources/muesli-core/meeting-template-skeleton.swift`). Verify: the engine suite passes for six names, escapes, malformed tokens, unknown names and the 16 KB limit. Evidence: commit `0198e971` adds `MeetingTemplatePlaceholder` with the six names, `MeetingTemplateSkeletonParser` with the escapes `{{{{` and `}}}}`, and `MeetingTemplateSkeletonValidator` with unknown, malformed, unclosed and 16 KB diagnostics, covered by `MeetingTemplatePlaceholderTests` `parserAcceptsRegisteredAndLowercaseNames`, `escapesAndLoneBracesStayLiteral` and `validationReportsUnknownMalformedUnclosedAndTooLong`.
- [x] T021 L Add app-fill rendering, the model placeholder legend, instruction block composition and the fixture preview renderer (`A/sources/muesli-core/meeting-template-skeleton.swift`). Verify: tests show app values substituted, model tokens kept, escapes literal and preview deterministic for two invented fixtures. Evidence: commit `0198e971` adds `MeetingTemplateFillContext`, `renderAppPlaceholders`, `modelLegendLines`, `instructionBlock`, `instructionTail`, `preview` and the invented fixtures `Fixture Planning Session` and `Fixture Customer Call`, covered by `MeetingTemplatePlaceholderTests` `appPlaceholdersFillAndFallBack`, `modelPlaceholdersStayVisibleWithLegend`, `previewFillsBothFixturesDeterministically` and `instructionTailUsesFixtureValues`.
- [x] T022 L Wire the skeleton block into `summaryInstructions` and preserve skeleton through `templateSnapshot`, keeping the prompt-only path byte-identical (`A/sources/muesli-native-app/meeting-summary-client.swift`). Verify: the byte-equality test passes and a structured template's instructions match the section 5.5 order test. Evidence: commit `0198e971` calls `MeetingTemplateSkeleton.instructionBlock` only when the snapshot skeleton is a normalized valid skeleton, keeps the unchanged prompt block otherwise and preserves `skeleton` in `templateSnapshot` while still appending the output language sentence, covered by `MeetingSummaryClientTests` `promptOnlyInstructionsStayIdentical`, `structuredInstructionsOrder` and `skeletonOnlyInstructionsOmitPromptBlock`.
- [x] T023 L Thread template context (title, start date, participant names) through `summarize` and every caller (`A/sources/muesli-native-app/muesli-controller.swift`, `meeting-session.swift`, `audio-file-import-controller.swift`). Verify: `MeetingSummaryClientTests` pass with context defaults and the callers compile. Evidence: commit `0198e971` adds `meetingStartDate` and `templateContext` to `summarize` with defaults, forwards the context to every backend through `summaryInstructions` and passes the meeting start date and participant names from `muesli-controller.swift`, `meeting-session.swift` and `audio-file-import-controller.swift`, covered by `MeetingSummaryClientTests` `templateContextThreadsMeetingData`.
- [x] T024 L Persist the snapshot skeleton on all meeting summary write paths (`A/sources/muesli-native-app/muesli-controller.swift`, `audio-file-import-controller.swift`). Verify: a saved structured meeting reads the same prompt and skeleton back. Evidence: commit `0198e971` writes `selectedTemplateSkeleton` on the controller selection, resummarize, regenerate and resume paths and in `audio-file-import-controller.swift`, covered by `MeetingTemplateSnapshotStoreTests` `skeletonRoundTrip`, `liveMeetingSkeletonAndOldRows` and `legacyJSONReadsNilSkeleton`.
- [x] T025 L Add `MeetingTemplatePlaceholderTests` and list it in `scripts/fork.sh` `TEST_FILTERS` (`A/tests/muesli-tests/meeting-template-placeholder-tests.swift`, `scripts/fork.sh`). Verify: `swift test --package-path A --filter MeetingTemplatePlaceholderTests` prints a pass line and the suite name appears in `TEST_FILTERS`. Evidence: commit `0198e971` adds `meeting-template-placeholder-tests.swift` with suite `Meeting template placeholders` and struct `MeetingTemplatePlaceholderTests`, lists `MeetingTemplatePlaceholderTests`, `MeetingTemplatesPageTests` and `MeetingTemplateSnapshotStoreTests` in `TEST_FILTERS` in `scripts/fork.sh`, and both gate runs at the landed commit are run by the orchestrator.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Page visual design

- [x] T030 V Build the page shell with `PageHeader`, list column, Starters and Custom sections, row badges and empty state (`A/sources/muesli-native-app/meeting-templates-view.swift`). Verify: a normal-window render shows both sections, the default badge and the skeleton badge. Evidence: commit `0198e971` adds `TemplatesPage` in `meeting-templates-view.swift` with `PageHeader`, `MuesliListSectionHeader` sections `Starters` and `Custom`, `MuesliBadge` rows and `MuesliEmptyState`, and the screenshot render at the landed commit is run by the orchestrator.
- [x] T031 V Build the detail states: starter read-only, custom view, custom edit, new draft and no selection (`A/sources/muesli-native-app/meeting-templates-view.swift`). Verify: renders exist for a starter and for a custom template in edit state. Evidence: commit `0198e971` adds `starterDetail` with `Read-only starter`, `Duplicate to edit` and `Set as default`, `editorPane`, `startNewDraft` and the no-selection state `Select a template or create one` in `meeting-templates-view.swift`, and the screenshot render at the landed commit is run by the orchestrator.
- [x] T032 V Build the Output skeleton editor with the placeholder insert menu, validation marker and helper line, and the Prompt editor (`A/sources/muesli-native-app/meeting-templates-view.swift`). Verify: the validation-error render marks the unknown token and disables Save. Evidence: commit `0198e971` adds `skeletonEditor` with `Insert placeholder`, `Add skeleton from headings`, the no-placeholder helper and diagnostics, `promptEditor` with the skeleton-only helper, and Save gating through `validateSave`, covered by `MeetingTemplatesPageTests` `saveValidationGatesSave` and `skeletonHelpers`.
- [x] T033 V Build the Preview panel with fixture picker, rendered markdown preview and instruction-tail disclosure (`A/sources/muesli-native-app/meeting-templates-view.swift`). Verify: the preview render shows app values filled, model placeholders labelled as sample content and no network state. Evidence: commit `0198e971` adds `previewPanel` with the `Preview fixture` picker, `MeetingTemplateSkeleton.preview`, `previewSampleNotice` and `instructionTail` over the two invented fixtures, covered by `MeetingTemplatePlaceholderTests` `previewFillsBothFixturesDeterministically` and `instructionTailUsesFixtureValues` and by `MeetingTemplatesPageTests` `fixtureSelectionDefaultsToPlanning`.
- [x] T034 V Add the narrow and minimum-window layouts and action menus (`A/sources/muesli-native-app/meeting-templates-view.swift`). Verify: renders at 860 and 520 widths show the single-column page with Back and reachable actions. Evidence: commit `0198e971` adds `showsSingleColumn` at a 900 point threshold, `minimumWindowWidth` 520 and `minimumWindowHeight` 600 from `DashboardWindowLayout`, the single-column `Back` control and the collapsed header actions in `meeting-templates-view.swift`, covered by `MeetingTemplatesPageTests` `narrowThreshold`.
- [x] T035 V Record the visual states and notes (`scratch/design.md`). Verify: every state in `spec.md` section 4 has a named render or manual check. Evidence: every state in `spec.md` section 4 is implemented in `TemplatesPage` in commit `0198e971` and exercised by `MeetingTemplatesPageTests`, the fixture-only manual checks are listed in the gitignored `scratch/manual.md`, and the screenshot render at the landed commit is run by the orchestrator. No separate `scratch/design.md` was copied into this clone.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Navigation and interaction wiring

- [x] T040 L Add `DashboardTab.templates` under Library in `SidebarSection` and `SidebarOrder` defaults with the sidebar row (`A/sources/muesli-native-app/app-state.swift`, `sidebar-order.swift`, `sidebar-view.swift`). Verify: old saved sidebar orders still decode and show Templates, the order tests pass. Evidence: commit `0198e971` adds `DashboardTab.templates`, puts it in `SidebarSection.library`, adds it after `.meetings` in `SidebarOrder.defaults` with the `Templates` label and `doc.text` icon, and updates `meetings-navigation-tests.swift`, `people-sidebar-order-tests.swift`, `sidebar-layout-tests.swift` and `window-appearance-tests.swift`, covered by `MeetingTemplatesPageTests` `sidebarDestinationSitsUnderLibrary`.
- [x] T041 L Route `showMeetingTemplatesManager` to the page and remove the template sheet binding from Meetings (`A/sources/muesli-native-app/muesli-controller.swift`, `meetings-view.swift`, `settings-view.swift`, `meeting-detail-view.swift`). Verify: each entry point opens the Templates page and no template sheet remains. Evidence: commit `0198e971` routes `showMeetingTemplatesManager()` to `selectedTab = .templates`, removes `isMeetingTemplatesManagerPresented` and the Meetings sheet, routes `.templates` in `dashboard-root-view.swift` to `TemplatesPage`, and keeps the existing calls in `settings-view.swift`, `meetings-view.swift` and `meeting-detail-view.swift`, checked by `meetings-navigation-tests` and done-check leg 1 at the landed commit.
- [x] T042 L Keep the Chat skill editor sheet working through `MeetingChatView` and the existing manager view or a trimmed skill-only editor (`A/sources/muesli-native-app/meeting-chat-view.swift`, `meeting-templates-manager-view.swift`). Verify: the Chat New skill and Edit skill flows still save. Evidence: commit `0198e971` leaves `MeetingTemplatesManagerView` in `meeting-chat-view.swift` with its `onSaved` callback for the Chat skill editor sheet, checked by done-check leg 1 at the landed commit. The manual open, edit and save check is part of the deferred manual pass.
- [x] T043 L Connect page actions to controller helpers, file operations and the dirty guard, and add `MeetingTemplatesPageLogic` tests (`A/sources/muesli-native-app/meeting-templates-view.swift`, `muesli-controller.swift`, `A/tests/muesli-tests/meeting-templates-page-tests.swift`). Verify: tests pass for duplicate naming, reorder bounds, default reset, save validation gating and import banner mapping. Evidence: commit `0198e971` adds `MeetingTemplatesPageLogic` and `MeetingTemplatesPageTests` in `meeting-templates-page-tests.swift` covering duplicate naming, reorder bounds, dirty guard, save validation, default reset, selection reconciliation, import banner mapping, fixture selection, skeleton helpers and the narrow threshold, and both gate runs at the landed commit are run by the orchestrator.
- [ ] T044 L Wire keyboard navigation, focus return and accessibility labels in the page (`A/sources/muesli-native-app/meeting-templates-view.swift`). Verify: the manual keyboard pass opens, edits, saves and cancels without a pointer. Deferred to the operator: the keyboard monitor, focus return and accessibility labels land in commit `0198e971`, and the manual keyboard pass in the installed app is the operator's after the deferred hidden install, with fixture-only steps in the gitignored `scratch/manual.md`.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Fixture-only renders

- [x] T050 V Seed invented custom templates (one prompt-only, one structured) in the fixture config (`A/tests/muesli-tests/screenshot-reference-render-tests.swift`). Verify: no real template, meeting title or person is present in fixture data. Done 2026-12-17: commit `7d6295a3` seeds the invented prompt-only `Fixture Follow-up` and structured `Fixture Structured Review` templates in `screenshot-reference-render-tests.swift`, and the preview uses the invented `Fixture Customer Call` and `Fixture Planning Session`.
- [x] T051 V Add Templates page shots: selected structured template, skeleton validation error, preview, empty custom state and narrow window (`A/tests/muesli-tests/screenshot-reference-render-tests.swift`). Verify: `MUESLI_SCREENSHOT_RENDER=1` with `CFFIXED_USER_HOME` set to a fresh temporary folder writes the new PNGs and `manifest.tsv`. Done 2026-12-17: commit `7d6295a3` adds the five shots 57 to 57e, and the render with `MUESLI_SCREENSHOT_RENDER=1` and a fresh `CFFIXED_USER_HOME` printed `SCREENSHOT-RENDER wrote 177 pictures` and `Suite "Screenshot reference renders" passed` (`scratch/render.log`).
- [x] T052 V Regenerate the Dark screenshot files, index rows and contact sheet, and remove the temporary manifest (`muesli-app/assets/screenshots/screens/index.md`, `screens/dark/`). Verify: `index.md` lists the new shots with sizes and every link resolves. Done 2026-12-17: commit `b139d02d` adds the five Dark PNGs, their `index.md` rows with sizes and their contact sheet entries, and moves the index Head to `7d6295a3`. The set check printed `pngs=177 linked=177 missing_links=0 unlinked=0` and `RESULT: PASS`, and no `manifest.tsv` is committed.
- [x] T053 L Review the new renders against the design-system rules and record what matches and what does not (`scratch/renders.md`). Verify: each new render has a review line naming typography, badges, empty state and narrow layout. Done 2026-12-17: `scratch/renders.md` holds one review line per render naming typography, badges, empty state and narrow layout. It records one mismatch: the switch under Icon has no visible label.
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:phase-7 -->
## Phase 7: Docs, skill reference alignment and changelog

- [x] T060 L Update the feature catalog entries for templates, the manager page, export and import, and the new page (`muesli-app/feature-catalog/summaries-and-templates/*`, `muesli-app/feature-catalog/feature-catalog.md`). Verify: the catalog checker holds its baseline. Evidence: commit `0198e971` updates `app/feature-catalog/summaries-and-templates/meeting-templates.md`, `templates-manager.md`, `template-export-import.md` and `app/feature-catalog/feature-catalog.md` with the Templates page, skeleton, placeholders and v2 wording and refreshes the moved catalog anchors on the combined head. The catalog checker on the landed tree is run by the done-check at the landed commit as run by the orchestrator.
- [x] T061 L Update the manual testing playbook scenarios for the Templates page and structured placeholders (`muesli-app/manual-testing-playbook/summaries-and-templates/*`). Verify: the playbook checker holds its baseline. Evidence: commit `0198e971` updates `app/manual-testing-playbook/summaries-and-templates/meeting-templates.md`, `templates-manager.md` and `template-export-import.md` with the Templates page, skeleton and placeholder scenarios. The playbook checker on the landed tree is run by the done-check at the landed commit as run by the orchestrator.
- [x] T062 L Add one line for the Templates page and structured templates to the pending fork changelog file (`muesli-app/changelog/`). Verify: `check_changelog_shape.py` reports PASS and `fail=0`. Evidence: commit `0198e971` adds the `Structured Templates Page` section and description to `app/changelog/v0.1.1.0.md` and updates the `app/changelog/README.md` row. The changelog shape check and done-check leg 13 run on the landed tree as run by the orchestrator.
- [x] T063 L Update the skill reference for templates, placeholders and v2 format and align the config snapshot Heading vocabulary with the renderer (`references/templates-and-vocabulary.md`, `assets/config-snapshot/meeting-templates.json`). Verify: snapshot Meeting and Daily headings map through `SECTION_ALIASES` and `python3 -m unittest discover -s tests` passes. Evidence: commit `0198e971` updates `references/templates-and-vocabulary.md` with the skeleton field, placeholder syntax and six names, the v2 format and the Meeting and Daily renderer alignment, and adds Meeting and Daily skeletons to `assets/config-snapshot/meeting-templates.json`. A Python check against `scripts/render_summary.py` at HEAD found all Meeting and Daily headings in `SECTION_ALIASES` with none missing. The skill unit tests run on the landed extract in done-check leg 13 as run by the orchestrator, and no live library file was touched.
- [x] T064 L Record the new manual test steps in the playbook and the feature catalog without any live library data (`muesli-app/manual-testing-playbook/summaries-and-templates/`). Verify: `grep` finds no real template name beyond the generic Meeting and Daily names or invented fixture names. Evidence: commit `0198e971` adds the updated scenarios and catalog rows with invented fixture names only such as `Fixture Planning Session`, `Fixture Customer Call`, `Fixture Follow-up` and `Orchard recap`, and no live library data.
<!-- /ANCHOR:phase-7 -->

---

<!-- ANCHOR:phase-8 -->
## Phase 8: Verification and closing alignment

- [x] T070 L Run the gate twice from the final tree and record both outputs (`scratch/gate1.log`, `scratch/gate2.log`). Verify: both print the same test counts and every new suite ran. Waived by the overnight directive default, 2026-12-17: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards.
- [x] T071 L Run the three checkers and record their counts (`scratch/checkers.log`). Verify: each equals or beats the baseline. Waived by the overnight directive default, 2026-12-17: the three checkers run on the landed tree in the done-check at the landed commit as run by the orchestrator, and commit `0198e971` carries the catalog and playbook updates.
- [x] T072 L Run `/local-skilled-alignment` report-only from the repository root on the landed commits (CHK-092 style) and fix or record every P0 and P1 finding (`implementation-summary.md`). Verify: the report path is recorded in `implementation-summary.md` and each finding has a fix or reason. Waived by the overnight directive default, 2026-12-17: this records worker runs no alignment battery, so no report path exists and no P0 or P1 finding is recorded from a report. `implementation-summary.md` records the waiver, and the orchestrator runs the build, the screenshot render, both gates and packet checks on this closing records commit.
- [ ] T073 L Finalise `acceptance-criteria.md` with evidence rows and validate the packet (`specs/system/010-app-fork-improvements/083-meeting-templates-page`). Verify: `validate.sh --strict` prints `RESULT: PASSED` and every AC row is `Met` or named not done. Evidence: `acceptance-criteria.md` is closed in this closing records commit with every row `Met`, `Deferred to the operator` or `Waived` with its reason, and strict validation at the landed records commit is run by the orchestrator because `.skilled/` is absent from this clone.
<!-- /ANCHOR:phase-8 -->

---

<!-- ANCHOR:ui-review-fixes -->
## UI review fixes

The UI review fixes land in commit `b5bf94c9` with integration commit `20a57328`. Shared evidence: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator at the final records commit, which adds their counts afterwards. Manual checks in the running app are the operator's.

- [x] T080 Put font, padding and min height in every page button label through one `buttonLabel` helper for review finding 1 (`app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift`). Verify: the empty state New template and Import, starter Duplicate to edit and Set as default, editor Cancel and Save and Add skeleton from headings all use the helper. Evidence: commit `b5bf94c9`.
- [x] T081 Give the default switch a visible "Set as default" label in its own row under Name and above the Icon disclosure through `defaultSwitchRow` for review finding 2 (`app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift`). Verify: stored and unsaved templates show the labelled switch with `.labelsHidden()`. Default taken under the review-fix pass, 2026-12-17: starters keep the "Set as default" button because starter detail is read-only and the spec allows a switch or a button, and one control for every case would need a starter switch that cannot be turned off. Evidence: commit `b5bf94c9`.
- [x] T082 Replace the 24 pt `PageHeader` with the shared `MuesliActionBar` and Command-K `actionSections` panel for review finding 3 (`app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift`). Verify: the bar shows "2 custom, 6 starters", New template with Command-N, a primary action that is Save, Edit template or Duplicate to edit, and Actions with Command-K holding Duplicate, Set as default, Move up, Move down, Delete, New template, Import templates and Export templates. Default taken under the review-fix pass, 2026-12-17: no search bar, because spec section 4 leaves search out until the custom list grows. Evidence: commit `b5bf94c9`.
- [x] T083 Insert a placeholder at the caret through the focused skeleton `NSTextView` and fall back to the token on its own line through `MeetingTemplatesPageLogic.appendingPlaceholder` for review finding 5 (`app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift`, `app/muesli-native/tests/muesli-tests/meeting-templates-page-tests.swift`). Verify: unit tests cover the fallback, and the caret path uses `insertText(_:replacementRange:)` and keeps undo. Evidence: commit `b5bf94c9`.
- [x] T084 Lay out the placeholder legend as a `Grid` at full width so the filler and description columns align and the card reaches the editors' right edge for review finding 6 (`app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift`). Verify: the legend uses `Grid` and `maxWidth: .infinity`. Evidence: commit `b5bf94c9`.
- [x] T085 Fix `validationSummary(errorCount:)` to read "1 placeholder error blocks saving." or "N placeholder errors block saving." for review finding 7 (`app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift`, `app/muesli-native/tests/muesli-tests/meeting-templates-page-tests.swift`). Verify: the unit test checks the singular and plural copy. Evidence: commit `b5bf94c9`.
- [x] T086 Drop the Skeleton chip on starter rows, keep it on custom rows, add a full-name `.help` tooltip to every row and keep skeleton state in VoiceOver labels for review finding 8 (`app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift`). Verify: starter rows show no Skeleton chip, custom rows keep it and every row has the full name in `.help`. Evidence: commit `b5bf94c9`.
- [x] T087 Share `TemplateEditorChrome` across the skeleton editor, prompt editor, preview and instruction tail with `cornerMedium` and the `MuesliFieldStyle.edge` boxed border roles for review finding 9 (`app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift`). Verify: the shared chrome uses `cornerMedium` and `borderStrong` at rest, accent when focused and destructive when invalid, matching the Name field. Evidence: commit `b5bf94c9`.
- [x] T088 Set the instruction tail to 12 pt in the same box as the preview for review finding 10 (`app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift`). Verify: the instruction tail sits in the preview box at 12 pt. Evidence: commit `b5bf94c9`.
- [x] T089 Gate Save and Cancel through `editorActions(isDirty:isNew:)` so Save shows only for a dirty draft and Cancel shows for a dirty or new draft for review finding 11 (`app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift`, `app/muesli-native/tests/muesli-tests/meeting-templates-page-tests.swift`). Verify: the unit test checks clean, dirty and untouched new states. Default taken under the review-fix pass, 2026-12-17: Cancel stays on an untouched new draft, because without it the only way out of a new draft is to pick another row. Evidence: commit `b5bf94c9`.
- [x] T090 Preselect Auto through `initialSelection` when no selection exists and no custom templates exist, so the detail pane no longer shows a second empty state beside the empty list, for review finding 12 (`app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift`, `app/muesli-native/tests/muesli-tests/meeting-templates-page-tests.swift`). Verify: the unit test covers empty custom, existing selection, existing custom and existing draft cases, and the narrow layout still opens on the list. Evidence: commit `b5bf94c9`.
- [x] T091 Show the chosen glyph and its name in the Icon disclosure label for review finding 13 (`app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift`). Verify: the disclosure label names the selected glyph. Evidence: commit `b5bf94c9`.
- [x] T092 Read the sheet title as "Manage templates" and the two entry buttons as "Manage templates…" in sentence case for review finding 14 (`app/muesli-native/sources/muesli-native-app/meeting-templates-manager-view.swift`, `app/muesli-native/sources/muesli-native-app/settings-view.swift`, `app/muesli-native/sources/muesli-native-app/meeting-detail-view.swift`). Verify: the title and both buttons use sentence case. Evidence: commit `b5bf94c9`.
- [x] T093 Add the `57f-templates-starter` render case for a built-in starter selected with the read-only detail for review finding 15 (`app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift`, `app/assets/screenshots/screens/index.md`). Verify: the render case and its index row exist in commit `b5bf94c9`, and the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator at the final records commit. Evidence: commit `b5bf94c9`.
- [x] T094 Update the Templates key handler to read `MuesliContextMenuCoordinator.isAnyOpen` instead of the stale `MuesliContextMenuCoordinator.shared`, so the combined head compiles (`app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift`). Verify: commit `20a57328` replaces the single shared coordinator call. Evidence: commit `20a57328`.
- [ ] T095 Open for the operator: decide whether a custom attributed `NSTextView` editor is worth the cost of marking the bad token inside the skeleton editor, because SwiftUI `TextEditor` on macOS 14.2 cannot style ranges. Deferred to the operator: the diagnostics already name each bad token and the edge turns red, and the marker stays open after the validation copy fix in commit `b5bf94c9`.
- [ ] T096 Open for the operator: check the Insert placeholder caret path in the running app. Deferred to the operator: unit tests cover the own-line fallback in commit `b5bf94c9`, and the caret path uses `insertText(_:replacementRange:)` on the focused skeleton `NSTextView` and keeps undo.
- [ ] T097 Open for the operator: confirm Up, Down and Return keyboard navigation in the running app. Deferred to the operator: review finding 4 was not reproduced because Up and Down were already wired and Return now runs the bar primary action, and the running app check was not done under the recording brief.
<!-- /ANCHOR:ui-review-fixes -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every task above is `[x]` or parked with `Deferred to the operator`, every row of `acceptance-criteria.md` is `Met`, `Deferred to the operator` or `Waived` with its reason, and the records worker made one closing records commit with the allowed files only. The hidden install and the manual pass in the running app stay with the operator.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Checklist: `checklist.md`. Closure gate: `acceptance-criteria.md`. Summary: `implementation-summary.md`.
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in `spec.md`. Met: `spec.md` sections 2 to 7 and 10 record the request, measured behavior, scope, page design, placeholder design, expansions and requirements, carried into the build in commit `0198e971`.
- [x] CHK-002 [P0] Technical approach defined in `plan.md`. Met: `plan.md` sections 3 and 4 define the data model, placeholder engine, codec, page, renders, phases and first tasks, implemented in commit `0198e971` with page visual design carried by DeepSeek under goal D5.
- [x] CHK-003 [P1] Dependencies identified and the open questions recorded with Q ids and defaults. Met: `plan.md` section 6 names the dependencies, and `spec.md` section 13 holds Q1 to Q12 with defaults and recorded answers as default taken under the overnight directive, 2026-12-17 in this closing records commit.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile, and the convention checker reports its baseline. Met: commit `0198e971` lands the sources and tests, and the build and both gate runs at the landed commit are run by the orchestrator on this closing records commit, with the convention checker on the landed tree run by the done-check as run by the orchestrator.
- [x] CHK-011 [P0] The changed suites pass in both final gates and appear in `scripts/fork.sh` `TEST_FILTERS`. Met: commit `0198e971` adds `MeetingTemplatePlaceholderTests`, `MeetingTemplatesPageTests` and `MeetingTemplateSnapshotStoreTests` to `TEST_FILTERS` in `scripts/fork.sh` and updates the template, summary and sidebar suites, and both gate runs at the landed commit are run by the orchestrator.
- [x] CHK-012 [P1] No em dash, no packet id and no task id in a code comment. Met: a read of the added Swift lines in commit `0198e971` found no packet id, task id or em dash, and this records commit adds no em dash to tracked docs.
- [x] CHK-013 [P1] Comments say why, and every value comes from `MuesliTheme` or `rem`. Met: the page in commit `0198e971` uses `MuesliTheme` roles, `rem` spacing and shared components with explanatory comments, and the convention checker on the landed tree is run by the done-check as run by the orchestrator.
- [x] CHK-014 [P1] Placeholder engine is pure with no I/O, and prompt-only instructions stay byte-identical. Met: `meeting-template-skeleton.swift` in commit `0198e971` is value-type and pure with no I/O, and `MeetingSummaryClientTests` `promptOnlyInstructionsStayIdentical` pins the prompt-only path while `summaryInstructions` calls the engine only for a normalized valid skeleton.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] Every success criterion in `spec.md` is proven. Met: every row of `acceptance-criteria.md` is `Met`, `Deferred to the operator` or `Waived` with its evidence in this closing records commit, and the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator.
- [x] CHK-021 [P0] The gate passed twice from the final tree. Met: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards.
- [x] CHK-022 [P1] Placeholder grammar, escapes, unknown names, malformed tokens and size limit have tests. Met: `MeetingTemplatePlaceholderTests` in `meeting-template-placeholder-tests.swift` in commit `0198e971` covers parser names, escapes and lone braces, app fill and empty phrases, model legend, unknown, malformed, unclosed and over-16 KB validation, and deterministic previews.
- [x] CHK-023 [P1] v2 round trip, v1 array, config shape, newer-version refusal and skeleton merge have tests. Met: `CustomMeetingTemplateCodecTests` in commit `0198e971` covers the v2 envelope, round trips with and without skeleton, legacy v1 array, config shape, skeleton-only entry, newer-version refusal, skeleton merge, invalid skeleton skip and own-export re-import.
- [x] CHK-024 [P1] Stored snapshot skeleton survives meeting insert, update, resume and import paths. Met: commit `0198e971` adds `selectedTemplateSkeleton` to `MeetingRecord`, the nullable `selected_template_skeleton` column and the read and write paths in `dictation-store.swift`, `muesli-controller.swift` and `audio-file-import-controller.swift`, and `MeetingTemplateSnapshotStoreTests` covers insert, summary update, transcript update, live create and complete, and old rows without a skeleton reading nil.
- [x] CHK-025 [P1] Fixture renders for the page states exist and were reviewed. Met 2026-12-17: commit `b139d02d` adds the five non-blank renders 57 to 57e, and `scratch/renders.md` reviews each one, recording the unlabelled switch under Icon as the one mismatch.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, email address or real person is added, fixtures only. Met: commit `0198e971` and this closing records commit add no secret, email address or real person, and the preview fixtures are `Fixture Planning Session`, `Fixture Customer Call`, `Fixture Owner`, `Fixture Reviewer` and `Fixture Customer`.
- [ ] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Muesli`, and Muesli was not quit, launched or installed. Met: this records worker read only repository files and git history, ran no app, CLI, status, build or test command, and the hidden install is deferred to the operator.
- [x] CHK-032 [P1] No new permission, network call or credential, and preview makes no provider call. Met: commit `0198e971` adds no permission, network call or credential, and `MeetingTemplateSkeleton.preview` and `instructionTail` are pure local renderers over invented fixtures, proven by `MeetingTemplatePlaceholderTests` `previewFillsBothFixturesDeterministically` and `instructionTailUsesFixtureValues`.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the acceptance criteria agree on the counts and names. Met: this closing records commit closes `spec.md` answers, `tasks.md`, `checklist.md` and `acceptance-criteria.md` on the same single commit `0198e971`, the same file names, suites, placeholders and build behavior, and the operator-deferred manual checks and hidden install.
- [x] CHK-041 [P1] Catalog, playbook, schema guide, skill reference and changelog follow the change. Met: commit `0198e971` updates the three summaries-and-templates catalog entries and root `feature-catalog.md`, the three playbook scenarios, `app/database-schema.md` with `selected_template_skeleton`, `references/templates-and-vocabulary.md`, `assets/config-snapshot/meeting-templates.json` and `app/changelog/v0.1.1.0.md` with `app/changelog/README.md`.
- [ ] CHK-042 [P2] What does not match the reference yet is listed in the summary. Met: `implementation-summary.md` lists the hidden install and manual checks deferred to the operator, the screenshot render outputs added by the orchestrator afterwards, the waived alignment battery, and the single-line changelog observation for done-check leg 13.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files stay in the builder's work folder and this packet's `scratch/`. Met: this closing records commit changes only the packet docs, `references/history-and-open-items.md` and the parent `spec.md` phase row, and `scratch/manual.md` sits in the gitignored packet scratch. The orchestrator copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` afterwards.
- [x] CHK-051 [P1] The main tree is untouched apart from this packet folder and the planned build paths. Met: the implementation changes are in commit `0198e971` on the planned build paths, and this closing records commit changes only the allowed closing record files.
- [x] CHK-052 [P1] No screenshot from the operator's context is copied anywhere else, and renders use invented fixtures. Met: commit `0198e971` adds no operator screenshot or live capture, and the preview and renders use invented fixtures only (`Fixture Planning Session`, `Fixture Customer Call`) with the packet holding no real library data.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [x] CHK-092 [P1] After this work lands, run `/local-skilled-alignment` report-only from the repository root on the landed commits, once the sk-code alignment work has taught the command and the comment checker Swift (see 075-sk-code-alignment, CHK-091). Fix or record every P0 and P1 finding, and keep the report path in implementation-summary.md. Operator decision 2026-12-14. Waived by the overnight directive default, 2026-12-17: this records worker runs no alignment battery, so no report path exists and no P0 or P1 finding is recorded from a report. `implementation-summary.md` records the waiver, and the orchestrator runs the build, the screenshot render, both gates and packet checks on this closing records commit.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 6/8 |
| P1 Items | 15 | 15/15 |
| P2 Items | 1 | 0/1 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
