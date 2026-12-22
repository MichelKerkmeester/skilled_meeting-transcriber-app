---
title: "Implementation Plan: Phase 112: merged meetings browser"
description: "How the merged meetings browser lands: review and repair of the interrupted first build, the merged column logic, the width-driven default and migration, the one-row header, the sidebar without folders, the people parts, the design system, docs, renders, build, two gates and done-check."
trigger_phrases:
  - "merged meetings browser plan"
  - "meetings columns default plan"
  - "person card plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 112: merged meetings browser

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Swift Testing |
| **Package** | `app/native`, targets `TranscriberCore` and `TranscriberApp` |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice by `~/transcriber-recovery/q061-work/bin/gate.sh` |
| **Clone** | `~/transcriber-recovery/land/q112/src`, branch `q112` from the o109 head `40697b68` |

### Overview

`meetings-list-layout.swift` holds the pure rules: the All meetings place, the merged columns, the date sections, the default view, the picked view and the migration. `meetings-folder-browser.swift` holds the views: the one-row `TranscriberPathBar`, the columns and the Up next line. `person-card.swift` is new and holds the browser metrics, the avatar stack, the person trigger and the person card. `meetings-view.swift` composes the page and routes keys, people links and the person filter. `sidebar-view.swift` drops the folder tree. Tests live in `meetings-folder-browser-tests.swift`.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- The approved artboards are copied into `mockups/` with placeholder names and titles.
- The interrupted first build's diff is read against the brief before any new change.

### Definition of Done

- Build log with the fork ok line, two gate runs at or above 2928 tests with zero failures and equal counts, re-taken renders passing `check_set.py`, the doc checkers at baseline, and a done-check whose only FAILs are Manual and VoiceOver rows.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- **Places.** `MeetingsFolderLocation` gains `.all`. `.library` is the root, whose entries pin All meetings and Unfiled above the top-level folders. `FolderBrowserLogic.columns` always starts with the root column and adds one column per level.
- **Sections.** `FolderBrowserLogic.sections` groups rows by day, or by This week, Last week, Earlier in the month and month inside a folder. The view draws them through `TranscriberListSectionHeader`.
- **Default view.** `FolderBrowserSettings.pickedView` is nil until the person picks. The page passes the main width and the zoom to `defaultView(width:zoom:)` on every render, so resize and zoom re-resolve it.
- **Migration.** `MeetingsFolderBrowserMemory.migrate` re-encodes the store once behind the `.responsive` marker. The old `view` key is not decoded, so only the view is lost.
- **Header.** `TranscriberPathBar(crumbs:meta:history:onBack:onForward:menuSections:controls:)` replaces the location row and the foot path bar.
- **People.** `browserParticipants` reads each meeting's people with person ids through the People identity union. `personLinks` builds a `TranscriberPersonLink` per person with the card, the People route through `AppState.peopleDestination`, the filter and the rename. The card is a Menu panel request with a header slot.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Review the interrupted build, repair the compile and the two failing tests.
2. Fix the narrow-column rows, the preview chips, the All meetings preview, Use as defaults, the figures line and the doc comments.
3. Register the design-system components and write their entries, catalog, playbook, changelog and architecture.
4. Re-take the renders, build, run two gates, run the done-check and commit.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

`MergedMeetingsBrowserTests` covers the default view at a wide and a narrow width and two zoom factors, the migration, the column contents for All meetings, Unfiled and a nested folder, the week and month sections, the avatar overflow, the person filter, the inline folder edit and the person key. The existing `FolderBrowserTests` and the convention suites cover the rest. Renders cover the three artboards, all three views, the narrow rail and the open person card.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

The Menu panel host and anchored presenter, the People page's rename path and the shared list components.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is pushed or installed. Dropping branch `q112` in the clone undoes everything. A landed copy reverts with `git revert` of the packet commits, and the migration marker only skips a second migration, so reverting leaves the stored sorts intact.
<!-- /ANCHOR:rollback -->
