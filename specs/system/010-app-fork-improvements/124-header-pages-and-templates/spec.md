---
title: "Feature Specification: Header pages and templates"
description: "One header edit session for the dashboard editors: Templates rebuilt on the approved clean boards with one Cancel and a Command-S Save, People and Dictionary editing through the same header, and the Dictionary, Models and Shortcuts headers reading the page title with its count and Ask."
trigger_phrases:
  - "header pages"
  - "template editing"
  - "header edit session"
  - "templates clean boards"
  - "people edit email header"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Header pages and templates

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator picks from the header and Templates redesign boards |
| **Status** | Done: built, gated twice and re-rendered from fixtures on branch `w124`, the boards named open in `implementation-summary.md` left for a later lane, manual checks in the running app deferred to the operator, the later preview sample choice written but not compiled, run or pictured |
| **Created** | 2026-12-21 |
| **Branch** | `w124`, a lane clone at `1cdab970` |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator picked the header edit boards for Dictionary, Models, People, Shortcuts and Templates to build, asked for the People tree guide to run as one continuous line, replaced the Templates clean board with a redesigned set of eight boards, and logged two findings: Templates in edit mode showed Cancel twice, and Escape must discard Templates edits as Shortcuts does, with the dead editor actions code and its test removed.

### Problem Statement

Each editing page named its draft in its own way. Templates drew Save above the title and Cancel in the bar, so edit mode showed two cancel paths. People and Dictionary read "Editing email of" or "Editing word · column" with Save on Return and an Escape hint, and Dictionary kept an idle row of empty input wells above its words. The Templates editor was a stack of cards with a status line, chip groups and a fixture switch, its line numbers drifted below their lines on a long layout, and leaving a dirty draft raised a system alert.

### Purpose

Every editing page uses one header edit session: the page title, what is being edited, the draft status, an error jump, one Cancel with Escape and one Save with Command-S that fills only when the draft can be saved. Templates follows the approved clean boards, and the list headers read the page title with its count.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At the base 1cdab970
$ git show 1cdab970:app/native/sources/native-app/people-list-layout.swift | grep -n '"Editing'
154:        return "Editing name of \(name)"
160:        return "Editing email of \(name)"

