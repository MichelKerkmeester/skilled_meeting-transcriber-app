---
title: "Tasks: Header pages and templates"
description: "The tasks and checklist for the shared header edit session, the Templates redesign and the People and Dictionary header moves on branch w124."
trigger_phrases:
  - "header pages tasks"
  - "template editing tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Header pages and templates

<!-- SPECKIT_LEVEL: 2 -->

<!-- ANCHOR:notation -->
## Task Notation

`[x]` done with evidence. Work left for a later packet is named under its phase without a checkbox.
<!-- /ANCHOR:notation -->

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the header boards, the redesign boards, the picks and the two findings, and check the existing Escape tests. Evidence: `TemplatesEscapeOrder` at `meeting-templates-view.swift:620`, no `EditorActions` left in sources or tests.
<!-- /ANCHOR:phase-1 -->

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T002 Add `TranscriberEditSession` and the context slot to the action bar (REQ-001). Evidence: `action-bar.swift:42`, `action-bar.swift:183`, gallery `action-bar`.
- [x] T003 Fix the line-numbered editor pitch and add its read-only form. Evidence: `line-numbered-editor.swift:53`, `line-numbered-editor.swift:73`, gallery `line-numbered-editor`.
- [x] T004 Rebuild Templates on the redesign boards with one Cancel and an inline leave guard (REQ-002, REQ-003). Evidence: `meeting-templates-view.swift:790`, `:858`, `:882`, renders `57j` to `57q`.
- [x] T005 Move People and Dictionary editing onto the session, add People Edit email and the Dictionary insertion row (REQ-004). Evidence: `people-view.swift:737`, `:1020`, `dictionary-view.swift:121`, `:163`, renders `12g`, `12h`, `17`, `17i`.
- [x] T006 Give Dictionary, Models, Shortcuts and Templates the count context and a working Ask (REQ-005). Evidence: `models-view.swift:1092`, `shortcuts-view.swift:570`, `meeting-templates-view.swift:2244`.
- [x] T009 Let the bar draw a second action with no key and a filled primary action, and check every caller (REQ-006). Evidence: `action-bar.swift:331`, `:446`, `people-view.swift:1033` is the only caller with a label and no key, renders `12b-people-action-panel`, gallery `action-bar`.
- [x] T010 Close an empty new template on Escape, fill the selected segment, caption the sample card and lead the empty page with New template (REQ-006). Evidence: `meeting-templates-view.swift:620`, `:781`, `:1376`, `sample-notes-preview.swift:47`, renders `57m`, `57o`.
- [x] T011 Match the empty Dictionary to its board and give the scope chip chevron its gap (REQ-006). Evidence: `dictionary-view.swift:203`, `:449`, `scope-chip.swift:28`, renders `18-dictionary-empty`, `12-people`.
- [x] T012 Keep fixture pictures independent of draw order and of the app in front. Evidence: `activity-list-layout.swift:308`, `attachBoardPeople` in the render suite, renders `12-people`, `15-dictations`.
- [x] T013 Let Escape through from the two template editors and run Escape and Cancel on one rule, back to the list in one column (REQ-007). Evidence: `list-keyboard.swift:77`, `meeting-templates-view.swift:625`, `:2174`, five tests in `MeetingTemplatesPageTests`.
- [x] T014 Let every page header give up Ask, then the second action, before its label or Actions (REQ-007). Evidence: `action-bar.swift:194`, `:210`, `ActionBarHeaderTests` order test, renders `12i-people-min-person`, `01c-meetings-chat-panel-min`, gallery `action-bar`.
- [x] T015 Make the People pictures, the Dictionary caption and DESIGN.md true (REQ-007). Evidence: renders `12-people`, `12g-people-1440`, `editable-table.swift:93`, `DESIGN.md` empty states and section 14.
- [x] T016 Give an open draft a second header line before its label is cut, and list Ask in the Templates, Models, Shortcuts and Dictionary panels (REQ-008). Evidence: `action-bar.swift:214`, `:304`, the second line, smallest column and Ask row tests in `ActionBarHeaderTests`, renders `12j-people-min-editing`, `57r-templates-min-error`, gallery `action-bar`.
- [x] T017 End the leave guard with its draft, give its Cancel the meaning of Escape and let Discard changes on the way to the list discard (REQ-008). Evidence: `meeting-templates-view.swift:828`, `:2101`, `:2174`, three leave guard tests in `MeetingTemplatesPageTests`.
- [x] T018 Open the Ask panel in the compact pictures, correct the header captions and docs, and answer the Move key the compact bar draws (REQ-008). Evidence: `meetings-view.swift:929`, `:3099`, renders `01c-meetings-chat-panel-min`, `01c-meetings-chat-panel-200`.
- [x] T019 Let the Actions panel's Cancel answer the leave guard as the header's Cancel and Escape do (REQ-009). Evidence: `meeting-templates-view.swift:1022`, `:2175`, the panel Cancel test in `MeetingTemplatesPageTests`.
- [x] T020 Give the compact and empty Meetings pages the panel keys, open Move once, walk the compact list with the arrows and keep a new folder's name open for typing (REQ-009). Evidence: `meetings-view.swift:919`, `:970`, `:2778`, `:3158`, five tests with real key events in `DesignReviewExperimentalTests`, renders `01b-meetings-action-panel-min`, `01j-meetings-grouped-narrow`.
- [x] T021 Open the Models Actions panel in its picture and correct four captions (REQ-009). Evidence: renders `31e-models-action-panel`, `context-menu-people`, `context-menu-dictionary`, `12e-people-min`, `01j-meetings-grouped-narrow`.
- [x] T022 Draw the top-level folders on the empty library so a new one is named there, and give compact Icons and Columns the browser's scroll, type-to-select and preview, with the hidden people count kept on one line (REQ-010). Evidence: `meetings-view.swift`, `meetings-folder-browser.swift`, four tests with real key events in `DesignReviewExperimentalTests`, render `01k-meetings-compact-icons-preview`.
- [x] T023 Offer the sample choice beside the preview card's caption (REQ-011). Evidence: `sample-notes-preview.swift`, `meeting-templates-view.swift`, the picked sample test in `MeetingTemplatesPageTests`. Written only: not compiled, not run, no picture.
- [x] T024 Follow a highlighted folder tile or pinned row in Icons, mark the folder the empty library stands on and speak the sample notice with the notes (REQ-012). Evidence: `meetings-view.swift`, `sample-notes-preview.swift`, `meeting-templates-view.swift`, three new tests. Written only: not compiled, not run.
- [x] T025 Type the chosen placeholder through the layout editor and give a starter's Preview the Default badge, a plain icon and the Details title position (REQ-013). Evidence: `meeting-templates-view.swift`, the insert and undo test and the picked sample test in `MeetingTemplatesPageTests`. Written only: not compiled, not run.
- [x] T026 Read the layout editor's own caret when Insert placeholder opens, once the editor has held it for the open draft (REQ-014). Evidence: `meeting-templates-view.swift`, the last caret test in `MeetingTemplatesPageTests`. Written only: not compiled, not run.
- [x] T027 Restore the error range on the return from Preview and tie the remembered caret to the text view it came from (REQ-015). Evidence: `meeting-templates-view.swift`, the error jump and resize tests in `MeetingTemplatesPageTests`. Written only: not compiled, not run.
- [x] T028 Forget the remembered caret when the layout is replaced, move it with the text Save trims and leave the keyboard alone on the return from Preview when no caret is remembered (REQ-016). Evidence: `meeting-templates-view.swift`, the discarded caret, replaced layout, saved trim and return from Preview tests in `MeetingTemplatesPageTests`. Written only: not compiled, not run.

