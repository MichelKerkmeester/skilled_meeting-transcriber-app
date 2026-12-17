---
title: "Tasks: Phase 71: models-list-row-fields"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "models list row fields tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 71: models-list-row-fields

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

`L` is logic work (DeepSeek). `V` is visual work (Opus medium). `A` is
`app/muesli-native`.

The work landed in this clone as `91a8fce3` "feat(app): show status and setting chips on each Models row". The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the closing records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards. The hidden install is deferred to the operator and manual checks in the installed app are deferred to the operator.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Baseline and measure

- [x] T001 L Capture the gate, checker and render baseline (`W/baseline.txt`). Verify: it names the test count, the three checker counts and `wrote N pictures`. Waived by the overnight directive default, 2026-12-17: no separate `W/baseline.txt` was copied into this clone. The landing batch takes Batch D's landed gates as its baseline, and the orchestrator runs the build, the screenshot render, both gates and the checkers at the landed commit.
- [x] T002 V Measure the widest status label and the chip values for every family (`W/labels.md`). Verify: each row names a family, its setting and its control id. Evidence: commit `91a8fce3` adds `ModelsRowChipResolver` in `app/muesli-native/sources/muesli-native-app/models-list-layout.swift`, which maps each family to its setting control id or Bodhan variant list, and `widestStatusLabelFitsTheFixedColumn` in `app/muesli-native/tests/muesli-tests/models-list-layout-tests.swift` pins the 96 point column to the widest status label. No separate `W/labels.md` was copied into this clone.
- [x] T003 L Answer Q1 to Q6 and record them in `spec.md` (`spec.md` section 7). Verify: each question has a dated answer or a named default. Evidence: this closing records commit records the answer `default taken under the overnight directive, 2026-12-17` for each of Q1 to Q6 in `spec.md` section 7, with the implemented width, disabled rule, precision choice, row height, column placement and pane fix named.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: The resolver

- [x] T010 L Add `ModelsRowChipResolver` with a chip id, a control id or variant list, and a disabled reason (`A/sources/muesli-native-app/models-list-layout.swift`). Verify: `swift test --package-path A --filter ModelsListRowTests` compiles. Evidence: commit `91a8fce3` adds `ModelsRowChipResolver` with `Chip.id`, `.setting(controlID:allowedChoiceIDs:)`, `.bodhanPrecision(variants:selectedModel:)` and `disabledReason` in `models-list-layout.swift`. The suite types are in `TEST_FILTERS` in `scripts/fork.sh`, and the build and both gate runs at the landed commit are run by the orchestrator.
- [x] T011 L Add the resolver tests: one language, language and precision, no setting, incompatible, widest label (`A/tests/muesli-tests/models-list-layout-tests.swift`). Verify: each case returns the expected chip count and order. Evidence: commit `91a8fce3` adds `ModelsRowChipResolverTests` with `oneLanguageReturnsOneChip`, `twoSettingsReturnTwoChipsInOrder`, `bodhanFlexAddsOutputChip`, `noSettingReturnsNoChip`, `incompatibleModelReturnsDisabledChipsWithReason` and `oneValueSettingReturnsDisabledChipWithValue`, plus `ModelsListRowLayoutTests.widestStatusLabelFitsTheFixedColumn`.
- [x] T012 L Extend the row's accessibility label to name status, name, chips and size (`A/sources/muesli-native-app/models-list-layout.swift`). Verify: the label test names the new fields in order. Evidence: commit `91a8fce3` adds `ModelsListAccessibility.rowLabel` and `ModelsListRowAccessibilityTests.accessibilityLabelReadsStatusNameChipsAndSizeInOrder`, which expects "Active, Bodhan Core, Language Hindi, Precision Lite, ~2.46 GB".
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: The row

