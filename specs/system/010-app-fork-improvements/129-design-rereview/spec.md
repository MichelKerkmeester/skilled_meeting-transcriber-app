---
title: "Feature Specification: Design re-review and approved changes"
description: "Build the findings of eight read-only design reviews of the app and two whole-app reviews as seventeen slices, with the twelve changes to older boards that the operator approved, among them a new Widgets page."
trigger_phrases:
  - "design rereview"
  - "design re-review packet"
  - "widgets page"
  - "twelve approved design changes"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Design re-review and approved changes

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator request of 2026-12-22 |
| **Status** | Open: planned and approved, nothing built. The build waits for the landing of packets 120 to 127 |
| **Created** | 2026-12-22 |
| **Branch** | `w129`, from the identity cleanup head `e46c5208` |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator asked for a fresh design review of every screen while packets 120 to 128 were being finished, and for a plan that other builders can carry out. Twelve proposals changed a board that had been approved before or added a page. The operator chose all twelve. The operator then widened the task: "Also improve general ui layout balance and design system in general".

### Problem Statement

Several parts of the app look finished in a picture and are not wired: the notes switch is never drawn on a finished meeting, the live transcript does not follow, and the widget boards a person arranges are shown nowhere. In other places the same action, header or state is drawn twice or in two ways, and narrow windows lose keys, controls and text. Underneath, some lengths are scaled twice at any zoom but 100 percent, a focus ring has no contrast, and the meeting list is narrower than its preview at the size the app opens in.

### Purpose

Every screen tells the truth, shows its common actions once and in sight, works at 520 points and at 200 percent, and looks like one design system.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read at the base commit `e46c5208`, before packets 120 to 127 landed:

```text
$ grep -rn 'WidgetBoardView(' app/native/sources
app/native/sources/native-app/widgets/widget-editor.swift:939:        WidgetBoardView(
$ grep -rn 'MyWidgets.shared' app/native/sources | wc -l
       0
$ grep -n 'secondaryLabel: context.selectedMeeting\|title: "Move"' app/native/sources/native-app/meetings-view.swift
1988:            secondaryLabel: context.selectedMeeting == nil ? nil : "Move",
2431:                TranscriberPageAction(id: "move", title: "Move", symbol: "folder",
2436:                    panel.openPage(title: "Move", sections: sections)
$ grep -n 'contentToolbar' app/native/sources/native-app/meeting-detail-view.swift
685:    private func contentToolbar(for meeting: MeetingRecord) -> some View {
2103:                contentToolbar(for: meeting)
```

The board view has one call site, which is the editor, and nothing reads the shared store. Move stands in the bar and in the page row. The toolbar with the notes switch has one call site, inside transcript editing. `slices.md` section 10 holds the check against the newer lane code.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Build the 201 items of `slices.md`: four shared slices, twelve parallel slices and one closing slice.
- Build the twelve answers of the operator, listed in `slices.md` section 6 and recorded in `decision-record.md`.
- Build the second round of answers: the bar before the path on the meeting page (C-20), the meeting title on the edge of its text (C-17), the Templates list at 12 points (I-07), and Command-6 for Widgets with Dictations, Insights and Chat on Command-7, 8 and 9 (A3-10, H-08).
- Put every page on one grid and every shared part on one set of tokens, with checks that stop drift.
- Add the Widgets page with its sidebar row, its states and one shared widget store.
- Take the full render set again and bring the design system, catalog, playbook, skills, README, roadmap and changelog in line.

### Out of Scope

- Light mode, theme changes and new widget kinds, because no review and no operator choice asks for them.
- What a recording captures, which model runs and where audio goes. Only the words and controls about them change.
- Pushing Veil code before the owner's written grant.
- Driving or installing the operator's app from a lane.

### Files Changed

Every file has one owner per stage. The full table is `slices.md` section 4.

