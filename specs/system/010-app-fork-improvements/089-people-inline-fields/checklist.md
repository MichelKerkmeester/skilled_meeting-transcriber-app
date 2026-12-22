---
title: "Checklist: people-inline-fields"
description: "The working checklist for the People editable table: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "people inline fields checklist"
  - "people table checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: people-inline-fields

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code and the screenshots landed locally on branch `q089` with the Spec trailer. Nothing is pushed or installed. The manual and VoiceOver lines are the operator's.

## Table

- [x] CHK-001 Every field of a person shows on the row. Met: `PeopleTableRow` draws the triangle, initials, name, email or "No email", source badge, meetings, last met and the voice cell. Proven by render `12-people` and `PeopleTableTests.words`.
- [x] CHK-002 The pane and the hero are gone. Met: neither `PersonVoiceDetailView` nor `PeopleSectionHero` exists at the code commit, checked by done-check leg 2.
- [x] CHK-003 The name saves on Return or on leaving and reverts on Escape, and a Contacts name keeps its lock and note. Met: `PeopleView.commit`, `commitCell`, `escapeCell` and `PeopleTableRow.lockedName`, proven by `PeopleTableTests.commitAndRevert` and render `12c-people-editing`.
- [x] CHK-004 Headers sort and reverse, empty email last, ties by name. Met: `PeopleTable.sorted`, proven by `PeopleTableTests.everyColumnSorts`, `emailsAndTies` and `headerClicks`.
- [x] CHK-005 Unnamed voices stay pinned above the sort. Met: `PeopleTable.sections`, proven by `PeopleTableTests.unnamedStayPinned`.
- [x] CHK-006 Space plays, the arrows fold, Return edits or opens a voice's meeting. Met: `PeopleTable.outcome`, proven by `PeopleTableTests.keys` and `bareKeys`, and `TranscriberKeyRoutingTests.sideArrowsAreOptIn`.
- [x] CHK-007 The sort chip offers every column and the sort is kept. Met: `TranscriberTableSortChip` on the page and `PeopleSort.load` and `save`, proven by `PeopleTableTests.sortMemory`.
- [x] CHK-008 Columns give way in turn and Name and Voice stay. Met: `PeopleTable.columns`, proven by `PeopleTableTests.narrowWindowKeepsNameAndVoice` and renders `12d-people-200` and `12e-people-min`.
- [x] CHK-009 Emails read-only and no schema change. Met: `meetingPersonFacts()` is one SELECT, proven by `PeopleFactsReadTests.factsPerPerson`, and `database-schema.md` is untouched.

## Design system

- [x] CHK-010 The People parts use theme roles and `rem` only. Met: no raw color in the new or changed table files and the role map unchanged, checked by done-check leg 4.
- [x] CHK-011 The design system documents the additions. Met: `README.md` Editable tables bullets, the People block in `design-system.html` and the `mapping.md` pinned group row.

## Docs and renders

- [x] CHK-012 Catalog, playbook, changelog and README describe the table. Met: done-check leg 5.
- [x] CHK-013 Checkers keep their baselines. Met: catalog one known finding, playbook 276 and 0, convention 0, README images PASS.
- [x] CHK-014 Renders re-taken and `check_set.py` passes. Met: full set at the code commit, `RESULT: PASS`.

## Build and gate

- [x] CHK-015 `bash scripts/fork.sh build` prints its `ok` line, in `scratch/build.log`. Met: exit 0 at `44aebbc9`.
- [x] CHK-016 Two gate runs pass with zero failures at or above 2928 tests, in `scratch/gate1.log` and `scratch/gate2.log`. Met: 2957 tests in 253 suites both times.

## Operator

- [ ] CHK-017 Manual checks in the installed app: focus and hit testing, input methods and dictation in the name, the keyboard including Space and the arrows, playback, zoom and narrow window. Listed in `scratch/manual.md`.
- [ ] CHK-018 VoiceOver on the rows, the headers, the pinned group and the voice cell. Listed in `scratch/manual.md`.
