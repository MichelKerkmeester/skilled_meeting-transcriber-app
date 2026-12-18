---
title: "Feature Specification: Phase 110: design-system-conformance"
description: "Close the held design-system follow-ups from packet 107, merge the duplicated segmented controls into one radio-group control with switch and keyed styles, give every manifest component its written README entry and HTML anchor and enforce the manifest guards, and replace the fixed table column fractions with a content-aware layout measured from the header and every row."
trigger_phrases:
  - "design system conformance"
  - "component manifest enforced"
  - "segmented control merge"
  - "content-aware table columns"
  - "design system follow-up"
  - "hold items 107"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 110: design-system-conformance

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, build brief q110 and operator decision of 2026-12-18 |
| **Status** | Done: closed on 2026-12-18 in the b110 lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-18 |
| **Branch** | `b110` in this clone, started from the integration head `5e1fcf6d` which carries packet 112 |
| **Parent Spec** | ../spec.md |
| **Phase** | 110 of 110 |
| **Predecessor** | 112-merged-meetings-browser, by packet numbering |
| **Successor** | None |
| **Design** | `../107-component-library-reference/decision.md` and its `research/architecture-analysis.md` and `research/component-reference.md` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 110** of the app fork improvements specification. It executes the build brief q110 and the operator decision of 2026-12-18 on content-aware table columns. It sits after 112, the merged meetings browser, whose list column is the first content-aware caller measured at the 1225 point reference window.

**Scope Boundary**: the held design-system follow-ups from 107 that the 088 to 093 refinements did not already land, the merged `MuesliSegmentedControl`, the component manifest and the five-heading README and HTML entries for every listed component, the manifest guards switched from report mode to enforced, the content-aware `MuesliInlineTableLayout`, the tests for both, the re-taken folder browser and Dictionary renders, the design-system docs and the packet records.

It does **not** change the merged meetings browser's structure, the feature code of packets 088 to 093 beyond the held items, the theme token values, the token export golden file, any live library file, or the installed app.

**Dependencies**:

- `specs/system/010-app-fork-improvements/107-component-library-reference/decision.md` and its `research/architecture-analysis.md`, `research/component-reference.md` and `research/libraries.md`: the tiered hybrid, the five-heading entry template, the manifest, the token export and the open components.
- `specs/system/010-app-fork-improvements/088-dictionary-inline-fields` through `093-settings-modal`: the landed refinements whose held follow-ups this packet closes.
- `specs/system/010-app-fork-improvements/112-merged-meetings-browser`: the merged browser list whose columns use the content-aware layout.
- `app/design-system/components.json`, `app/design-system/component-entry-template.md`, `app/design-system/tokens/tokens.json` and `app/muesli-native/tests/muesli-tests/design-system-manifest-tests.swift`: the contract scaffold this packet completes.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

The contract scaffold of 107 left four pieces open. The 088 to 093 refinements landed most of the 107 follow-ups, but two 088 items, the shared threshold slider and the Dictionary tags as a tag group, stayed page-local and the contact-photo step of the 089 avatar has no data source in the app. The two segmented controls, `MuesliSegmentedSwitch` and `MuesliKeyedSegments`, were still separate files and the keyed one had no call site, while the operator had already chosen to merge them into one radio-group control. The manifest parity and unlisted view checks still ran in report mode, 27 of the 47 listed components had no five-heading README entry, 14 had no HTML anchor, and the two tier 2 entries for Tag group and Underline tabs had no behaviour model while Editable table had no Root view. Finally, `MuesliInlineTableLayout.layout` shared spare column width by a fixed `fraction` per table, so at the 1225 point reference window the six folder-browser minimums left 15 to 20 points to share, the Latest column truncated a meeting title while Name held width it did not use for short folder names, and a fixed shift from Name to Latest only moved the truncation for long meeting titles inside a folder.

### Purpose

Close the design-system follow-ups with code, tests and docs that match the landed tree, make the manifest the enforced contract of the shared components, and make table columns content-aware, measured from the header label and the widest row at the current zoom, so text truncates only when the total need exceeds the room and the widest column gives way first.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read on 2026-12-18 at the b110 head `5e1fcf6d` (packet 112 merged browser present):

