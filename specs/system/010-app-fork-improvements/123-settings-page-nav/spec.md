---
title: "Feature Specification: Settings page navigation"
description: "Settings as a page in the main window: the Settings header with Find, Ask and Actions, a side list of sections on wide windows and header tabs on narrow ones, search in a full-width header, the form in cards, a loading placeholder, a stable Meetings title and a clearer About version line."
trigger_phrases:
  - "settings page navigation"
  - "settings side list"
  - "settings search header"
  - "settings form in cards"
  - "settings loading placeholder"
importance_tier: "normal"
contextType: "general"
---
# Feature Specification: Settings page navigation

<!-- SPECKIT_LEVEL: 2 -->
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core + level2-verify | v2.2 -->



---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|---|---|
| **Level** | 2 |
| **Created** | 2026-12-21 |
| **Branch** | w123 |
| **Status** | Complete |

<!-- /ANCHOR:metadata -->

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

The Settings page drew eight section tabs and a fixed 190 point search field in one row. On a wide window the tabs stretched across empty space, and on a narrow one the search field squeezed the tabs. The page had no header of its own, so Find, Ask and Actions were missing where every other page shows them. The selected design boards (d1220 and r1221) ask for the Settings header, a side list of sections on wide windows, header tabs on narrow ones and search in a full-width header styled like the Settings header.

<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
## Measured Behavior

Before the change the section row reserved 190 points for search beside eight tabs at every width, the form groups were flat rows without cards, and the Meetings title changed to the name of the group in view.

<!-- /ANCHOR:measured-behavior -->

<!-- ANCHOR:scope -->
## 3. SCOPE

In scope: the Settings page shell (header, navigation, search header, results), the form in cards style, the loading placeholder, the Meetings title and Jump to section panel, the About version line and license rows, the shared action panel height, their tests, renders, feature catalog, manual testing playbook, changelog and design-system docs.

Out of scope: settings definitions, legal text, the Models and Shortcuts screens beyond their Actions button and key handling, identifiers, bundle ids and app-name strings.

<!-- /ANCHOR:scope -->

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ-001 The page opens with the Settings header (`TranscriberActionBar`) holding Find, Ask and Actions, and Actions opens a `TranscriberActionPanel` with Find, the zoom actions and the eight sections.

REQ-002 At 1024 logical points and wider (divided by the zoom factor) the sections show as a 208 point side list. Below that they show as header tabs that share the width.

REQ-003 Search sits in a full-width header under the navigation at both widths. Results show the quoted query, a count, Go to setting with Return and Clear with Escape. No results shows an empty state with a Clear search button. Back to results returns to the last query.

REQ-004 Panes draw their groups as the form in cards in a centred column that stops at 784 points, under the section title.

REQ-005 Until the first model availability scan lands, the pane shows a loading placeholder of bars in cards, announced once as "Loading settings".

REQ-006 The Meetings title stays "Meetings" and its Jump to section panel checks the last chosen section.

REQ-007 About shows "Version N" over "Installed on this Mac" when no update is pending, and its license links are rows with a caption and a caret.

REQ-008 The Settings screen has one Actions button and one owner of Command-K. Models and Shortcuts list their commands first in that panel and keep their direct actions on their own bar. Opening the panel closes Jump to section.

REQ-009 An action panel never cuts a row at rest. A list longer than its panel ends on a whole row above a More below line, on every screen.

REQ-010 Command-F is shown only on the control the key triggers, so the sidebar Search row and the icon rail's tooltip drop it while Settings is open. The key itself, pressed in the main window, lands in the settings search there. Shift-Command-F still opens the global search.

REQ-013 Find runs in the window that has the keyboard, from the key and from Edit > Find. The chat window opens Find in chat, a popover or menu panel counts as the window it hangs from, and a sheet, the terminal or another titled window gets no answer. The main window is never pulled forward from another window of the app.

REQ-011 Find puts the caret in the settings search on every route and closes an open Actions or Jump to section panel. Any other close of the Actions panel gives the caret back to a running settings search, else to the field that held it, else to the open section's own filter.

REQ-012 A shortcut recording never keeps the keys from a field that shows the caret. Find, Actions and a click in a text field end it, on Shortcuts and on the paste shortcut row, and change no shortcut.

<!-- /ANCHOR:requirements -->

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

SC-001 Wide and narrow renders show all eight sections, the full-width search header and the Settings header. SC-002 A clean build and two gates with equal counts, zero failures and at least 3800 tests. SC-003 The screenshot set, README image, catalog anchor and playbook checkers pass.

<!-- /ANCHOR:success-criteria -->

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

Zoom narrows the space for tab labels, so the threshold divides the window width by the zoom factor. Guard tests that read source text can break when a heading changes, so the "General" heading rename to "Startup" was checked against the search index and tests.

<!-- /ANCHOR:risks -->

<!-- ANCHOR:nfr -->
## 7. NON-FUNCTIONAL REQUIREMENTS

NFR-001 Design-system tokens only, no native menus or pop-up buttons, synthetic fixtures only in renders.

<!-- /ANCHOR:nfr -->

<!-- ANCHOR:edge-cases -->
## 8. EDGE CASES

Empty search, a query with no results, a cleared query with a previous one, the collapsed sidebar, zoom at 125 percent and the first scan still running.

<!-- /ANCHOR:edge-cases -->

<!-- ANCHOR:questions -->
## 9. OPEN QUESTIONS

No product decisions pending.

<!-- /ANCHOR:questions -->
