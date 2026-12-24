---
title: "Acceptance Criteria: Header pages and templates"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "header pages acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Header pages and templates

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/124-header-pages-and-templates` |
| **Scope** | Header edit session, Templates redesign, People and Dictionary headers, count context and Ask, docs, renders, build and two gates |
| **Evidence** | The tests named below, the lane logs named in `implementation-summary.md`, the re-taken renders |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given an open draft, When it is unchanged, changed, invalid or saving, Then the bar reads Editing, Unsaved, the error count or Saving, and Save fills only for a changed valid draft | `ActionBarHeaderTests` edit session states, gallery `action-bar` | Met | - |
| AC-002 | REQ-002 | Given Templates in edit mode, When it draws, Then one Cancel shows, and Escape discards a dirty draft like Cancel | `MeetingTemplatesPageTests` one Cancel and Escape tests, render `57k-templates-clean-edited` | Met | - |
| AC-003 | REQ-003 | Given the Templates redesign boards, When the page draws its main, edited, insert, empty, narrow, preview, title focus and leave states, Then each matches its board | renders `57j` to `57q`, `MeetingTemplatesGuidedStackTests` placeholder at the remembered caret | Met | - |
| AC-004 | REQ-004 | Given People or Dictionary, When a field is edited, Then the header names the item and field with one Cancel and Save on Command-S, and Dictionary shows no idle input row | `PeopleListLayoutTests`, `DictionaryBrowserTests`, renders `12g-people-1440`, `12h-people-email-unsaved`, `17-dictionary`, `17i-dictionary-add` | Met | - |
| AC-005 | REQ-005 | Given Dictionary, Models, Shortcuts or Templates, When the header draws, Then it reads the title with its count and Ask opens chat from the button and Command-J | renders `17-dictionary`, `22-shortcuts`, `31-models-dictation`, `57d-templates-empty` | Met | - |
| AC-006 | SC | Given the final tree, When the checkers, build and two gates run, Then all pass with equal counts at or above 3800 tests | `implementation-summary.md` Verification | Met | - |
| AC-009 | REQ-006 | Given the first review round, When a person is selected, an empty new template is open, a template is previewed, or Templates or Dictionary is empty, Then Edit email shows and opens the email, Escape closes the draft as Cancel does, the card says Sample meeting, and one primary action leads each empty page | `SpeakerViewRenderTests` Edit email test, `ActionBarHeaderTests` no key test, `MeetingTemplatesPageTests` Escape tests, `DesignReviewExperimentalTests` empty Dictionary test, renders `12b`, `57m`, `57o`, `18` | Met | - |
| AC-010 | REQ-007 | Given the second review round, When Escape is pressed with the caret in a template editor, a new template is closed in one column, or a person is selected at the minimum window, Then the draft cancels as Cancel does, the list returns, and the header keeps the whole totals, Rename and Actions | `MeetingTemplatesPageTests` editor Escape, narrow and leave guard tests, `ActionBarHeaderTests` order test, renders `12i-people-min-person`, `12-people`, `01c-meetings-chat-panel-min` | Met | - |
| AC-011 | REQ-008 | Given the third review round, When a name or a broken layout is edited at the minimum window, a header gives up Ask, or Cancel, Save or Discard changes is pressed under the leave guard, Then the whole label shows on a line of its own, Command-K lists Ask, and the guard closes with the draft kept, saved or put back | `ActionBarHeaderTests` second line, smallest column and Ask row tests, `MeetingTemplatesPageTests` leave guard tests, renders `12j-people-min-editing`, `57r-templates-min-error`, `01c-meetings-chat-panel-min`, `01c-meetings-chat-panel-200` | Met | - |
| AC-012 | REQ-009 | Given the fourth review round, When Cancel is chosen in the Templates Actions panel under the leave guard, or Shift-Command-M, a typed folder name and Return are pressed on the compact Meetings page, or Command-K on the empty library, Then the draft is kept, the meeting moves without opening, and the panel runs from the keyboard | `MeetingTemplatesPageTests` panel Cancel test, `DesignReviewExperimentalTests` compact and empty page key tests, renders `01b-meetings-action-panel-min`, `01j-meetings-grouped-narrow`, `31e-models-action-panel` | Met | - |
| AC-013 | REQ-010 | Given an empty library or a compact Meetings page in Icons or Columns, When a folder is made, the arrows pass the lower edge, letters are typed or a place is highlighted, Then the name opens on the page, the list follows, the folder is selected and the preview shows that place | `DesignReviewExperimentalTests` empty library and compact view tests, render `01k-meetings-compact-icons-preview` | Deferred to the operator | The list did not follow a folder tile or a pinned row in Icons. The fix is written under the code first rule, not compiled or run |
| AC-014 | REQ-011 | Given a custom template or a starter in Preview, When Customer call and then Planning session are chosen beside Sample meeting, Then the card and the text sent to the model draw that sample and the draft stays unchanged | `MeetingTemplatesPageTests` picked sample test, renders `57c`, `57i`, `57o`, gallery `sample-notes-preview` | Deferred to the operator | Code first on 22 December: not compiled, not run, no picture. The merged tree build has to run the test and draw the four pictures |
| AC-015 | REQ-012 | Given Icons with more folders than fit, an empty library with a folder, or a template preview, When the arrows reach a folder below the edge and return, a folder row is pressed, or VoiceOver reads the sample notes, Then the list follows both ways, that row and the path name the folder, and the notice is the notes' hint | `DesignReviewExperimentalTests` folder tile and empty library folder tests, `MeetingTemplatesPageTests` sample notice test | Deferred to the operator | Code first on 22 December: not compiled and not run. The merged tree build has to run the three tests |
| AC-016 | REQ-013 | Given a layout with the caret in it or not, When a placeholder is chosen from Insert placeholder and Command-Z is pressed, and Given the default starter, When its Preview opens, Then the old layout is back and the Default badge shows | `MeetingTemplatesPageTests` insert and undo test and picked sample test | Deferred to the operator | Code first on 22 December: not compiled and not run. The merged tree build has to run both tests |
| AC-017 | REQ-014 | Given a layout that was typed in, with or without an earlier insert, When Instructions takes the keyboard and a placeholder is chosen, Then the token lands at the layout's last caret and no other token is broken | `MeetingTemplatesPageTests` last caret test | Deferred to the operator | Code first on 22 December: not compiled and not run. The merged tree build has to run the test |
| AC-018 | REQ-015 | Given a layout with an unknown placeholder and the caret elsewhere in it, When the error jump is pressed in Edit or Preview, Then the token is selected, and Given a caret in the layout, When the page is resized to one column and a placeholder is chosen, Then the token lands at that caret | `MeetingTemplatesPageTests` error jump and resize tests | Deferred to the operator | Code first on 22 December: not compiled and not run. The merged tree build has to run both tests |
| AC-019 | REQ-016 | Given a caret in an unsaved layout, When the draft is discarded from the list or from Preview, or Remove line or Create layout from headings writes the layout after a resize, and a placeholder is chosen, Then the token stands on its own line at the end and every other token is whole, and Given a save that trims the layout, Then the token lands at the moved caret | `MeetingTemplatesPageTests` discarded caret, replaced layout, saved trim and return from Preview tests | Deferred to the operator | Code first on 22 December: not compiled and not run. The merged tree build has to run the five tests |
| AC-007 | REQ-004, REQ-005 | Given the Models and Shortcuts header boards, When a model setting or a recorded shortcut is reviewed, Then it waits for Save | - | Deferred to the operator | Staging these changes alters how settings persist, so it needs its own packet and the operator's pick of the semantics |
| AC-008 | REQ-002, REQ-004 | Given the installed app, When the operator walks the Templates, People and Dictionary playbook scenarios | `summaries-and-templates/templates-manager.md`, `meetings-library/people-page.md`, `dictionary/dictionary-screen.md` | Deferred to the operator | The lane never drives or installs the app |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Rows AC-001 to AC-006, AC-009, AC-010, AC-011 and AC-012 are met with the evidence named. AC-007 waits for its own packet, AC-008 is the operator's after an install, and AC-013, AC-014, AC-015, AC-016, AC-017, AC-018 and AC-019 wait for the build of the merged tree under the operator's code first rule.
<!-- /ANCHOR:closure -->
