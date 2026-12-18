---
title: "Feature Specification: Phase 89: people-inline-fields"
description: "The People page rebuilt as a Finder-style editable table, Option A of the approved decision: every field of a person on the row, header sorting with a sort chip, the name edited in place, Space to play the voice, meetings folded out under the row and unnamed voices pinned on top, on the shared inline-table component the Dictionary added, extended in the design system where People needs more."
trigger_phrases:
  - "people inline fields"
  - "people editable table"
  - "people finder list"
  - "people header sorting"
  - "phase 89"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 89: people-inline-fields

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
| **Branch** | `q089`, started from the 088 head `f207cbc5` |
| **Parent** | `specs/system/010-app-fork-improvements` |
| **Design** | `decision.md`, `research/research.md`, `mockups/option-a-finder-list.html` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

After the Dictionary request the operator said "same for people actually": every field visible by default, Finder-like sorting and view types. The operator approved Option A of `decision.md`: "is approved do make sure we properly update and use design system".

### Problem Statement

The shipped People page was a keyboard list of a name and two gray counts. Samples, source, meetings and every edit lived in a right pane or the Command-K panel, reached only after selecting the row. There was no sort, people came back by name, and stored email addresses were never shown. Renaming went through an alert. The research in `research/research.md` section 1 measures this against the People sources and the reference screenshots.

### Purpose

