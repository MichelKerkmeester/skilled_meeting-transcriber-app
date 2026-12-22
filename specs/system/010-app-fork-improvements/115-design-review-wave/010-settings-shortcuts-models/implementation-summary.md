---
title: "Implementation Summary: Phase 115/010 settings, shortcuts and models"
description: "The settings, shortcuts and models design review child built at commit 6a4ed16c: settings search header and source groups with the shared highlight, top-hit recovery and model destination, settings copy rules, shortcut row state and conflict actions, shared model uses and guarded removal, About version block and notices header, compact sidebar update badge, Model uses and Update badge components, re-taken renders, the six board ledger rows and the verification record."
trigger_phrases:
  - "settings shortcuts models implementation summary"
  - "settings review implementation summary"
  - "phase 010 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models"
    last_updated_at: "2026-12-19T22:00:00Z"
    last_updated_by: "bd-010"
    recent_action: "Recorded the settings shortcuts and models build, renders and ledger rows"
    next_safe_action: "Operator manual and VoiceOver checks on an installed build"
    blockers: []
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/render.log"
      - "scratch/board-check.md"
      - "scratch/manual.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "bd-010-build-2026-12-19"
      parent_session_id: null
    completion_pct: 96
    open_questions: []
    answered_questions:
      - "G3 history copy: default scope and surviving-data wording recorded in SettingsGeneralCopy pending the operator's confirmation"
      - "D1 dictation unlock reason: locked values name the model route and hands-free requirement pending the operator's confirmation"
      - "P6 language menu: opens focused on the checked value, fits whole rows, shows a scroll indicator and traps focus"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary: Phase 115/010 settings, shortcuts and models

<!-- SPECKIT_LEVEL: 2 -->

<!-- ANCHOR:metadata -->
## Status

Done: closed on 2026-12-19 in the design lane, manual and VoiceOver checks in the running app deferred to the operator. Code and design-system docs landed at `6a4ed16c` on branch `bd-010`, with the render refresh and packet records in the following commits. Review round 1 fixed the shared model use data model, the model use list glyph token and the meetings jump panel metrics at `3066614e`, with the renders, indexes and verification refreshed after it. Review round 2 recorded the board record-count wording as an explicit exception to the shared match count, wired the shared muted apps copy and preview margin into their views, drove the notices jump scroll through TranscriberMotion, removed the dead model count policy and unused metrics, and corrected the stale comments at `c44d5b73`, with the build, both gates and renders rerun after it. Review round 3 wired every model logic type into the Models list and pane rendering, routed the Shortcuts filtered count through `TranscriberMatchCount`, gave failed, busy, disabled and checking updater states their own About block with message and action, rendered Review access in shortcut rows, removed the preview margin literal and menu grid spacing literals, reworded the count comments to the durable record rule, and parameterized the update badge destination and help with its docs at `f80f7033`, with the renders refreshed at `f23d48c`. Review round 4 moved the language menu contract into the shared `TranscriberPopUpButton`, marked the language definitions with `.languageMenu` so Settings and Models draw them through `TranscriberSettingControl`, implemented the Setting control label reason and inline recovery action slots with `TranscriberSettingAvailability` and `AvailabilitySlots`, placed the hover-shortcut and Quill reasons in the label column through `SettingsRow`, reused the slots in settings search and shortcut rows, and aligned the component folder pages and docs at `eed47349`, with the renders refreshed after it. Review rounds 5 to 8 derived settings search recovery and model links from setting definition metadata through the shared `TranscriberSettingControl` availability API, drove every Shortcuts row word, reason, switch and recovery from the same definition snapshot with one permission gate, moved the update badge state, destination, copy and Settings route into `TranscriberUpdateBadge.Status`, removed the sidebar `UpdateCTA` chain and page-local `SettingsUpdateBadge`, gated every model delete trigger and `deleteModel` on the shared removal policy with the Quill selection fallback, read the shared Gemma downloads from file presence for all three features, restored the 306/116/148/1fr Shortcuts columns, removed the synthetic download summary and moved the model uses card onto `TranscriberCard` at `8eefe784`, with the renders refreshed at `2833f1c3`.
<!-- /ANCHOR:metadata -->

## 1. OVERVIEW