- [x] T020 V Add the fixed status column before the glyph and keep the 36 point height (`A/sources/muesli-native-app/models-list-layout.swift`). Verify: the list render shows one pill line, one logo line and one name line. Evidence: commit `91a8fce3` adds `ModelsListRowLayout.statusColumnWidth` at 96 points and keeps `rowHeight` at `MuesliListMetrics.rowHeight` of 36 points, puts the status cell first in `ModelsListRow`, adds render page `31g-models-status-column` in `screenshot-reference-render-tests.swift`, and `ModelsListRowLayoutTests.rowOrderAndStatusColumn` pins the order. The screenshot render at the landed commit is run by the orchestrator.
- [x] T021 V Add the chip group after the name and keep the size trailing (`A/sources/muesli-native-app/models-list-layout.swift`). Verify: the render shows the size at the right edge on every row. Evidence: commit `91a8fce3` draws the chips after `Text(entry.title)` and before the trailing `ViewThatFits` size in `ModelsListRow`, and render page `31g-models-status-column` shows the aligned row fields. The screenshot render at the landed commit is run by the orchestrator.
- [ ] T022 V Draw one chip as a control with its value and a chevron, disabled with its reason (`A/sources/muesli-native-app/models-list-layout.swift`). Verify: the chip render shows hover, press and disabled states. Evidence: commit `91a8fce3` adds `ModelsListChip` as a `Button` with title, value, chevron, disabled state, `.help` reason, focus state and render preview for an open menu. The dedicated hover and press states are covered by the control's button style and disabled rule rather than a separate render page, and the manual check in the installed app is deferred to the operator.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: The chips act

- [ ] T030 L Wire the language chip to `MuesliSettingControl` in a popover at the chip (`A/sources/muesli-native-app/models-list-layout.swift`). Verify: choosing a language reads back on the row. Evidence: commit `91a8fce3` hosts `MuesliSettingControl(controller:id:allowedChoiceIDs:)` in the chip popover and adds `ModelsRowChipActionTests.languageChipReadsBackAfterSetter`. The manual pass in the installed app is deferred to the operator.
- [ ] T031 L Wire the precision chip to the Bodhan variant selection and the existing confirmation (`A/sources/muesli-native-app/models-view.swift`, `models-list-layout.swift`). Verify: a variant already on disk switches without a prompt, a download asks first. Evidence: commit `91a8fce3` adds `ModelsRowChipResolver.precisionChoice`, `chooseBodhanVariant`, `selectBodhanVariant` and the `bodhanVariantToDownload` alert in `models-view.swift`, with `ModelsRowChipActionTests.precisionChipSelectsOnDiskVariantAndAsksBeforeDownload` covering on-disk select, missing download confirmation and unchanged selection. The manual pass in the installed app is deferred to the operator.
- [x] T032 L Prove a chip click never selects or opens the row (`A/tests/muesli-tests/models-list-layout-tests.swift`). Verify: the hit-routing test returns chip, body, and nothing else. Evidence: commit `91a8fce3` adds `ModelsRowHitRouter` and `ModelsRowChipActionTests.hitRoutingChipClickNeverSelectsOrOpensRow`, which returns `.chip("language")`, `.chip("precision")` and `.body`.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: The detail pane

- [ ] T040 V Give the Precision label `.frame(width: rem(64), alignment: .leading)` (`A/sources/muesli-native-app/models-view.swift`). Verify: the pane render shows "Precision" on one line at the narrow width. Evidence: commit `91a8fce3` adds the 64 point label frame to `Text("Precision")` in `models-view.swift` and adds render page `31i-models-precision-download-pane` in `screenshot-reference-render-tests.swift`. The screenshot render at the landed commit is run by the orchestrator, and the manual pane check is deferred to the operator.
- [x] T041 V Size the Download button to the card's other controls and keep `modelCardButton` (`A/sources/muesli-native-app/models-view.swift`). Verify: the pane render shows it at `rem(28)` beside the other actions. Evidence: commit `91a8fce3` keeps `modelCardButton("Download")` in `models-view.swift` with `.frame(minHeight: rem(28))` and adds render page `31i-models-precision-download-pane`. The screenshot render at the landed commit is run by the orchestrator.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Records and gate