```text
app/design-system/components.json                47 components, 3 internals, 20 five-heading entries, 14 components with no HTML id
app/muesli-native/tests/.../design-system-manifest-tests.swift:18   static let enforced = false
app/muesli-native/sources/muesli-native-app/muesli-segmented-switch.swift   MuesliSegmentedSwitch, 16 call sites in 14 files
app/muesli-native/sources/muesli-native-app/muesli-keyed-segments.swift     MuesliKeyedSegments, 0 call sites
app/muesli-native/sources/muesli-native-app/dictionary-view.swift:1735      private ThresholdSlider
app/muesli-native/sources/muesli-native-app/dictionary-view.swift:1441      DictionaryTagsCell with MuesliBadge chips
app/muesli-native/sources/muesli-native-app/muesli-inline-table-layout.swift:46  MuesliTableColumn.fraction
app/muesli-native/sources/muesli-native-app/muesli-inline-table-layout.swift:80  layout shares spare width by fraction
app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift:1991     FolderBrowserLogic.listColumns with fractions
app/muesli-native/sources/muesli-native-app/people-table-layout.swift:63        PeopleTable.columns with fractions
app/muesli-native/sources/muesli-native-app/dictionary-list-layout.swift:249    DictionaryTable.columns with fractions
app/muesli-native/sources/muesli-native-app/muesli-form-parts.swift:121        MuesliTagGroup insert-only, no model
app/muesli-native/sources/muesli-native-app/muesli-underline-tabs.swift:9      MuesliUnderlineTabs with no key model
app/muesli-native/sources/muesli-native-app/muesli-inline-table.swift:120      no Root view for Editable table
```

Facts that shape the design:

1. The 088 refinements already announce the sorted header (`dictionary-view.swift:163`, `people-view.swift:106`) and label table cells by column. `ThresholdSlider` is still private in `dictionary-view.swift:1735` and the tags cell still draws `MuesliBadge` chips, so those two 088 follow-ups are built here.
2. The 089 refinement labels the disclosure (`MuesliTableDisclosure` accessibility label and value) and the voice play button (`Play sample of <name>` / `Stop sample of <name>`). The app's `PersonWithVoice` model carries no contact photo and Contacts is only a picker, so the avatar fallback order has only its initials step and is dropped with that reason.
3. The 090 refinement landed the placeholder chips as the non-removable `MuesliTagGroup`, the icon grid in a titled `MuesliPopoverTitle` on the floating custom panel and the Fallback tag as a neutral `MuesliBadge`. The 091 refinement landed the model picker as the Menu panel list-with-field combobox, the menu-trigger header chip, `MuesliSteppedSlider` for creativity over the shared `MuesliSliderTrack`, and the titled side panel with Escape. The 092 refinement landed the preview footer part and the Option-Command and accessibility move actions for drag reorder. The 093 build landed `MuesliToolbarTabs` with `MuesliToolbarTabsKeys`, Settings pop-ups on the floating host through `MuesliPopUpButton`, and the shared clear-then-close Escape rule in `MuesliSearchField`.
4. The 110 brief then asks for the merge, the manifest finish and the content-aware layout. The layout stays a pure tested value: views measure header labels and every row in the current list at the current zoom and pass the widths in, so tests need no views and a scroll never changes the measurement.
5. The theme values do not change in this packet, so `tokens.json` and the token export golden stay untouched and keep passing.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- The held 088 follow-ups built here: lift the Dictionary threshold slider into the shared `MuesliSlider` range form with the preset marks, and make the Dictionary tags cell a removable `MuesliTagGroup` with arrow navigation, Delete removal and a trailing add button.
- The held 088 to 093 items verified against the landed code and recorded as done, built here or dropped with a reason.
- Merge `MuesliSegmentedSwitch` and `MuesliKeyedSegments` into `MuesliSegmentedControl` with `style` (`switch`, `keyed`), `size` and `selectedKind` axes, a sliding keyed indicator, the radio group keyboard model and every call site converted, deleting the two old files.
- Complete `app/design-system/components.json`: the merged control entry, the Tag group and Underline tabs behaviour models, the editable table Root view, the new tags, parts and deduplicated anchors.
- Add the five-heading README entry and HTML anchor for every shared component in the manifest, each naming an open-source reference with a link, and switch `DesignSystemManifestTests` parity and unlisted view checks to enforced.
- Replace the `MuesliTableColumn.fraction` layout with the content-aware `MuesliInlineTableLayout.layout` that takes measured preferred widths, keeps `minWidth` as a floor and `dropOrder` for narrow windows, and wires the folder browser list, Dictionary table and People table to measure all their current rows at the current zoom.
- Tests for the layout rules, the segmented control keys, the tag group rules, the underline tabs keys and the measurement helper, registered in `scripts/fork.sh` `TEST_FILTERS`.
- Re-take the folder browser list and Dictionary table renders plus the design-system component renders changed by the merged control, rerun `check_set.py` with plain python3, and keep the catalog, playbook, convention and README image checkers at their baselines.
- The Level 2 packet records and `scripts/done-check.sh`.

