---
title: "Feature Specification: Arrange, hide and add the cards of Insights on the page itself"
description: "The cards of Insights can be dragged to another place, hidden and added back on the Insights page itself. The order is kept."
trigger_phrases:
  - "insights editable dashboard"
  - "arrange insights cards"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Arrange, hide and add the cards of Insights on the page itself

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|---|---|
| **Level** | 2 |
| **Priority** | P1, operator request of 2026-12-25 |
| **Status** | In progress |
| **Created** | 2026-12-25 |
| **Branch** | `pkt-137` from `d129-rel` |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### User Request

The operator wrote on 2026-12-25: "for insights, we want the dashboard to be editable with drag n drop feature where you can drag n drop cards around the grid, and decide to add or hide certain cards". Then: "SImilar to widgets idea but for insights". Then: "I want it all be able to be done from existing insights page so no new edit page". And: "just upgrade insights so all cards are drag n droppable and has controls etc to access avaialble cards, hide one etc".

### Problem Statement
Insights draws eleven cards in one fixed order. A person who cares about two of them scrolls past the rest at every visit, and a card nobody reads cannot be put away.

### Purpose
A person arranges the Insights page the way they read it, without leaving it.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ sed -n '/private func content(_ data/,/^    }/p' app/native/sources/native-app/insights-view.swift | grep -nE 'Strip\(|Row\(|Card\(|Gallery\(|curiosities\('
```

Every card is a fixed call in `content`, so the order lives in code. Two pairs share a row (Daily activity with Streak, Apps with Meeting types), Models shares one with Typing suggestions, and the others take the full width.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Every card can be dragged to another place at any time, by its grip or its heading. The other cards make room and a drop mark shows where it lands. There is no editing mode, and no other page, window or sheet opens.
- A Cards button in the Overview row, always in sight, opens a menu with every card of Insights. A mark says which ones are shown, a press shows or hides one, and Reset layout stands at its end. The Actions panel offers the same menu.
- A grip and a Hide button on each card, under the pointer and with the keyboard focus, and the same actions in its right-click menu.
- Undo and Redo with Command-Z and Shift-Command-Z, and an Undo in the message after a card is hidden.
- The same moves without a pointer: arrow keys on a focused card, and Move earlier, Move later and Hide as VoiceOver actions.
- The order and the hidden cards are kept between launches.
- Tests, pictures, component page, catalog, playbook, sk-cli and sk-code pages and the changelog.

### Out of Scope
- Changing the size of a card. The request names moving, adding and hiding, and each card keeps the width its content needs.
- New kinds of cards. The Cards menu brings back the cards Insights has.
- The picture of Save image and Copy image and the text of Copy summary, which keep their own fixed content.
- The Overview row, notices, the first use and quiet period states and the privacy note, which stay where they are.

### Files to Change

| File Path | Change Type | Description |
|---|---|---|
| `app/native/sources/native-app/insights-layout.swift` | Create | The cards, their order and what is hidden, the packing into rows, and the store |
| `app/native/sources/native-app/insights-view.swift` | Modify | Draws the cards from the order, with the Cards button and the undo history |
| `app/native/sources/native-app/insights-card-editing.swift` | Create | Grip, Hide button, drag, drop mark and the Cards menu |
| `app/native/tests/transcriber-tests/insights-card-layout-tests.swift` | Create | Order, packing, store and card control tests |
| `app/native/tests/transcriber-tests/insights-state-shots.swift` | Modify | Pictures of the controls, a drag and hidden cards |
| `scripts/gate-config.sh`, `app/scripts/run_ci_test_shard.sh` | Modify | The new suite |
| `app/`, `sk-cli--skilled-transcriber/`, `sk-code--skilled-transcriber/` | Modify | Documents follow |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:watch-set -->
### Watch Set

```text
app/native/sources/native-app/insights-layout.swift
app/native/sources/native-app/insights-view.swift
app/native/sources/native-app/insights-card-editing.swift
```
<!-- /ANCHOR:watch-set -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-001 | Cards are moved, hidden and added on the Insights page itself, without an editing mode. No page, window, sheet or Settings row is added for it. | A test moves and hides a card on the page as it opens |
| REQ-002 | A card dragged to another place stays there, and the others close the gap. | Move tests pass for the first, middle and last place |
| REQ-003 | A hidden card leaves the page and stands unmarked in the Cards menu, and a press there brings it back. | Hide and add tests pass |
| REQ-004 | Without a change by the person the page looks as before, at every width. | The present layout tests pass unchanged |
| REQ-005 | The arrangement survives a relaunch. An unreadable or older one never empties the page, and a card a later version adds appears by itself. | Store tests with damaged, unknown and missing names pass |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-006 | Every move works by keyboard and VoiceOver. | Tests on the actions and arrow keys pass |
| REQ-007 | Undo and Redo take back and repeat each step, and Reset layout can be undone. | History tests pass |
| REQ-008 | A drag builds no card again and a window resize costs no more than before. | The card run counter stays within its present budget |
| REQ-009 | With every card hidden the page says so and offers the Cards menu. | A picture and a test |
| REQ-010 | Documents, both skills and the changelog are true. | All checkers print `violations=0` |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The Insights suites and the new one print `issues 0`.
- **SC-002**: The controls, a drag and hidden cards are drawn and looked at, wide and narrow, at 100 and 150 percent.
- **SC-003**: The operator arranges the page in the installed version and it feels right.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|---|---|---|---|
| Dependency | The joined version that holds packets 134 to 136 | Conflicts in shared documents | Branch from it, join before design round 15 so that round reviews it |
| Risk | A card with no figures in this period is not on the page and seems lost | Medium | The Cards menu still lists it as shown and says it has no figures in this period |
| Risk | A drag takes the pointer from the charts, or the charts from the drag | High | Only the grip and the heading start a drag, the content of a card keeps every action it has |
| Risk | A drag slows the page, which the operator already finds slow to resize | High | Only offsets change during a drag, the order changes when the card crosses a place |
| Risk | The speed loop changes `insights-view.swift` at the same time | Medium | Join by hand and run its budget suites |
<!-- /ANCHOR:risks -->

---


---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS

### Performance

- **NFR-P01**: At rest a card gains only its hidden grip and Hide button, and the pointer over one card describes no other card.

### Security

- **NFR-S01**: Only card names are stored, never a figure.

### Reliability

- **NFR-R01**: A stored value that cannot be read gives the standard order and is written over only after a change by the person.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Every card hidden: one message with the Cards menu, and the Overview row stays.
- A lone half-width card takes the whole row, as Typing suggestions does today.
- Narrow window: one column, the same order and the same drag.
- First dictation and quiet period: their reduced pages keep their form, with the person's order and hidden cards respected among the cards they show.
- Escape during a drag puts the card back. Outside a drag it keeps its present meaning.
- Leaving the page keeps the changes, because each one is stored at once.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|---|---|---|
| Scope | 15/25 | Two new files, one large view and its tests |
| Risk | 12/25 | Drag, charts and resize cost on one page |
| Research | 5/20 | The removed Widgets editor shows the pattern, its free grid does not fit cards of set width |
| **Total** | **32/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None that blocks. Decision: the size of a card stays fixed, and the operator may ask for it after using the page.
<!-- /ANCHOR:questions -->

---