Built the six approved boards and 36 findings of the settings review on the landed 011 shared search highlight and A1 component folder layout. The settings search gets a named header, source groups with counts, the top hit recovery and readable model value, and shortcut result state. Settings tabs gain the permission and history copy, summary provider disclosure, Jump to section panel, percent bleed threshold, Muted apps disclosure, wrapping icon grid and Experimental grouping. Shortcuts rows carry enablement and Review access, the conflict count jumps to and replaces the conflicted binding and Escape cancels capture before search. Models lists shared uses through `TranscriberModelUseList`, guards removal and derives the download, update, field, chip, language and count rules. About uses one version block with Open updater, the notices sheet names its section with a pinned Done and jump panel, and the sidebar Settings row keeps one line beside `TranscriberUpdateBadge`.

<!-- ANCHOR:what-built -->
## 2. WHAT WAS BUILT


| Id | Built at | Evidence |
|----|----------|----------|
| R1 to R6 | `settings-section-list.swift`, `settings-window.swift`, `settings-window.swift` About call site, `design-system/atoms/update-badge.swift`, `about-view.swift`, `about-acknowledgements.swift` | Six board surfaces built with the approved copy, search header and source groups, Meetings notice above credentials, Shortcuts availability columns, Models uses card and About version block, sidebar one-line Settings row and text-only badge |
| R7 to R10 | `settings-options.swift`, `settings-view.swift` | SettingsGeneralCopy permission explanations, scoped history copy and confirmation, refresh placement and sync label; zoom cap keeps the 1175x800 layout and Restart row |
| R11 to R13 | `settings-section-list.swift`, `settings-window.swift`, `shortcuts-table-layout.swift` | SettingsSearchHeader, SettingsSearchSection.groupTitle, SettingsSearchTopHit recovery and model value, shortcut SearchResult with state and parent group, no-results Clear search action |
| R14 to R16 | `settings-options.swift`, `settings-view.swift` | SettingsDictationCopy locked value reason, provider announcement, app formatting explanation and single Screen OCR prerequisite |
| R17 to R20 | `settings-options.swift`, `settings-view.swift` | SettingsMeetingsCopy summary disclosure notice above provider credentials, Jump to section TranscriberActionPanel, percent bleed threshold, Muted apps DisclosureGroup drawn from `SettingsMeetingsCopy.mutedAppsTitle(count:)` with positive wording |
| R21 to R23 | `settings-options.swift`, `settings-view.swift`, `recording-indicator-style-picker.swift`, `settings-definitions.swift` | SettingsAppearanceCopy shared hover-shortcut availability rule used by form and definition, adaptive wrapping icon grid, preview vertical margin applied to the recording indicator preview cards |
| R24 to R26 | `settings-options.swift`, `settings-view.swift` | SettingsExperimentalCopy modifier disclosure after setup, backend readiness label, Quill prerequisite in the label column and Cotypist gating |
| R27 to R30 | `shortcuts-table-layout.swift`, `shortcuts-view.swift` | ShortcutRowStateLogic availability and recovery, ShortcutConflictLogic summary and fixed competitor sentence, Replace shortcut in the row, Escape order, quiet Fixed column, shared highlight search rows |
| R31 to R34 | `design-system/organisms/sidebar-view.swift`, `about-view.swift`, `about-acknowledgements.swift` | One-line Settings row beside TranscriberUpdateBadge whose destination is About or Models and whose help and accessible name match it, AboutVersionLogic version block with Open updater and its own failed, busy, disabled and checking blocks with the message and action, the wired menuBarUpdateGuidance retry line, AboutNoticesLayout pinned Done header and jump panel, Apache 2.0 license first and external link distinction |
| R35 to R42 | `models-list-layout.swift`, `models-view.swift`, `design-system/molecules/model-use-list.swift` | ModelsUseLogic shared uses and removalConfirmation in the delete dialog, TranscriberModelUseList in the Gemma inspector, ModelsRemovalPolicy guard and confirmation, ModelsDownloadLogic progress once with transferred size and pause rules, ModelsPrecisionPolicy unlock reason on the chip and pane, ModelsUpdateNoticeLogic update notice with installed build alternative and activation effect, ModelsInspectorLayout field column and destructive group, ModelsChipTargetLogic chip targets and pane equivalents, TranscriberSettingControl rendering the shared TranscriberLanguageMenuLogic focus and scroll contract, ModelsSystemLanguage row and pane lines, ModelsRecommendedLogic row repeat, count follows availability |
| R43 | `../board-ledger.json` | Six rows for Search, Meetings, Shortcuts, Models, Badge and About with source and render hashes, viewports, code SHA, Pass decisions and fixes |
| CC-1 to CC-4 | `settings-section-list.swift`, `settings-window.swift`, `shortcuts-view.swift`, `shortcuts-table-layout.swift` | Shared TranscriberSearchHighlight consumed, including the Shortcuts table filtered row titles. The Shortcuts filtered count runs through `TranscriberMatchCount` in `TranscriberSearchBar`; the header total, source group headings and Shortcuts footer count result records. No SearchExcerptHighlight or private tint helper remains |
| CC-5 to CC-14 | whole tree | No native dropdown, menu or picker added, no raw token value, dark and local only, no real names, no em dashes or semicolons in added docs, comment hygiene clean, existing keyboard, focus and Reduce Motion behaviour kept, common actions visible and clickable with Command-K as the power path and Return reserved for typing |
| CC-15 to CC-17 | `app/design-system/`, feature catalog, playbook, changelog, architecture | Model uses and Update badge registered with A1 component folders, README and HTML anchors and DESIGN.md sections; docs aligned; built on the landed 011 foundation |


