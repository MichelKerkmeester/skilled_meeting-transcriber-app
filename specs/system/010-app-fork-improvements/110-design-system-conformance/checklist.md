---
title: "Checklist: design-system-conformance"
description: "The working checklist for the design-system conformance pass: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "design system conformance checklist"
  - "content-aware table columns checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: design-system-conformance

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code and records land locally on branch `b110` with the Spec trailer, never pushed and never installed. The manual and VoiceOver checks in the running app are deferred to the operator.

## Held items and shared controls

- [x] Every 107 held item for 088 to 093 is recorded as done, built here or dropped with a reason. Met: `spec.md` section 4 lists each item with code evidence, the two 088 shared items are built here, the 089 contact-photo avatar step is dropped because no contact photo is modeled and the 093 Escape rule is deduplicated.
- [x] The Dictionary threshold slider uses the shared `TranscriberSlider` range form with the preset marks. Met: `slider.swift` adds the range initializer, `TranscriberSliderMark` and the continuous track, `DictionaryThresholdPopover` passes `DictionaryThresholdPreset` marks and the private `ThresholdSlider` is deleted.
- [x] The Dictionary tags cell is a removable `TranscriberTagGroup` with arrow focus, Delete removal and a trailing add button. Met: `TranscriberTagGroupLogic`, `TranscriberTagGroup.Style.removable`, `TranscriberRemovableTag` and `DictionaryTagsCell` with `onRemoveTag`.
- [x] The two segmented controls are merged into `TranscriberSegmentedControl` with `switch` and `keyed` styles, the radio group keys and every call site converted. Met: new `segmented-control.swift`, every `TranscriberSegmentedSwitch` call converted, old files deleted and `TranscriberSegmentedControlLogic` tests added.
- [x] The Settings Escape rule is written once. Met: `SettingsWindowEscape.action` delegates to `TranscriberSearchFieldLogic.escape`.

## Content-aware table columns

- [x] `TranscriberInlineTableLayout.layout` is a pure content-aware layout taking measured widths, keeps `minWidth` floors and `dropOrder`, and removes `fraction` from the column type and every caller. Met: layout and `TranscriberTableMeasurement` in `inline-table-layout.swift`, callers in folder browser, Dictionary and People, and no `fraction` on `TranscriberTableColumn`.
- [x] Number and date columns keep their measured width, text columns share the rest in proportion to measured need, and truncation takes width first from the column with the most excess over its fair share. Met: the layout branch and `truncationTakesFromTheWidestFirst`.
- [x] The folder browser list, Dictionary and People tables measure the header and every row in the current list at the current zoom and recompute on rows, sort, zoom and width changes. Met: `measuredListWidths`, `measuredWidths(for:)` and `measuredWidths(for:)` compute from the current state and all rows, passed into the pure layout.
- [x] Tests prove the short-name folder list, the long-title meeting list, the width bound, drop order at narrow widths and two zoom factors, and widest-first truncation. Met: `TranscriberInlineTableTests` cases `shortFolderNamesGiveLatestTheRoom`, `longTitleMeetingListKeepsNameReadable`, `columnsNeverExceedTableWidth`, `dropOrderHoldsAtTwoZoomFactors` and `truncationTakesFromTheWidestFirst`, plus the wide-share test.
- [x] The Editable table README entry and rules carry the new width rule and its references to CSS table layout and NSTableView. Met: updated `app/design-system/README.md` rules bullet and the new five-heading Editable table entry with links.

## Manifest, docs and guards

- [x] Every component in `components.json` has a five-heading README entry and an HTML anchor, each naming an open-source reference with a link. Met: 29 entries added and Segmented control, Slider and Editable table rewritten, anchors checked by the enforced parity test.
- [x] The Tag group and Underline tabs tier 2 entries carry models and Editable table carries a Root view. Met: `TranscriberTagGroupLogic`, `TranscriberUnderlineTabsLogic`, `TranscriberEditableTable`, manifest lists each.
- [x] Manifest parity and unlisted view checks are enforced and pass with zero findings. Met: `DesignSystemManifestTests.enforced = true` and the suite passes in both gate runs.
- [x] The token export golden stays passing without regenerating `tokens.json`. Met: no theme value changed and `DesignTokenExportTests` passes in both gate runs.
- [x] `DesignSystemComponentsTests` is registered in `scripts/fork.sh` `TEST_FILTERS` and runs in both gates. Met: suite in `design-system-components-tests.swift` and filter line in `scripts/fork.sh`.

## Build, renders, checkers and records

- [x] Build prints its ok line and exit 0. Met: see `implementation-summary.md` verification.
- [x] Both gate runs pass with zero failures, equal counts at or above 3125 tests and the new tests running. Met: see `implementation-summary.md` verification.
- [x] The folder browser list and Dictionary table renders and the changed component renders are re-taken, `check_set.py` with plain python3 passes and the four checkers keep their baselines. Met: see `implementation-summary.md` verification.
- [x] Strict validation prints `RESULT: PASSED`. Met: see `implementation-summary.md` verification.
- [x] The packet carries `spec.md`, `plan.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md`, `implementation-summary.md`, `goal.md`, `description.json`, `graph-metadata.json` and `scripts/done-check.sh`. Met: files in the packet folder.
- [ ] Manual and VoiceOver checks in the running app: open the segmented control in the folder browser and a keyed page, step the Dictionary threshold slider, walk and delete tags with the keyboard and VoiceOver, and check the folder browser list and Dictionary table at 1225 points and two zoom factors. Deferred to the operator: the installed app was never driven, and the check needs an install when nothing is recording.
