---
title: "Feature Specification: Phase 90: templates-page-refinement"
description: "The Templates page refined as Option A of the approved decision, the guided stack: custom templates above the starters, the page against the sidebar, Instructions and Output layout named for what they do with one line of help each, placeholder chips that insert at the cursor, Auto and starter notes, the icon as a button, and a heading helper that reads level-two and level-three headings and states its limit."
trigger_phrases:
  - "templates page refinement"
  - "templates guided stack"
  - "custom templates first"
  - "output layout instructions"
  - "phase 90"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 90: templates-page-refinement

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator request, design approved as Option A |
| **Status** | Done: closed on 2026-12-18, landed on the integration branch from its refined head, manual and VoiceOver checks in the running app deferred to the operator |
| **Created** | 2026-12-17 |
| **Branch** | `q090`, started from the 089 head `51f7b1a2` |
| **Parent** | `specs/system/010-app-fork-improvements` |
| **Design** | `decision.md`, `research/research.md`, `mockups/option-a.html` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator liked the Templates page as a first version and asked for two changes: "custom should be listed at the top" and "the whole edit ux and the explaining of features should be more clear". The operator approved Option A of `decision.md`: "is approved do make sure we properly update and use design system".

### Problem Statement

The page listed the six read-only starters above the operator's own templates. It centred inside the 1240 point wide-page cap, which left a dead band beside the sidebar. The editor named its blocks by mechanism (Prompt, Output skeleton), put the skeleton first, showed a six-row placeholder table and a native insert menu, and never said how the two texts work together. "Add skeleton from headings" read only `##` headings, so the operator's live Meeting template, which uses one `##` and six `###` headings, gave one section of seven. Auto said nothing about being a fallback, and the preview of an instruction-only template echoed the instructions.

### Purpose