<!-- /ANCHOR:what-built -->

<!-- ANCHOR:how-delivered -->
## 3. HOW IT WAS DELIVERED

The lane started from the landed 011 merge commit recorded in `scratch/base-sha` and wrote only the 010 packet folder, its named app and design-system files and the render set. Swift changes were split into the app code and test commit, the design-system, catalog, playbook and architecture docs commit, the re-taken renders commit and the packet records commit, each with the packet `Spec:` trailer and no push or install. Pure logic was placed beside its owning surface and views read those values. The validation path ran focused suites, the fork build, two full gate runs, the full render harness under the shared render pool, `check_set.py` with plain `python3`, `scripts/done-check.sh` and `validate.sh --strict --no-recursive`.

<!-- /ANCHOR:how-delivered -->

<!-- ANCHOR:decisions -->
## 4. KEY DECISIONS

- G3 destructive history copy: the default names the chosen history and the surviving data and is recorded in `SettingsGeneralCopy` pending the operator's confirmation of the exact wording.
- D1 dictated value unlock: locked values state the model route and the hands-free requirement, recorded in `SettingsDictationCopy` pending the operator's confirmation.
- P6 language menu: opens focused on the checked value, fits whole rows, shows a scroll indicator and traps focus at both scroll limits, recorded in `TranscriberLanguageMenuLogic` and rendered by the shared `TranscriberPopUpButton` language contract consumed through `TranscriberSettingControl` on Settings and Models.
- P8 model count: derived from feature availability so the Quill board reads 27 and the full list reads 30.
- Sidebar update badge: `TranscriberUpdateBadge` drops its glyph, stays on one line beside Settings and routes to About with the accessible name View available update.

<!-- /ANCHOR:decisions -->

<!-- ANCHOR:verification -->
## 5. VERIFICATION

