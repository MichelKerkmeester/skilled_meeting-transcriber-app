---
title: "Implementation Plan: Phase 101: veil-port-widget-system"
description: "Add an in-app widget system on Veil's shape: a data feed with samples, the widget kinds, an editor and user-owned placement per screen, with WidgetKit deferred to the operator."
trigger_phrases:
  - "veil port widget system plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 101: veil-port-widget-system

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 5.9, SwiftUI, AppKit |
| **Storage** | Placement per screen in UserDefaults, sample data in the test bundle |
| **Testing** | Swift Testing via `swift test` and the fork gate |

### Overview
This phase ports Veil's widget system as in-app widgets. The data feed follows `Veil/Sources/Veil/Widgets.swift:8` with sample data for previews. The kinds follow `Veil/Sources/Veil/WidgetKinds.swift:7-686`. The editor follows `Veil/Sources/Veil/HomeWidgetEditor.swift:15-1593` and placement follows `Veil/Sources/Veil/MyWidgets.swift:5-21`, stored per screen and adapted to window size. WidgetKit stays out per operator decision 4 in `R` section 6.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [x] All acceptance criteria met
- [x] The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`
- [x] `fork.sh build` ends with `ok`
- [x] Docs updated (spec/plan/tasks and `implementation-summary.md`) and `validate.sh --strict` prints `RESULT: PASSED`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
A sampled data feed behind user-placed widgets, with samples as the test and preview source

### Key Components
- **Data feed**: `S/widgets/widget-data.swift`, new, on `Veil/Sources/Veil/Widgets.swift:8`.
- **Kinds**: `S/widgets/widget-kinds.swift`, new, on `Veil/Sources/Veil/WidgetKinds.swift:7-686`.
- **Editor**: `S/widgets/widget-editor.swift`, new, on `Veil/Sources/Veil/HomeWidgetEditor.swift:15-1593`.
- **Placement**: `S/widgets/my-widgets.swift`, new, on `Veil/Sources/Veil/MyWidgets.swift:5-21`.
- **Widget tests**: `T/widget-data-tests.swift` (`WidgetDataTests`) and `T/widget-layout-tests.swift` (`WidgetLayoutTests`), new.
- **Settings host**: `S/settings-view.swift` adds the **Widgets** section to the Appearance pane and `S/settings-section-list.swift` adds its search heading.
- **Design-token chrome**: the ported views draw cards, text, buttons and icons with `TranscriberCard`, `TranscriberTheme` roles and shared controls rather than Veil's theme-coloured styling. `WidgetData` and `MyWidgets` follow Veil's feed and placement records, while the editor view is built fresh on the design system.

### Data Flow
The scheduler and system sources feed WidgetData. Widget views read the feed and the active theme. The editor writes placement to storage. Samples replace the feed in previews and tests. System stats sample only while a system widget watches.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Widget data tests with sample feeds, layout adaptation tests across window sizes, then the full gate twice at normal priority. Widget page renders re-taken: the Appearance page renders plus three widget editor renders (`57-widgets-editor`, `57b-widgets-editor-inspector`, `57c-widgets-editor-home`). The focused suite `WidgetDataTests` (6 tests) and `WidgetLayoutTests` (9 tests) pass, and the two full gates each report 3284 tests in 308 suites.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- 097-veil-port-foundation tokens
- 099-veil-port-theme-engine themes
- The operator decision on WidgetKit, recorded in `R` section 6
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a widget that crashes the host view or a placement write that corrupts storage. Revert the packet commit. Widgets are additive.
<!-- /ANCHOR:rollback -->

---