Put the operator's templates first, name each block for what it does with one line of help, state the layout rule once, make placeholders chips that insert at the cursor, explain Auto and the starters, and make the heading helper read both heading levels and tell the truth about what it can fill, with shared form parts added to the design system so later pages reuse them.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ git show 51f7b1a2:app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift | grep -n 'hasPrefix("## ")\|MuesliListSectionHeader(title:\|muesliPage(wide: true)'
181:            guard trimmed.hasPrefix("## ") else { return nil }
475:            .muesliPage(wide: true)
608:                MuesliListSectionHeader(title: "Starters")
612:                MuesliListSectionHeader(title: "Custom")
```

At the base the heading helper reads `## ` only, the page centres in the wide cap and Starters come first. REQ-001, REQ-002 and REQ-006 are met when the code commit lists Custom first, drops the wide-page frame and reads `### ` too.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Custom above Starters, with the note "Read-only. Duplicate one to change it." under the Starters heading, and Up and Down in the same order.
- The page against the sidebar with the 32 point inset, and the editor column capped at 760 points through a new `editorColumnMaxWidth` token.
- The editor as a guided stack: icon button and name, a status line, the "Use for new meetings" switch with its effect spelled out, then Instructions, Output layout (Optional) and Preview, each with one line of help.
- The layout rule stated once: "When a layout is set the model must follow it, and your instructions guide the content. Leave it empty and your instructions decide the layout."
- Placeholders as two chip groups, "Filled by the app" and "Written by the model", that insert at the caret, with the legend table and the native insert menu removed.
- The heading helper as a callout that reads `##` and `###` headings, counts the sections that would get no generated content, and offers "Create layout from headings" and "Keep instructions only".
- An instruction-only preview that lists the sections the instructions ask for.
- Auto with a Fallback tag in the list and in its detail, and the Auto and starter callouts.
- The icon as a button left of the name that opens the icon grid in a titled popover.
- "Start from a starter" rebuilt on the app's own Menu panel, replacing the native `Menu`, per the operator's dropdown rule.
- Shared form parts in the design system: section header, callout, insert tag group, popover title and the Menu panel trigger.
- Swift Testing coverage for the order, keyboard order, heading reader, counts and copy, registered in the gate filters.
- Catalog, playbook, changelog and skill reference alignment, and the Templates reference renders.

### Out of Scope

- Renaming Prompt and Output skeleton outside this page and its help text. The stored fields, the file format, the summary call, Settings and the meeting Template menu keep their names. Default, pending operator.
- A custom placeholder editor or per-section instructions. Default, pending operator.
- Option B's live Result panel and the "How this template is used" disclosure.
- Token styling of placeholders inside the layout editor. `TextEditor` cannot style ranges, so the chips carry the token look and the editor stays plain text.
- Changing the live Meeting or Daily templates.
- Pushing, installing or driving the app.

### Files Changed

| File | Change |
|------|--------|
| `app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift` | List order and note, Fallback tag, page alignment, the guided editor, chips, heading helper, outline preview, starter callouts, icon popover, Start from a starter on the Menu panel, and the pure helpers in `MeetingTemplatesPageLogic` |
| `app/muesli-native/sources/muesli-native-app/muesli-form-parts.swift` | New: `MuesliFormSectionHeader`, `MuesliCallout`, `MuesliTagGroup`, `MuesliInsertTag`, `MuesliPopoverTitle` |
| `app/muesli-native/sources/muesli-native-app/muesli-item-context-menu.swift` | New `MuesliMenuButton`, the Menu panel opened from a primary click |
| `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` | New `editorColumnMaxWidth` token, 760 points through `rem` |
| `app/muesli-native/tests/muesli-tests/meeting-templates-guided-stack-tests.swift` | New `MeetingTemplatesGuidedStackTests` |
| `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | New `57g` screen and `form-parts` gallery, updated 57 descriptions |
| `scripts/fork.sh` | `MeetingTemplatesGuidedStackTests` in `TEST_FILTERS` |
| `app/design-system/README.md`, `muesli-design-system.html`, `styles/mapping.md` | The Guided Form entry |
| `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `references/templates-and-vocabulary.md` | Docs aligned with the page |
| `app/assets/screenshots/` | Templates renders, the new `57g` screen and `form-parts` gallery |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement |
|----|-------------|
| REQ-001 | Custom sits above Starters, the Starters heading carries its one-line note, and Up and Down follow the screen order |
| REQ-002 | The page sits against the sidebar with the page inset, and the editor column caps at 760 points |
| REQ-003 | The editor reads icon and name, status line, default switch, Instructions, Output layout and Preview, each block named for what it does with one line of help |
| REQ-004 | The layout rule is stated once, in the Output layout help, and matches what the summary call does |
| REQ-005 | Placeholders are two chip groups that insert at the caret, or on their own line at the end without the caret, and the legend table and the native menu are gone |
| REQ-006 | Create layout from headings reads `##` and `###` headings, keeps each level, skips fenced examples, and its callout states how many sections would get no generated content |
| REQ-007 | An instruction-only template previews the sections its instructions ask for |
| REQ-008 | Auto shows a Fallback tag in the list and its detail with the fallback sentence, and every starter says it is read-only and what Duplicate gives |
| REQ-009 | The icon is a button beside the name that opens the icon grid in a titled popover |
| REQ-010 | No new native dropdown: Start from a starter uses the Menu panel |
| REQ-011 | New parts use theme roles and `rem` only, add no color role, and are documented in the design-system README, HTML and mapping |
| REQ-012 | The new suite runs in the gate, the build prints its `ok` line, and both gate runs pass with zero failures at or above 2928 tests |
| REQ-013 | Catalog, playbook, changelog and skill reference follow the page, the checkers keep their baselines, and the Templates renders are re-taken with `check_set.py` passing |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: Custom reads above Starters and Auto carries Fallback, in renders `57` and `57d`.
- **SC-002**: The operator's seven-heading instruction shape yields seven sections and a count of four without content, proven by `MeetingTemplatesGuidedStackTests` and render `57g`.
- **SC-003**: The build prints its `ok` line and two gate runs pass at or above 2928 tests.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A chip click moves focus | The token would append at the end instead of at the caret | A plain-style button takes no first responder on a click. The fallback still puts the token on its own line. Left for the operator's manual check |
| Risk | The Menu panel from a primary click | The anchored presenter was built for secondary clicks | `MuesliMenuButton` reuses the registered region and its trigger path, which the context-menu key already uses |
| Risk | Copy drift | The helper and help lines could disagree with the summary call | The rule text comes from one constant and its wording mirrors `MeetingTemplateSkeleton.instructionBlock` |
| Dependency | The 089 head | The branch starts after 089's gates passed | `51f7b1a2`, both 089 gates at 2957 tests |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The layout follows `mockups/option-a.html`. Values come from the design system only:

| Part | Values |
|------|--------|
| Page | `pageInset` 32 and `pageTop`, leading. List column 270 through `rem`, editor capped at `editorColumnMaxWidth` 760 |
| Block header | `MuesliFormSectionHeader`: `headline` title, neutral "Optional" badge, metadata caption, `caption` help line |
| Chips | `MuesliTagGroup`: metadata group title, 22 point tags in 11 medium fixed pitch on `surfacePrimary` with a `surfaceBorder` edge at `cornerSmall`, a 9 point sparkle on model chips |
| Callouts | `MuesliCallout`: `backgroundRaised`, `surfaceBorder` edge, `cornerMedium`, semibold lead words |
| Default switch | `muesliCard` at a 12 point inset, `callout` title, `caption` help, `muesliSwitch` |
| Icon button | 36 point `raised` button, popover with `MuesliPopoverTitle` over the existing grid |
| Start from a starter | `MuesliMenuButton`, quiet with a 9 point chevron, opening the Menu panel |

Keyboard: Up and Down walk Custom then Starters. Tab reaches each chip and Space runs it. The menu button opens on Return or Space and the panel keeps its own keys.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

| ID | Question | Default taken |
|----|----------|---------------|
| Q1 | Rename Prompt and Output skeleton everywhere? | On this page and its help text only. The stored fields, Settings, the meeting Template menu and the file format keep their names. Default, pending operator |
| Q2 | Show Fallback on Auto in the list or only in its detail? | In the list and in the detail. Default, pending operator |
| Q3 | Build the custom placeholder editor next? | Not built now. Default, pending operator |
| Q4 | The Skeleton tag on custom rows? | Renamed Layout, to match the block name on the page. Default, pending operator |
<!-- /ANCHOR:questions -->
