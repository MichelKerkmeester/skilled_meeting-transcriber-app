---
title: "Implementation Summary: Phase 115/005 sheets and global search"
description: "The sheets and global search child landed the six approved boards, all 22 audit findings, shared search highlight and count adoption, bounded action panel and picker search field updates, docs, renders and records."
trigger_phrases:
  - "sheets and global search implementation summary"
  - "phase 115/005 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/115-design-review-wave/005-sheets-and-global-search"
    last_updated_at: "2026-12-19T19:45:00Z"
    last_updated_by: "design-005"
    recent_action: "Recorded the sheets and global search closure evidence and board ledger rows"
    next_safe_action: "Run manual and VoiceOver checks after install"
    blockers: []
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/render.log"
      - "scratch/side-by-side.md"
      - "scratch/manual.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "design-005-build-2026-12-19"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Shared search highlight: title and excerpt highlights use MuesliSearchHighlightLogic with fixed count and date columns"
      - "Bounded action panel: the 184 point root estimate keeps the lower edge, Search filters row and footer visible at 620x283"
      - "Renders: all 271 pictures re-taken at code head 0f7c020c and committed at 233c9de"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary: Phase 115/005 sheets and global search

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## Status

Done: closed on 2026-12-19 in the design lane at commit 233c9de0cd77740d6010f11d36e84d3cc43bd1f5 with the full wave test floor met. Code foundation commit 233c9de0cd77740d6010f11d36e84d3cc43bd1f5 carries the app, design-system, docs and render changes against base c15b6179ad05baff023bf8b5a7064246c2f98e87. Manual checks in the running app and VoiceOver checks are deferred to the operator.

<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What was built

### Shared search highlight and count style

- `app/muesli-native/sources/muesli-native-app/global-search-panel.swift:629` passes shared terms into both `titleHighlights` and `subtitleHighlights` of `MuesliListRow`. The private `SearchExcerptHighlight` enum is gone and no `MuesliTheme.searchMatch` reference remains. `app/muesli-native/sources/muesli-native-app/search-results-view.swift:172` draws dictation snippets and meeting title and excerpt text through `MuesliSearchHighlightLogic.attributed`, and the private `snippetText` helper is deleted.
- `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift:65` adds a fixed right-aligned `column` accessory of 31 points (`trailingDateWidth` at line 15), and `GlobalSearchRowLogic.row` puts counts through `MuesliMatchCount.accessory` and dates through `.column`. Count and date line up in fixed trailing columns while a title or excerpt stays one line at 36 points.
- `app/muesli-native/sources/muesli-core/global-search-match-text.swift:109` trims a long sentence to a short 12 character lead before the first hit and 36 characters after it, at word breaks, so the detail after the match survives in the one-line row. `app/muesli-native/sources/muesli-core/global-search-index.swift`, `global-search-service.swift` and `app/muesli-native/sources/muesli-native-app/global-search-worker.swift` keep the FTS5 marker boundary and title-once count plumbing.

### Global search states and actions

- `app/muesli-native/sources/muesli-native-app/global-search-layout.swift:102` makes the scope trigger show both choices, `All kinds · By date` and `All kinds · By matches`. Line 168 adds the `All history` count line until the first search completes. Lines 178 to 198 hold the People-browsing pre-search copy, the shorter-term and filtered no-match copy, `Clear filters`, and the active filter rule.
- `app/muesli-native/sources/muesli-native-app/global-search-panel.swift:87` tracks the first completed search. Line 703 draws the no-match state with a visible `Clear filters` button when narrowed, line 744 groups `Search in`, `Date range` and `Filter by app…` under the `Search filters` child page, and line 861 passes the bounded height to `MuesliActionPanel` while Escape backs out one level at a time. Line 492 uses `All history` until the first response, and `GlobalSearchFocusLogic` keeps arrows and Return with the focused field and background monitors aside.
- `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift:125` adds the pure bounded list height calculation and `maximumHeight` input. The filter field, back row, preview and footer stay visible while the command list scrolls and keeps the highlighted row in view. `app/muesli-native/sources/muesli-native-app/global-search-layout.swift:428` records the 184 point root estimate so the open panel reaches the 283 point board height.

### Granola import, meeting templates, cleanup, contact and device pairing

