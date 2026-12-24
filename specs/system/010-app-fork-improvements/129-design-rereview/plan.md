---
title: "Implementation Plan: Design re-review and approved changes"
description: "How the design re-review is built: shared parts first, twelve parallel slices with one owner per file, then one closing slice for pictures and documents."
trigger_phrases:
  - "design rereview plan"
  - "design rereview order of slices"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Design re-review and approved changes

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift with SwiftUI, AppKit and TextKit 2 on macOS |
| **Framework** | The app's design system: `TranscriberTheme`, shared atoms, molecules and organisms |
| **Storage** | UserDefaults for view choices and widget boards. No database change |
| **Testing** | Swift Testing, the render suite with invented fixtures, document checkers |

### Overview

Foundations and shared parts change first, so a fault that shows on many screens is fixed once. Twelve area slices then run beside each other, each with its own files. One closing slice takes all pictures and updates the documents. The items themselves stand in `slices.md`.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] Packets 120 to 127 have landed on the identity cleanup
- [ ] The eight checks of `slices.md` section 1 are answered at the landed head
- [x] The operator has answered the twelve open choices

### Definition of Done

- [ ] All acceptance criteria met
- [ ] Two gates pass at the closing head with equal counts
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

Shared parts, then seams, then areas. A page asks a shared part for a face and never draws its own.

### Key Components

- **Foundations** (A0): one focus ring, interaction states that are real, named elevation, motion, sizes and tints, one page grid.
- **Shared controls and rows** (A1, A2): one padded label, one notice panel, one menu rule, one page bar, one Unsaved mark.
- **Seams** (A3): quote for Ask, recorded time and level, the Settings bar value, the Widgets route, the bar without Ask, the tour target.
- **Widgets page** (F-02): the existing board view without editing, one shared store, live data while visible, a reflow for narrow windows.

### Data Flow

The editor and the page read and write one widget store. The recording session publishes one time and one level, which the page, the sidebar and the island read. A Settings section publishes its title, count and actions, and the page draws them in one bar.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Setup checks the landed head and takes the pictures before the build. Implementation builds stage 1 with A0 alone and then A1, A2 and A3 in that landing order, then stage 2 in parallel. Verification is stage 3: pictures, documents, gates and the design review. The ordered tasks are in `tasks.md`.

Build order when fewer builders are free. Every builder runs at medium effort, Sonnet 5.6 by default and Opus 5.6 for state, concurrency, stored data and the editor model:

| Slice | Area | Items | Builder |
|-------|------|-------|---------|
| A0 | design system foundations | 10 | Sonnet |
| A1 | controls, notices and tokens | 11 | Sonnet |
| A2 | rows, menus, tables and the page bar | 12 | Sonnet, Opus for A2-06 |
| A3 | seams between screens | 13 | Opus |
| B | Meetings and activity | 19 | Sonnet, Opus for B-04 |
| C | meeting page and recording | 20 | Sonnet, Opus for C-01 and C-06 |
| D | notes editor | 8 | Opus |
| F | board, calendar and widgets | 17 | Sonnet, Opus for F-02, F-06 and F-07 |
| G | Settings pages | 12 | Sonnet, Opus for G-09 |
| H | Models, Shortcuts and About | 8 | Sonnet |
| J | People, Dictionary and Dictations | 13 | Sonnet, Opus for J-05 |
| L | chat and global search | 8 | Sonnet, Opus for L-02 |
| M | first run, sheets and stop dialogs | 9 | Sonnet, Opus for M-03 |
| K | sidebar and Insights | 10 | Sonnet |
| E | floating surfaces | 13 | Sonnet |
| I | Templates | 7 | Sonnet, Opus for I-05 |
| Z | Closing | 11 | Sonnet, Opus for the review |
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Logic of each item, first failing and then passing | Swift Testing in the suites of the area |
| Tree and keys | One Move and Ask, focus order, Return and Escape | Hosted views that are never shown on screen |
| Data | Markdown round trip, unreadable widget boards, old sidebar orders | Corpus and fixture stores |
| Render | Every picture an item names, at 100 and 200 percent and at 520 by 600 | One fixture file per slice |
| Manual | The changed playbook scenarios | The operator, after an install |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Packets 120 to 127 landed | Internal | Red | The build does not start |
| Packet 128 landed | Internal | Yellow | The items marked "needs 128" stay open |
| Licence hold on overlay, board and widget code | External | Yellow | Built and committed, never pushed |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a slice breaks recording, notes, stored widgets or a gate, and three fixes do not repair it.
- **Procedure**: revert the commits of that slice, found by the packet's `Spec:` trailer. A Veil commit is reverted on its own. No stored format changes. An older build ignores the new tab name and falls back to Meetings.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```text
Landing of 120 to 127 --> A0 --> A1, A2, A3 --> B C D E F G H I J K L M --> Z
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | The landed head | Stage 1 |
| Stage 1 | Setup | Stage 2 |
| Stage 2 | Stage 1, and G before H | Stage 3 |
| Stage 3 | Every slice | Close |
<!-- /ANCHOR:phase-deps -->

---

<!-- ANCHOR:effort -->
## L2: EFFORT ESTIMATION

Each item carries its size in `slices.md`: S is up to half a day of ordinary work, M one to two days, L more. The large ones are B-04, D-07 and F-02. Of the design system work, A0-01 to A0-03, A0-10, D-08 and E-13 give the most when time is short.
<!-- /ANCHOR:effort -->

---

<!-- ANCHOR:enhanced-rollback -->
## L2: ENHANCED ROLLBACK

A slice lands as its own range of commits, so it can be taken out without the others, except A0 to A3, on which stage 2 rests. The rename Z-07 is taken out whole. The widget store refuses to save over data it cannot read, so a rollback finds the boards as they were.
<!-- /ANCHOR:enhanced-rollback -->