| File | Change | Slice |
|------|--------|-------|
| `app/native/sources/native-app/design-system/**` | Shared controls, notices, menus, rows, bar and tables, focus ring, elevation, motion and grid, then the organisms of each area | A0, A1, A2, area slices |
| `app/native/sources/native-app/controller.swift`, `app-state.swift`, `dashboard-root-view.swift`, `meeting-session.swift` | Seams and the Widgets route | A3 |
| `app/native/sources/native-app/meetings-view.swift` and its layout files | One narrow page, one set of actions, no figures | B |
| `app/native/sources/native-app/meeting-detail-view.swift` and page parts | Meeting page and recording | C |
| `app/native/sources/native-app/notes-block-editor.swift` and document | Notes editor | D |
| `app/native/sources/native-app/widgets/widgets-page.swift` | New page | A3, F |
| `app/native/sources/native-app/widgets/**`, `board/**` | Shared store, editor, Board rows and ticks | F |
| `app/native/tests/transcriber-tests/**` | Tests of each area and fixture files per slice | All |
| `app/design-system/**`, `app/feature-catalog/**`, `app/manual-testing-playbook/**`, `app/changelog/**`, `app/assets/screenshots/**` | Documents and pictures | Z |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers

| ID | Requirement |
|----|-------------|
| REQ-001 | Slice A0, design system foundations: all 10 items of `slices.md` are built or reported open with the reason. It answers as its gallery shows, one ring reads 3:1 or better against its surroundings, every length is scaled once and the ratchet fails on a planted violation. |
| REQ-004 | Slice A3, seams between screens: all 13 items of `slices.md` are built or reported open with the reason. The value arrives, an old saved sidebar order loads, the row keys are 1 to 9 and the tour finds Insights. |
| REQ-005 | Slice B, meetings and activity: all 19 items of `slices.md` are built or reported open with the reason. The list keeps at least 400 points beside other panes, Move and Ask appear once, no dictation figures show, Privacy and the date menu stay in reach, and the card names its capture mode. |
| REQ-006 | Slice C, meeting page and recording: all 20 items of `slices.md` are built or reported open with the reason. Both notes can be reached, the live transcript follows, the bar shows the true level and stands still while paused, and Add to notes takes the current line. |
| REQ-007 | Slice D, notes editor: all 8 items of `slices.md` are built or reported open with the reason. No text is covered or cut, and the Markdown round trip stays byte for byte equal. |
| REQ-008 | Slice F, board, calendar and widgets: all 17 items of `slices.md` are built or reported open with the reason. The boards show live and usable, an unreadable board is kept and never overwritten, rows are 56 points high, ticks are square and a tick can be undone. |
| REQ-013 | Slice M, first run, sheets and stop dialogs: all 9 items of `slices.md` are built or reported open with the reason. Return runs the main action of setup and import, Cancel keeps Return and Escape in the stop dialogs, and the present alert tests pass. |
| REQ-017 | Two full gates pass with zero failures and equal counts, the build prints its ok line and every checker prints `violations=0` or PASS. |
| REQ-018 | Every changed picture is explained by an item, and the documents describe the landed screens. |
| REQ-019 | All sixteen answers of the operator are visible in the app, and no replaced board row is restored. |
| REQ-022 | Veil code is committed apart, and no commit of the packet reaches a remote before its rule allows it. |

### P1 - Required