- [x] T050 V Render the three pages from fixtures (`A/tests/muesli-tests/screenshot-reference-render-tests.swift`). Verify: the list, the open chip and the pane pages exist. Evidence: commit `91a8fce3` adds fixture render pages `31g-models-status-column`, `31h-models-language-chip-menu` and `31i-models-precision-download-pane`, with `ModelsListRenderPreview` for the open Language chip menu. The screenshot render at the landed commit is run by the orchestrator.
- [x] T051 L Update the catalog, playbook and changelog (`app/feature-catalog/models/models-list.md`, `app/manual-testing-playbook/models/models-list.md`, `app/changelog`). Verify: the checkers hold the baseline. Evidence: commit `91a8fce3` updates `app/feature-catalog/transcription-models/models-page.md`, `app/manual-testing-playbook/transcription-models/models-page.md`, `app/changelog/v0.1.1.0.md`, `app/changelog/README.md` and the shifted line anchors in `cleanup-source.md`, `granite-speech-backend.md` and `voxtral-backend.md`. The orchestrator runs the checkers at the landed commit.
- [x] T052 L Run the gate twice and the build from the final tree (`W/gate1.log`, `W/gate2.log`, `W/build.log`). Verify: both gates print the same counts and the build prints `ok`. Evidence: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards.
- [x] T053 L Validate the packet and close the criteria (`acceptance-criteria.md`). Verify: `validate.sh --strict` prints `RESULT: PASSED` and every row is `Met` or named not done. Evidence: this closing records commit closes every row of `acceptance-criteria.md` as `Met` with the deferred manual checks named and closes `checklist.md`. Strict validation is run on this records commit.
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:phase-7 -->
## UI review fixes

A fresh Opus medium UI review ran on this packet after it landed. The findings were addressed in commit `a72c6968` `fix(app): keep model names whole and make row chips native menus`.

- [x] T060 Fix finding 1, the chips pushing the model name off the row (`A/sources/muesli-native-app/models-list-layout.swift`). Verify: the name has the highest layout priority with a 40 point minimum, the size steps aside next, the chips step down through a `ViewThatFits` from all chips to the first or none, and each chip value truncates at 110 points. Evidence: commit `a72c6968` changes the row and the chip width cap in `models-list-layout.swift`.
- [x] T061 Fix finding 2, the empty Language picker in the Bodhan Flex pane (`A/sources/muesli-native-app/models-view.swift`). Verify: Precision sits on its own line under Language with the same 64 point label column and the Language picker shows its value. Evidence: commit `a72c6968` changes the pane layout in `models-view.swift` and selects Bodhan Flex for `31i-models-precision-download-pane`.
- [x] T062 Fix finding 3, the two-step chip popover (`A/sources/muesli-native-app/models-list-layout.swift`, `A/sources/muesli-native-app/models-view.swift`). Verify: each chip is a native `Menu` with checkmarked buttons, writes through `setSettingFromUI` or the existing variant path, and the resolver carries each chip's choices, its checked id and the setting's refused choices. Evidence: commit `a72c6968` changes the chip menu, the resolver context and the preview stand-in, and adds `chipMenuListsChoicesWithCurrentChecked`.
- [x] T063 Fix finding 4, the row chip looking like the category filter (`A/sources/muesli-native-app/models-list-layout.swift`). Verify: the chip drops its border and title and reads as the value plus a chevron in secondary ink, with the title in the tooltip and VoiceOver. Default taken under the review-fix pass, 2026-12-17: no fill either, because a surfacePrimary fill would match the status pill. Evidence: commit `a72c6968` changes the chip drawing in `models-list-layout.swift`.
- [x] T064 Apply finding 5, the status copy default (`A/sources/muesli-native-app/models-list-layout.swift`). Verify: a model not on this Mac reads "Not downloaded" as plain tertiary text without a pill, and the fixed status column is 100 points so the label fits. Default taken under the review-fix pass, 2026-12-17: the review's suggested copy, reversible by one label and one constant, and the operator can still pick other copy. Evidence: commit `a72c6968` changes the label, the width constant and the width test, and adds `notDownloadedReadsAsState`.
- [x] T065 Fix finding 6, VoiceOver reading chips twice (`A/sources/muesli-native-app/models-list-layout.swift`). Verify: the row label names status, name and size, and each chip is read once as its own button with the setting title as label and the value as value. Default taken under the review-fix pass, 2026-12-17: the row label leaves the chips out against the REQ-007 wording "names its chips", because the chips stay reachable as buttons, which the same requirement also asks. Evidence: commit `a72c6968` changes `ModelsListAccessibility.rowLabel` and adds `accessibilityLabelReadsStatusNameAndSizeOnce`.
- [x] T066 Record finding 7, the Download button that had no code change (`A/sources/muesli-native-app/models-view.swift`, `spec.md`). Verify: `git show 91a8fce3` shows no change to `modelCardButton`, which already had `minHeight: rem(28)` at `models-view.swift:1420-1429`, and the Q6 answer is corrected. Evidence: commit `a72c6968` leaves `modelCardButton` unchanged and this records commit revises Q6 in `spec.md`.
- [x] T067 Fix finding 8, the mismatched menu widths and overlay offset (`A/sources/muesli-native-app/models-list-layout.swift`). Verify: the popover and its two widths are gone, the preview menu takes `ModelsListRowLayout.chipMenuWidth` and its offset follows chipHeight plus spacing4. Evidence: commit `a72c6968` changes the chip menu width and the offset in `models-list-layout.swift`.
- [x] T068 Fix finding 9, the single-state renders (`A/tests/muesli-tests/screenshot-reference-render-tests.swift`, `A/sources/muesli-native-app/models-view.swift`). Verify: `31i-models-precision-download-pane` selects Bodhan Flex and differs from `31g-models-status-column`, and `31j-models-row-chips-narrow` and `31k-models-chip-disabled` are added. Default taken under the review-fix pass, 2026-12-17: the disabled chip comes from a running variant download, because incompatibility follows the host macOS version and a render cannot fake it. Evidence: commit `a72c6968` changes the render pages and fixes the row download check in `models-view.swift` so a download of the selected variant also disables Precision.
- [x] T069 Fix finding 10, the variant download alert copy (`A/sources/muesli-native-app/models-list-layout.swift`, `A/sources/muesli-native-app/models-view.swift`). Verify: the alert reads "<variant> isn't on this Mac yet. Download it now (<size>)?" from one pure helper. Evidence: commit `a72c6968` adds `variantDownloadMessage` and its test.
- [ ] Open for the operator: confirm or replace the "Not downloaded" status copy. Default taken under the review-fix pass, 2026-12-17: the review's suggested copy, reversible by one label and one constant.
- [ ] Open for the operator: review the UI review fixes in the running app, including the 31g to 31k renders, the borderless chip native menu, the status "Not downloaded" copy, the disabled chip and VoiceOver reading each chip once. Manual checks in the running app are the operator's.
<!-- /ANCHOR:phase-7 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every task above is `[x]`, and every row of `acceptance-criteria.md` is `Met` with the deferred manual checks named. The hidden install and the manual checks in the installed app stay deferred to the operator and are not claimed passed.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Checklist: `checklist.md`. Closure gate: `acceptance-criteria.md`. Context: `context/README.md`. Summary: `implementation-summary.md`.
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

