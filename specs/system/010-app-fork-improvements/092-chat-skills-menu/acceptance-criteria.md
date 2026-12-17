---
title: "Acceptance Criteria: the Chat skills menu"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "chat skills menu acceptance criteria"
  - "manage skills acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: the Chat skills menu

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A deferred or waived row names its reason.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `092-chat-skills-menu`
**Level:** 2
**Status:** Built locally on branch `q092`, not pushed or installed, manual and VoiceOver checks deferred to the operator
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the Chat header, When the sparkle is clicked, Then the Menu panel opens with "Search skills…" in the same slot | `customMenuOnly`, done-check leg 3, render `19i` | Met | - |
| AC-002 | REQ-002 | Given the catalog, When the menu lists it, Then three source groups show and every row has a real line | `groupsBySource`, render `19i` | Met | - |
| AC-003 | REQ-003 | Given a first open, When a row is highlighted, Then the tip and the preview footer show | `rowsAndPreview`, `panelHeights`, render `19i` | Met | - |
| AC-004 | REQ-004 | Given "/" in the composer, When letters follow, Then the same groups filter on title, line and tag, and the plus page shares the groups | `slashMatchesDescription`, render `19j`, done-check leg 3 | Met | - |
| AC-005 | REQ-005 | Given Manage skills, When it opens, Then every skill can be shown, hidden, reordered, previewed and duplicated, and yours edited and deleted | `managerKeys`, `moveWithinGroup`, `dropReorders`, render `19k` | Met | - |
| AC-006 | REQ-006 | Given a hidden skill, When the menu is empty or searched, Then it shows only for a search, marked Hidden, and Chat's skill list keeps it | `hiddenOnlyLeavesTheMenu`, `panelFilter`, done-check leg 1 | Met | - |
| AC-007 | REQ-007 | Given the config, When saved and loaded, Then the hidden list and order round-trip and an old config loads | `configCoding` | Met | - |
| AC-008 | REQ-008 | Given a custom template or an imported `SKILL.md`, When saved, Then its description and origin are kept | `templateDescriptionCoding`, `importKeepsDescription` | Met | - |
| AC-009 | REQ-009 | Given the sheet, When the keyboard or VoiceOver is used, Then a skill can be moved, shown and hidden | `managerKeys`, done-check leg 3 | Met | - |
| AC-010 | REQ-010 | Given the new surfaces, When read, Then none uses a native dropdown | `customMenuOnly`, done-check leg 3 | Met | - |
| AC-011 | REQ-011 | Given the design system, When read, Then the new parts are documented with tokens only and the reference named | done-check leg 5 | Met | - |
| AC-012 | REQ-012 | Given the final app tree, When built and gated twice, Then the build prints `ok` and both runs pass at or above 2928 tests | done-check legs 8 and 9 | Met | - |
| AC-013 | REQ-013 | Given the docs and renders, When the checkers run, Then they keep their baselines and `check_set.py` passes | done-check legs 6, 7 and 10 | Met | - |
| AC-014 | REQ-001, REQ-004, REQ-005, REQ-009 | Given the installed app, When the operator checks the menu, the slash list, the sheet, the import and VoiceOver | `scratch/manual.md` five rows | Deferred to the operator | Needs the installed app, which waits until nothing is recording |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes for the agent rows. AC-001 to AC-013 are Met. AC-014 is deferred to the operator, who runs the five rows in the installed app.
<!-- /ANCHOR:closure -->