- `app/muesli-native/sources/muesli-native-app/granola-import-view.swift:21` holds the three scalable-text export steps with the exact confirmed second Generate CSV copy. Line 84 draws the `MuesliCard` numbered card with `MuesliDivider`, line 167 draws the 60 point footer with the lock assurance and Cancel and Choose ZIP or CSV actions, and Return chooses files and Escape cancels. The bitmap guide view, its zoom test and the `granola-export-guide.png` resource are removed.
- `app/muesli-native/sources/muesli-native-app/meeting-templates-manager-view.swift:54` holds the manager copy and action order. Line 162 replaces the padded modal with the 68 point `Meeting templates` header and centered unbordered `MuesliEmptyState` at line 260 with `Create your first template`, the approved instruction copy, Import secondary left and New template primary right, Tab reaching creation first through the source order at line 276, Export only when custom templates exist and Escape dismissing.
- `app/muesli-native/sources/muesli-native-app/transcript-cleanup-prompts-manager-view.swift:10` defines the cleanup row-action rule. Active keeps its badge and Use is offered only on inactive presets, Duplicate leads the built-in row, the prompt wraps at the 720 point reading width with the card growing at line 231, the custom empty section shows plain guidance at line 169, and New preset is the sole primary button.
- `app/muesli-native/sources/muesli-native-app/new-meeting-contact-view.swift:10` holds the `New contact`, `Save contact`, `Enter a first or last name` and `Email (optional)` copy, with the hint shown while Save is disabled, the aligned labels kept and focus, alert, Cancel, disabled Save and Tab order preserved.
- `app/muesli-native/sources/muesli-native-app/iphone-bridge-card.swift:188` holds the timed waiting status logic. The sheet names the iPhone or iPad camera, explains where the copied setup link opens, shows Copied feedback in the waiting area, offers Retry when setup expires, keeps the QR contrast, same-account prerequisite, text versus audio lines and automatic close promise, and labels Close for VoiceOver and Escape.

### Speaker assignment and older meeting review

- `app/muesli-native/sources/muesli-native-app/meeting-speaker-assignment-view.swift:253` uses the shared boxed `MuesliSearchField` with placeholder `Search or add a name`, shared `MuesliListRow` with a stacked meeting cue, `MuesliAvatar` and `MuesliSelectionPlate`. `isAmbiguous` at line 574 and `assignTarget` at line 585 require an explicit selection before Return or Assign commits a namesake, an unambiguous match may still be chosen by Return, the footer at line 372 stays fixed, and marked text is preserved in the shared picker coordinator. `app/muesli-native/sources/muesli-core/dictation-store.swift:2184` adds the cue read over the newest shared meeting.
- `app/muesli-native/sources/muesli-native-app/speaker-backfill-review-view.swift:11` adds the idle recording identity and line 19 the review copy, count, date and duration formatting and host Done rule. The model loads each eligible recording's title, date and duration before processing, the idle footer at line 573 holds Cancel quiet and one primary Start review, and `app/muesli-native/sources/muesli-native-app/people-view.swift` removes the idle host Done while keeping Cancel distinct from dismissing a finished report and keeping Done for the finished report.

### Design system, docs and renders

- `app/design-system/components.json` adds the List row column axis value and the new slots, points Action panel at `README.md#action-panel`, and matches the enum axes. `app/design-system/README.md` adds the `#### Action panel` entry and updates Action panel, Search field and List row. Component pages under `app/design-system/components/` and `app/design-system/muesli-design-system.html` describe the bounded action panel, picker keys, boxed field and row column. `app/design-system/DESIGN.md` gains the bounded action panel and picker field section. No theme token value changed, so `tokens.json` stays its generated export.
- Feature catalog pages for global search, search results, Granola import, iPhone bridge, templates manager, cleanup prompts, speaker naming, older meeting review, meeting contacts and zoom are updated. Matching manual testing playbook scenarios are updated. `app/changelog/v0.1.1.0.md`, `app/changelog/README.md` and `app/ARCHITECTURE.md` name the changes. The catalog anchor, playbook scenario, convention and README image checkers keep their baselines (catalog violations=1 known agent-terminal row, playbook violations=0, convention violations=0, README images RESULT: PASS).
- The screenshot harness re-took 271 pictures. The 14 changed sheets, search states and review sheet are indexed in `app/assets/screenshots/screens/index.md` and `contact-sheet.html`, and the component index and contact sheet are regenerated. `check_set.py` with plain python3 prints `RESULT: PASS`.

<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:verification -->
## Verification evidence

### Side-by-side check against the six approved boards

