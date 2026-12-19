---
title: "Acceptance Criteria: Sheets and global search"
description: "The criteria this packet must satisfy before it may be closed, one row per requirement, each met with evidence, waived, superseded or deferred to the operator."
trigger_phrases:
  - "sheets and global search acceptance criteria"
  - "global search panel acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Sheets and global search

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A `Waived` or `Superseded` row must name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/115-design-review-wave/005-sheets-and-global-search` |
| **Level** | 2 |
| **Status** | Planned: child planned in the design wave on 2026-12-19, build not started |
| **Date** | 2026-12-19 |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, the tests, renders and side-by-side table named below |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the Granola import sheet, When it opens at 620 by 360, Then it matches `Import.png` with the approved title, subtitle, three numbered steps, footer lock assurance, Cancel and primary Choose ZIP or CSV, and the existing file picker and preview stay | `GranolaImportTests`, render `44-sheet-granola-import`, side-by-side `Import.png` | Unmet | - |
| AC-002 | REQ-002 | Given global search with `review` and the action panel open, When drawn at 620 by 283, Then it matches `Actions.png` with the 48 point line, shared title highlight, 27 point headers, 36 point rows, 38 point footer and the 330 point MuesliActionPanel with Open, Copy text and the Search filters child page | render `46c-panel-global-search-actions`, `GlobalSearchActionTests`, side-by-side `Actions.png` | Unmet | - |
| AC-003 | REQ-003 | Given the speaker assignment popover, When drawn at 300 by 300, Then it matches `Speaker.png` with the header, focused Search or add a name field, 44 point rows with initials avatar and meeting cue, explicit checkmark, Choose a person hint and fixed Cancel and Assign footer | `SpeakerPickerKeyboardTests`, render `43-sheet-speaker-assignment`, side-by-side `Speaker.png` | Unmet | - |
| AC-004 | REQ-004 | Given global search for `beta`, When results are drawn at 620 by 409, Then they match `Results.png` with the scope trigger, Meetings header, eight 36 point chronological rows, shared highlight in titles and excerpts, fixed trailing count and date columns and the 38 point footer | `GlobalSearchRowTests`, render `46d-panel-global-search-counts`, side-by-side `Results.png` | Unmet | - |
| AC-005 | REQ-005 | Given the older meeting review sheet, When drawn at 748 by 156, Then it matches `Review.png` with the approved header, copy, identity row and footer with Cancel and Start review | `SpeakerBackfillReviewStartTests`, render `47-sheet-speaker-backfill`, side-by-side `Review.png` | Unmet | - |
| AC-006 | REQ-006 | Given the meeting templates sheet with no custom template, When drawn at 760 by 520, Then it matches `Templates.png` with the Meeting templates heading, separate Done, centered unbordered MuesliEmptyState, approved copy and Import… and New template actions | `MeetingTemplatesPageTests`, render `40-sheet-meeting-templates`, side-by-side `Templates.png` | Unmet | - |
| AC-007 | REQ-007 | Given two people with the same display name, When the picker lists them or the keyboard moves, Then each carries a meeting cue, fuller context is exposed on focus and VoiceOver, highlight differs from confirmed selection and Return or Assign commits only after an explicit selection | `SpeakerPickerKeyboardTests` namesake cases, render `43-sheet-speaker-assignment`, operator VoiceOver row | Unmet | - |
| AC-008 | REQ-008 | Given the Granola import sheet, When the guide is read, Then it shows three numbered steps in scalable text naming Granola, the workspace menu, Settings → Profile, Export historical data, Generate CSV, the workspaces, the confirming second Generate CSV click and waiting for the export, and the miniature bitmap composite is gone | `GranolaImportTests`, `rg` step copy check, render `44-sheet-granola-import` | Unmet | - |
| AC-009 | REQ-009 | Given the action panel in a short global search panel, When it opens and the arrows move or Escape is pressed, Then the menu is bounded between query and footer, scrolls, keeps the highlighted action in view, Escape returns one level at a time and the recaptured 283 point render shows the lower edge, filter row and footer | `GlobalSearchActionTests`, render `46c-panel-global-search-actions`, done-check render leg | Unmet | - |
| AC-010 | REQ-010 | Given a global search match in a title or excerpt, When it is drawn and the dictation excerpt is shortened, Then both use the shared 011 highlight with the same colour, weight, background, case and diacritic rules, the hit survives shortening and the preview exposes the full text | `GlobalSearchMatchTextTests`, source scan for private tint removal, renders `46b`, `46d` | Unmet | - |
| AC-011 | REQ-011 | Given a long global search excerpt, When it is shortened around the first hit, Then the window centres on the hit, words are removed from the beginning first, the hit stays visible, count and date stay in fixed trailing columns, one line and 36 point height hold, and counts plus the total for records stay correct | `GlobalSearchMatchTextTests` window cases, `GlobalSearchRowTests`, render `46d-panel-global-search-counts` | Unmet | - |
| AC-012 | REQ-012 | Given the global search scope trigger, When results are unsorted or sorted by matches, Then it reads `All kinds · By date` before a sort change and `All kinds · By matches` after, kind and sort are grouped in the MuesliActionPanel, and selection follows the record ID when results reorder | `GlobalSearchScopeTests`, `GlobalSearchPresentationTests`, renders `46d`, `46e` | Unmet | - |
| AC-013 | REQ-013 | Given the cleanup presets sheet, When a built-in or custom preset is active or inactive, Then Active stays, Use appears only on inactive presets, Duplicate is the first enabled action on the built-in row and the prompt stays visible | cleanup preset row-action tests, render `41-sheet-cleanup-prompts` | Unmet | - |
| AC-014 | REQ-014 | Given meeting templates with no custom template, When the sheet opens, Then the body shows the unbordered MuesliEmptyState explaining what a template controls and where it applies with creation there, and the disabled-looking pill and blank area are gone | `MeetingTemplatesPageTests`, render `40-sheet-meeting-templates` | Unmet | - |
| AC-015 | REQ-015 | Given meeting templates with no custom template, When the header and empty state are inspected, Then New template is primary, Import is secondary beside it, Export is absent until a custom template exists, Done is separate, Tab reaches creation first and Escape dismisses | `MeetingTemplatesPageTests`, render `40-sheet-meeting-templates`, operator keyboard row | Unmet | - |
| AC-016 | REQ-016 | Given the speaker picker field, When it is focused and typed into, Then it reads `Search or add a name` with an accessible label, Cancel and Assign sit in a fixed footer with an independently scrollable list, no floating Cancel sits below, and marked text survives composition | `SpeakerPickerKeyboardTests`, render `43-sheet-speaker-assignment`, operator input method row | Unmet | - |
| AC-017 | REQ-017 | Given the Granola import sheet, When Cancel or Choose ZIP or CSV is inspected and Return or Escape is pressed, Then both real actions sit in the footer beside the local-storage assurance, the copy states that choosing files opens a preview, the illustration has no competing buttons, Return chooses files and Escape cancels the topmost dialog | `GranolaImportTests`, render `44-sheet-granola-import`, operator keyboard row | Unmet | - |
| AC-018 | REQ-018 | Given older meetings to review, When the idle state loads, Then it names each eligible recording by title, date and duration before processing and uses plain language about comparing the saved recording with saved voices on this Mac and changing names only after acceptance | `SpeakerBackfillReviewStartTests`, copy scan for removed `kept recording`, render `47-sheet-speaker-backfill` | Unmet | - |
| AC-019 | REQ-019 | Given the idle older meeting review state in the People host, When it opens, Then Cancel quiet and one primary Start review sit in one footer, the host shows no duplicate Done in the idle state, running cancellation stays distinct and the finished report remains dismissible | `SpeakerBackfillReviewStartTests`, `SpeakerBackfillReviewBusyTests`, render `47-sheet-speaker-backfill` | Unmet | - |
| AC-020 | REQ-020 | Given the empty new contact sheet, When it opens, Then it explains that either a first or last name enables Save with `Enter a first or last name`, labels email optional, and keeps the aligned labels, focus ring, Contacts alert, Cancel, disabled Save and top-to-bottom Tab order | `MeetingContactIdentityTests`, new copy tests, render `42-sheet-new-contact` | Unmet | - |
| AC-021 | REQ-021 | Given the device pairing sheet, When it shows the scan and waiting states, Then the scan copy names the iPhone or iPad camera, the copied setup link says where to open it, Copied feedback shows in the waiting area, and the QR contrast, same-account prerequisite, text versus audio explanation and automatic close promise stay | `MuesliBridgeDeviceIdentityTests`, render `45-sheet-iphone-pairing` | Unmet | - |
| AC-022 | REQ-022 | Given the global search panel and legacy search results, When their text is rendered, Then titles, excerpts and snippets use the 011 shared highlight component and token, and no `SearchExcerptHighlight`, `snippetText`, private `highlighted`, `highlightTerms` or `subtitleHighlights` remains in this child's files | source scan, `GlobalSearchLayoutTests`, `MuesliSearchBarTests` and design tests, done-check leg 5 | Unmet | - |
| AC-023 | REQ-023 | Given global search results, When counts and summaries are read, Then they use the one MuesliMatchCount style, count occurrences apart from records, keep the fixed trailing column, preserve the FTS5 marker boundary, align shared term and count rules and never count a title twice | `GlobalSearchMatchTextTests`, `GlobalSearchTests`, `GlobalSearchWorkerTests`, done-check leg 5 | Unmet | - |
| AC-024 | REQ-024 | Given the design system after this child, When the manifest, token export and convention tests run, Then Action panel and Search field entries, component pages, README entries, HTML specimens and DESIGN.md sections are updated, any new token is exported, the manifest guard has zero findings and the convention ratchet has zero new violations | `DesignSystemManifestTests`, `DesignTokenExportTests`, `DesignSystemConventionTests`, done-check design-system leg | Unmet | - |
| AC-025 | REQ-025 | Given the final docs tree, When the four checkers run, Then the feature catalog, manual testing playbook, changelog, ARCHITECTURE and READMEs are aligned and the catalog anchor, playbook scenario, convention and README image checkers keep their recorded baselines | `scratch/baseline.log`, four checker outputs, done-check docs leg | Unmet | - |
| AC-026 | REQ-026 | Given the changed screens, When the render harness runs at the approved sizes and `check_set.py` runs with plain `python3`, Then the renders are indexed with the contact sheet, `check_set.py` prints `RESULT: PASS` and a side-by-side result against all six approved boards is recorded with paths | `scratch/render.log`, `scratch/check-set.log`, `implementation-summary.md` side-by-side table, done-check render leg | Unmet | - |
| AC-027 | REQ-027 | Given the final tree, When built, gated twice, checked and validated, Then the build prints `ok`, both gates pass with zero failures and equal counts at or above 3234 tests, `scripts/done-check.sh` has only Manual or VoiceOver FAILs and `validate.sh --strict --no-recursive` prints `RESULT: PASSED` | `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, done-check, validator output | Unmet | - |
| AC-028 | REQ-028 | Given the finished build, When the Mistral review of component architecture, code style and comments runs, Then the three review records name every finding and every P0 or P1 finding is fixed or cited | `scratch/review-architecture.md`, `scratch/review-style.md`, `scratch/review-comments.md`, `implementation-summary.md` | Unmet | - |
| AC-029 | REQ-029 | Given a long cleanup preset prompt, When the card is drawn, Then the prompt wraps at the 720 point reading limit and the card grows below its actions instead of drawing one almost 800 point line | cleanup preset layout tests, render `41-sheet-cleanup-prompts` | Unmet | - |
| AC-030 | REQ-030 | Given the cleanup presets custom section with no custom preset, When it is drawn, Then it shows plain guidance to duplicate or start blank with no disabled outline, the heading and controls use sentence case and New preset is the sole primary button | cleanup preset tests, render `41-sheet-cleanup-prompts` | Unmet | - |
| AC-031 | REQ-031 | Given the new contact sheet, When its title and action are read, Then they read `New contact` and `Save contact` in sentence case and the layout is unchanged | `MeetingContactIdentityTests`, render `42-sheet-new-contact` | Unmet | - |
| AC-032 | REQ-032 | Given the device pairing waiting state, When the timed window expires, Then a retry is offered, the close button keeps its assistive label and is reachable by Escape, and the timeout state logic is unit tested | `MuesliBridgeDeviceIdentityTests` timed status tests, render `45-sheet-iphone-pairing`, operator timed row | Unmet | - |
| AC-033 | REQ-033 | Given global search with nothing typed, When the panel opens and until the first search completes, Then the bar reads `All history`, the centered sentence teaches that People can be browsed without typing and the query field has focus | `GlobalSearchRowTests`, `GlobalSearchPresentationTests`, render `46-panel-global-search` | Unmet | - |
| AC-034 | REQ-034 | Given global search with no matches, When no filters are active or filters are narrowed, Then unfiltered copy suggests a shorter term, narrowed copy offers Clear filters, definitive no-match copy appears only for a complete response and partial results keep the unavailable-source notice and Retry | `GlobalSearchRowTests`, `GlobalSearchActionTests`, render `46f-panel-global-search-no-matches` | Unmet | - |
| AC-035 | REQ-035 | Given the global search overlay over Meetings, When Command-K is pressed, arrows move and the panel is dismissed, Then only the foreground panel receives Command-K, arrows select without stealing typing focus and dismissal restores the previous responder and meeting selection, with the scrim, panel, corners and footer unchanged | `GlobalSearchPresentationTests` overlay cases, `GlobalSearchTests`, render `46g-panel-global-search-overlay`, operator focus row | Unmet | - |
| AC-036 | REQ-036 | Given the diff, When it is scanned, Then no native dropdown, menu, picker or context menu is added and every menu goes through MuesliActionPanel | done-check leg 5 native dropdown boundary | Unmet | - |
| AC-037 | REQ-037 | Given the changed code, When the convention test and ratchet run, Then no new raw colour, radius, spacing, type or motion literal is added and the ratchet baseline has no increased count | `DesignSystemConventionTests`, done-check leg 5 | Unmet | - |
| AC-038 | REQ-038 | Given the changed surfaces, When they are reviewed, Then they are Dark only and stay on this Mac with no cloud, account, sharing or sync flow added | done-check privacy leg, `spec.md` scope review | Unmet | - |
| AC-039 | REQ-039 | Given the packet and diff, When they are scanned, Then no real name, email address or private meeting content is tracked, fixtures are invented like the renders and no image is tracked under the packet | done-check leg 7 privacy scan | Unmet | - |
| AC-040 | REQ-040 | Given the packet docs and changed copy, When they are scanned, Then no em dash and no semicolon appears in prose, docs, notes or copy | done-check prose scan | Unmet | - |
| AC-041 | REQ-041 | Given the added comments, When they are scanned, Then each explains the durable why and none names a packet, task, requirement or acceptance id | done-check leg 5 comment scan | Unmet | - |
| AC-042 | REQ-042 | Given the changed surfaces, When keyboard, focus, input method, undo and Reduce Motion are checked, Then existing behaviour is preserved and any motion honours accessibilityReduceMotion | focused tests, operator keyboard and VoiceOver rows | Unmet | - |
| AC-043 | REQ-042 | Given the installed app, When the operator runs the manual and VoiceOver rows in `scratch/manual.md`, Then the sheet keyboard paths, focus restoration, timed pairing retry, copy clarity and VoiceOver labels pass | `scratch/manual.md` rows | Deferred to the operator | Needs the installed app when nothing is recording |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** No

This planned packet has not started its build. Each Unmet criterion must become Met with its named evidence, and AC-043 stays with the operator after an install when nothing is recording.
<!-- /ANCHOR:closure -->
