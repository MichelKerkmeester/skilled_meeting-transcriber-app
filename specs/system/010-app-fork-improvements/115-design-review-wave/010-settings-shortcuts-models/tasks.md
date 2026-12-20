---
title: "Tasks: Phase 115/010: settings, shortcuts and models"
description: "The ordered task list for the settings, shortcuts and models design review child, one line per step with a verify clause, ending with the Mistral review of component architecture, code style and comments."
trigger_phrases:
  - "settings shortcuts models tasks"
  - "settings review tasks"
  - "shortcut conflict tasks"
  - "model uses tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 115/010: settings, shortcuts and models

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Open, this planned packet has not built yet |
| `[x]` | Done, with the evidence named on the line |
| `[O]` | The operator's, in the installed app |

Every task line names its file or surface and ends with a `Verify:` clause naming the command and expected output. `S` is `app/muesli-native/sources/muesli-native-app/`, `T` is `app/muesli-native/tests/muesli-tests/`, `D` is `app/design-system/` and `DS` is `S/design-system/`. The source boards are under `/Users/michelkerkmeester/muesli-recovery/builds/audit-settings`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup and design system

- [ ] T001 Read the landed 011 packet and its design-system files, the 007 sidebar change, the six board sources and `AUDIT.md`, then write `scratch/base-sha` and `scratch/baseline.txt` with `base=<sha>`, `floor=3179` and the four `catalog=`, `playbook=`, `convention=` and `readme_images=` summary lines from the four checker commands (`scratch/baseline.txt`, `scratch/base-sha`). Verify: `cat specs/system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models/scratch/baseline.txt` prints the base sha, the 3179 test floor and the four checker baseline lines.
- [ ] T002 Record the exact shared search highlight component, theme token and match count API names from landed 011 in `scratch/baseline.txt`, and record the sidebar Settings row contract from landed 007 (`scratch/baseline.txt`). Verify: `rg -n 'search highlight|match count|sidebar' specs/system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models/scratch/baseline.txt` prints all three recorded lines.
- [ ] T003 Add the theme roles the boards need that do not already exist in `DS/tokens/muesli-theme.swift`, map them in `D/styles/mapping.md` where required and regenerate `D/tokens/tokens.json` with the token export test (`DS/tokens/muesli-theme.swift`, `D/tokens/tokens.json`). Verify: `swift test --filter DesignTokenExportTests` passes and `git diff --exit-code app/design-system/tokens/tokens.json` exits 0 after regeneration.
- [ ] T004 Add the new tier 1 `Model uses` component (`MuesliModelUseList`) in `DS/molecules/muesli-model-use-list.swift`, register it in `D/components.json` with `page` set to `components/model-uses/README.md` and `gallery` set to `model-uses`, create its A1 component folder `D/components/model-uses/` holding `README.md` with the five headings and relative symlinks with Git mode 120000 to `DS/molecules/muesli-model-use-list.swift` and its dedicated gallery PNG `app/assets/screenshots/components/dark/model-uses.png`, add its dedicated gallery render to the render suite and the component index and contact sheet, and add the README entry with its reference and the HTML specimen at `#model-uses` (`DS/molecules/muesli-model-use-list.swift`, `D/components.json`, `D/components/model-uses/README.md`, `D/README.md`, `D/muesli-design-system.html`, `app/assets/screenshots/components/dark/model-uses.png`, `app/assets/screenshots/components/index.md`, `app/assets/screenshots/components/contact-sheet.html`, `T/screenshot-reference-render-tests.swift`). Verify: `rg -n '"name": "Model uses"' app/design-system/components.json` prints one line, `rg -n '"page": "components/model-uses/README.md"' app/design-system/components.json` prints one line, `rg -n '^#### Model uses$' app/design-system/README.md` prints one line, `rg -n 'id="model-uses"' app/design-system/muesli-design-system.html` prints one line, `test -s app/design-system/components/model-uses/README.md` exits 0 and `find app/design-system/components/model-uses -maxdepth 1 -type l | wc -l` prints 2.
- [ ] T005 Add the new tier 1 `Update badge` component (`MuesliUpdateBadge`) in `DS/atoms/muesli-update-badge.swift`, register it in `D/components.json` with `page` set to `components/update-badge/README.md` and `gallery` set to `update-badge`, create its A1 component folder `D/components/update-badge/` holding `README.md` with the five headings and relative symlinks with Git mode 120000 to `DS/atoms/muesli-update-badge.swift` and its dedicated gallery PNG `app/assets/screenshots/components/dark/update-badge.png`, add its dedicated gallery render to the render suite and the component index and contact sheet, and add the README entry with its reference and the HTML specimen at `#update-badge` (`DS/atoms/muesli-update-badge.swift`, `D/components.json`, `D/components/update-badge/README.md`, `D/README.md`, `D/muesli-design-system.html`, `app/assets/screenshots/components/dark/update-badge.png`, `app/assets/screenshots/components/index.md`, `app/assets/screenshots/components/contact-sheet.html`, `T/screenshot-reference-render-tests.swift`). Verify: `rg -n '"name": "Update badge"' app/design-system/components.json` prints one line, `rg -n '"page": "components/update-badge/README.md"' app/design-system/components.json` prints one line, `rg -n '^#### Update badge$' app/design-system/README.md` prints one line, `rg -n 'id="update-badge"' app/design-system/muesli-design-system.html` prints one line, `test -s app/design-system/components/update-badge/README.md` exits 0 and `find app/design-system/components/update-badge -maxdepth 1 -type l | wc -l` prints 2.
- [ ] T006 Add the `warning` panel style to `MuesliNotice` for the summary data disclosure, update its manifest style axis and its A1 component folder page `D/components/notice/README.md` (moved from the flat page by 011 A1), README entry and HTML specimen (`DS/molecules/muesli-notice.swift`, `D/components.json`, `D/components/notice/README.md`, `D/README.md`, `D/muesli-design-system.html`). Verify: `rg -n '"warning"' app/design-system/components.json` shows `warning` in the Notice style values, `rg -n '"page": "components/notice/README.md"' app/design-system/components.json` prints one line and `swift test --filter DesignSystemManifestTests` passes.
- [ ] T007 Extend `MuesliSettingControl` for the label-column reason and the inline recovery action reused by settings search, update its slots and A1 component folder page `D/components/setting-control/README.md`, README entry and HTML specimen (`DS/molecules/muesli-setting-control.swift`, `D/components.json`, `D/components/setting-control/README.md`, `D/README.md`, `D/muesli-design-system.html`). Verify: `swift test --filter DesignSystemManifestTests` passes, `rg -n '"page": "components/setting-control/README.md"' app/design-system/components.json` prints one line and `rg -n 'Review access|unavailable reason' app/design-system/components/setting-control/README.md` prints both terms.
- [ ] T008 Update the `Sidebar` manifest entry, its A1 component folder page `D/components/sidebar/README.md`, README and HTML specimen for the one-line Settings row, the compact Update badge slot and its accessible name and About route (`DS/../sidebar-view.swift`, `D/components.json`, `D/components/sidebar/README.md`, `D/README.md`, `D/muesli-design-system.html`). Verify: `swift test --filter DesignSystemManifestTests` passes, `rg -n '"page": "components/sidebar/README.md"' app/design-system/components.json` prints one line and `rg -n 'View available update|one line' app/design-system/components/sidebar/README.md` prints both phrases.
- [ ] T009 Update the sections of `D/DESIGN.md` this child touches: component tiers with Model uses and Update badge, the Notice, Setting control and Sidebar changes, the search highlight consumption rule, settings, shortcuts, models, About and sidebar patterns and dark theme rules (`D/DESIGN.md`). Verify: `rg -n 'Model uses|Update badge|search highlight|Settings|Shortcuts|Models|About' app/design-system/DESIGN.md` prints each heading or section line once and `test -s app/design-system/DESIGN.md` exits 0.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Settings search and settings tabs