| Board | Render path | Result |
|---|---|---|
| `Import.png` | `app/assets/screenshots/screens/dark/44-sheet-granola-import.png` | Pass: matches the approved Import board at 620x360 with the three scalable-text steps, lock assurance and Cancel and Choose ZIP or CSV footer |
| `Actions.png` | `app/assets/screenshots/screens/dark/46c-panel-global-search-actions.png` | Pass: matches the approved Actions board at 620x283 with the bounded action panel lower edge, Search filters row and footer visible, with the All kinds · By date trigger and persistent Open, Actions and Close hints recorded in scratch/side-by-side.md |
| `Speaker.png` | `app/assets/screenshots/screens/dark/43-sheet-speaker-assignment.png` | Pass: matches the approved Speaker board at 300x300 with Who is Speaker 3?, focused Search or add a name field, 44 point rows with meeting cue, explicit checkmark and fixed Cancel and Assign footer |
| `Results.png` | `app/assets/screenshots/screens/dark/46d-panel-global-search-counts.png` | Pass: matches the approved Results board at 620x409 with eight chronological beta rows, shared title and excerpt highlights, fixed count and date columns and the 8 results footer, with the excerpt ellipsis spacing and lead word differences recorded in scratch/side-by-side.md |
| `Review.png` | `app/assets/screenshots/screens/dark/47-sheet-speaker-backfill.png` | Pass: matches the approved Review board at 748x156 with the Quillet design review identity row at 8 Oct 2026 · 32 min and the Cancel and Start review footer |
| `Templates.png` | `app/assets/screenshots/screens/dark/40-sheet-meeting-templates.png` | Pass: matches the approved Templates board at 760x520 with Meeting templates heading, separate Done, centered unbordered MuesliEmptyState, approved copy and Import and New template actions |

### Commands and logs

- Build: `scratch/build.log` head=233c9de0cd77740d6010f11d36e84d3cc43bd1f5, fork `ok` line with signature, bundle id, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, and `build exit=0`.
- Gate 1: `scratch/gate1.log` head=233c9de0cd77740d6010f11d36e84d3cc43bd1f5, Test run with 3314 tests in 303 suites passed, zero failures, gate exit=0 seconds=287.
- Gate 2: `scratch/gate2.log` head=233c9de0cd77740d6010f11d36e84d3cc43bd1f5, Test run with 3314 tests in 303 suites passed, zero failures, gate exit=0 seconds=102. Both counts are equal and at or above the 3234 test floor.
- Renders: `scratch/render.log` head=0f7c020c242575beff94654c7f0bfae2c9158e18, `SCREENSHOT-RENDER wrote 271 pictures`, `render exit=0` and no recorded issue. `check_set.py` on `app/assets/screenshots` prints `pngs=271 linked=271 missing_links=0 unlinked=0`, `contact_sheet_images=271 contact_sheet_missing=0`, `blank=0` and `RESULT: PASS`.
- Done-check: `scratch/done-check.log` reports OK for every automated leg. The only FAIL lines are the unchecked operator Manual and VoiceOver rows in `scratch/manual.md`.
- Validator: `scratch/validate.log` prints `RESULT: PASSED` with Errors: 0 Warnings: 0.
- Board ledger: `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` holds six complete rows for child `005-sheets-and-global-search` for Import, Actions, Speaker, Results, Review and Templates and 22 finding rows covering 3 High, 12 Medium and 7 Low findings, with source and render SHA-256 hashes, viewports, code SHA 233c9de0cd77740d6010f11d36e84d3cc43bd1f5, Pass decisions and fixes.

### Requirement coverage