Show every field of every person on the row, sort by any field the Finder way, edit the name where it sits, play the voice and open the meetings without a pane, and do it on the shared inline-table component so the design system holds one table that the Dictionary, People and Templates pages share.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ git grep -n 'struct PersonVoiceDetailView\|struct PeopleSectionHero' f207cbc5 -- app/muesli-native/sources
f207cbc5:app/muesli-native/sources/muesli-native-app/people-view.swift:912:struct PeopleSectionHero: View {
f207cbc5:app/muesli-native/sources/muesli-native-app/person-voice-detail-view.swift:13:struct PersonVoiceDetailView: View {
```

At the base the page draws a hero block over each section and a detail pane for the selected person. REQ-001 and REQ-002 are met when the same search at the code commit finds neither, because the fields sit on the row and the pane is gone.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- The People page as a table: Name, Email, Source, Meetings, Last met and Voice under a 28 point header that sorts on click and reverses on a second click.
- The name as an inline field: Return or Command R gives it the caret, Return or leaving saves through the existing rename, Escape reverts and then leaves, Tab walks the names. A name Contacts owns shows a lock and the existing Contacts note.
- Space plays or stops the selected row's voice while the search is empty, and a play button on every row.
- Right and Left Arrow fold a person's meetings out under the row and back in, with a disclosure triangle.
- The unnamed voices pinned above the people in an amber "Needs a name" group that ignores the sort.
- A sort chip beside the scope chip, and the sort kept per page.
- Email and source shown read-only from one new read-only store query.
- The shared component extended where People needs more: pinned group line, disclosure, child row, sort memory, opt-in side arrows, documented in the design system.
- Swift Testing suites for sorting, name commit and revert and the keyboard, registered in the gate filters.
- Catalog, playbook, changelog and README alignment, and the People reference renders.

### Out of Scope

- Cards or Columns view types. The decision ships List only, and no disabled view switch is drawn. Default, pending operator.
- Listing people without a confirmed voice. The page lists the same people as today. Default from the brief.
- Editing emails, which needs a new store write and a rule for merge evidence. Emails stay read-only. Default from the brief.
- Naming an unnamed voice in place. The naming API needs a person id and the audio route that the meeting view resolves, so Return still opens the meeting. Default from the brief.
- Pushing, installing or driving the app.

### Files Changed

| File | Change |
|------|--------|
| `app/muesli-native/sources/muesli-core/speaker-identity-store.swift` | `MeetingPersonSource`, `MeetingPersonFacts` and the read-only `meetingPersonFacts()` |
| `app/muesli-native/sources/muesli-native-app/people-table-layout.swift` | New: sort keys, `PeopleSort` with memory, `PeopleTable` columns, sort, cell words, fold and key rules |
| `app/muesli-native/sources/muesli-native-app/people-table.swift` | New: the person row, the voice cell and the unnamed voice row |
| `app/muesli-native/sources/muesli-native-app/people-view.swift` | The table, inline name editing, playback, folding, keys and bar. The hero and the rename alert are gone |
| `app/muesli-native/sources/muesli-native-app/people-view-model.swift` | Email and source per person, unnamed voice sample ranges, folded meetings and the sample a row plays |
| `app/muesli-native/sources/muesli-native-app/people-list-layout.swift` | Search by email, the Return words, the render environment for a mid-edit name and a fold. Hero and accessory words removed |
| `app/muesli-native/sources/muesli-native-app/person-voice-detail-view.swift` | The pane retired. The sample bars, the pane pieces the Models pane borrows and Forget all voices stay |
| `app/muesli-native/sources/muesli-native-app/muesli-inline-table.swift`, `muesli-inline-table-layout.swift` | Shared group line, disclosure, child row and sort memory |
| `app/muesli-native/sources/muesli-native-app/muesli-list-keyboard.swift`, `muesli-list-components.swift` | Opt-in side arrows and a Space key cap |
| `app/muesli-native/sources/muesli-native-app/shortcuts-table-layout.swift` | The new People keys in the shortcut reference |
| `app/muesli-native/tests/muesli-tests/people-table-tests.swift` | New `PeopleTableTests` and `PeopleFactsReadTests` |
| `app/muesli-native/tests/muesli-tests/` other files | Updated People, routing, shared table and render tests |
| `scripts/fork.sh` | `PeopleTableTests` and `PeopleFactsReadTests` in `TEST_FILTERS` |
| `app/design-system/README.md`, `muesli-design-system.html`, `styles/mapping.md` | The People parts of the Editable Table |
| `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `README.md`, `app/fork/README.md` | Docs aligned with the table |
| `app/assets/screenshots/` | People renders, three new screens and two galleries |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement |
|----|-------------|
| REQ-001 | Every field of a person shows on the row: initials, name, first email or "No email", source, meeting count, last met and the voice with its sample count |
| REQ-002 | The right pane is gone. Samples play from the row and the panel, meetings fold out under the row, and every other action stays in Command K |
| REQ-003 | The name edits in place: Return or Command R gives the caret, Return or leaving saves through `renamePerson`, Escape reverts then leaves, an empty name is refused and a Contacts name shows its lock and note instead |
| REQ-004 | A header click sorts by its column and a second click reverses. Text starts A to Z, counts and dates from the top. An empty email goes last both ways, and ties fall back to the name |
| REQ-005 | The unnamed voices stay pinned above the people in an amber group whatever the sort |
| REQ-006 | Space plays or stops the selected row's voice while the search is empty, and Right and Left fold a person's meetings out and in |
| REQ-007 | The sort chip names the sort and offers every column and both directions, and the sort is kept per page |
| REQ-008 | Source, Email, Last met and Meetings give way in turn in a narrow window at the same unzoomed width at every zoom, and Name and Voice always show |
| REQ-009 | The table uses the shared component, extended only where People needs more, with tokens only, no new color and every size through `rem`, and the design system documents the additions |
| REQ-010 | Emails are read-only and no schema changes. The people listed are the same as today |
| REQ-011 | New suites run in the gate, the build prints its `ok` line and both gate runs pass with zero failures at or above 2928 tests |
| REQ-012 | Catalog, playbook, changelog and README describe the table, the checkers keep their baselines, and the People renders are re-taken with `check_set.py` passing |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: Every field of every person reads on the row without a click, in render `12-people`.
- **SC-002**: A name edit saves on Return or on leaving and reverts on Escape, and the keys follow Finder, proven by `PeopleTableTests`.
- **SC-003**: The build prints its `ok` line and two gate runs pass at or above 2928 tests.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Space and the side arrows in the search field | A query could lose its space or caret keys | The table takes them only while the search is empty and no name is edited |
| Risk | Focus moves commit a name | A click elsewhere saves typed text | Commit only changed text, Escape reverts first, the store refuses empty and taken names |
| Risk | Return under an input method | The key monitor may take Return mid-composition | Left for the operator's manual check, as in 088 |
| Risk | The People marker string | The build checks a rename string the alert carried | The name cell carries it as its help and VoiceOver hint |
| Dependency | The 088 component | People builds on it | Branch starts from the 088 head after its gates passed |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The layout follows `mockups/option-a-finder-list.html`. Values come from the design system only:

| Part | Values |
|------|--------|
| Header and rows | The shared Editable Table: 28 point header, 36 point rows, 8 point inset and gaps, `MuesliSelectionPlate` |
| Name cell | 16 point disclosure slot, 22 point `PeopleMonogram`, the shared text cell in 13 medium, or plain text with a 9 point `lock.fill` in `textTertiary` for a Contacts name |
| Email | Plain `textSecondary`, "No email" in `textTertiary`, never a field |
| Source | Neutral `MuesliBadge` with the secondary ink |
| Voice | 20 point round play button on `surfacePrimary` with a `listBorder` edge, `PeopleSampleBars` 32 by 12, the count in the metadata ink |
| Pinned group | `MuesliTableGroupHeader` in `warningText` with a 6 point dot, other groups in `textTertiary` |
| Folded meeting | `MuesliTableChildRow`, indented past the triangle and the initials |
| Columns | Name 1.4 over 170, Email 1.3 over 120 dropping second, Source 0.2 over 76 dropping first, Meetings 0.1 over 72 dropping fourth, Last met 0.2 over 88 dropping third, Voice 0.5 over 104 |

Keyboard: Return edits the name, as Finder renames on Return. Space plays, as Quick Look previews. The arrows fold as Finder's list view opens a folder. The shared key monitor hands Space and the side arrows to the table only while the search field is empty, so a query keeps its caret keys.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

| ID | Question | Default taken |
|----|----------|---------------|
| Q1 | Return edits the name and Space plays the voice? | Yes, from the brief. Default, pending operator |
| Q2 | Who is listed? | The same people as today, those with a confirmed voice. Default, pending operator |
| Q3 | Emails editable? | Read-only, so no database change. Default, pending operator |
| Q4 | Name unnamed voices in place? | Left out: the naming API needs a resolved person and audio route that only the meeting view has. Return opens the meeting as today. Default, pending operator |
| Q5 | The view-type switch? | Not drawn. A switch with one enabled view is noise until Cards or Columns exist. Default, pending operator |
| Q6 | The named group's title? | "Voices" as today, not "People" as in the mockup, so the many playbook steps that say "under Voices" stay true. Default, pending operator |
<!-- /ANCHOR:questions -->