### Out of Scope
- Any change to the venue of packets 088 to 093 beyond the held items, and any redesign of the merged browser or other screens.
- Rebuilding platform controls that already carry a contract, native dropdowns, theme token value changes, regenerating `tokens.json`, and a Figma file.
- A new contact photo source for avatars, because the app stores no contact photo today.
- Any live library file, installed app, push, history rewrite or another packet.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/muesli-native/sources/muesli-native-app/muesli-inline-table-layout.swift` | Modify | Content-aware `layout` with measured widths, `MuesliTableMeasurement`, remove `fraction` |
| `app/muesli-native/sources/muesli-native-app/muesli-inline-table.swift` | Modify | `MuesliEditableTable` Root view |
| `app/muesli-native/sources/muesli-native-app/muesli-slider.swift` | Modify | Continuous range form, `MuesliSliderMark`, threshold usage |
| `app/muesli-native/sources/muesli-native-app/muesli-segmented-control.swift` | Create | Merged `MuesliSegmentedControl` and `MuesliSegmentedControlLogic` |
| `app/muesli-native/sources/muesli-native-app/muesli-segmented-switch.swift`, `muesli-keyed-segments.swift` | Delete | Replaced by the merged control |
| `app/muesli-native/sources/muesli-native-app/muesli-form-parts.swift` | Modify | `MuesliTagGroupLogic`, removable tag style and `MuesliRemovableTag` |
| `app/muesli-native/sources/muesli-native-app/muesli-underline-tabs.swift` | Modify | `MuesliUnderlineTabsLogic` and tabs keys |
| `app/muesli-native/sources/muesli-native-app/dictionary-view.swift`, `dictionary-list-layout.swift` | Modify | Use shared range slider, removable tag group and measured widths |
| `app/muesli-native/sources/muesli-native-app/people-view.swift`, `people-table-layout.swift` | Modify | Measured widths, remove fractions |
| `app/muesli-native/sources/muesli-native-app/meetings-view.swift`, `meetings-list-layout.swift`, `meetings-folder-browser.swift` | Modify | Measured list widths, shared list cell text helpers, remove fractions |
| `app/muesli-native/sources/muesli-native-app/settings-window.swift` | Modify | Escape rule delegates to the shared search field rule |
| `app/muesli-native/sources/muesli-native-app/` and `tests/muesli-tests/screenshot-reference-render-tests.swift` | Modify | Convert every `MuesliSegmentedSwitch` call site and add keyed specimen |
| `app/muesli-native/tests/muesli-tests/muesli-inline-table-tests.swift` | Modify | Content-aware layout tests |
| `app/muesli-native/tests/muesli-tests/design-system-components-tests.swift` | Create | Segmented, tag group, underline tabs and measurement tests |
| `app/muesli-native/tests/muesli-tests/design-system-manifest-tests.swift` | Modify | Enforced guards and keyword case parsing |
| `app/design-system/components.json`, `README.md`, `muesli-design-system.html` | Modify | Completed manifest, five-heading entries, anchors, references |
| `scripts/fork.sh` | Modify | `DesignSystemComponentsTests` in `TEST_FILTERS` |
| `app/assets/screenshots/` | Modify | Re-taken folder browser list, Dictionary and component renders and indexes |
| `app/feature-catalog/app-shell/theme.md` and any anchor moves | Modify | Enforced guard and line anchors |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:held-items -->
## 4. HELD FOLLOW-UPS FROM 107

| Packet | Item | Outcome | Evidence |
|--------|------|---------|----------|
| 088 | Header sort announced | Done | `dictionary-view.swift:163` and `people-view.swift:106` post `AccessibilityNotification.Announcement` after a sort, and `MuesliTableHeader` carries the sorted value. |
| 088 | Cells labelled by column | Done | Dictionary cells read "Heard as", "Write as", "Match", "Tags" and "Added". People cells read "Name", "Email", "Source", "meetings" and "Last met". |
| 088 | Threshold slider lifted into shared `MuesliSlider` | Built here | `MuesliSlider` gained the continuous range form with `MuesliSliderMark`, keyboard steps and VoiceOver adjustment. `DictionaryThresholdPreset` values are the marks and the private `ThresholdSlider` is deleted. |
| 088 | Tags as a tag group | Built here | `MuesliTagGroup` gained the removable style with `MuesliRemovableTag`, arrow focus walk, Delete removal and a trailing add button over `MuesliTagGroupLogic`. `DictionaryTagsCell` uses it. |
| 089 | Disclosure label and expanded value | Done | `MuesliTableDisclosure` carries `accessibilityLabel`, `Expanded` or `Collapsed` value and a Show or Hide help line. |
| 089 | Play button label | Done | `PeopleVoiceCell` names the button "Play sample of <name>" or "Stop sample of <name>" and gives the count its own label. |
| 089 | Avatar fallback order | Dropped | The app models no contact photo (`PersonWithVoice` has no image field and Contacts is only a picker), so initials are the only fallback and `PeopleMonogram` is already hidden from VoiceOver. |
| 089 | Announced sort and column labels in the shared table | Done | Both live once in `MuesliTableHeader` and the shared cell chrome, used by the Dictionary and People tables. |
| 090 | Placeholder chips as a non-removable tag group | Done | `meeting-templates-view.swift:1315,1320` uses `MuesliTagGroup` insert style on `MuesliTagGroup.Tag`. |
| 090 | Icon grid in a titled popover | Done | `meeting-templates-view.swift:1204-1208` presents the grid on `MuesliCustomPanelHost` with `MuesliPopoverTitle(title: "Icon", detail:)`. |
| 090 | Fallback tag as a neutral badge | Done | `meeting-templates-view.swift:983` draws `MuesliBadge(text: "Fallback", tone: .neutral)`. |
| 091 | Menu panel combobox model picker and menu-button header chip | Done | `meeting-chat-view.swift:238-247` opens `MuesliMenuTrigger` with placeholder, footer and width through `MuesliMenuChipLabel`. `chat-model-picker.swift` builds the provider groups, alternate and detail page. |
| 091 | Shared slider for creativity | Done | `chat-settings-inspector.swift:102` uses `MuesliSteppedSlider`, sharing `MuesliSliderTrack` with the toolbar slider, with named steps and a disabled reason. |
| 091 | Inspector title and Escape | Done | `MuesliSidePanel` has a titled header and close button, `ChatSettingsInspector` uses it and the chat key monitor closes the panel's inspector on Escape. |
| 092 | Preview as a footer part | Done | `ChatSkillsMenu.preview` feeds `MuesliAction.preview` and `MuesliActionPanelPreview` draws the footer. |
| 092 | Keyboard alternative to drag to reorder | Done | `ChatSkillsManagerKeys` binds Option-Command-Up and Down, and each row has Move up and Move down accessibility actions. |
| 093 | Toolbar tabs with tabs keyboard | Done | `MuesliToolbarTabs` and `MuesliToolbarTabsKeys` power the Settings tabs with arrows, Home and End and position values. |
| 093 | Settings pop-ups in the floating host | Done | `MuesliSettingControl` renders `MuesliPopUpButton`, which presents on `MuesliMenuPanelHost.shared`. |
| 093 | Escape layering written once | Built here | `SettingsWindowEscape.action` now delegates to `MuesliSearchFieldLogic.escape`, so the clear-then-close rule lives once in the shared search field. |
<!-- /ANCHOR:held-items -->

---

<!-- ANCHOR:segmented -->
## 5. SEGMENTED CONTROL

`MuesliSegmentedControl<Option: Hashable>` replaces `MuesliSegmentedSwitch` and `MuesliKeyedSegments`.

- **Axes**: `style` (`switch`, `keyed`), `size` (`regular`, `compact`) and `selectedKind` (`MuesliButtonStyle.Kind`, used by the switch style). The keyed style is the page-header raised well at corner 7 with an accent chosen plate, an indicator that slides with `matchedGeometryEffect` and an optional key cap per segment.
- **Radio group keyboard**: `MuesliSegmentedControlLogic` computes the wrapped arrow target and Home and End edges. Each segment handles Left, Right, Up, Down, Home and End through the shared modifier, moves focus and selects, Tab reaches each segment as a native Button and VoiceOver hears the group label and the selected trait.
- **Call sites**: every `MuesliSegmentedSwitch` call in sources and the screenshot render tests converts to `MuesliSegmentedControl` with no visual change to the switch style. The two old files are deleted and the manifest entry is renamed.
- **References**: Untitled UI Button group for the track and items, React Aria ToggleButtonGroup for single selection, Ark UI Segment Group for the radio group parts, Mantine SegmentedControl for the data-driven segments and sliding indicator.
<!-- /ANCHOR:segmented -->

---

<!-- ANCHOR:table-design -->
## 6. CONTENT-AWARE TABLE COLUMNS

The operator decision of 2026-12-18 asks for column widths that are "more smart and dynamic without relying on hardcoded values".

### Layout rule

`MuesliInlineTableLayout.layout(_:tableWidth:scale:measuredWidths:)` is pure. `measuredWidths` holds each column's preferred content width at the current zoom, measured by the page from its header label and the widest row in the current list. A column without a measurement falls back to its minimum.

1. Columns drop in `dropOrder` until the rest fit their minimums at the zoom, as before. `dropOrder` and `minWidth` are unchanged in meaning, and `minWidth` is now only a floor for readability.
2. Each column's preferred width is `max(measured, minWidth * scale)`.
3. When the total preferred width fits the room, `number` and `date` columns keep their measured width, because a cut number or date loses its meaning. The rest of the room is shared among the text columns in proportion to their measured need, so each text column keeps at least its measured width and slack follows need.
4. When the total need exceeds the room, width is taken first from the column with the most excess over its equal fair share, then from the other columns above their floors. Only then does text truncate, and the greediest column gives way first rather than every column shrinking equally.
5. Below the sum of the floors every column shrinks proportionally so the row never runs off the page. Widths are rounded down so the columns and gaps never exceed `tableWidth`.

### Measurement

`MuesliTableMeasurement` measures text with the Inter face the rows draw at the zoomed size: `textWidth(_:size:weight:)` and `preferredWidth(header:values:cellSize:cellWeight:sortable:extra:maxDepth:depthStep:)`. The header label leaves room for its sort arrow when sortable. Extra chrome (disclosure, icon, arrow, meter, play button, badge padding) and the list depth step are passed in unzoomed points. Each page measures every row in its current list, not only the rows a lazy stack has drawn, so scrolling never changes the widths and a jump cannot happen.

### Callers

- Folder browser list (`FolderBrowserLogic.listColumns`): `FolderBrowserLogic.listDisplayName`, `listLatestText`, `listDateText`, `listDurationText`, `listMeetingsText` and `listPeopleText` are the shared cell words used by both the row view and `measuredListWidths`. `FolderBrowserListRowView` draws those words. At the 1225 point reference window a short-name folder list gives Latest the spare room and a long-title meeting list keeps Name readable.
- Dictionary table (`DictionaryTable.columns`): `DictionaryTable.measuredWidths(for:)` measures Heard as, Write as, Match (with meter), Tags (with chips and add) and Added, and the Dictionary list view passes them into the one layout.
- People table (`PeopleTable.columns`): `PeopleTable.measuredWidths(for:)` measures Name (with disclosure and monogram), Email, Source, Meetings, Last met and Voice (with play button and bars) from the current sections.

### Tests

`MuesliInlineTableTests` covers the wide table share by need, drop order, zoom breakpoints, a short-name folder list giving Latest the room, a long-title meeting list keeping Name readable, columns never exceeding the table width at any width or zoom, drop order at two zoom factors, and truncation taking from the widest column first. `DesignSystemComponentsTests` covers the measurement helper and the component logic models.

### Renders and docs

The folder browser list renders (`01l` and the other list views) and the Dictionary table renders are re-taken with the screenshot harness after the change. The Editable table entry and its rules in `app/design-system/README.md` carry the new rule and its references to CSS automatic table layout and NSTableView content-fit sizing, alongside Untitled UI Table, React Aria Table and Ark UI Editable.
<!-- /ANCHOR:table-design -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Measuring only visible rows causes widths to jump on scroll | Medium | Every page measures the header and every row in its current list, not only the lazy visible rows |
| Risk | Removing `fraction` changes column widths on existing screens | Medium | The pure layout tests pin the share-by-need and drop-order rules, and every caller is wired in the same change |
| Risk | Enforcing the manifest guard without a documented component fails the gate | High | Every component entry, anchor and model is added before the enforced flag is set, and both gate runs prove zero findings |
| Risk | Merging segmented controls changes a screen's look | Medium | The switch style keeps the original drawing, the keyed style keeps its original well and plate, and call sites only rename the type |
| Dependency | 107 contract scaffold, 088 to 093 refinements and 112 merged browser at `5e1fcf6d` | High | Present at the start of the lane and re-checked in the measured behavior block |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:requirements -->
## 7. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Every held 107 item for 088 to 093 is checked against the landed code and recorded as done, built here or dropped with a reason. |
| REQ-002 | The 088 threshold slider uses the shared `MuesliSlider` range form with preset marks, and the Dictionary tags cell uses the removable `MuesliTagGroup` with arrow navigation, Delete removal and a trailing add button. |
| REQ-003 | `MuesliSegmentedSwitch` and `MuesliKeyedSegments` are merged into `MuesliSegmentedControl` with `style`, `size` and `selectedKind` axes, a sliding keyed indicator, the radio group keyboard model and every call site converted. |
| REQ-004 | Every component in `components.json` has a five-heading README entry and an HTML anchor, each naming an open-source reference with a link, Tag group and Underline tabs carry behaviour models and Editable table carries a Root view. |
| REQ-005 | Manifest parity and unlisted view guards are enforced and pass with zero findings, and the token export golden stays passing without regenerating `tokens.json`. |
| REQ-006 | `MuesliInlineTableLayout.layout` is a pure content-aware layout taking measured widths, removes `fraction`, keeps `minWidth` and `dropOrder`, and returns widths that never exceed the table width. |
| REQ-007 | The folder browser list, Dictionary and People tables measure header labels and all current rows at the current zoom and recompute on rows, sort, zoom and width changes. |
| REQ-008 | Tests prove the short-name folder list, long-title meeting list, width bound, drop order at narrow widths and two zoom factors, and the widest-column-first truncation. |
| REQ-009 | Folder browser list and Dictionary table renders and the changed component renders are re-taken and pass `check_set.py`, and the checkers keep their baselines. |
| REQ-010 | Build prints its ok line, both gates pass with zero failures and equal counts at or above 3125 tests, and the packet validates with `RESULT: PASSED`. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-011 | The Editable table README entry and rules carry the content-aware width rule and its references. |
| REQ-012 | The packet records `spec.md`, `plan.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md`, `implementation-summary.md`, `goal.md`, `description.json`, `graph-metadata.json` and `scripts/done-check.sh` stay consistent. |
| REQ-013 | Manual and VoiceOver checks in the running app stay listed as operator items and are never ticked by this worker. |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 8. SUCCESS CRITERIA

- **SC-001**: The manifest guard passes in enforced mode with zero parity and unlisted findings.
- **SC-002**: Every component in `components.json` resolves to a five-heading README entry and an HTML anchor naming a linked open-source reference.
- **SC-003**: Column widths follow the measured text at the current zoom and never exceed the table width, and the focused tests prove the four required scenarios.
- **SC-004**: Build, both gates, the render set check, the four checkers and strict packet validation all pass.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:questions -->
## 9. OPEN QUESTIONS AND DEFAULTS

- **Segmented control name**: `MuesliSegmentedControl` with `.switch` and `.keyed` styles, chosen from the operator's merge decision of 2026-12-17 and the 107 recommendation.
- **Held items dropped**: the 089 avatar contact-photo step, because the app stores no contact photo and Contacts is only a picker.
- **Column layout**: number and date columns keep measured width while text columns share slack by measured need, truncation takes width from the column most over its equal fair share first, and `minWidth` remains the floor. Default, pending the operator.
- **Render set**: only the pictures the change actually alters are taken into the commit, and the rest of the full render is checked for incidental differences. Default, pending the operator.
<!-- /ANCHOR:questions -->
