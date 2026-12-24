---
title: "Feature Specification: Remove the Board"
description: "The Board page with its tasks, notes, labels and note editor is removed with all of its code, and its file and settings are deleted once at the first launch. Menus are scaled once and say when they scroll."
trigger_phrases:
  - "remove board"
  - "board removal"
  - "tasks view removal"
  - "menu zoom repair"
  - "board data purge"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Remove the Board

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator decision of 2026-12-22 |
| **Status** | Complete on branch `no-board`, not pushed or installed |
| **Created** | 2026-12-22 |
| **Branch** | `no-board`, from the repair head `96838c8d` |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator wrote on 2026-12-22: "lets deprecate the tasks feature / view completely, not needed delete all of its code completely". Asked whether the notes on the Board should stay, they chose "Remove the whole Board", described as: "The notes, the note editor and the Board item in the sidebar go too, with all their code. Notes and action items in your meetings stay either way."

### Problem Statement

The Board of packet 102 is not needed. It carries a page, a task rail, note cards, a rich text editor with its own Markdown, a masonry and a store that writes a file of its own. The lane that repaired its sizes was stopped. That lane also found faults in the menus of every page: at 150 percent the words of a menu row kept their actual size, the panel stood 55 to 83 points too far right with a cut edge, a menu could end without a sign that it scrolls and the ring around a card with an open menu had the wrong corner.

### Purpose

The Board is gone with everything it stored, everything of meetings and the Widgets section stays whole, and the menus every page shares are right at each zoom step.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At the base 96838c8d before the change
$ git ls-tree -r --name-only 96838c8d app/native/sources/native-app/board | wc -l
12
$ git grep -n "BoardPage()" 96838c8d -- app/native/sources
96838c8d:app/native/sources/native-app/dashboard-root-view.swift:789:                BoardPage()
$ git show 96838c8d:app/native/sources/native-app/design-system/organisms/menu-panel.swift | sed -n '1031p'
        .frame(width: width + 2 * TranscriberMenuPanelHost.shadowMargin, alignment: .topLeading)
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Delete the page, tasks, note cards, checklists on cards, labels, note editor with its rich text and Markdown, masonry, store, sidebar row, their tests, catalog entry, playbook scenario and pictures.
- Delete `board.json`, its set-aside copies and the three settings of the Board once at the first launch, for good, by exact name, in the app's own folder only.
- Keep those files and settings out of the copy of an earlier library.
- Open a saved row order or page name that names the Board without it.
- The shared menu repair: one zoom for words, width and height, a sign that a list scrolls, and a ring that follows the corner of its card.

### Out of Scope

- The notes editor, action items, to-do lines, templates and chat of meetings, and the Widgets section.
- The earlier app's own folder, the backup folder of the library copy and Time Machine. Earlier removed features were handled the same way, default pending operator.
- The design update on its own branch, which carries more of the Board. The release note lists what clashes.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/native/sources/native-app/board/` | Delete | 12 files, 4591 lines |
| `app/native/tests/transcriber-tests/` | Delete, Modify, Create | Four Board suites go, menu zoom and purge tests come |
| `app/native/sources/transcriber-core/retired-feature-cleanup.swift` | Modify | `removeBoard` and the exact names |
| `app/native/sources/transcriber-core/identity-migration.swift` | Modify | The library copy leaves the Board behind |
| `app/native/sources/native-app/controller.swift` | Modify | The purge runs at launch |
| `app/native/sources/native-app/app-state.swift`, `sidebar-order.swift`, `dashboard-root-view.swift` | Modify | No Board row or page |
| `app/native/sources/native-app/design-system/organisms/action-panel.swift`, `menu-panel.swift`, `item-context-menu.swift` | Modify | The menu repair, and one modifier only the Board used |
| `app/native/sources/native-app/meetings-view.swift`, `meetings-today-overview.swift`, `design-system/organisms/meetings-folder-browser.swift` | Modify | Cards name the corner of their menu ring |
| `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/design-system/`, `app/changelog/`, `README.md`, `scripts/gate-config.sh` | Modify | Documents and gate filters follow |
| `app/assets/screenshots/` | Modify | Three Board pictures go, two menu pictures at 150 percent come, four are drawn again |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | No source, test, document, picture or gate filter shows, makes or opens Board content, and nothing is hidden behind a setting. |
| REQ-002 | The first launch deletes exactly `board.json`, `board.corrupt.json`, `board.corrupt-N.json` from 2 up and the settings `board.noteSort`, `board.taskSort` and `board.cards`, once, without a backup or the Trash, only as regular files in a support folder that is no link. |
| REQ-003 | A saved sidebar order or page name that names the Board opens without it, on Meetings and not on an empty page, and every other place is kept. |
| REQ-004 | Meetings, their notes and action items and the Widgets section keep all they had. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | An open menu is one and a half times its size at 150 percent in words, width and height, stands where its window is, shows when its list goes on and rings its card at the card's corner. |
| REQ-006 | The copy of an earlier library brings no Board file or setting back. |
| REQ-007 | Catalog, playbook, design system pages, counts, changelog and notices are true, and the checkers pass. |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `RetiredFeatureCleanupTests`, `IdentityMigrationTests` and the sidebar suites pass.
- **SC-002**: `openMenuScalesExactlyOnce` and `menuRowWordsFollowTheZoom` pass.
- **SC-003**: The sidebar and one menu are drawn and looked at, at 100 and 150 percent.
- **SC-004**: Catalog anchor, playbook, convention and notice checkers report zero violations.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | The purge deletes notes and tasks for good without asking | A person who only updates loses them | The operator's standing rule asks for it, and the changelog says it plainly |
| Risk | A pass added to the old record never runs where that record is set | The files stay | The Board has a record of its own, `retiredBoardCleanup.v1` |
| Risk | A loose name or a link reaches another file | Loss of other data | Exact names, regular files, `unlink`, and no work in a linked support folder |
| Risk | A merge answers a conflict on a deleted Board file with the changed file | The Board comes back | The release note says the answer is always deleted |
| Dependency | The design update still holds the Board | Its merge clashes | Listed in the release note |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS

### Performance

- **NFR-P01**: The purge reads one folder listing on one launch and a single stored flag on every later one.

### Security

- **NFR-S01**: The log names files only, never their content.

### Reliability

- **NFR-R01**: A failed delete never stops the launch and is tried again at the next one.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:dependencies -->
## 7. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Shared heavy build slot | External | Queued when busy | Build, suites and pictures wait |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

- Default pending operator: the numbers of the View menu keep counting the rows, so Dictations, Insights and Chat are Command-5, 6 and 7. In the design update Widgets then becomes Command-5, where the operator had picked Command-6 while the Board was row five.
- Default pending operator: the purge does not reach the earlier app's folder, the backup folder of the library copy or Time Machine.
<!-- /ANCHOR:questions -->
