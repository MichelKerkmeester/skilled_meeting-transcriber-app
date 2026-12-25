---
title: "Feature Specification: Remove the Widgets feature with its code and stored data"
description: "The Widgets page, its editor and all nine kinds leave the app with their code and stored data. The full screen meeting notice stays."
trigger_phrases:
  - "remove widgets"
  - "remove the widgets feature with its code"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Remove the Widgets feature with its code and stored data

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|---|---|
| **Level** | 2 |
| **Priority** | P1, operator decision of 2026-12-25 |
| **Status** | Draft |
| **Created** | 2026-12-25 |
| **Branch** | `d129-rel`, planned, not started |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### User Request

The operator wrote on 2026-12-25: "also lets remove the widgets feature from our app completely, veil without widgets is fine".

### Problem Statement
The app carries a Widgets page, an Up next board, an editor in Settings and nine widget kinds the operator does not want. They take a sidebar row, a Bluetooth permission text and about 6,900 lines in their own folder.

### Purpose
Widgets are gone with everything they stored, and the meeting notice, meetings, calendar and dictation keep all they had.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ git grep -c '' 97bf7c579 -- app/native/sources/native-app/widgets app/native/sources/native-app/bluetooth-audio.swift app/native/sources/native-app/design-system/organisms/bluetooth-audio-panel.swift
97bf7c579:app/native/sources/native-app/bluetooth-audio.swift:522
97bf7c579:app/native/sources/native-app/design-system/organisms/bluetooth-audio-panel.swift:475
97bf7c579:app/native/sources/native-app/widgets/bluetooth-audio-widget.swift:188
97bf7c579:app/native/sources/native-app/widgets/my-widgets.swift:525
97bf7c579:app/native/sources/native-app/widgets/widget-data.swift:382
97bf7c579:app/native/sources/native-app/widgets/widget-editor.swift:2579
97bf7c579:app/native/sources/native-app/widgets/widget-kinds.swift:2399
97bf7c579:app/native/sources/native-app/widgets/widget-page-clock.swift:173
97bf7c579:app/native/sources/native-app/widgets/widgets-page.swift:624
$ git grep -il widget 97bf7c579 -- app/native/sources | wc -l
27
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Delete the Widgets page with its Up next board, the sidebar row, the editor in Appearance and all nine kinds: clock, calendar, up next, reminders, system, dictation, weather, music and Bluetooth audio.
- Delete the Bluetooth audio code, its panel and its permission text, and the now playing code of music, once nothing else reads them.
- Delete the stored boards, the unreadable copy, the weather city and the weather consent once at the first launch, for good.
- Open a saved sidebar order or page name that names Widgets without it.
- Remove the `widgets` page from `transcriber-cli ui navigate`, and correct both skills, catalog, playbook, design system, README, ROADMAP, gate filters and pictures.

### Out of Scope
- The full screen meeting notice and its themes and sounds, which the operator keeps by name.
- The Today cards on Meetings, the calendar and its time field, which other pages use.
- Pausing and resuming music and the Spotify link during the notice, which `overlay-sounds.swift` uses.
- Library backups and Time Machine, as with the removed Board.

### Files to Change

| File Path | Change Type | Description |
|---|---|---|
| `app/native/sources/native-app/widgets/` | Delete | 7 files |
| `app/native/sources/native-app/bluetooth-audio.swift`, `app/native/sources/native-app/design-system/organisms/bluetooth-audio-panel.swift` | Delete | Only the widget uses them |
| `app/native/sources/native-app/music-control.swift` | Modify | Loses the widget feed and now playing, keeps pause, resume and Spotify start |
| `app/native/sources/native-app/app-state.swift`, `sidebar-order.swift`, `dashboard-root-view.swift`, `controller.swift` | Modify | No row, page or widget data |
| `app/native/sources/native-app/settings-view.swift`, `settings-page.swift`, `settings-section-list.swift` | Modify | No editor, overhang or search entry |
| `app/native/sources/transcriber-core/retired-feature-cleanup.swift`, `identity-migration.swift` | Modify | The purge, and nothing travels from an earlier library |
| `app/native/sources/transcriber-core/ui-inspection.swift`, `app/native/sources/transcriber-cli/ui-command.swift`, `app/native/sources/native-app/ui-inspection-server.swift` | Modify | No `widgets` page |
| `app/native/tests/transcriber-tests/` | Delete, Modify | Five widget files and the Bluetooth suite go, music and sidebar suites follow, purge tests come |
| `app/scripts/build_native_app.sh`, `app/scripts/run_ci_test_shard.sh`, `scripts/gate-config.sh` | Modify | Permission text and test filters |
| `app/`, `README.md`, `ROADMAP.md`, `sk-cli--skilled-transcriber/`, `sk-code--skilled-transcriber/` | Modify | Documents and pictures follow |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:watch-set -->
### Watch Set