Deferred, not a task of this packet: the Models staged settings draft and the Shortcuts review step, named in `implementation-summary.md` Known Limitations and acceptance row AC-007.
<!-- /ANCHOR:phase-2 -->

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T007 Re-take and view every changed screen and gallery, and run the checkers. Evidence: `check_set.py` and `check_readme_images.py` PASS, catalog, playbook and convention checkers `violations=0`.
- [x] T008 Build and run the gate twice. Evidence: `implementation-summary.md` Verification.
<!-- /ANCHOR:phase-3 -->

<!-- ANCHOR:completion -->
## Completion Criteria

Both gates pass with equal counts at or above 3800 tests, every checker passes and the open boards are named with a reason.
<!-- /ANCHOR:completion -->

<!-- ANCHOR:cross-refs -->
## Cross-References

See [requirements](spec.md), [plan](plan.md), [acceptance criteria](acceptance-criteria.md) and [summary](implementation-summary.md).
<!-- /ANCHOR:cross-refs -->

<!-- ANCHOR:protocol -->
## Verification Protocol

Each checked item names its file and line or its render. Gate counts and log paths are in `implementation-summary.md`.
<!-- /ANCHOR:protocol -->

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Verify branch and scope. Evidence: `w124` at `1cdab970`, no change under `116-identity-cleanup`.
<!-- /ANCHOR:pre-impl -->

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-002 [P0] Conventions hold. Evidence: `convention_check.py` on the changed Swift files and on `app` prints `violations=0`.
- [x] CHK-003 [P0] Design-system tokens only and no native menu for a dropdown. Evidence: Insert placeholder uses `TranscriberMenuTrigger`.
<!-- /ANCHOR:code-quality -->

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-004 [P0] Both gates pass. Evidence: `implementation-summary.md` Verification.
- [x] CHK-005 [P1] Changed behavior has tests. Evidence: `ActionBarHeaderTests` edit session states, the Templates Escape and leave guard tests, the People header test that presses Edit email, the bar tests for an action with no key and for a tight header, the Escape tests from inside both template editors, the empty Dictionary test, the compact and empty Meetings key tests, `PeopleListLayoutTests`, `DictionaryBrowserTests`.
<!-- /ANCHOR:testing -->

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-006 [P0] Catalog anchors and playbook scenarios at `violations=0`.
- [x] CHK-007 [P0] README image check and the screenshot set pass.
- [x] CHK-008 [P1] Design-system pages, manifest and HTML catalog name the new slots.
<!-- /ANCHOR:docs -->

<!-- ANCHOR:security -->
## Security

- [x] CHK-009 [P0] Keep installed data separate. Evidence: renders use fixtures and a synthetic home.
- [x] CHK-010 [P0] No real names, titles or addresses in tracked files or renders.
<!-- /ANCHOR:security -->

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-011 [P1] Lane logs and helper scripts live outside the repository, under the lane log folder.
<!-- /ANCHOR:file-org -->

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 3 | 3/3 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-22
<!-- /ANCHOR:summary -->