$ git show 1cdab970:app/native/sources/native-app/dictionary-view.swift | grep -n "showsNewRow: Bool"
125:    private var showsNewRow: Bool { !appState.config.customWords.isEmpty || isAdding }
```

The People bar named the field with Save on Return and an Escape hint, and the Dictionary insertion row showed whenever any word existed, so the idle list always carried two empty input wells.

<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- `TranscriberEditSession` and the `context`, `editSession`, `onSave`, `onCancel` and `onShowError` slots of the shared action bar, with docs, manifest and gallery.
- The line-numbered editor's gutter pitch, hairline rule and read-only form.
- The Templates page on the eight redesign boards plus the Leave, Starter, Empty and Repair header boards.
- The People and Dictionary edit sessions, People Edit email, the Dictionary insertion row, and the count context and Ask on Dictionary, Models, Shortcuts and Templates.
- Catalog, playbook, design-system docs and the re-taken renders.
- The fixture harness pins that kept pictures from depending on draw order or on the app in front of the drawing Mac.

### Out of Scope

- Identifier, bundle id, folder and app name changes, and packet `116-identity-cleanup`.
- Installing, relaunching or driving the installed app.
- The Models staged settings draft and the Shortcuts review step, which change persistence semantics and are named open in `implementation-summary.md`.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

- REQ-001 [P0] The action bar carries an edit session with title, context, status, error jump, one Cancel with Escape and one Save with Command-S, Save filled only while savable.
- REQ-002 [P0] Templates edit mode shows Cancel once, Escape discards a dirty draft like Cancel, and no dead editor actions code or test remains.
- REQ-003 [P0] Templates follows the redesign boards: list header with Import and New, read-only starters, first-template empty state, plain title with inner focus ring, staged default switch, one Insert placeholder menu at the remembered caret, preview reusing the title row, and an inline leave guard.
- REQ-004 [P1] People and Dictionary edit through the same session, People offers Edit email beside Rename, Dictionary shows the insertion row only after Add word, and the People tree guide runs as one continuous line.
- REQ-005 [P1] Dictionary, Models, Shortcuts and Templates headers read the page title with its count as context and offer Ask with a working Command-J.
- REQ-006 [P0] The first review round is closed: Edit email draws in the People header without a key, Escape closes an empty new template, the preview card says Sample meeting, the selected Edit or Preview segment is filled, the empty Templates and Dictionary pages lead with one primary action as on their boards, and a scope chip keeps its chevron clear of the label.
- REQ-007 [P0] The second review round is closed: Escape runs Cancel while the caret is in Instructions or Output layout, closing a new template in one column returns to the list, a header bar keeps its label and Actions in the smallest detail column, and the People pictures and DESIGN.md say what the app does.
- REQ-008 [P0] The third review round is closed: an open draft's header never cuts the page, the item, its status or its error count, every page whose header can give up Ask lists it in its Actions panel, the leave guard ends with the draft and answers Cancel as it answers Escape, and the Ask panel pictures and header captions show what they say.
- REQ-009 [P0] The fourth review round is closed: Cancel in the Templates Actions panel keeps the draft while the leave guard shows, every Meetings layout hands its open Actions panel the keyboard, the compact list answers the arrows and acts on the row it highlights, and the panel and menu pictures show what their captions say.
- REQ-010 [P2] The fourth re-review is closed: a new folder on the empty library opens its name on that page, compact Icons scrolls to the highlight, compact Icons and Columns select by typed letters, and their preview shows the highlighted item.
- REQ-011 [P1] The template preview lets the reader choose the sample meeting, Planning session or Customer call, for a custom template and a starter. The operator asked for the removed choice back on 22 December, in a form that fits the new design.
- REQ-012 [P2] Icon view follows a highlighted folder tile or pinned row at every width, the empty library marks and names the folder it stands on, and the preview's no-model notice is spoken with the sample notes.
- REQ-013 [P2] A placeholder chosen from Insert placeholder is typed through the layout editor, so Command-Z takes it out, and a starter's Preview keeps its Default badge with the icon and name placed as in Details.
- REQ-014 [P2] A chosen placeholder lands at the caret the layout editor last held, also after more typing there and with the keyboard in another field.
- REQ-015 [P2] The error jump leaves the offending token selected from Edit and from Preview, and the remembered layout caret survives a rebuilt editor, as after a resize across the one-column width.
- REQ-016 [P2] The remembered layout caret never outlives its text: it is forgotten when Discard changes, Cancel, Remove line or Create layout from headings replaces the layout, and it moves with the text Save trims.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- Two gate runs pass with zero failures and equal counts at or above 3800 tests.
- The convention, catalog and playbook checkers print `violations=0`, the README image check and `check_set.py` pass.
- Every changed screen and gallery is re-taken and viewed.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Risk | Mitigation |
|------|------------|
| Focus loss writes a draft early | Return and Save share one commit path, Cancel restores in one step, and blur keeps the existing per-page behavior |
| Catalog anchors cite line numbers that the edits shift | Anchors re-pointed and the checker held at zero |
| The dashboard bar is shared by Meetings and Dictations | The new slots are optional and default to the old look. The tight header is the same for every page, checked by a full render compared with the committed set |
| Board mockups carry invented names | Renders use fixtures only |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS

Design-system tokens only, no native menus for dropdowns, synthetic fixtures for every render and saved data kept local.
<!-- /ANCHOR:nfr -->

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

An unchanged draft keeps Save disabled. A malformed email holds Save until the text changes. Escape on an empty insertion row or an empty new template closes it. A starter shows no edit session. A narrow Templates window keeps the back link beside the Edit and Preview switch.
<!-- /ANCHOR:edge-cases -->

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

Five pages share one action bar. Medium risk from keyboard routing and the shared dashboard bar.
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

None block closure. The boards left open and why are in `implementation-summary.md` under Known Limitations.
<!-- /ANCHOR:questions -->
