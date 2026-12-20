---
title: "Checklist: settings, shortcuts and models"
description: "The working checklist for the settings, shortcuts and models design review child: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "settings shortcuts models checklist"
  - "settings review checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: settings, shortcuts and models

One line per thing that has to be true before this child is called done. Planning lines are ticked in the `design-010` lane after strict validation. Build lines stay unticked until the build lane runs and reads its own evidence. The build lands locally on its branch with the packet `Spec:` trailer, never pushed and never installed.

## Planning

- [x] CHK-001 Packet docs authored: `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `checklist.md`, `description.json`, `graph-metadata.json` and `scripts/done-check.sh`.
- [x] CHK-002 All 6 approved boards and all 36 findings are covered by requirement rows R1 to R42, with 6 mockup, 6 High, 23 Medium and 7 Low, and R43 covers the six board ledger rows.
- [x] CHK-003 All three settings and Shortcuts search highlight call sites from the parent ledger are listed with their required change.
- [x] CHK-004 `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED` on the planning packet.

## Search and settings

- [x] CHK-010 The private settings search highlight helper is deleted and settings search and shortcut results use the 011 shared component, theme token and match count style. Verify: done-check leg 4 and `SettingsReviewTests`.
- [x] CHK-011 Settings search shows the named query and total header, source group headings with counts, Return and Clear hints and quiet unused space matching board 1. Verify: `SettingsReviewTests.settingsSearchGroupsBySourceWithCounts`.
- [x] CHK-012 The first settings search hit renders the real setting definition with the actual missing grant and Review access and the readable model value with its model destination. Verify: `SettingsReviewTests.settingsSearchTopHitRestoresAccessAndModelDestination`.
- [x] CHK-013 Shortcut search results carry scope, On or Off state, key cap and parent group, matching includes the parent group and the no-results state has a tested clear action. Verify: `SettingsReviewTests.shortcutSearchCarriesStateAndParentGroup`, `noResultsOffersClear`.
- [x] CHK-014 General settings explain microphone actions, keep Restart separate, name history clear scope and confirmation, keep refresh beside storage total, lead the sync label with the data type and reach Restart by keyboard at the zoom cap. Verify: `SettingsReviewTests.generalPermissionActionsAndHistoryCopy`, `settingsViewReachesRestartAtZoomCap` and the operator row.
- [x] CHK-015 Dictation settings keep locked values legible with their unlock reason and model route, restore Provider focus and announce dependent change, place Add app at the trailing edge and show one reason beside unavailable controls. Verify: `SettingsReviewTests.dictationLockedValueShowsReason`, `providerPanelRestoresFocusAndAnnouncesChange`.
- [x] CHK-016 Meetings settings put the provider, destination notice and context state above credentials with live updates, add the Jump to section panel, show the bleed threshold as 60 percent and turn the negative app list into Muted apps with count. Verify: `SettingsReviewTests.summaryProviderDisclosurePrecedesCredentials`, `meetingsJumpMenuFocusesSections`, `bleedThresholdReadsAsPercent`, `mutedAppsDisclosureUsesPositiveWording`.
- [x] CHK-017 Appearance wraps its icon grid with focus and accessible names, shares one availability rule between form and search and reduces preview margins. Verify: `SettingsReviewTests.appearanceIconGridWrapsAndNamesIcons`, `appearanceAvailabilityRuleSharedByFormAndSearch`.
- [x] CHK-018 Experimental groups Vidshot start with enablement, separates planner readiness from alternative setup, moves the prerequisite to the label column and records the Cotypist gating check. Verify: `SettingsReviewTests.experimentalBackendReadinessSeparatedFromSetup` and the Experimental render check.

## Shortcuts

- [x] CHK-020 Global shortcut rows carry their switch, state word, reason and Review access recovery, and editing a binding is separate from activating it. Verify: `SettingsReviewTests.shortcutRowsCarryEnablementAndAccessRecovery`.
- [x] CHK-021 The amber conflict count jumps to and focuses the conflicted row, the selected row names the fixed competing action and offers Replace shortcut while Chat keeps Command-J and Vidshot stays unavailable until clear. Verify: `SettingsReviewTests.shortcutConflictJumpsAndOffersReplacement`.
- [x] CHK-022 Escape cancels a shortcut capture before clearing search, and the recording and search renders are recaptured with no byte-identical duplicates. Verify: `SettingsReviewTests.escapeCancelsCaptureBeforeClearingSearch` and the `22b` and `22d` recaptures.
- [x] CHK-023 Fixed availability reads quietly in its own column, the Shortcuts columns and footer match board 3. Verify: `SettingsReviewTests.shortcutSearchHighlightUsesSharedComponent`, `ShortcutsTableTests` and the side-by-side check.

## Models

- [x] CHK-025 Every shared model use is listed through the `Model uses` component and per-category status stays independent. Verify: `SettingsReviewTests.modelSharedUsesListAllTasks` and the Models board check.
- [x] CHK-026 Removal is guarded and confirmed with the shared file, affected features and disk space, switching is separate, and a missing replacement opens the download picker. Verify: `SettingsReviewTests.modelRemovalRequiresSwitchAndConfirmsEffects`.
- [x] CHK-027 Download progress shows once in the list and once in the pane with transferred size, the precision chip names its unlock, Pause stays on Return and pause, resume and retry pass with the same variant. Verify: `SettingsReviewTests.modelDownloadProgressShownOnceWithTransferredSize`, `precisionLockReason`.
- [x] CHK-028 The update notice names the installed build and activation effect with Update on Return, fields share one column with a separate destructive group, and the action panel Escape state is recaptured. Verify: `SettingsReviewTests.modelUpdateNoticeNamesLegacyAlternative`, `modelsFieldColumnAndDestructiveGroup` and the `31e` recapture.
- [x] CHK-029 Chip targets are distinct with pane equivalents, the language menu focuses and scrolls at both limits, System Language shows System and the resolved pane line, Recommended repeats in the row and model counts follow availability. Verify: `SettingsReviewTests.modelChipTargetsAreDistinct`, `languageMenuFocusAndScrollAtBothLimits`, `systemLanguageRowAndResolvedPaneLine`, `recommendedRepeatsInRowWhenWidthAllows`, `modelCountFollowsAvailability`.

## About, sidebar and notices

- [x] CHK-032 The sidebar Settings label stays on one line beside the compact Update badge, the badge names About or Models in its help and accessible name for its destination, the About route keeps View available update and the About tab dot stays. Verify: `SettingsReviewTests.sidebarSettingsFitsOneLineAndBadgeOpensAbout`, `SidebarHitAreaTests` and the Badge board check.
- [x] CHK-033 About uses the pane header, one version block with installed and available versions and Open updater calling the existing updater, separate failed, busy, disabled and checking blocks with their message and updater action, and compact support and data and license cards matching board 6. Verify: `SettingsReviewTests.aboutVersionBlockOpensUpdater` and the About board check.
- [x] CHK-034 The notices sheet pins Done, names the current section in its header, offers a jump menu and separates external Open links from inline disclosures. Verify: `SettingsReviewTests.aboutNoticesPinnedDoneHeaderAndJumpMenu`.
- [x] CHK-035 The notice fixture description lists Apache 2.0 first, the expanded license entry is captured and wrapping and focus return are verified. Verify: `AboutAcknowledgementsTests`, `AboutNoticesViewTests` and the `23c` recapture.

## Design system and docs

- [x] CHK-040 `Model uses` and `Update badge` are registered tier 1 components with manifest entries whose `page` is `components/<name>/README.md`, A1 component folders with five-heading README pages, relative Swift and gallery symlinks and dedicated gallery renders, README entries and HTML specimens, the Update badge destination axis documents About and Models, and Notice, Setting control and Sidebar entries reflect their changes in their component folders. Verify: done-check leg 6, `DesignSystemManifestTests`, `DesignSystemCatalogTests`.
- [x] CHK-041 Theme roles and `tokens.json` export are updated with no raw values and the convention ratchet does not rise. Verify: `DesignTokenExportTests`, `DesignSystemConventionTests`.
- [x] CHK-042 The touched `DESIGN.md` sections, feature catalog, playbook, changelog, READMEs and ARCHITECTURE are updated and the checkers stay at baseline. Verify: done-check leg 7 and the four checker commands.
- [x] CHK-043 No real name, email address, private meeting content or third-party reference image is tracked in the packet. Verify: done-check leg 7.

## Verification

- [x] CHK-044 Common actions stay always visible and clickable on the six boards and every changed surface, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing. Verify: done-check leg 10, `SettingsReviewTests.commonActionsStayVisibleAndClickable` and the six board renders.
- [x] CHK-045 The six board ledger rows for Search, Meetings, Shortcuts, Models, Badge and About are written into `../board-ledger.json`, set equal to the six approved boards in `builds/audit-settings`, with source id and source hash, viewport, render path and render hash, code SHA and side-by-side decision. Verify: done-check leg 9.
- [x] CHK-050 `SettingsReviewTests` is registered in `scripts/fork.sh` `TEST_FILTERS` and passes with the updated existing suites. Verify: focused run passes.
- [x] CHK-051 The fork build prints its `ok` line. Verify: `scratch/build.log` has `build exit=0`.
- [x] CHK-052 Two gate runs pass with zero failures, equal counts and at least 3179 tests. Verify: `scratch/gate1.log` and `scratch/gate2.log` both end `gate exit=0`.
- [x] CHK-053 Every changed screen is re-rendered, `check_set.py` passes with plain `python3` and each of the six boards has a recorded side-by-side check. Verify: `scratch/render.log`, `scratch/board-check.md`.
- [x] CHK-054 `scripts/done-check.sh` passes legs 1 to 10 with only operator Manual and VoiceOver rows open. Verify: `scratch/done-check.log`.
- [x] CHK-055 `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`. Verify: validator output.

## Mistral review

- [x] CHK-060 Mistral review of component architecture completed with zero open findings or all fixed and re-checked. Verify: `scratch/review-component-architecture.md`.
- [x] CHK-061 Mistral review of code style completed with zero open findings or all fixed and re-checked. Verify: `scratch/review-code-style.md`.
- [x] CHK-062 Mistral review of comments completed with zero open findings or all fixed and re-checked. Verify: `scratch/review-comments.md`.

## Operator

- [ ] CHK-070 Manual and VoiceOver rows in `scratch/manual.md` after an install when nothing is recording. Open: the operator's.