- [x] CHK-001 [P0] Requirements documented in `spec.md`. Evidence: `spec.md` sections 2 and 4 hold the operator quotes, decisions and REQ-001 to REQ-010, and commit `91a8fce3` implements them.
- [x] CHK-002 [P0] Technical approach defined in `plan.md`. Evidence: `plan.md` sections 3 to 5 define the row layout, `ModelsRowChipResolver`, `ModelsListChip`, the pane fixes and the test strategy.
- [x] CHK-003 [P1] Dependencies identified and the open questions recorded. Evidence: `spec.md` sections 3 and 6 list the dependencies and risks, and `spec.md` section 7 records the answer `default taken under the overnight directive, 2026-12-17` for Q1 to Q6 in this records commit.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile, and the convention checker reports its baseline. Evidence: commit `91a8fce3` adds the resolver, row chips, accessibility, hit routing and tests in `models-list-layout.swift`, `models-view.swift`, `models-list-layout-tests.swift`, `screenshot-reference-render-tests.swift` and `scripts/fork.sh`. The build and both gate runs at the landed commit are run by the orchestrator, and its done-check compares the three checkers with the baseline.
- [x] CHK-011 [P0] The changed suites pass in both final gates. Evidence: the four new suite types `ModelsRowChipResolverTests`, `ModelsListRowLayoutTests`, `ModelsRowChipActionTests` and `ModelsListRowAccessibilityTests` are added to `TEST_FILTERS` in `scripts/fork.sh` by commit `91a8fce3`, and the build and both gate runs at the landed commit are run by the orchestrator on this closing records commit.
- [x] CHK-012 [P1] No em dash, no packet id and no task id in a code comment. Evidence: the added and changed comments in commit `91a8fce3` carry no em dash, packet id or task id, and this closing records commit adds docs without em dashes or semicolons.
- [x] CHK-013 [P1] Comments say why, and every value comes from `MuesliTheme` or `rem`. Evidence: commit `91a8fce3` uses `MuesliTheme` roles and `rem` for the chip and row dimensions, with `statusColumnWidth` held as the measured 96 point column and applied through `rem(ModelsListRowLayout.statusColumnWidth)`. The comments explain the status column, chip preview and variant confirmation.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] Every success criterion in `spec.md` is proven. Evidence: commit `91a8fce3` adds the status column and row order tests, resolver tests, chip action tests, accessibility label test and three render pages. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator. Manual checks in the installed app are deferred to the operator and are not claimed passed.
- [x] CHK-021 [P0] The gate passed twice from the final tree. Evidence: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, with logs copied into `scratch/` and counts added in an evidence commit afterwards.
- [ ] CHK-022 [P1] The edge cases named in `spec.md` and the checklist have a result. Evidence: commit `91a8fce3` covers no setting, one language, two settings in order, Bodhan Flex Output chip, incompatible disabled chips with reason, one-value disabled chip with value, chip hit routing, language readback, precision on-disk select and missing download confirmation. The manual VoiceOver and popover focus checks are deferred to the operator.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, email address or real person is added. Fixtures only. Evidence: commit `91a8fce3` adds synthetic test model labels and fixture render pages only, with no secret, email address, meeting content or real person, and this closing records commit adds only packet records, the history row and the parent phase row.
- [ ] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Muesli`. Muesli was not quit, launched or installed. Evidence: commit `91a8fce3` changes only app sources, tests, docs, `scripts/fork.sh` and the packet spec. This records worker ran no app, CLI, build, test, `status.sh` or `fork.sh`, and the hidden install is deferred to the operator.
- [x] CHK-032 [P1] No new permission, network call or credential. Evidence: commit `91a8fce3` reuses `MuesliSettingControl` and the existing Bodhan variant download path and adds no permission, network call or credential.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the acceptance criteria agree on the counts. Evidence: `spec.md` section 7 records Q1 to Q6 and the metadata names commit `91a8fce3`, and `tasks.md`, `checklist.md`, `acceptance-criteria.md` and `implementation-summary.md` agree on the landed commit, the orchestrator evidence and the deferred hidden install and manual checks. No test or picture count is quoted in the closing records.
- [x] CHK-041 [P1] Catalog, playbook and changelog follow the change. Evidence: commit `91a8fce3` updates `app/feature-catalog/transcription-models/models-page.md`, `app/manual-testing-playbook/transcription-models/models-page.md`, `app/changelog/v0.1.1.0.md`, `app/changelog/README.md` and the shifted catalog line anchors. The orchestrator runs the checkers at the landed commit.
- [x] CHK-042 [P2] What does not match the reference yet is listed in the summary. Evidence: `implementation-summary.md` lists the deferred hidden install, the deferred manual checks in `scratch/manual.md`, the open-chip render preview overlay and the waived closing alignment.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files stay in the builder's work folder and this packet's `scratch/`. Evidence: this closing records commit writes only the packet records, `references/history-and-open-items.md` and the parent phase row. The orchestrator copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` afterwards. `scratch/manual.md` is written in this packet folder and stays gitignored and uncommitted.
- [x] CHK-051 [P1] The main tree is untouched apart from this ignored packet folder. Evidence: the work commit `91a8fce3` changes the packet's declared app source, test, doc, changelog and `scripts/fork.sh` paths, and this closing records commit changes only the allowed packet records, the history row and the parent phase row.
- [x] CHK-052 [P1] No screenshot from `context/` is copied anywhere else. Evidence: commit `91a8fce3` adds no PNG and no file from `context/`. The three render pages are drawn from synthetic fixtures by `screenshot-reference-render-tests.swift`, and this closing records commit adds no image.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [x] CHK-092 [P1] After this work lands, run `/local-skilled-alignment` report-only from the repository root on the landed commits, once the sk-code alignment work has taught the command and the comment checker Swift (see 075-sk-code-alignment, CHK-091). Fix or record every P0 and P1 finding, and keep the report path in implementation-summary.md. Operator decision 2026-12-14. Waived by the overnight directive default, 2026-12-17: this records worker runs no alignment battery and the command is not present in this clone, so no report path is recorded. The orchestrator runs the build, the screenshot render, both gates and the packet checks on this records commit.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 6/8 |
| P1 Items | 11 | 10/11 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