- Build: `scratch/build.log` holds `head=`, the fork ok line and `build exit=0`.
- Gates: `scratch/gate1.log` and `scratch/gate2.log` both pass with zero failures and equal counts of 3277 tests in 300 suites at or above the 3240 test baseline, with the Settings review, Settings section list, Shortcuts table, Models list layout, About notices view, Design system manifest, Design system conventions and Design token export suites passing.
- Renders: `scratch/render.log` holds `head=`, `SCREENSHOT-RENDER wrote 273 pictures` and `render exit=0` with no recorded issue. `check_set.py` on `app/assets/screenshots` prints `pngs=273 linked=273 missing_links=0 unlinked=0`, `contact_sheet_images=273 contact_sheet_missing=0`, `blank=0` and `RESULT: PASS`. `scratch/board-check.md` records the six side-by-side comparisons.
- Done-check: `bash scripts/done-check.sh` prints OK for every automated leg. The only FAIL lines are the operator Manual and VoiceOver rows in `scratch/manual.md`.
- Validator: `validate.sh <packet> --strict --no-recursive` prints `RESULT: PASSED`.
- Docs: catalog violations 1 at the baseline agent-terminal anchor, playbook violations 0, convention violations 0, README images PASS.
- Reviews: `scratch/review-component-architecture.md`, `scratch/review-code-style.md` and `scratch/review-comments.md` each close with zero open findings.
- Review round 1: `models-list-layout.swift` derives `TranscriberModelUseList.Use` directly with no page-local duplicate type, the model use list draws its glyph column with `TranscriberTheme.spacing16`, and `settings-view.swift` names the meetings jump panel width and offset in `SettingsView.Metrics`. Build, both gates and the full render set reran at `3066614e` with the indexes bound to that code head.
- Review round 2: the board record-count wording is recorded as an explicit exception in `DESIGN.md`, `ARCHITECTURE.md`, the feature catalog, the changelog and `SettingsSearchTaxonomy`. The settings and shortcuts tests pin the shared highlight without private terms, the muted apps label draws from `SettingsMeetingsCopy.mutedAppsTitle(count:)`, the preview vertical margin is applied in `recording-indicator-style-picker.swift`, the notices jump scroll uses `TranscriberMotion.animation` with Reduce Motion, the dead model count policy and unused about metric are removed, and `ModelsRecommendedLogic` names its row metrics. The packet done-check leg 10 reads the shared muted apps copy. Build, both gates at 3277 tests in 300 suites and the full render set reran at `c44d5b73`.
- Review round 3: `ModelsDownloadLogic`, `ModelsPrecisionPolicy`, `ModelsUpdateNoticeLogic`, `ModelsInspectorLayout`, `ModelsChipTargetLogic`, `ModelsLanguageMenuLogic`, `ModelsSystemLanguage`, `ModelsRecommendedLogic` and `ModelsUseLogic.removalConfirmation` are wired into the Models list, pane, language field and delete dialog with `variantAfterAction` switching on its action. `ShortcutsTableLogic.filteredCountLabel` routes the filtered count through `TranscriberMatchCount.total` in `TranscriberSearchBar`, the Shortcuts rows draw the shared highlight and pass `reviewAccess` from the row state, and the record-count wording request is recorded under Integrator requests. `AboutVersionLogic.block` gives failed, busy, disabled and checking their own blocks with message, action and the wired `menuBarUpdateGuidance` line. `SettingsAppearanceCopy.previewVerticalMargin` is deleted for `TranscriberTheme.spacing8`, the menu bar icon grid uses `TranscriberTheme.spacing4`, the count comments state the durable record rule, and `TranscriberUpdateBadge` carries its About or Models destination into its help, accessible name and docs. Build: `scratch/build.log` holds `head=f80f7033...`, the fork ok line and `build exit=0`. Gate 1: `scratch/gate1.log` holds `head=f80f7033...`, 3277 tests in 300 suites passed with zero failures and `gate exit=0`. Gate 2: `scratch/gate2.log` holds `head=f80f7033...`, 3277 tests in 300 suites passed with equal count and `gate exit=0`. Render: `scratch/render.log` holds `head=f80f7033...`, `SCREENSHOT-RENDER wrote 273 pictures` and `render exit=0`, and `check_set.py` with plain `python3` prints `pngs=273 linked=273 missing_links=0 unlinked=0`, `contact_sheet_images=273 contact_sheet_missing=0`, `blank=0 floor=20.0` and `RESULT: PASS`. All six board ledger rows bind code SHA `f80f7033f98a0cd8dfb66435188b6df2bcf533c6` and the refreshed render hashes.
- Review round 4: the language menu contract moved from the page-local Models field to `TranscriberPopUpButton`'s `.language` contract in `menu-panel.swift` with `TranscriberLanguageMenuLogic`, the language settings definitions carry `.languageMenu` and both Settings and Models use `TranscriberSettingControl`. `TranscriberSettingControl` implements the label reason and inline recovery action slots, `SettingsRow` draws them in the label column through `TranscriberSettingAvailability`, and settings search and shortcut rows reuse `AvailabilitySlots` and `InlineRecoveryAction`. Build: `scratch/build.log` holds `head=eed47349...`, the fork ok line and `build exit=0`. Gate 1: `scratch/gate1.log` holds `head=eed47349...`, 3277 tests in 300 suites passed with zero failures and `gate exit=0`. Gate 2: `scratch/gate2.log` holds `head=eed47349...`, 3277 tests in 300 suites passed with equal count and `gate exit=0`. Render: `scratch/render.log` holds `head=eed47349...`, `SCREENSHOT-RENDER wrote 273 pictures` and `render exit=0`, and `check_set.py` with plain `python3` prints `pngs=273 linked=273 missing_links=0 unlinked=0`, `contact_sheet_images=273 contact_sheet_missing=0`, `blank=0` and `RESULT: PASS`.
- Review rounds 5 to 8: settings search recovery and model links now come from the setting definition metadata through `TranscriberSettingControl.availability` without hardcoded setting ids, and every Shortcuts row word, reason, switch and recovery reads the same definition snapshot through `ShortcutPermissionGate`. `TranscriberUpdateBadge.Status` derives the update state, destination, label, accessible name, help and Settings route once for the sidebar badge, its tooltip, VoiceOver value, collapsed dot and Settings window, and the private `UpdateCTA` chain and page-local `SettingsUpdateBadge` are gone. Every model delete trigger, alert confirmation and `deleteModel` re-check `ModelsRemovalPolicy.canRemove` from `gemmaUses`, deleteModel carries the Quill fallback, the shared Gemma uses list reads file presence for Dictation, Quill and Cleanup, and only activity follows the selection. The Shortcuts table uses fixed 306/116/148 point action, shortcut and scope columns with a flexible availability column, the download summary has a fraction-only path with no invented byte total, and the model uses card draws through `TranscriberCard`. Build: `scratch/build.log` holds `head=8eefe784...`, the fork ok line and `build exit=0`. Gate 1: `scratch/gate1.log` holds `head=8eefe784...`, 3277 tests in 300 suites passed with zero failures and `gate exit=0`. Gate 2: `scratch/gate2.log` holds `head=8eefe784...`, 3277 tests in 300 suites passed with equal count and `gate exit=0`. Render: `scratch/render.log` holds `head=8eefe784...`, `SCREENSHOT-RENDER wrote 273 pictures` and `render exit=0`, and `check_set.py` with plain `python3` prints `pngs=273 linked=273 missing_links=0 unlinked=0`, `contact_sheet_images=273 contact_sheet_missing=0`, `blank=0 floor=20.0` and `RESULT: PASS`. All six board ledger rows bind code SHA `8eefe784af6158813b2081a58e3dc62b965688a5` and the refreshed render hashes.

