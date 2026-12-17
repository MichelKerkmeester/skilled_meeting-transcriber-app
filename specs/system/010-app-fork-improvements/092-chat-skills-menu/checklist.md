---
title: "Checklist: chat-skills-menu"
description: "The working checklist for the Chat skills menu: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "chat skills menu checklist"
  - "manage skills checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: chat-skills-menu

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code and the screenshots landed locally on branch `q092` with the Spec trailer. Nothing is pushed or installed. The manual and VoiceOver lines are the operator's.

## Chat

- [x] CHK-001 The sparkle opens a searchable popover on the Menu panel, not a native menu, in its slot beside the settings button. Met: `customMenuOnly`, done-check leg 3, render `19i`.
- [x] CHK-002 Skills group as From your history, Meeting templates and Yours with a line per row, and no template shows a category word. Met: `groupsBySource`, render `19i`.
- [x] CHK-003 The preview footer and the one-time tip show. Met: `rowsAndPreview`, `panelHeights`, render `19i`.
- [x] CHK-004 "/" uses the same groups and matches on the line, and the plus page uses the same groups. Met: `slashMatchesDescription`, render `19j`, done-check leg 3.
- [x] CHK-005 Manage skills shows, hides, reorders, previews, duplicates, edits and deletes, built-ins read-only. Met: `managerKeys`, `moveWithinGroup`, `dropReorders`, render `19k`.
- [x] CHK-006 Hiding is menu only: a search finds a hidden skill marked Hidden and Chat's own skill list is unchanged. Met: `hiddenOnlyLeavesTheMenu`, `panelFilter`, done-check leg 1.
- [x] CHK-007 The hidden list and order are stored and an older config loads. Met: `configCoding`.
- [x] CHK-008 A custom template keeps a description and origin, and import keeps the description. Met: `templateDescriptionCoding`, `importKeepsDescription`.
- [x] CHK-009 Drag to reorder has a keyboard twin and VoiceOver actions. Met: `managerKeys`, done-check leg 3.
- [x] CHK-010 No new native dropdown. Met: `customMenuOnly` and done-check leg 3.

## Build and docs

- [x] CHK-011 Shared parts documented in the design-system README, HTML and mapping with tokens only and the reference named. Met: done-check leg 5.
- [x] CHK-012 Build prints its `ok` line and both gate runs pass at or above 2928 tests. Met: done-check legs 8 and 9.
- [x] CHK-013 Catalog, playbook, changelog, architecture and features list aligned, checkers at baseline. Met: done-check legs 6 and 7.
- [x] CHK-014 Renders re-taken and `check_set.py` passes. Met: done-check leg 10.
- [ ] CHK-015 Manual and VoiceOver rows, deferred to the operator in `scratch/manual.md`.

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-101 [P0] Requirements documented in `spec.md`
- [x] CHK-102 [P0] Approach defined in `plan.md`, Option A approved in `decision.md`
- [x] CHK-103 [P1] 091 gate results read and the checker baseline captured at `11c23777`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Convention checker reports 0 violations
- [x] CHK-111 [P1] Theme roles and `rem` only in the new files, no raw color
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `ChatSkillsCatalogTests`, `ChatSkillsSlashTests` and `ChatSkillsPanelTests` in `TEST_FILTERS`
- [x] CHK-121 [P0] Both gate runs pass at or above 2928 tests
- [ ] CHK-122 [P1] Manual and VoiceOver checks, deferred to the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secrets, no real names, meeting titles or email addresses in tracked files. The render fixture uses invented templates in a temporary config
- [x] CHK-131 [P0] Third-party reference images removed from `research/references/`, links kept in `research.md`
- [x] CHK-132 [P0] No new outside service. Picking a skill sends nothing
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P1] Catalog, playbook, changelog, architecture and design system updated
- [x] CHK-141 [P1] Catalog anchors moved and the anchor checker at baseline
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Logs kept in `scratch/`, which git ignores
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 7 | 6/7 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