- [ ] T010 Delete the private settings search tinting helper in `SettingsSearchResults` and the direct `SearchExcerptHighlight` use in the shortcut result row, then call the 011 shared highlight component, theme token and term rules for title and detail (`S/settings-section-list.swift`, `S/settings-window.swift`). Verify: `rg -n 'SearchExcerptHighlight' app/muesli-native/sources/muesli-native-app/settings-section-list.swift app/muesli-native/sources/muesli-native-app/settings-window.swift` prints no lines.
- [ ] T011 Build the settings search grouping model and header: one group per source tab with tab path and count, total result count and query, Return target with return key cap, Clear hint with esc key cap, source tab badges, quiet unused space and no unrelated tab as the only context (`S/settings-section-list.swift`, `S/settings-window.swift`, `S/muesli-settings-definitions.swift`). Verify: `swift test --filter SettingsReviewTests.settingsSearchGroupsBySourceWithCounts` prints passed and the Search render matches board 1.
- [ ] T012 Render the top settings search hit from the same setting definition as its tab, reporting the actual missing grant with one Review access action and the readable model value with its model destination (`S/settings-section-list.swift`, `S/settings-model-availability.swift`, `S/settings-window.swift`). Verify: `swift test --filter SettingsReviewTests.settingsSearchTopHitRestoresAccessAndModelDestination` prints passed and the Search render shows "Review access" and "View local models".
- [ ] T013 Carry scope, On or Off state, key cap and parent group into shortcut search results, include the parent group name in matching, use the 011 highlight and MuesliMatchCount style, and add the documented no-results message with a tested clear action (`S/settings-window.swift`, `S/shortcuts-table-layout.swift`). Verify: `swift test --filter SettingsReviewTests.shortcutSearchCarriesStateAndParentGroup` and `SettingsReviewTests.noResultsOffersClear` print passed.
- [ ] T014 Apply the General and Dictation findings: permission list explains microphone actions beside labels, restart stays separate, history clears name scope and surviving data and confirmation names the history, refresh beside storage total, sync label leads with the data type, zoom-capped keyboard scroll reaches restart with focus ring and wrapping arrows kept, locked Dictation values stay legible with unlock reason and model route, provider menu restores focus and announces dependent change, Add app trailing edge with one explanation, Screen OCR one prerequisite and one reason beside unavailable controls (`S/settings-view.swift`, `S/muesli-settings-definitions.swift`, `S/muesli-settings-options.swift`). Verify: `swift test --filter SettingsReviewTests.generalPermissionActionsAndHistoryCopy|SettingsReviewTests.settingsViewReachesRestartAtZoomCap|SettingsReviewTests.dictationLockedValueShowsReason|SettingsReviewTests.providerPanelRestoresFocusAndAnnouncesChange` prints passed and `scratch/manual.md` carries the operator rows.
- [ ] T015 Build the Meetings summary provider block and the Jump to section trigger: provider picker plus amber data destination notice naming provider, transcripts, notes, participant names and screen context state above credentials, live update on provider or context change, Configured means stored key only, and one MuesliActionPanel section list with keyboard navigation, focus to heading, kept scroll and Escape focus restore (`S/settings-view.swift`). Verify: `swift test --filter SettingsReviewTests.summaryProviderDisclosurePrecedesCredentials|SettingsReviewTests.meetingsJumpMenuFocusesSections` prints passed and the Meetings render matches board 2.
- [ ] T016 Present the mic bleed threshold as a percent with the closer-match explanation nested under the filter, and replace the negative app checklist with the Muted apps disclosure with count and positive selection wording (`S/settings-view.swift`). Verify: `swift test --filter SettingsReviewTests.bleedThresholdReadsAsPercent|SettingsReviewTests.mutedAppsDisclosureUsesPositiveWording` prints passed and the Meetings board copy is present in the render.
- [ ] T017 Apply the Appearance and Experimental findings: wrapping icon grid with visible focus and accessible names, shared hover-shortcut availability rule in form and search with Keep visible off, reduced preview margins, Vidshot start grouped with enablement and modifier disclosed after setup, planner readiness separated from alternative setup under backend selection, Quill prerequisite in the label column and Cotypist gating recorded before any Models navigation (`S/settings-view.swift`, `S/settings-model-availability.swift`, `S/sidebar-view.swift`). Verify: `swift test --filter SettingsReviewTests.appearanceIconGridWrapsAndNamesIcons|SettingsReviewTests.appearanceAvailabilityRuleSharedByFormAndSearch|SettingsReviewTests.experimentalStartGroupsEnablement|SettingsReviewTests.experimentalBackendReadinessSeparatedFromSetup|SettingsReviewTests.quillPrerequisiteInLabelColumn` prints passed.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Shortcuts and Models

