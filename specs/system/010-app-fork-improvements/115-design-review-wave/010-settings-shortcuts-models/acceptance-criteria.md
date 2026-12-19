---
title: "Acceptance Criteria: Settings, shortcuts and models"
description: "The criteria this packet must satisfy before it may be closed, covering the six approved boards, all 36 findings, the shared search highlight adoption, the design system, the renders, two gates, the done-check and the Mistral review."
trigger_phrases:
  - "settings shortcuts models acceptance criteria"
  - "settings review closure"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Settings, shortcuts and models

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models` |
| **Scope** | Six approved boards and 36 findings across Settings search and tabs, Shortcuts, Models, About, notices and the sidebar, shared search highlight adoption, design system, docs, renders, build, gates, done-check and Mistral review |
| **Evidence** | Planned: `scripts/done-check.sh`, `scratch/` logs and `SettingsReviewTests` to be recorded by the build lane |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R1, R11, R12, CC-2, CC-3, CC-4 | Given the Settings search state at 940x640, When the Search board state is shown for "quill", Then the named header, source groups, counts, Return and Clear hints, top hit definition with Review access, readable model value and View local models all match board 1 and the shared 011 highlight | `SettingsReviewTests.settingsSearchGroupsBySourceWithCounts`, `settingsSearchTopHitRestoresAccessAndModelDestination`, Search side-by-side in `scratch/board-check.md` | Unmet | - |
| AC-002 | R2, R17, R18, R19, R20 | Given the Meetings settings page, When the summary provider and context change, Then the amber destination notice and context state update above credentials, Jump to section works by keyboard with Escape focus restore, the bleed threshold reads 60 percent under its filter, Muted apps shows its count and the page matches board 2 | `SettingsReviewTests.summaryProviderDisclosurePrecedesCredentials`, `meetingsJumpMenuFocusesSections`, `bleedThresholdReadsAsPercent`, `mutedAppsDisclosureUsesPositiveWording`, Meetings side-by-side | Unmet | - |
| AC-003 | R3, R27, R28, R29, R30 | Given a global shortcut row and a conflicted binding, When the row is viewed or the conflict count is activated, Then availability, switch, Review access and binding edit are in the row, the conflict count jumps to the conflicted row, the selected row names the fixed competing action and offers replacement while Chat keeps Command-J, Escape cancels capture before search, Fixed is quiet in its own column and the page matches board 3 | `SettingsReviewTests.shortcutRowsCarryEnablementAndAccessRecovery`, `shortcutConflictJumpsAndOffersReplacement`, `escapeCancelsCaptureBeforeClearingSearch`, Shortcuts side-by-side and the recaptured `22b` and `22d` renders | Unmet | - |
| AC-004 | R4, R35, R36, R37, R38, R39, R40, R41, R42 | Given a model with shared uses, When its row and inspector are shown, Then all uses are listed, switching is separate from guarded removal, progress shows once in the list and once in the pane with transferred size and unlock reason, the update notice names the installed build, fields share one column, destructive actions are grouped, chip targets are distinct, the language menu obeys focus and scroll at both limits, System Language shows System and its resolved pane line, Recommended repeats in the row and the count follows availability, matching board 4 | `SettingsReviewTests.modelSharedUsesListAllTasks`, `modelRemovalRequiresSwitchAndConfirmsEffects`, `modelDownloadProgressShownOnceWithTransferredSize`, `precisionLockReason`, `modelUpdateNoticeNamesLegacyAlternative`, `modelsFieldColumnAndDestructiveGroup`, `modelChipTargetsAreDistinct`, `languageMenuFocusAndScrollAtBothLimits`, `systemLanguageRowAndResolvedPaneLine`, `recommendedRepeatsInRowWhenWidthAllows`, `modelCountFollowsAvailability`, Models side-by-side and the recaptured `31e` render | Unmet | - |
| AC-005 | R5, R6, R31, R32, R33, R34 | Given the sidebar footer, About page and notices sheet, When they are shown, Then Settings fits on one line beside the compact Update badge, the badge routes to About with the accessible name View available update, the About tab dot stays, one version block opens the existing updater, support is compact and licenses reachable, credits are reachable, notices sheet pins Done with current section header and jump menu and distinct external links, and the notice fixture starts with Apache 2.0 with its expanded entry captured | `SettingsReviewTests.sidebarSettingsFitsOneLineAndBadgeOpensAbout`, `aboutVersionBlockOpensUpdater`, `aboutNoticesPinnedDoneHeaderAndJumpMenu`, `AboutAcknowledgementsTests`, `AboutNoticesViewTests`, Badge and About side-by-side and the recaptured `23c` render | Unmet | - |
| AC-006 | R7, R8, R9, R10 | Given the General settings page, When permissions, history clears, refresh and sync are read, Then microphone actions are explained beside their labels, Restart is separate, destructive clears name scope and surviving data and confirmation names the history, refresh stays beside storage total, the sync label leads with the data type and the zoom-capped keyboard scroll reaches Restart with the focus ring and wrapping arrows kept | `SettingsReviewTests.generalPermissionActionsAndHistoryCopy`, `settingsViewReachesRestartAtZoomCap`, operator row in `scratch/manual.md` | Unmet | - |
| AC-007 | R14, R15, R16 | Given the Dictation settings page, When locked values, the provider menu and App formatting are used, Then locked values stay legible with their unlock reason and model route, the provider menu restores focus to Provider on Escape and announces the dependent change, Add app sits at the trailing edge with one explanation, Screen OCR repeats no prerequisite and unavailable controls carry one reason | `SettingsReviewTests.dictationLockedValueShowsReason`, `providerPanelRestoresFocusAndAnnouncesChange`, Dictation render check | Unmet | - |
| AC-008 | R21, R22, R23 | Given the Appearance settings page, When the icon grid and hover shortcut preference are viewed in the form and in search, Then the grid wraps without cutting options with visible focus and accessible names, availability comes from one rule with its reason shown in both places, and preview margins are reduced | `SettingsReviewTests.appearanceIconGridWrapsAndNamesIcons`, `appearanceAvailabilityRuleSharedByFormAndSearch`, Appearance render check | Unmet | - |
| AC-009 | R24, R25, R26 | Given the Experimental settings page, When Vidshot start, planner readiness and Quill and Cotypist prerequisites are read, Then start groups with enablement and discloses the modifier after setup, readiness is separated from alternative setup under backend selection, the prerequisite sits in the label column and Cotypist gating is verified before navigation | `SettingsReviewTests.experimentalStartGroupsEnablement`, `experimentalBackendReadinessSeparatedFromSetup`, `quillPrerequisiteInLabelColumn`, Experimental render check | Unmet | - |
| AC-010 | CC-5, CC-6, CC-7, CC-8, CC-9, CC-10 | Given the changed tree, When it is scanned, Then every menu goes through the app's panel, no raw design value is added and the ratchet does not rise, dark only and local only hold, no real name or email is tracked, prose has no em dash or semicolon, and comments name no packet or task id | done-check legs 5 and 7, `DesignSystemConventionTests`, convention checker baseline | Unmet | - |
| AC-011 | CC-1, CC-2, CC-3, CC-4, CC-16 | Given the three settings and Shortcuts call sites listed in spec section 4, When search results render, Then they use the 011 shared highlight component, theme token and match count style, the private settings helper and call sites are gone, and no private tinting remains | done-check leg 4, `SettingsReviewTests.shortcutSearchHighlightUsesSharedComponent`, `rg -n 'SearchExcerptHighlight'` on the settings files prints no lines | Unmet | - |
| AC-012 | CC-13 | Given the design system before and after, When the manifest, component pages, README, HTML and DESIGN.md are checked, Then Model uses and Update badge are registered tier 1 entries with pages, Notice has the warning style, Setting control and Sidebar entries reflect their changes, tokens export with no raw literal and DESIGN.md sections are updated | done-check leg 6, `DesignSystemManifestTests`, `DesignTokenExportTests` | Unmet | - |
| AC-013 | CC-11, CC-12 | Given the changed surface, When accessibility, keyboard, focus and Reduce Motion are used and docs are checked, Then existing behaviours are kept, the feature catalog, playbook, changelog, READMEs and ARCHITECTURE are aligned and the anchor and scenario checkers stay at baseline | `SettingsReviewTests` focus tests, done-check leg 7, the four checker commands print the baseline lines | Unmet | - |
| AC-014 | CC-15 | Given the final build tree, When the changed screens are re-rendered and compared, Then all six boards have a recorded side-by-side check and the three recaptured gap states replace their byte-identical or missing renders | `scratch/board-check.md` with 6 passing rows, `scratch/render.log`, `check_set.py` prints `RESULT: PASS` | Unmet | - |
| AC-015 | CC-15 | Given the final tree, When the build and gates run, Then the fork build prints its `ok` line, two gate runs pass with zero failures, equal counts and at least 3179 tests, and `scripts/done-check.sh` passes every automated leg with only operator rows open | `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, `scratch/done-check.log` | Unmet | - |
| AC-016 | CC-15 | Given the final packet, When the strict validator runs without recursion, Then it prints `RESULT: PASSED` and the packet covers 6 boards, 6 High, 23 Medium and 7 Low findings in its requirements | `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`, section 4 requirement counts | Unmet | - |
| AC-017 | CC-14 | Given the finished build, When the Mistral review completes, Then component architecture, code style and comments each have a review note with zero open findings and the gates and done-check still pass after any fix | `scratch/review-component-architecture.md`, `scratch/review-code-style.md`, `scratch/review-comments.md` and the rerun gate and done-check logs | Unmet | - |
| AC-018 | R20, R7, CC-15 | Given the installed app, When the operator runs the manual and VoiceOver rows in `scratch/manual.md`, Then calendar selection below Fixture account, restart keyboard scroll at the zoom cap and VoiceOver reading of the new settings surfaces pass | `scratch/manual.md` operator rows | Deferred to the operator | Needs the installed app when nothing is recording |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** No. This is a planned packet, so every build criterion is `Unmet` until the build lane lands the work and records its evidence, and AC-018 is the operator's after an install when nothing is recording.
<!-- /ANCHOR:closure -->