| ID | Requirement |
|----|-------------|
| REQ-002 | Slice A1, controls, notices and tokens: all 11 items of `slices.md` are built or reported open with the reason. Each has the one face its item describes and no gallery text touches a border. |
| REQ-003 | Slice A2, rows, menus, tables and the page bar: all 12 items of `slices.md` are built or reported open with the reason. The menu uses the free room and starts on the checked row, the bar keeps the page name, Unsaved is amber with a dot and Cancel can rest. |
| REQ-009 | Slice G, settings pages: all 12 items of `slices.md` are built or reported open with the reason. Nothing touches a card edge, results are the real rows and a missing model has one button that leads to it. |
| REQ-010 | Slice H, models, Shortcuts and About: all 8 items of `slices.md` are built or reported open with the reason. Each shows one bar, Fixed once per row and the notices sheet at the section that was clicked. |
| REQ-011 | Slice J, people, Dictionary and Dictations: all 13 items of `slices.md` are built or reported open with the reason. The box, the field and the one header are there, and Return on a Contacts person edits the email. |
| REQ-012 | Slice L, chat and global search: all 8 items of `slices.md` are built or reported open with the reason. Nothing passes the window edge, the quote is shown and sent, and search offers its kinds. |
| REQ-014 | Slice K, sidebar and Insights: all 10 items of `slices.md` are built or reported open with the reason. Chevrons and counts each share one line, Widgets stands under Board and Insights has one header. |
| REQ-015 | Slice E, floating surfaces: all 13 items of `slices.md` are built or reported open with the reason. The reason, the time left and "Nothing is recorded until access is on." are true and readable. |
| REQ-016 | Slice I, templates: all 7 items of `slices.md` are built or reported open with the reason. The preview follows this template, a blocked Save says why and Cancel rests exactly when Escape has nothing to do. |
| REQ-020 | An Opus medium design review of the final pictures leaves no finding open. |
| REQ-021 | The operator has walked the changed screens in the installed app. |
| REQ-023 | Pages follow one grid from 520 to 2560 points and no surface scales twice. |

Acceptance criteria live in `acceptance-criteria.md`.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: every item of `slices.md` is done with a file and line, closed as already fixed with evidence, or open with a reason the operator accepts.
- **SC-002**: two full gates pass at the closing head with zero failures and equal counts, and every checker passes.
- **SC-003**: no changed picture is without an item, and the operator's sixteen answers can be seen in the pictures.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Packets 120 to 127 must land first, 128 for the marked items | Paths and lines move | Section 1 of `slices.md` checks the landed head before the first edit |
| Risk | Two slices edit one file | Lost work in the merge | One owner per file and stage, checked by script, and requests go through the handoff |
| Risk | Veil code is mixed into a public commit | A licence breach | Veil files per slice in `slices.md` section 4, committed apart with `Veil: held back`, and shared names stay as forwards |
| Risk | The design system changes reach every screen | Many pictures move at once | A0 lands alone, one commit per item, and most of its steps must leave pictures equal to the byte |
| Risk | The Widgets page and the editor hold different stores | A person sees an old board, or an unreadable one is overwritten | One shared store and a refusal to save over data that did not decode, both tested (F-02) |
| Risk | The notes editor loses text or undo steps | Damaged notes | Opus builds slice D, the corpus round trip runs after every item |
| Risk | The new stop dialog ends or deletes a recording by accident | Lost recording | Same answers and keys as the alert, whose tests pass unchanged (M-03) |
| Risk | Move, Ask or Privacy disappear in a narrow window | A common action only in a menu | Named widths and tests at 1225, 760 and 520 points (B-13, B-14) |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS

- **NFR-A01**: every new control has a name, native focus order, the shared keyboard ring and a target of at least 24 points.
- **NFR-A02**: Reduce Motion replaces movement by a snap.
- **NFR-P01**: clocks, levels and figures run only while their view is visible.
- **NFR-S01**: no new network call, and no text or picture holds a real person, company or meeting.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- A saved sidebar order from before the Widgets page keeps its order and gains the row.
- An unreadable widget board stays on disk until the person starts over.
- A paused recording keeps its time still on the page, the sidebar and the island.
- An event without a link never offers Live meeting.
- A finding that is no longer visible after landing is closed with evidence and not built.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

`recommend-level.sh --loc 9000 --files 140` prints Level 2 with 55 of 100 points. Its phase score passes, its level does not reach 3, so the packet stays one folder with slices instead of phase children.
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

No question blocks the build. Defaults to confirm when the operator sees them: the word "Interrupted" for a recording that stopped by itself, the trash glyph on the island, the match count in Board search, the reflow of widgets below 640 points, "Start over…" for a board that cannot be read, and a Meeting now overlay that stays at 100 percent when the window zooms.
<!-- /ANCHOR:questions -->