```text
app/native/sources/native-app/app-state.swift
app/native/sources/native-app/sidebar-order.swift
app/native/sources/native-app/music-control.swift
app/native/sources/transcriber-core/retired-feature-cleanup.swift
app/native/sources/transcriber-core/identity-migration.swift
```
<!-- /ANCHOR:watch-set -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-001 | No source, test, document, picture or gate filter shows, makes or opens a widget, and nothing is hidden behind a setting. | `git grep -il widget` on the app sources prints only the purge |
| REQ-002 | The first launch deletes exactly the settings `myWidgets`, `myWidgets.unreadable`, `weatherCity` and `weatherLookupAllowed`, once, with a completion record of its own. | The purge tests pass on made-up settings |
| REQ-003 | A saved sidebar order or page name that names Widgets opens without it, on Meetings and not on an empty page. | The sidebar tests pass |
| REQ-004 | The meeting notice, its themes, sounds and music pause, the Today cards, calendar and dictation keep all they had. | Their suites pass, and the diff changes none of their functions |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-005 | The app no longer asks for Bluetooth. | `rg -n Bluetooth app/scripts/build_native_app.sh` prints nothing |
| REQ-006 | The number keys of the other pages have no gap. | The menu shortcut test passes |
| REQ-007 | A copy of an earlier library brings no widget setting back. | The migration test passes |
| REQ-008 | Documents, both skills, notices and changelog are true, and the changelog says the stored layout is deleted for good. | All checkers print `violations=0` |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The full compile and the suites of the changed files print `issues 0`.
- **SC-002**: The sidebar and Appearance are drawn and looked at, at 100 and 150 percent.
- **SC-003**: The catalog, playbook, convention and notice checkers print zero violations.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|---|---|---|---|
| Dependency | The pause of 2026-12-25 and layer 2 of design round 14 | No start before both end | Take the packet up after the join of round 14 |
| Risk | The purge deletes the saved widget layout and weather city without asking | They cannot come back | Standing rule of the operator for removed features, and the changelog says it plainly |
| Risk | A purge added to an older record never runs where that record is set | The settings stay | A record of its own, as `retiredBoardCleanup.v1` has |
| Risk | A shared part goes with the widgets | The notice or calendar breaks | Check every user of a part before it goes, first `CalendarTimeField`, `MusicControl` and the block handle |
| Risk | A merge of an older branch brings Widgets back | The feature returns | Note the removal in packets 101 and 106, and answer such conflicts with deleted |
<!-- /ANCHOR:risks -->

---


---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS

### Performance

- **NFR-P01**: After the first launch the purge reads one stored flag and nothing else.

### Security

- **NFR-S01**: The log names settings only, never their content such as the city.

### Reliability

- **NFR-R01**: A failed purge never stops the launch.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: a Mac that never saved widgets writes only the completion record.
- Maximum input: not relevant, four named settings are removed whatever their size.
- Failure path: a launch that ends before the record is written runs the purge again at the next one.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|---|---|---|
| Scope | 22/25 | About 9,000 lines and more than 60 files, nearly all deletion |
| Risk | 12/25 | Stored settings go for good, shared parts stay |
| Research | 6/20 | The map of users is read, the compiler names the rest |
| **Total** | **40/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Does the operator want to keep a single widget? Asked on 2026-12-25, no answer yet. Default pending operator: none, as "completely" says.
- Packet 129 round 14 may still hold widget repairs. Decision: drop them.
<!-- /ANCHOR:questions -->

---