<!-- /ANCHOR:verification -->

## 6. BOARD LEDGER ROWS FILLED

All six rows carry `child` `010-settings-shortcuts-models` in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, the source and render SHA-256 hashes, viewport, region, fixture, state, route, owner, test, code SHA, Pass side-by-side decision and fixes. The four 011 rows are preserved.

- Search, 940x640, render `app/assets/screenshots/screens/dark/26f-settings-search-shortcuts.png`.
- Meetings, 940x640, render `app/assets/screenshots/screens/dark/28-settings-meetings.png`.
- Shortcuts, 940x640, render `app/assets/screenshots/screens/dark/22c-shortcuts-conflict.png`.
- Models, 940x640, render `app/assets/screenshots/screens/dark/34-models-quill.png`.
- Badge, 456x126, render `app/assets/screenshots/screens/dark/23e-sidebar-settings-update.png`.
- About, 940x640, render `app/assets/screenshots/screens/dark/23f-settings-window-about-update.png`.

<!-- ANCHOR:limitations -->
## 7. KNOWN LIMITATIONS

The manual and VoiceOver checks in `scratch/manual.md` need an installed build and are the operator's. The three findings without a mockup use the documented defaults pending the operator's confirmation: G3 history copy, D1 hands-free unlock wording and P6 language menu placement. The known baseline catalog violation for the moved sidebar anchor lives in `app/feature-catalog/app-shell/agent-terminal.md` and is left at the baseline for the integrator.

<!-- /ANCHOR:limitations -->

<!-- ANCHOR:operator -->
## 8. OPERATOR-ONLY MANUAL CHECKS

The Manual and VoiceOver rows in `scratch/manual.md` remain unticked for the operator on an installed build when nothing is recording. They cover the General permission and history copy, Dictation locked values and provider menu, Meetings disclosure and Jump to section and Muted apps, Appearance icon grid and hover availability, Experimental grouping, Shortcuts row enablement and conflict replacement, Models shared uses and removal guard and language panel, the sidebar badge and About updater and notices sheet, and the VoiceOver reading of settings search, the conflict row, the model use list and the notices Done button.

<!-- /ANCHOR:operator -->

<!-- ANCHOR:integrator -->
## 9. INTEGRATOR REQUESTS

- Merge the six `010-settings-shortcuts-models` rows in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` with the other children's rows without dropping them.
- The parent 115 phase map row for `010-settings-shortcuts-models` can move from Planned to Done at code commit `3b90c336`.
- 011 owner through the integrator: `TranscriberMatchCount` owns the occurrence wording `1 match` and `N matches`. The Shortcuts filtered count now passes through `TranscriberSearchBar(count:)` using `TranscriberMatchCount.total`. The settings search header (`N results for “query”`), source group headings (`path · N`), Shortcuts footer (`N shortcuts`) and conflict chip (`N conflict(s)`) count result records or conflicts rather than search matches, so either extend `TranscriberMatchCount` with a record-count formatter or confirm these record wordings sit outside the match-count contract.
- `app/feature-catalog/app-shell/agent-terminal.md` still cites the moved `native/sources/native-app/sidebar-view.swift` anchor from before the 011 sidebar move, the known baseline catalog violation 1.
- No push and no install were performed. The installed app and its manual verification remain with the operator.

<!-- /ANCHOR:integrator -->
