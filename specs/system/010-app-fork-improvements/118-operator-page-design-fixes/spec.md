---
title: "Feature Specification: Operator page design fixes"
description: "Four operator fixes: the shared action bar becomes the page header with a smaller title, the People table aligns its columns and folded meetings and fixes a Last met date that lagged the newest meeting, a person's email can be set by hand and survives calendar sync, and the Templates page balances its list and editor columns."
trigger_phrases:
  - "operator page design fixes"
  - "action bar page header"
  - "people manual email"
  - "people last met"
  - "templates layout balance"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Operator page design fixes

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator requests from screenshots of the running app |
| **Status** | Done: closed on 2026-12-20, built, gated twice and re-rendered from fixtures on branch `land` from `4f407c7c`, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-20 |
| **Branch** | `land`, a lane clone of the integration head `4f407c7c` |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator sent four screenshots of the running app and asked for four changes. For the action bar the operator chose "Header on every page (Recommended)": the bar moves from the foot to the top of every page that uses it, with a smaller title. The People page needed aligned columns, a visible show-more control and a check of a Last met date older than the newest listed meeting. A person's email had to be settable by hand. The Templates page read "too tight, not balanced layout".

### Problem Statement

The list pages drew the shared action bar along the bottom edge with a title that scaled twice with the zoom, so it read larger than the page heading. On People the meeting count floated left, folded meeting dates sat against the trailing edge in a different type, "N more meetings" read as plain text, the voice column changed width per row, the selection plate ran past the list edge when the scroller showed, and Last met could read 20 Oct while the folded list showed 18 Dec. A person's email came only from Contacts or the calendar. The Templates list and editor sat in a tight left-heavy block.

### Purpose

Every list page opens with one header block whose first row is the action bar, People reads as an aligned table with a correct Last met and an editable email that calendar sync never replaces, and Templates balances its two columns at 1440 by 900 and in a narrow window.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At the base 4f407c7c
$ git show 4f407c7c:app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-bar.swift | grep -n "detailSize"
11:    static var detailSize: CGFloat { rem(12) }
187:                        .font(MuesliTheme.font(size: MuesliActionBarMetrics.detailSize, weight: .medium))

$ git show 4f407c7c:app/muesli-native/sources/muesli-core/speaker-identity-store.swift | grep -n "MAX(" | head -5
1136:                       MAX(CAST(COALESCE(strftime('%s', m.start_time), v.created_at) AS REAL))
```

The title size was `rem(12)` passed to `MuesliTheme.font(size:)`, which multiplies by the zoom again. Last met came from the single `MAX` over the voiceprint join (`v.created_at`), so a meeting linked by participant or assignment never moved it, while the count and the folded list read every route.

<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Add `MuesliActionBarPlacement` (`header`, `headerWithRule`, `footer`) and draw the list pages' bar as their first row, once in the dashboard host and once per page that hosts its own bar, with the title in `calloutSemibold`.
- Drop the Actions panel from the header bar's Actions button through the shared overlay and inset.
- Align the People columns, give folded meetings an indent guide, Last met dates and a visible Show N more button, keep the plate inside the list, and read Last met from every meeting route.
- Let a person's email be set, changed and cleared by hand in the row and through Edit email, stored as the person's own identifier, validated inline and never replaced by calendar sync.
- Rebalance the Templates columns with design-system layout tokens.
- Update the design system, catalog, playbook, pending changelog, tests and renders for every changed surface.

### Out of Scope

- The sidebar, Settings as a page, chat panel drag, dropdown anchoring and Insights navigation, which a parallel lane changes. Models, Shortcuts and Insights get only the bar move.
- The meeting page and notes editor footer, global search and the chat history column, which keep a footer bar (see `decision-record.md`).
- Installing, pushing or driving the installed app.

### Files Changed

| File | Change |
|------|--------|
| `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-bar.swift` | Placement enum, header surface and rule, `calloutSemibold` title |
| `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift` | Panel alignment and inset per placement |
| `app/muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | The list screens' bar as a top inset of the detail column |
| `dictionary-view.swift`, `meeting-templates-view.swift`, `models-view.swift`, `shortcuts-view.swift`, `insights-view.swift`, `meetings-view.swift` | Bar as first row, panel from the top |
| `global-search-panel.swift`, `meeting-detail-view.swift`, `chat-popover-chrome.swift` | `footer` placement |
| `people-view.swift`, `people-table.swift`, `people-table-layout.swift`, `people-list-layout.swift`, `people-view-model.swift` | Column alignment, folded rows, email edit, Last met |
| `design-system/organisms/muesli-editable-table.swift`, `muesli-inline-table-layout.swift` | Trailing columns, child row styles, guide and value detail |
| `app/muesli-native/sources/muesli-core/speaker-identity-store.swift`, `dictation-store.swift` | Manual email, last meeting by person, calendar guard |
| `app/muesli-native/tests/muesli-tests/*`, `scripts/fork.sh` | `ActionBarHeaderTests`, People and Templates tests, render fixtures and two new shots |
| `app/design-system/*`, `app/feature-catalog/*`, `app/manual-testing-playbook/*`, `app/changelog/v0.1.1.0.md`, `app/assets/screenshots/*` | Docs and renders |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Priority |
|----|-------------|----------|
| R1 | Every list page draws the shared action bar as its first row, joined to the page header with no second stacked bar, and the title uses the secondary heading role | P0 |
| R2 | Keyboard hints and the Actions panel keep working, with the panel dropping from the header bar | P0 |
| R3 | People right-aligns the meeting count in a fixed column, keeps the voice column fixed, keeps the plate inside the list and starts folded dates in the Last met column and type | P0 |
| R4 | Folded meetings sit under an indent guide and end in a visible Show N more button that folds out more | P0 |
| R5 | Last met never lags the newest meeting the row folds out | P0 |
| R6 | A hand-set email saves, shows on the row, survives a calendar re-sync, is never overwritten by calendar, can be cleared and is validated with an inline error | P0 |
| R7 | Templates balances its list and editor at 1440 by 900 and in a narrow window with layout tokens | P1 |
| R8 | Design system, catalog, playbook, changelog and renders match the changed surfaces, and every checker stays at zero | P0 |
| R9 | Build and two gates pass with zero failures at or above 3772 tests | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- Two gate runs pass with zero failures and equal counts at or above 3772 tests.
- `raw-literal-scan.py` prints `raw=0`, `convention_check.py app` prints `violations=0`, the catalog and playbook checkers print `violations=0` and the README image check passes.
- The re-taken renders pass `check_set.py` and show the bar at the top of every list page.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Risk | Mitigation |
|------|------------|
| A parallel lane edits Models, Shortcuts, Insights and the chat history column | Only the bar move touches those files, named in the summary as overlap |
| Catalog anchors cite line numbers that the edits shift | Anchors re-pointed and the checker held at zero |
| A calendar re-sync could overwrite a typed email or rename a person through it | The hand-set identifier is excluded from the calendar name update and the email table rows are never deleted by sync, proven by `manualEmailSurvivesCalendarSync` |
| Operator screenshots carry real names and addresses | They were read only, and every render uses fixtures |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS AND DEFAULTS

None block closure. Decisions taken are in `decision-record.md`: the Manual source badge, the footer surfaces that stay footers, and the Templates proportions.
<!-- /ANCHOR:questions -->