- [ ] T018 Build the Shortcuts row state model and views: global rows carry their enablement switch, state word, permission reason and Review access recovery action, binding edit is separated from activation, blocked use never offers recording and Review access opens the missing permission and returns focus to the row (`S/shortcuts-table-layout.swift`, `S/shortcuts-view.swift`, `S/shortcut-feature-enablement-policy.swift`). Verify: `swift test --filter SettingsReviewTests.shortcutRowsCarryEnablementAndAccessRecovery` prints passed and the Shortcuts render matches board 3.
- [ ] T019 Make the conflict count an amber warning action that jumps to and focuses the conflicted row, name the competing fixed action in the selected row, offer Replace shortcut from that row, keep Chat's Command-J and leave Vidshot unavailable until the conflict clears (`S/shortcuts-table-layout.swift`, `S/shortcuts-view.swift`, `S/shortcut-assignment.swift`). Verify: `swift test --filter SettingsReviewTests.shortcutConflictJumpsAndOffersReplacement` prints passed and the conflict render matches the board copy "⌘J is fixed for “Ask about meetings” in Chat.".
- [ ] T020 Align Shortcuts layout and search: quiet Fixed availability in its own column, 306/116/148/1fr grid columns, footer counts and labels, shared highlight on filtered rows and the shared match count style for filtered counts (`S/shortcuts-view.swift`, `S/shortcuts-table-layout.swift`). Verify: `swift test --filter SettingsReviewTests.shortcutSearchHighlightUsesSharedComponent|ShortcutsTableTests` prints passed and `rg -n 'SearchExcerptHighlight|accent.opacity' app/muesli-native/sources/muesli-native-app/shortcuts-view.swift app/muesli-native/sources/muesli-native-app/shortcuts-table-layout.swift` prints no lines.
- [ ] T021 Add the capture Escape order rule and tests so Escape cancels an active capture before it clears search, and add the two missing render states to the render suite: held Control and Option with cancel guidance, and a "meeting" search with filtered count and focus (`S/shortcuts-view.swift`, `T/settings-review-tests.swift`). Verify: `swift test --filter SettingsReviewTests.escapeCancelsCaptureBeforeClearingSearch` prints passed and the two recaptured `22b` and `22d` renders differ from `22-shortcuts`.
- [ ] T022 Derive every shared model use in `ModelsListLogic` and `ModelsUseLogic`, render them with the new `MuesliModelUseList` component in the Models inspector, and keep the per-category status column independent (`S/models-list-layout.swift`, `S/models-view.swift`, `DS/molecules/muesli-model-use-list.swift`). Verify: `swift test --filter SettingsReviewTests.modelSharedUsesListAllTasks` prints passed and the Models render shows Quill Active, Dictation Downloaded and Cleanup Downloaded for Gemma 4 E2B.
- [ ] T023 Guard removal and separate switching from it: Delete download disables while any active use remains with its reason, Change Quill model stays its own picker, the removal confirmation names the shared file, affected features and disk space, and with no replacement installed the picker offers downloads (`S/models-list-layout.swift`, `S/models-view.swift`). Verify: `swift test --filter SettingsReviewTests.modelRemovalRequiresSwitchAndConfirmsEffects` prints passed.
- [ ] T024 Show download progress from one source: one list percent and one pane progress with transferred size, disabled precision chip shows when it unlocks, list percent and Pause on Return stay, and pause, resume and retry are tested with the same variant selected (`S/models-view.swift`, `S/models-list-layout.swift`). Verify: `swift test --filter SettingsReviewTests.modelDownloadProgressShownOnceWithTransferredSize|SettingsReviewTests.precisionLockReason` prints passed.
- [ ] T025 Rewrite the Models update notice so it names the installed build as the alternative ("Use Legacy for Cleanup") and states whether updating activates it, keeping Update on Return (`S/models-view.swift`). Verify: `swift test --filter SettingsReviewTests.modelUpdateNoticeNamesLegacyAlternative|SettingsReviewTests.updateStaysOnReturn` prints passed.
- [ ] T026 Put model variant, language and precision in one field column, separate destructive actions, and recapture the Models action panel state verifying Command-K opens it and Escape returns to Whisper (`S/models-view.swift`). Verify: `swift test --filter SettingsReviewTests.modelsFieldColumnAndDestructiveGroup|SettingsReviewTests.actionPanelEscapeReturnsToWhisper` prints passed and the `31e` render is recaptured.
- [ ] T027 Give each model chip chevron a distinct target with pane equivalents, repeat the Recommended badge in the row when width permits, and derive model counts from feature availability so the Quill board reads 27 and the availability count reads 30 (`S/models-view.swift`, `S/models-list-layout.swift`). Verify: `swift test --filter SettingsReviewTests.modelChipTargetsAreDistinct|SettingsReviewTests.recommendedRepeatsInRowWhenWidthAllows|SettingsReviewTests.modelCountFollowsAvailability` prints passed.
- [ ] T028 Fix the language MuesliActionPanel focus, whole-row fitting, scrolling indicator and focus trap at both scroll limits, and present System Language as "System" in the row with the full resolved language on a second pane line, keeping built-in status and saved speech explanation (`S/models-view.swift`, `S/models-list-layout.swift`). Verify: `swift test --filter SettingsReviewTests.languageMenuFocusAndScrollAtBothLimits|SettingsReviewTests.systemLanguageRowAndResolvedPaneLine` prints passed.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: About, sidebar, tests, renders, docs and verification

