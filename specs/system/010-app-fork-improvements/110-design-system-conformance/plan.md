---
title: "Implementation Plan: Phase 110: design-system-conformance"
description: "Close the held 107 follow-ups, merge the segmented controls, complete and enforce the component manifest and its docs, and make the editable table columns content-aware with tests, renders and two gates."
trigger_phrases:
  - "design system conformance plan"
  - "content-aware table columns plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 110: design-system-conformance

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 5.9, SwiftUI and AppKit on macOS, Swift Testing, JSON, Markdown and HTML |
| **Framework** | SwiftPM package `app/native`, design system under `app/design-system` |
| **Storage** | `app/design-system/components.json`, `app/design-system/tokens/tokens.json` (unchanged), packet records |
| **Testing** | `TranscriberInlineTableTests`, `DesignSystemComponentsTests`, `DesignSystemManifestTests`, `DesignTokenExportTests`, the fork build, two gate runs and `scripts/done-check.sh` |

### Overview

The work is one ordered pass over the landed tree at `5e1fcf6d`. First confirm each 107 follow-up against the code and build the two 088 items that remain. Then merge the segmented controls and convert every call site. Then complete the manifest, models, Root and docs and turn the guard tests to enforced. Then replace the fraction layout with the content-aware layout and wire the three tables to measured widths. Finally add the tests, build, gate twice, re-take the changed renders, run the four checkers and close the packet records.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Head `5e1fcf6d` carries packet 112 and the landed 088 to 093 refinements
- [x] 107 decision, architecture analysis and component reference read
- [x] Baseline gate count 3173 tests in 290 suites and checker baselines read

### Definition of Done
- [x] Every held item recorded as done, built here or dropped with a reason
- [x] Manifest guard enforced with zero findings and every component documented
- [x] Content-aware layout tested for the four required scenarios and wired to every caller
- [x] Build `ok`, both gate runs zero failures with equal counts at or above 3125 tests
- [x] Renders re-taken, `check_set.py` PASS, four checkers at baseline
- [x] `validate.sh --strict` prints `RESULT: PASSED`
- [x] Operator rows stay unticked in `implementation-summary.md`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

The design system is a tiered contract. Tier 1 controls are single configurable components whose enums are their axes. Tier 2 components are a pure behaviour model plus a data-driven Root with named slots. `components.json` is the single list, parity and unlisted-view tests enforce it against Swift and both docs, and `tokens.json` is a golden export of the Swift theme.

### Key Components

- **Content-aware layout**: `TranscriberInlineTableLayout.layout(_:tableWidth:scale:measuredWidths:)` is a pure function. `TranscriberTableMeasurement` measures text at the current zoom. `TranscriberTableColumn` loses `fraction` and keeps `minWidth` and `dropOrder`. The page views compute measurements from all rows in the current list and pass them in.
- **Merged segmented control**: `TranscriberSegmentedControl` with `Style` (`switch`, `keyed`), `Size` and `selectedKind`, the `TranscriberSegmentedControlLogic` radio group keys, the keyed `matchedGeometryEffect` indicator and the existing call sites converted.
- **Tag group model**: `TranscriberTagGroup` gains the `removable` style, `TranscriberTagGroupLogic` and `TranscriberRemovableTag`, while the Templates insert tags keep their behaviour.
- **Range slider**: `TranscriberSlider` gains the `Double` range initializer, `TranscriberSliderMark` and a continuous track drawn in theme roles, replacing the private `ThresholdSlider`.
- **Manifest completion**: `TranscriberEditableTable` Root, `TranscriberUnderlineTabsLogic`, the renamed Segmented control entry, the Tag group and Underline tabs models, and dedicated README and HTML anchors for every component.
- **Docs**: the five-heading README entries and HTML anchors each name a linked open-source reference, with Untitled UI first where it has a counterpart.

### Data Flow

Rows and headers in the current list flow into `TranscriberTableMeasurement` at the current zoom, then into `TranscriberInlineTableLayout.layout`, then into the header and row widths. The measurement is recomputed when rows, sort, zoom or window width change because it is computed from the current state and measured over the whole list rather than the visible lazy rows.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. **Held items and shared controls**: verify 088 to 093, lift the threshold slider into `TranscriberSlider`, add the removable tag group and model, merge the segmented controls and convert call sites, dedupe the Escape rule.
2. **Content-aware layout**: rewrite the layout and measurement helper, remove fractions from all three tables at the same time, add the helpers and wire the views.
3. **Manifest and docs**: update `components.json`, add the Root and models, write every README entry and HTML anchor, switch the guard to enforced.
4. **Tests**: extend `TranscriberInlineTableTests`, create `DesignSystemComponentsTests`, update the manifest tests and register the suite.
5. **Build, gate, render and docs**: run the fork build, two gates, the screenshot harness, `check_set.py`, the four checkers, the catalog anchor repoint, then write the packet records and validate.

The ordered task checkboxes live in `tasks.md`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- Pure layout tests pass measured widths in without views: wide share by need, drop order at narrow widths and two zoom factors, the short-name folder list, the long-title meeting list, the width bound and widest-first truncation.
- `DesignSystemComponentsTests` proves the segmented control keys, tag group clamp, removal and overflow, underline tabs keys and the measurement helper.
- `DesignSystemManifestTests` runs enforced, so any missing entry, anchor, type, part, model or axis fails the suite. Its own checker test proves each finding kind.
- `DesignTokenExportTests` pins the unchanged theme export.
- The build prints its ok line, both gate runs pass at or above the baseline count with zero failures and equal counts, and the render set check and four checkers hold their baselines.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

The existing SwiftPM target compiles every source in `app/native/sources/native-app`, the test target already reads repo files through `#filePath`, and the screenshot harness writes under a synthetic `CFFIXED_USER_HOME`. No new package, script or build step is added beyond the test suite listed in `scripts/fork.sh` `TEST_FILTERS`.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: the operator does not want the merge, the layout rule or the enforced guard. Revert the feature commit on `b110` and the docs commit. No data, config, theme token or live library file changes, so the app state is unchanged.
<!-- /ANCHOR:rollback -->