- REQ-001 to REQ-006 boards: Granola import (`granola-import-view.swift:21`, `84`, `167`), global search actions (`global-search-panel.swift:744`, `861`), speaker assignment (`meeting-speaker-assignment-view.swift:253`, `372`, `661`), global search results (`global-search-panel.swift:629`, `global-search-layout.swift:102`, `168`), older meeting review (`speaker-backfill-review-view.swift:11`, `19`, `573`) and meeting templates (`meeting-templates-manager-view.swift:54`, `162`, `260`).
- REQ-007 to REQ-009 High findings: namesake meeting cue and explicit selection (`meeting-speaker-assignment-view.swift:574`, `585`, `593`), Granola export steps (`granola-import-view.swift:21`) and bounded action panel (`muesli-action-panel.swift:125`, `global-search-layout.swift:439`, `global-search-panel.swift:861`).
- REQ-010 to REQ-012 search medium findings: shared title and excerpt highlight (`global-search-panel.swift:629`, `search-results-view.swift:172`), excerpt window (`global-search-match-text.swift:109`) and sort trigger and record-ID selection (`global-search-layout.swift:102`, `global-search-panel.swift` model selection).
- REQ-013 to REQ-021 sheet findings: cleanup row action rule and wrap (`transcript-cleanup-prompts-manager-view.swift:10`, `231`), templates empty state and action order (`meeting-templates-manager-view.swift:54`, `260`), speaker field and footer (`meeting-speaker-assignment-view.swift:253`, `372`), older review identity and footer (`speaker-backfill-review-view.swift:11`, `573`, `people-view.swift`), contact copy (`new-meeting-contact-view.swift:10`) and pairing copy and status (`iphone-bridge-card.swift:188`).
- REQ-022 to REQ-024 shared highlight, counts and design system: no private highlight or snippet helper remains, the matches use `MuesliSearchHighlightLogic` and `MuesliMatchCount`, and `components.json`, README, component pages, HTML catalogue, DESIGN.md and the manifest and convention tests pass.
- REQ-025 to REQ-028 docs, renders, gate and reviews: catalog, playbook, changelog, ARCHITECTURE and checkers updated, 271 renders re-taken and indexed, build and two gate runs green, and `scratch/review-architecture.md`, `scratch/review-style.md` and `scratch/review-comments.md` recorded.
- REQ-029 to REQ-035 low findings: cleanup wrap and copy (`transcript-cleanup-prompts-manager-view.swift:10`, `231`), contact sentence case (`new-meeting-contact-view.swift:10`), pairing timeout and Escape close (`iphone-bridge-card.swift:188`), All history and People teaching (`global-search-layout.swift:178`, `global-search-panel.swift:492`), shorter-term and Clear filters no-match (`global-search-layout.swift:187`, `195`, `global-search-panel.swift:703`) and overlay focus rules (`global-search-layout.swift` `GlobalSearchFocusLogic`, `GlobalSearchFocusReturn`).
- REQ-036 to REQ-044 rules and ledger: no native dropdown added, tokens and ratchet held, Dark only and local, invented fixtures only, no em dash or semicolon in prose, comments keep durable why, accessibility and Reduce Motion kept, common actions visible and clickable with Command-K as power path, and the wave board ledger holds the six board rows and 22 finding rows.

<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:operator -->
## Operator-only manual checks

The operator rows are in `scratch/manual.md` and are not ticked by the lane: the sheet keyboard paths and copy clarity, the speaker picker namesake and input method paths, older review footer and host Done, global search pre-search and no-match and filter page and bounded panel keys, focus restoration, the timed pairing retry and the VoiceOver labels. None is ticked by the lane.

<!-- /ANCHOR:operator -->

---

<!-- ANCHOR:integrator -->
## Integrator requests

- Merge the six board rows and 22 finding rows for `005-sheets-and-global-search` in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` with the other children's rows without dropping them.
- Update the parent 115 phase map row for `005-sheets-and-global-search` from Planned to Done at code commit 233c9de0cd77740d6010f11d36e84d3cc43bd1f5 and records commit 233c9de0cd77740d6010f11d36e84d3cc43bd1f5.
- Re-render or reconcile the shared action panel and search field component galleries and the screen index after the other parallel children land, because this child changed `MuesliActionPanel`, `MuesliSearchField` and `MuesliListRow` and re-took all 271 pictures at its own head.
- Keep the shared `MuesliListRow` column accessory and stacked subtitle slots when merging child 008 list row changes, and keep the shared `MuesliSearchField` picker keys when merging child 010 field changes.

<!-- /ANCHOR:integrator -->
---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The app, design-system, docs and render changes landed in local commits on branch bd-005 with the packet `Spec:` trailer. The build ran in the bd-005 cache, the gate runs ran in the recovery app cache, and the renders ran in the same cache between code changes and gates. Nothing was pushed and nothing was installed.

<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

- The shared 011 search highlight and `MuesliMatchCount` are consumed by name and no private tint or count copy is recreated.
- The action panel gains an optional bounded height so short panels keep their footer and filter visible without changing existing callers.
- The speaker picker uses the shared boxed search field with a shared picker coordinator, and namesakes need an explicit selection before Return or Assign commits them.
- The review host shows Done only for a finished report while the idle footer owns Cancel and Start review.

<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- The operator manual and VoiceOver checks in `scratch/manual.md` await an installed build and are not ticked.
- The approved boards show a space-less leading ellipsis and a few fixture-specific excerpt lead words while the shared excerpt rule keeps a space after the ellipsis and a 12 character lead, and the Templates board page icon is drawn by the Phosphor stacked-square glyph. These visual differences are recorded in `scratch/side-by-side.md`.

<!-- /ANCHOR:limitations -->
