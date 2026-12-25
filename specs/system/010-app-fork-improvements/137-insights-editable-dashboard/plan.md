---
title: "Implementation Plan: Arrange, hide and add the cards of Insights on the page itself"
description: "Put the order of the Insights cards into a small stored value, draw the page from it and change it in place."
trigger_phrases:
  - "insights editable dashboard plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Arrange, hide and add the cards of Insights on the page itself

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|---|---|
| **Language/Stack** | Swift with SwiftUI on macOS 14.2 or later |
| **Framework** | The design system of the app |
| **Storage** | One preference with card names, `insightsCardLayout.v1` |
| **Testing** | Swift Testing suites in `app/native/tests/transcriber-tests` |

### Overview
The order moves out of `content` into a pure value that packs cards into rows. The page draws those rows. A grip, a Hide button and a Cards menu on the same page change only that value.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] The operator said how it works: on the page itself, all cards draggable, with controls

### Definition of Done
- [ ] All acceptance criteria met
- [ ] The suites of the changed files print `issues 0`
- [ ] All checkers print `violations=0`
- [ ] This packet passes strict validation
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
One stored value and one pure packing rule, changed on the page

### Key Components
- **InsightsCard**: the eleven cards with name, glyph and width. Half width: Daily activity, Streak, Apps, Meeting types, Models, Typing suggestions. Full width: Period totals, Achievements, Words, All time totals, Curiosities
- **InsightsCardLayout**: order and hidden cards, with move, hide, add and reset. Reading drops unknown and double names and puts missing cards at their standard place
- **Packing**: two half-width cards that follow each other share a row, a lone one takes the row, and a narrow page has one column. The standard order gives the rows of today
- **InsightsLayoutStore**: reads and writes the preference, with a test store handed in
- **Card controls**: grip, Hide button and right-click menu of a card, the Cards menu in the Overview row, and one undo history. No editing mode

### Data Flow
The store hands the layout to `InsightsCardsInputs`, so a changed order describes the cards again and nothing else does. A drag moves the card by an offset outside those inputs and commits a move when its middle crosses another card.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---|---|---|---|
| `InsightsView.content` | Fixed order of the cards | draw from the layout | Present layout tests unchanged |
| Overview row | Range, Refresh, Copy | gains Cards | Pictures at each width |
| Actions panel of Insights | Page actions | gains Cards | Insights tests |
| `scrollTo` section links | Jump to a card | a hidden target leaves the page at its top | Test |
| Share picture and summary | Fixed content | unchanged | Present tests |

Required inventories:
- Every `InsightsSection` anchor and the card that carries it.
- Every key the page uses, so the arrow keys and Command-Z clash with none.
<!-- /ANCHOR:affected-surfaces -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|---|---|---|
| Unit | Order, packing, store, history | `InsightsCardLayoutTests` |
| Rendered | Cards menu, Hide, keys, VoiceOver actions | `RenderedViewProbe` |
| Cost | Card runs during a drag and a resize | Performance counters |
| Visual | Controls wide, narrow, mid-drag, one hidden, all hidden, at 100 and 150 percent | `ScreenshotReferenceRenderTests` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|---|---|---|---|
| Joined version with packets 134 to 136 | Internal | In test | Build goes on, the join waits |
| Shared heavy build slot | External | In use by the tests | Compile waits |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a present Insights test or budget fails for a reason of this packet.
- **Procedure**: revert its commits. The stored preference is then read by nothing and does no harm.
<!-- /ANCHOR:rollback -->

---


---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|---|---|---|
| Setup | The joined version | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Close and landing |
<!-- /ANCHOR:phase-deps -->

---