- [ ] T029 Keep the sidebar Settings label on one line beside the compact Update badge, make the badge a direct route to About with accessible name "View available update", and keep the About tab dot (`S/sidebar-view.swift`, `DS/atoms/muesli-update-badge.swift`). Verify: `swift test --filter SettingsReviewTests.sidebarSettingsFitsOneLineAndBadgeOpensAbout|SidebarHitAreaTests` prints passed and the sidebar render matches board 5.
- [ ] T030 Rebuild the About page: pane header, one version card with available and installed versions and an "Open updater" action that invokes the existing updater directly, compact Support card with Coffee, Source code, Open report and the issue prompts switch, Local data and licenses card with the exact value copy, and complete credits reachable through a disclosure or sheet (`S/about-view.swift`, `S/about-acknowledgements.swift`). Verify: `swift test --filter SettingsReviewTests.aboutVersionBlockOpensUpdater` prints passed and the About render matches board 6.
- [ ] T031 Update the notices sheet: pinned Done button with comfortable target, current section in the header, a MuesliActionPanel jump menu, and external Open links visually distinct from inline disclosures (`S/about-acknowledgements.swift`). Verify: `swift test --filter SettingsReviewTests.aboutNoticesPinnedDoneHeaderAndJumpMenu` prints passed.
- [ ] T032 Correct the notices fixture description so the first visible license reads Apache 2.0, capture the expanded license entry and verify its wrapping and focus return (`S/about-acknowledgements.swift`, `T/about-acknowledgements-tests.swift`). Verify: `swift test --filter AboutAcknowledgementsTests|AboutNoticesViewTests` prints passed and the `23c` render differs from `23b`.
- [ ] T033 Complete `SettingsReviewTests` in `T/settings-review-tests.swift` with the named tests used above and `commonActionsStayVisibleAndClickable`, update the existing settings, shortcuts, models and About suites for the new behaviour, and register `SettingsReviewTests` in `scripts/fork.sh` `TEST_FILTERS` (`T/settings-review-tests.swift`, `scripts/fork.sh`, existing test files). Verify: `rg -n 'SettingsReviewTests' scripts/fork.sh` prints the registered filter line and `swift test --filter SettingsReviewTests` prints passed with zero failures.
- [ ] T034 Re-render every changed settings, shortcuts, models, About and sidebar screen, recapture the two Shortcuts search and recording states, the Models action panel, the expanded notices entry and the six board surfaces `26f-settings-search-shortcuts`, `28-settings-meetings`, `22c-shortcuts-conflict`, `34-models-quill`, `23e-sidebar-settings-update` and `23f-settings-window-about-update`, update `app/assets/screenshots/screens/index.md` and the contact sheet, and run `check_set.py` with plain `python3` (`app/assets/screenshots/`, `scripts/`). Verify: `scratch/render.log` holds `render exit=0` with no recorded issue and `python3 specs/system/010-app-fork-improvements/112-merged-meetings-browser/scripts/check_set.py app/assets/screenshots` prints `RESULT: PASS`.
- [ ] T035 Record the side-by-side check for all six boards in `scratch/board-check.md`, naming each source board under `/Users/michelkerkmeester/muesli-recovery/builds/audit-settings/png/` (`Search.png`, `Meetings.png`, `Shortcuts.png`, `Models.png`, `Badge.png` and `About.png`), its re-rendered app PNG (`26f-settings-search-shortcuts`, `28-settings-meetings`, `22c-shortcuts-conflict`, `34-models-quill`, `23e-sidebar-settings-update` and `23f-settings-window-about-update` under `app/assets/screenshots/screens/dark/`) and the result (`scratch/board-check.md`). Verify: `rg -c 'Search|Meetings|Shortcuts|Models|Badge|About' specs/system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models/scratch/board-check.md` prints at least 6 and every row names its render path and reads pass.
- [ ] T036 Verify and fix common actions on the six boards and every changed surface: common actions stay always visible and clickable on the Search, Meetings, Shortcuts, Models, Badge and About boards, Command-K stays the power path, no common action is reachable only through a shortcut menu, native text fields keep Return and input method behavior, and no changed surface adds a raw Return shortcut for a common action. Confirm the Search header and top hit actions, Meetings provider controls and Jump to section, Shortcuts Review access and Replace Vidshot shortcut, Models Change Quill model and the guarded Delete download or Remove from this Mac block, the Sidebar badge route and About Open updater and notices actions stay visible and clickable (`S/settings-view.swift`, `S/settings-window.swift`, `S/settings-section-list.swift`, `S/shortcuts-view.swift`, `S/shortcuts-table-layout.swift`, `S/models-view.swift`, `S/models-list-layout.swift`, `S/sidebar-view.swift`, `S/about-view.swift`, `S/about-acknowledgements.swift`, `T/settings-review-tests.swift`). Verify: `swift test --filter SettingsReviewTests.commonActionsStayVisibleAndClickable` prints passed and `bash specs/system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models/scripts/done-check.sh 2>&1 | grep -c '^OK common actions'` prints 1.
- [ ] T037 Write this child's six board rows for Search, Meetings, Shortcuts, Models, Badge and About into the wave board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, set equal to the six approved boards in `builds/audit-settings` and preserving the other children's rows. Each row records `child` as `010-settings-shortcuts-models`, `board` as Search, Meetings, Shortcuts, Models, Badge or About, unique `sourceId` as `builds/audit-settings/project/<Name>.dc.html` and `sourceHash` as the SHA-256 of that file, `viewport` as 940x640 for Search, Meetings, Shortcuts, Models and About and 456x126 for Badge, `proposedRegion`, `fixture`, `state`, `productionRoute`, `owner`, `test`, `render` as the path `app/assets/screenshots/screens/dark/<shot>.png` where Search is `26f-settings-search-shortcuts`, Meetings is `28-settings-meetings`, Shortcuts is `22c-shortcuts-conflict`, Models is `34-models-quill`, Badge is `23e-sidebar-settings-update` and About is `23f-settings-window-about-update`, `renderHash` as the SHA-256 of that PNG, `codeSha` as the 40 hex build head bound to the rendered code, `sideBySideDecision` as `Pass` with any difference and its fix named in `fixes`, and `fixes` as a list, empty when none (`specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`). Verify: `python3 -m json.tool specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` exits 0 and `bash specs/system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models/scripts/done-check.sh 2>&1 | grep -c '^OK board ledger'` prints 1.
- [ ] T038 Update the feature catalog, manual testing playbook, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md` and source READMEs the change touches, re-point catalog anchors and keep the anchor, playbook, convention and README image checkers at the baseline recorded in `scratch/baseline.txt` (`app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`, source READMEs). Verify: the four checker commands print the same baseline lines as `scratch/baseline.txt`.
- [ ] T039 Run `bash scripts/fork.sh build` on the final tree and run the gate twice, recording `scratch/build.log`, `scratch/gate1.log` and `scratch/gate2.log` with a bound head line (`scratch/`). Verify: `scratch/build.log` holds the fork `ok` line and `build exit=0`, and both gate logs end `gate exit=0` with `Test run with N tests in S suites passed`, N at or above 3179, equal counts and zero failures including `SettingsReviewTests`.
- [ ] T040 Run `scripts/done-check.sh` and `validate.sh <folder> --strict --no-recursive`, record `scratch/done-check.log` (`scripts/done-check.sh`, `scratch/done-check.log`). Verify: the done-check prints `OK` for legs 1 to 10 with only the Manual and VoiceOver rows as `FAIL`, and `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models --strict --no-recursive` prints `RESULT: PASSED`.
- [ ] T041 Write the operator rows in `scratch/manual.md`: calendar selection below Fixture account, keyboard scroll to restart at the zoom cap, and VoiceOver reading settings search results, the conflict row, the model uses list and the notices Done button (`scratch/manual.md`). Verify: `cat specs/system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models/scratch/manual.md` lists every Manual and VoiceOver row as open and the done-check reports them as the only open items.
- [ ] T042 Mistral review of component architecture: review the new and changed components (`Model uses`, `Update badge`, `Notice`, `Setting control`, `Sidebar`), tier and slot fit, reuse instead of page-local copies, and the design-system manifest and DESIGN.md alignment, then fix every finding and rerun the focused design-system tests (`scratch/review-component-architecture.md`). Verify: the review note records zero open P0 or P1 findings and `swift test --filter DesignSystemManifestTests|DesignSystemConventionTests` prints passed after the fixes.
- [ ] T043 Mistral review of code style: review the changed Swift under sk-code conventions, pure logic placement, no raw values, no native dropdown or menu, removed private highlight helpers, and comment hygiene naming no packet or task id, then fix every finding and rerun the gates (`scratch/review-code-style.md`). Verify: the review note records zero open findings and `scratch/gate1.log` and `scratch/gate2.log` still end `gate exit=0`.
- [ ] T044 Mistral review of comments: review every added or changed comment for durable why only, no ephemeral labels, no packet, task, requirement or acceptance id, and no em dash or semicolon in docs, notes or copy, then fix every finding and rerun the done-check and strict validation (`scratch/review-comments.md`). Verify: the review note records zero open findings, `scripts/done-check.sh` still reports only the operator rows, and `validate.sh --strict --no-recursive` prints `RESULT: PASSED`.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every requirement row R1 to R43 and CC-1 to CC-17 is satisfied with evidence.
- Every task line is `[x]` with its evidence named, except T041 which is the operator's.
- Every acceptance criterion is `Met` except the operator row, and every verification checklist item is ticked with evidence.
- The three Mistral review notes close with zero open findings.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
- **Parent**: `../spec.md`
- **Shared highlight owner**: `../011-component-library-and-search-highlight/spec.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [ ] CHK-101 [P0] Requirements documented in `spec.md`, covering all 6 boards, all 36 findings, CC-14 visible actions and the board ledger mapped with R1 to R43 and CC-1 to CC-17
- [ ] CHK-102 [P0] Approach defined in `plan.md` and the six board sources read
- [ ] CHK-103 [P1] Build base, 3179 test floor and checker baselines recorded in `scratch/baseline.txt`, and 011 and 007 contracts read
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] `DesignSystemConventionTests` reports 0 new violations and the ratchet does not rise
- [ ] CHK-111 [P1] Theme roles only in new and changed code, no raw colour, radius, spacing, type or motion literal
- [ ] CHK-112 [P1] Code comments explain the durable why and name no packet, task, requirement or acceptance id
- [ ] CHK-113 [P0] No new native dropdown, menu, picker or context menu is added
- [ ] CHK-114 [P0] Settings search and Shortcuts use the 011 shared search highlight and no private settings or shortcut tinting remains
- [ ] CHK-115 [P1] Pure logic carries search grouping, availability, shortcut row and conflict state, model uses and removal, notice focus and disclosure state
- [ ] CHK-116 [P0] Common actions stay always visible and clickable on the six boards and changed surfaces, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] `SettingsReviewTests` passes and is registered in `scripts/fork.sh` `TEST_FILTERS`
- [ ] CHK-121 [P0] Updated settings, shortcuts, models, About and design-system suites pass
- [ ] CHK-122 [P0] Two gate runs pass with zero failures at or above 3179 tests and equal counts
- [ ] CHK-123 [P0] Changed screens and recaptured states are re-rendered and `check_set.py` passes with plain `python3`
- [ ] CHK-124 [P0] Side-by-side check is recorded for each of the six approved boards
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-130 [P1] No colleague name, email address or private meeting content in a tracked file
- [ ] CHK-131 [P1] No third-party reference image or board PNG is tracked under the packet
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Feature catalog, playbook, changelog, READMEs and ARCHITECTURE aligned and checkers at baseline
- [ ] CHK-141 [P0] Design system manifest, A1 component folder README pages, relative Swift and gallery symlinks, dedicated gallery renders, README, HTML and DESIGN.md aligned
- [ ] CHK-142 [P0] Spec validator reports `RESULT: PASSED` under `--strict --no-recursive`
- [ ] CHK-143 [P0] Mistral review of component architecture completed with zero open findings
- [ ] CHK-144 [P0] Mistral review of code style completed with zero open findings
- [ ] CHK-145 [P0] Mistral review of comments completed with zero open findings
- [ ] CHK-146 [P0] The six board ledger rows for Search, Meetings, Shortcuts, Models, Badge and About are complete in `../board-ledger.json`, set equal to the six approved boards, with source id and source hash, viewport, render path and render hash, code SHA and side-by-side decision
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] New shared components live under `S/design-system/` and page-local logic stays in its owning app file
- [ ] CHK-151 [P1] Packet docs, scripts and scratch logs live in the packet folder
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Planning rows are complete after strict validation. Build rows stay open until the build lane runs them, and the only allowed open items at closure are the operator Manual and VoiceOver rows in `scratch/manual.md`.
<!-- /ANCHOR:summary -->
