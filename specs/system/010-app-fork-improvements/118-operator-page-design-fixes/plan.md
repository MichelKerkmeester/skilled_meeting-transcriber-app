---
title: "Implementation Plan: Operator page design fixes"
description: "How the header action bar, the People alignment and manual email, and the Templates balance were built and checked."
trigger_phrases:
  - "operator page design fixes plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Operator page design fixes

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 5 with SwiftUI on macOS 14.2 |
| **Storage** | SQLite through `DictationStore` and `SpeakerIdentityStore` |
| **Testing** | Swift Testing suites in `app/native/tests/transcriber-tests`, run by the gate through `TEST_FILTERS` |
| **Design** | `app/design-system/DESIGN.md`, `components.json` and the Raycast style reference |

### Overview

Change the bar once in the shared component and its host, then let each page that hosts its own bar move it to its first row. Fix People at the layout and store level so the count, the folded list and Last met read one set of meetings. Store a hand-set email as the person's own identifier so the existing email table carries it and calendar sync, which never deletes email rows, leaves it alone. Rebalance Templates with a proportional list width clamped by tokens.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- Brief, build template, design-system README, `components.json` and `DESIGN.md` read.
- Operator screenshots read and never copied.

### Definition of Done

- Build passes and two gates pass with zero failures at or above 3772 tests.
- Raw literal, convention, catalog, playbook, README image and screenshot set checks pass.
- This packet passes strict validation with Status closed.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `TranscriberActionBarPlacement` decides the surface and the rule edge of the bar and the alignment of the Actions panel, so a page names one value and the panel follows.
- The dashboard draws the list screens' bar in a top safe-area inset of the detail column, so the bar is a header without each page drawing it.
- `TranscriberTableColumn.alignsTrailing` and `TranscriberTableChildRow.Style` live in the shared table parts, so People gains them without page-local copies.
- `MeetingPersonEmail` validates and names the `manual-email:<person id>` identifier, and `setManualEmail` replaces that identifier and its email row in one place.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Header action bar: placement, title role, host inset, page moves, panel alignment.
2. People: columns, plate, folded rows, show more, Last met.
3. Manual email: store, view model, cell, action, error, source badge.
4. Templates: column proportions and padding.
5. Docs, renders, checks, build, two gates and this packet.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `ActionBarHeaderTests` checks the placement rules, the panel alignment and that each list page leads with its bar while the footer surfaces keep `footer`.
- `PeopleTableTests` and `PeopleFactsReadTests` check fixed count columns, the scroller allowance, Last met, show more, the email commit rules, the Manual badge, persistence across a calendar re-sync, refusal of a malformed address and the last meeting read across routes.
- `MeetingTemplatesPageTests` checks the list column share.
- The render suite redraws every page from fixtures, with two new 1440 by 900 shots for People and Templates.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- The heavy-slot and render pool tokens for builds, gates and renders.
- The parallel lane that changes the sidebar, Settings, chat panel, dropdown anchoring and Insights navigation.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Revert the lane's commits on `land`. The hand-set email rows use their own identifier prefix, so a revert leaves them as ordinary stored emails and no migration is needed.
<!-- /ANCHOR:rollback -->
