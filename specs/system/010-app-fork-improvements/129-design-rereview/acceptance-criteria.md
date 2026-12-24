---
title: "Acceptance Criteria: Design re-review and approved changes"
description: "The criteria that decide whether the design re-review may close, one per slice and seven for the whole."
trigger_phrases:
  - "design rereview acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Design re-review and approved changes

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded` row names an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `system/010-app-fork-improvements/129-design-rereview`
**Level:** 2
**Status:** Open, nothing built
**Date:** 2026-12-22
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver | Verified-At |
|-------|-----|---------------------|--------------|--------|--------|-------------|
| AC-001 | REQ-001 | Given the tokens and the shared atoms, When a control is hovered, pressed, focused or disabled at any zoom, Then it answers as its gallery shows, one ring reads 3:1 or better against its surroundings, every length is scaled once and the ratchet fails on a planted violation | Focused tests that fail without the change, the renders each A0 item names, compared with the picture before, and the slice handoff | Unmet | - | - |
| AC-002 | REQ-002 | Given the shared controls and notices, When a segment is unset, a history chevron is disabled, a text button, a notice panel or a narrow action item is drawn, Then each has the one face its item describes and no gallery text touches a border | Focused tests that fail without the change, the renders each A1 item names, compared with the picture before, and the slice handoff | Unmet | - | - |
| AC-003 | REQ-003 | Given menus, rows, tables and the page bar, When room runs out, a menu opens on a stored choice or a draft is changed, Then the menu uses the free room and starts on the checked row, the bar keeps the page name, Unsaved is amber with a dot and Cancel can rest | Focused tests that fail without the change, the renders each A2 item names, compared with the picture before, and the slice handoff | Unmet | - | - |
| AC-004 | REQ-004 | Given the controller, the recording session and the page routes, When a quote, a level, a new conversation, the Widgets tab or a bar without Ask is used, Then the value arrives, an old saved sidebar order loads, the row keys are 1 to 9 and the tour finds Insights | Focused tests that fail without the change, the renders each A3 item names, compared with the picture before, and the slice handoff | Unmet | - | - |
| AC-005 | REQ-005 | Given Meetings at 1225, 740 and 520 points, When it is searched, exported, walked with keys or shows the next event, Then the list keeps at least 400 points beside other panes, Move and Ask appear once, no dictation figures show, Privacy and the date menu stay in reach, and the card names its capture mode | Focused tests that fail without the change, the renders each B item names, compared with the picture before, and the slice handoff | Unmet | - | - |
| AC-006 | REQ-006 | Given a finished, live, paused or processing meeting, When its page is open, Then both notes can be reached, the live transcript follows, the bar shows the true level and stands still while paused, and Add to notes takes the current line | Focused tests that fail without the change, the renders each C item names, compared with the picture before, and the slice handoff | Unmet | - | - |
| AC-007 | REQ-007 | Given a note with sections, tasks and a proposal, When it is edited, grouped by owner or improved, Then no text is covered or cut, and the Markdown round trip stays byte for byte equal | Focused tests that fail without the change, the renders each D item names, compared with the picture before, and the slice handoff | Unmet | - | - |
| AC-008 | REQ-008 | Given widgets placed in Settings and tasks on the Board, When the Widgets page opens at 1225, 740 or 520 points and a task is ticked, Then the boards show live and usable, an unreadable board is kept and never overwritten, rows are 56 points high, ticks are square and a tick can be undone | Focused tests that fail without the change, the renders each F item names, compared with the picture before, and the slice handoff | Unmet | - | - |
| AC-009 | REQ-009 | Given the Settings page, When a section, a search or a missing model is shown, Then nothing touches a card edge, results are the real rows and a missing model has one button that leads to it | Focused tests that fail without the change, the renders each G item names, compared with the picture before, and the slice handoff | Unmet | - | - |
| AC-010 | REQ-010 | Given Models, Shortcuts and About, When each opens in a 640 point window, Then each shows one bar, Fixed once per row and the notices sheet at the section that was clicked | Focused tests that fail without the change, the renders each H item names, compared with the picture before, and the slice handoff | Unmet | - | - |
| AC-011 | REQ-011 | Given People, Dictionary and Dictations, When a row is marked, an email edited or the page is empty, Then the box, the field and the one header are there, and Return on a Contacts person edits the email | Focused tests that fail without the change, the renders each J item names, compared with the picture before, and the slice handoff | Unmet | - | - |
| AC-012 | REQ-012 | Given chat at 420 and 720 points and the global search, When a skill is typed, a quote arrives or nothing is typed yet, Then nothing passes the window edge, the quote is shown and sent, and search offers its kinds | Focused tests that fail without the change, the renders each L item names, compared with the picture before, and the slice handoff | Unmet | - | - |
| AC-013 | REQ-013 | Given setup, the import and preset sheets and the stop dialogs, When Return or Escape is pressed, Then Return runs the main action of setup and import, Cancel keeps Return and Escape in the stop dialogs, and the present alert tests pass | Focused tests that fail without the change, the renders each M item names, compared with the picture before, and the slice handoff | Unmet | - | - |
| AC-014 | REQ-014 | Given the sidebar and Insights, When the tree is folded or the page is open, Then chevrons and counts each share one line, Widgets stands under Board and Insights has one header | Focused tests that fail without the change, the renders each K item names, compared with the picture before, and the slice handoff | Unmet | - | - |
| AC-015 | REQ-015 | Given the island, the notch, the call notices and the Meeting now card, When a review, a held Undo or denied microphone access occurs, Then the reason, the time left and "Nothing is recorded until access is on." are true and readable | Focused tests that fail without the change, the renders each E item names, compared with the picture before, and the slice handoff | Unmet | - | - |
| AC-016 | REQ-016 | Given a clean, edited, new or broken template, When it is previewed, saved or cancelled, Then the preview follows this template, a blocked Save says why and Cancel rests exactly when Escape has nothing to do | Focused tests that fail without the change, the renders each I item names, compared with the picture before, and the slice handoff | Unmet | - | - |
| AC-017 | REQ-017 | Given the head with every slice landed, When the build, two full gates, the token export and the checkers run, Then all pass with zero failures and equal counts | Gate logs, `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `check_set.py`, `check_readme_images.py` | Unmet | - | - |
| AC-018 | REQ-018 | Given the full render set at that head, When it is compared with the set taken before the build, Then every changed picture names its item and no other picture changed | Slice Z comparison list and the updated documents | Unmet | - | - |
| AC-019 | REQ-019 | Given the landed app, When the items of section 6 of `slices.md` are looked up in the pictures, Then each shows what the operator chose | Renders named in A2-08, B-13 to B-15, E-12, F-02, C-17, C-20, F-14 to F-16, H-08, I-06, I-07, J-11 and J-12 | Unmet | - | - |
| AC-020 | REQ-020 | Given the final pictures, When an Opus medium review reads them against `slices.md`, at most three rounds, Then no P0 or P1 finding is open, and a round that does not lower their number ends the review and goes to the operator | Review file and the fixes it names | Unmet | - | - |
| AC-021 | REQ-021 | Given the installed app, When the operator walks the changed playbook scenarios, starting with the Widgets page, Then each passes | Playbook results. No lane drives the app | Unmet | - | - |
| AC-022 | REQ-022 | Given the commits of the packet, When their product files are compared with the Veil files, Then every commit that touches one holds nothing else and carries `Veil: held back`, and the handoffs name the shared and label files | `git log` with the Spec trailer against `git grep -l "Veil source:"` | Unmet | - | - |
| AC-023 | REQ-023 | Given the page grid of `slices.md` section 2, When the width sweep runs at zoom 1 and 2, Then gutters are 24, the main list is at least 400 beside other panes and `doubleScale` counts zero | The width sweep, the ratchet and pictures at 1120 and 1920 points | Unmet | - | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** No

The build has not started. It waits for the landing of packets 120 to 127.
<!-- /ANCHOR:closure -->
