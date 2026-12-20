---
title: "Implementation Summary: Phase 011 component library and search highlight"
description: "The component-library foundation landed at commit 8b235528 with 340 files changed against f23078e0: the shared MuesliSearchHighlight component and logic with explicit range and attributed content input, the searchHighlight theme role, the one MuesliMatchCount style, chart, warning and focus ring tokens, DESIGN.md with the app pointer, one component folder per component with relative symlinks and dedicated galleries, extended catalog tests, the four board ledger rows at e66a8b65 and the docs, renders and verification records."
trigger_phrases:
  - "component library and search highlight implementation summary"
  - "phase 011 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/115-design-review-wave/011-component-library-and-search-highlight"
    last_updated_at: "2026-12-19T11:15:00Z"
    last_updated_by: "design-011"
    recent_action: "Clarified the foundation commit provenance and task evidence in the packet records"
    next_safe_action: "Hand the names in scratch/handoff-011.md to children 001 to 012"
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
      session_id: "design-011-build-2026-12-19"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions:
      - "Shared search highlight treatment: textPrimary at medium weight on the searchHighlight background role"
      - "Chart roles: chartGrid, chartAxisLabel, chartCrosshair, chartSeries and chartSequential1 to chartSequential5 from the app palette"
      - "Component folders: one folder per component with relative Swift source and gallery symlinks and dedicated gallery renders"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary: Phase 011 component library and search highlight

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Status

Done: closed on 2026-12-19 in the design lane at commit 8b2355280938b12866e7895fb9b0b1e15bbcfb0c with the wave parent test floor met. Commit 8b235528 changes 340 files against f23078e0 and carries the whole foundation. Manual checks in the running app and VoiceOver checks are deferred to the operator. The shared foundation, four boards and component library are built and proven. The partial board card layouts and remaining Medium and Low audit gaps are named in the Recorded gaps section and in `scratch/findings-coverage.md`.

<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What was built

### Shared search highlight and count style

- `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-highlight.swift:43` defines `MuesliSearchHighlightLogic` with `terms(in:)`, `ranges(in:terms:)`, `ranges(in:explicit:)`, `attributed(_:terms:font:background:)`, `attributed(_:ranges:font:background:)`, `highlighted(_:terms:background:)`, `highlighted(_:explicitRanges:background:)`, `matchRanges(in:terms:)` and `occurrenceCount(in:terms:)`. `MuesliSearchHighlight` at line 215 is the SwiftUI view. The one treatment is `textPrimary` medium weight on `MuesliTheme.searchHighlight`.
- `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift:307` replaces the old search match pair with `searchHighlightOpacity` and `searchHighlight` at line 308. The exported token file `app/design-system/tokens/tokens.json` carries `searchHighlight` and no old search match keys.
- `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift:47` keeps `MuesliMatchCount` as the single count formatter with `1 match` and `N matches`. The file is unchanged from f23078e0 (blob `c299eb88`) and already carried `MuesliMatchCount` at the lane start. `app/muesli-native/sources/muesli-native-app/activity-list-layout.swift:99` uses `MuesliMatchCount.accessory`.
- `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift:95` adds title highlights, keeps subtitle highlights and adds an optional excerpt line and excerpt highlights, each built through `MuesliSearchHighlightLogic.attributed` at lines 184, 191 and 196. `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-field-style.swift:93` and `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-editable-table.swift:77` keep and document the `restingText` hook for shared highlight output. The header-only root pointer `muesli-inline-table.swift` was deleted in the review fix.
- The shared highlight is the only excerpt implementation: `global-search-panel.swift` no longer defines `SearchExcerptHighlight`, and the global search, Dictionary, People, meeting detail bubble, chat response, chat find, settings results and settings shortcut rows call `MuesliSearchHighlightLogic` directly. `MeetingChatView.highlighted` in `meeting-chat-response-view.swift` delegates to `MuesliSearchHighlightLogic.highlighted`. `MuesliSearchHighlightTests.componentIsShared` rescan all app sources for the retired symbol.
- `app/muesli-native/tests/muesli-tests/muesli-search-highlight-tests.swift:13` declares `@Suite("Muesli search highlight")` with `struct MuesliSearchHighlightTests` at line 14. It pins foreground, medium weight, background role, case and diacritic matching, joiner variants, merged ranges, explicit ranges, attributed content with links and styles, grapheme and emoji boundaries, truncated FTS snippets, no match, clearing, route parity and singular and plural count wording. `scripts/fork.sh:284` registers the suite and the old `search-excerpt-highlight-tests.swift` is deleted.

### Tokens and DESIGN.md

- `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift:354` adds `warningTintRest` and `warningBorder`, lines 361 to 370 add `chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries` and `chartSequential1` to `chartSequential5`, and lines 119, 120, 471 and 472 add the shared `focusRingWidth` 2 and `focusRingGap` 2 metrics. All are exported in `app/design-system/tokens/tokens.json`.
- `app/design-system/DESIGN.md` is the canonical app style reference with dark theme rules, token tiers, type scale, spacing, radii, motion including the exact bklit values (1100 ms, 450 ms, 900 ms, 1.4 s, stiffness 300, damping 30, damping 20 with 120 ms delay, 500 ms and `accessibilityReduceMotion`), component tiers, folder and gallery rules, the shared search highlight and the review contract. `app/DESIGN.md` is the relative pointer and `app/README.md` links it.
- `app/design-system/styles/mapping.md` carries an appendix for the chart, warning and focus roles.

### Component folders, galleries and catalog tests

- Every component in `app/design-system/components.json` has one folder `app/design-system/components/<slug>/README.md` with the five headings preserved, a relative symlink to its real Swift source in `app/muesli-native/sources/muesli-native-app/design-system/<tier>/`, a relative symlink to its dedicated gallery PNG and the embedded gallery and source links in the README. 60 manifest components have 60 unique gallery names. Nineteen legacy implementations moved into the design system tier folders and their calls, tests and manifest paths were updated.
- The three orphan flat pages `keyed-segments.md`, `segmented-switch.md` and `setting-row.md` were removed and reconciled out of the index and catalogue. `app/design-system/README.md` has the `#### Search highlight` entry, `app/design-system/muesli-design-system.html` has `id="search-highlight"` and component folder links, and the component index and contact sheet now list 85 component PNGs (60 dedicated galleries and 25 extra shared sheets). `scratch/build_component_index.py` regenerates both.
- New dedicated galleries were rendered for `search-highlight`, `selection-plate`, `list-row`, `avatar-stack`, `icon`, `stored-icon`, `context-menu`, `overlay-dismiss-layer`, `slider`, `sort-chip`, `columns-browser`, `path-bar`, `form-section-header`, `callout`, `tag-group`, `popover-title`, `pull-down-button`, `menu-trigger` and `panel-button`, alongside the re-rendered board surfaces.
- `app/muesli-native/tests/muesli-tests/design-system-catalog-tests.swift` enforces the actual atom, molecule and organism folder classification, exact folders, five headings, relative symlink target and resolution, image decode, embedded gallery and source links, index and contact sheet coverage, and rejection fixtures for escaped, swapped, dangling, orphan, duplicate-placeholder and missing entries.

### Boards and shared component changes

- Recording alerts board: `app/muesli-native/sources/muesli-native-app/meeting-discard.swift:46` holds the board copy and outcome lines, `app/muesli-native/sources/muesli-native-app/today-card-action.swift:156` names Stop and process with the hint line at line 159, and `app/muesli-native/sources/muesli-native-app/muesli-recording-confirmation.swift:47` puts Return and Escape on Cancel and Command Delete on the coral action, with the keep-notes checkbox hidden for processing discards.
- Capture mode board: `app/muesli-native/sources/muesli-native-app/meeting-capture-mode-control.swift:90` holds the pending message and refusal copy and line 153 adds retry, line 169 fills the trailing source detail and lines 184 and 189 expose the notice copy. `app/muesli-native/sources/muesli-native-app/floating-meeting-transcript-panel.swift:401` shows the confirmed mode, trailing source and progress or warning notice with Retry above the transcript. `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-notice.swift:12` adds the warning style at line 60 and the panel action at line 136. The misleading amber triangle was removed from the meeting page capture header.
- Button states board: `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-button-style.swift:181` draws the shared 2 pt accentText ring outside the 2 pt gap through the zoom-aware metrics, line 223 uses one `textTertiary` disabled ink, line 267 uses `surfacePrimary` for disabled fills and the hover and press overlays follow the board values. The floating glass button uses the same ring metrics. `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-text-button.swift` and `muesli-icon-button.swift` use disabled `textTertiary` once.
- Fields and editors board: `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-field-style.swift:39` draws simultaneous focus and invalid edges and line 50 adds `MuesliFieldValidation` with the playback speed and draft notes messages and corrected confirmations. `app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift:1362` shows the validation summary and line 1366 renders each validator diagnostic once, including the nearest allowed placeholder suggestion for an unknown tag.
- Tests updated and added in `meeting-discard-tests.swift`, `meetings-list-layout-tests.swift`, `meeting-capture-mode-control-tests.swift`, `design-system-atom-tests.swift`, `design-system-molecule-tests.swift`, `muesli-search-highlight-tests.swift` and `design-system-catalog-tests.swift`.

### Docs and records

- Updated `app/feature-catalog/app-shell/theme.md` and `app/feature-catalog/search-and-insights/global-search.md`, re-pointed moved feature catalog anchors, and kept the known agent-terminal row as the one catalog violation baseline.
- Updated `app/changelog/v0.1.1.0.md` and `app/changelog/README.md`, `app/ARCHITECTURE.md` and `app/muesli-native/sources/muesli-native-app/README.md`.
- Checkers: `check_catalog_anchors.py` entries=280 anchors=1114 violations=1 (the known agent-terminal row), `check_playbook_scenarios.py` scenarios=280 entries=280 violations=0, `convention_check.py` violations=0, `check_readme_images.py` readme_images=15 missing=0 unlisted=0 moving=0 stale=0 RESULT: PASS.

### Review round 2 fixes

- Retired `SearchExcerptHighlight` from `global-search-panel.swift` and repointed every call site in global search, Dictionary, People, meeting detail, chat find, settings sections and settings windows to `MuesliSearchHighlightLogic`. `MeetingChatView.highlighted` in `meeting-chat-response-view.swift` delegates to `MuesliSearchHighlightLogic.highlighted` so plain and attributed answer paths share the joiner-aware matching. `MuesliSearchHighlightTests.componentIsShared` rescans app sources for the retired symbol.
- `floating-meeting-transcript-panel.swift:409` uses `MuesliTheme.fixed.rem(6)` for the capture mode dot.
- Deleted the header-only `muesli-inline-table.swift` pointer, removed its convention allowlist and baseline entries, and updated the layout comment, `muesli-design-system.html`, `styles/mapping.md`, `scripts/done-check.sh` and the packet records to name `design-system/organisms/muesli-editable-table.swift`.
- `app/design-system/DESIGN.md` scopes the remaining child-owned adoption to children 001 to 010.

### Review round 3 fixes

- The shared focus ring consumes `m.focusRingWidth` and `m.focusRingGap` directly in `design-system/atoms/muesli-button-style.swift:181` and `design-system/atoms/muesli-floating-glass-button-style.swift:43`, so the zoom-scaled theme metrics are applied once and the ring stays 2 pt at actual size and 2 times the zoom factor elsewhere. `DesignSystemAtomTests.focusRingScalesOnce` pins the metrics and rejects wrapping the theme role in `m.rem`.
- `design-system-convention-tests.swift:50` includes the `design-system/atoms`, `molecules` and `organisms` tier folders in `mainWindowSources`, `design-system-baseline.tsv` carries the moved component rows under their relative paths with the restored `design-system/organisms/muesli-editable-table.swift` rows and the new tier rows, and the plain allowlist names the tier paths with reasons. `DesignSystemConventionTests.designSystemTierSourcesStayCounted` pins the tier scan. The card and badge recipe checks still guard page sources outside the design system.
- `meeting-templates-view.swift` removes the duplicate unknown tag block and the fixed attendees replacement, so the validator diagnostic rendered at line 1366 names the offending token and its nearest allowed placeholder once. `MeetingTemplatesPageTests.saveValidationGatesSave` pins the `{{titel}}` to `{{title}}` suggestion.
- `meeting-capture-mode-control.swift` drops the unused static pending title. The floating panel Retry now calls the controller through `onRetryCaptureMode`, and `muesli-controller.swift:9882` retries through `MeetingCaptureModeSwitchState.retry(active:)` in `completeActiveMeetingCaptureModeSwitch`, so the state owns the retry transition for the floating panel and the notch.
- `design-system/molecules/muesli-search-highlight.swift` drops the declaration-narrating doc lines and keeps the durable matching and preservation reasons.
- Editing the shared controller, templates host and capture control shifted source lines, so the feature catalog anchor rows for `muesli-controller.swift`, `meeting-templates-view.swift`, `meeting-capture-mode-control.swift` and `floating-meeting-transcript-panel.swift` were repointed to the current lines and the catalog checker returned to its one known agent-terminal baseline.

### Review round 4 fixes

- Tier direction: `design-system/organisms/muesli-sort-chip.swift`, `muesli-date-field.swift`, `muesli-person-card.swift`, `muesli-side-panel.swift`, `muesli-setting-control.swift` and `muesli-setting-row.swift` moved out of atoms and molecules so no atom or molecule names an organism type. `design-system/atoms/muesli-avatar.swift:15` owns the initials helper it previously borrowed from `MuesliListRow`. `design-system/molecules/muesli-list-row.swift:107` takes its avatar slot as a type-erased `AnyView` and `MuesliListMetrics.avatarRowHeight` at line 29 keeps the row height, so the molecule no longer names the browser's person views. `design-system/molecules/muesli-menu-label.swift:29` owns its chevron metric so it stays a molecule.
- `app/muesli-native/tests/muesli-tests/design-system-catalog-tests.swift:291` adds `dependenciesStayDownward` over `tierSources()` at line 100, asserting every atom has no molecule or organism dependency and every molecule has no organism dependency. The search-highlight assertion remains.
- Folders, links and docs follow the moves: `app/design-system/components.json`, seven component folder source symlinks and README source links, `app/assets/screenshots/components/index.md`, the `app/design-system/DESIGN.md` molecule example, `app/feature-catalog` rows and anchors, `app/ARCHITECTURE.md`, `design-system-baseline.tsv`, the convention allowlists and the molecule tests carry the organisms paths. The screen and component index `Head` lines bind to `6f58998a1c8381110079af303ea3294d8147c53b`.
- Token hygiene: `MuesliMetrics.spacing2` at `muesli-theme.swift:98` and `MuesliTheme.spacing2` at line 493 are exported in `tokens.json` and pinned by `DesignTokenExportTests`, `MuesliMetricsTests` and `MuesliZoomGlobalTests`. `design-system/molecules/muesli-notice.swift:149` uses the role and its baseline spacing row returns to the pre-change count of 4. `design-system/atoms/muesli-field-style.swift:42` and `design-system/atoms/muesli-button-style.swift:191` use `MuesliTheme.hairline`. The unused `playbackSpeedCorrected` constant is deleted.
- Records: `spec.md:315` REQ-F05 and section 4.6 from line 343 record that 011 repointed the compile-time `SearchExcerptHighlight` references and removed the local enum, while children 001, 004, 005, 009 and 010 still own surface adoption and remaining private helpers. `scripts/done-check.sh:2` no longer names a phase number.

<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:verification -->
## Verification evidence

### Commit provenance

The branch `bd-011` starts at `f23078e00f3379e24d65f1440ee0b766f40ff75d`. Commit `8b2355280938b12866e7895fb9b0b1e15bbcfb0c` adds the whole foundation. `git diff --shortstat f23078e0..8b235528` prints `340 files changed, 3986 insertions(+), 1390 deletions(-)`. The 340 paths include 38 Swift sources outside `app/design-system/components`, 60 component folder Swift symlinks, 18 test files under `app/muesli-native/tests`, `scripts/fork.sh`, `app/design-system/components.json`, 37 renders and the docs. `git diff --name-only 8b235528..e66a8b65` lists only the six records files and `git diff --shortstat 8b235528..e66a8b65` prints `6 files changed, 17 insertions(+), 17 deletions(-)`. The round 1 review commit changes packet records only.

`git diff --numstat f23078e0..8b235528` and `git ls-tree` show the named foundation files:

| Path | Blob at f23078e0 | Blob at 8b235528 | Delta |
|------|------------------|------------------|-------|
| `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` | `113ff495` | `42c38811` | 32 additions, 3 deletions |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift` | `597a1877` | `40992578` | 28 additions, 3 deletions |
| `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-button-style.swift` | `a708f584` | `3be6019c` | 27 additions, 16 deletions |
| `app/design-system/DESIGN.md` | absent | `24e33a19` | 164 additions |
| `app/design-system/tokens/tokens.json` | `9fd1775f` | `ae2c5d67` | 59 additions, 2 deletions |

Two paths named in the task plan are unchanged from f23078e0 because they already carried the contract at the lane start. `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift` keeps blob `c299eb88` and `enum MuesliMatchCount` at line 47. `app/muesli-native/sources/muesli-native-app/muesli-control-styles.swift` keeps blob `5b66e528` and already carries `MuesliControlShape.capsule` at line 56 and `muesliSelectionOutline` at line 172. `git diff --numstat f23078e0..8b235528 -- <path>` is the direct check for any path.

- Build: `scratch/build.log` carries `head=8b2355280938b12866e7895fb9b0b1e15bbcfb0c`, the fork ok line with signature, `com.muesli.app`, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, and `build exit=0`.
- Gate runs: `scratch/gate1.log` and `scratch/gate2.log` both passed with zero failures, equal counts of 3239 tests in 299 suites at or above the 3182 floor, with `DESIGN-SYSTEM-MANIFEST parity: 0 finding(s)`, `DESIGN-SYSTEM-MANIFEST unlisted: 0 finding(s)`, `Suite "Muesli search highlight" passed`, `Suite "Design system manifest" passed` and `Suite "Design token export" passed`. The round 3 fix head `40b8d0f04ea3027eec1639de3d0e598cd105950e` carries both passing runs.
- Renders: `scratch/render.log` has `head=40b8d0f04ea3027eec1639de3d0e598cd105950e`, `SCREENSHOT-RENDER wrote 1 pictures` for the changed `57b-templates-validation-error` screen, `render exit=0` and no recorded issue. The component gallery files retain their earlier pixels. `check_set.py` on `app/assets/screenshots` printed `pngs=271 linked=271 missing_links=0 unlinked=0`, `contact_sheet_images=271 contact_sheet_missing=0`, `blank=0` and `RESULT: PASS`.
- Side-by-side check: `scratch/side-by-side.md` has the Recording, Capture, Buttons and Validation rows with board paths, re-rendered gallery paths, checked differences and Pass decisions.
- Board ledger: `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` has four complete rows for child `011-component-library-and-search-highlight` for Recording, Capture, Buttons and Validation with source and render SHA-256 hashes, 1200 by 900 viewport, bound code SHA `40b8d0f04ea3027eec1639de3d0e598cd105950e`, Pass decisions and fixes covering all 4 board requirements and all 67 findings.
- Done-check: `scratch/done-check.log` reports OK for all automated legs 1 to 9. The only FAIL lines are the unchecked operator Manual and VoiceOver rows in `scratch/manual.md`.
- Validator: `scratch/validate.log` from `validate.sh <packet> --strict --no-recursive` prints `RESULT: PASSED`.
- Round 2 fix verification reruns the fork build and both gate runs at the fix head with zero failures, equal test counts at or above the 3182 floor, the manifest parity and unlisted findings at zero and the done-check automated legs passing.
- Round 4 fix verification: `scratch/build.log` carries `head=51e707a60d52471e03f6a713f54f99e1d9cd9df9`, the fork ok line and `build exit=0`. `scratch/gate1.log` and `scratch/gate2.log` carry the same head and both passed with zero failures and equal counts of 3240 tests in 299 suites at or above the 3182 floor, with `DESIGN-SYSTEM-MANIFEST parity: 0 finding(s)` and `DESIGN-SYSTEM-MANIFEST unlisted: 0 finding(s)`. `scratch/render.log` carries `head=e197b74979a8fac000f378467b7e44670a29f8da`, `SCREENSHOT-RENDER wrote 23 pictures` to the scratch render folder, `render exit=0` and no recorded issue. The 23 fresh drawers repeat the tracked gallery pixels except `people-parts.png`, whose 2 pixel height difference predates this fix and is left in its tracked picture. `check_set.py` on `app/assets/screenshots` prints `pngs=271 linked=271 missing_links=0 unlinked=0`, `contact_sheet_images=271 contact_sheet_missing=0`, `blank=0` and `RESULT: PASS`. The four 011 board ledger rows bind `code_sha` to `51e707a60d52471e03f6a713f54f99e1d9cd9df9`. `scratch/done-check.log` reports OK for automated legs 1 to 9 and FAIL only for the unchecked operator Manual and VoiceOver rows. `scratch/validate.log` prints `RESULT: PASSED`.

<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:gaps -->
## Recorded gaps

These are recorded honestly in `scratch/findings-coverage.md` and correspond to the partial notes in the acceptance criteria Waiver column. The shared components, copy, models, tokens and tests needed by children 001 to 012 are in place. The following visual or host gaps remain for follow-up:

- The Recording and Validation sheets keep the AppKit NSAlert and existing form host layouts rather than new static 520 by 342, 520 by 406, 520 by 206, 536 by 308 and 1104 by 230 card frames.
- The six-column Button states matrix is represented by the existing gallery specimens rather than a rebuilt board sheet, and the icon button toggle glyph, date field and calendar, settings row chevron and failure placement, dictionary Add tag keyboard exposure, segmented disabled selection, sidebar sizes, overlay populated entries, meeting and folder rows, tile grid, people parts, list screen fixture, player controls and most Low polish items remain open as listed in `scratch/findings-coverage.md`.
- The Dictionary and People term extractors and the legacy results `snippetText` stay for their owning children 004 and 005 to delete, as the parent consumer ledger assigns. The retired `SearchExcerptHighlight` enum and the chat `highlighted` implementation already route through the shared component.

<!-- /ANCHOR:gaps -->

---

<!-- ANCHOR:operator -->
## Operator-only manual checks

The operator rows are in `scratch/manual.md` and are not ticked by the lane: Tab focus rings on buttons and raised surfaces, the recording and discard sheets, capture refusal and Retry announcing once, field and editor error associations and VoiceOver reading, search highlight and match count reading across surfaces, and the changed component keyboard paths with Command-K and MuesliActionPanel.

<!-- /ANCHOR:operator -->

---

<!-- ANCHOR:integrator -->
## Integrator requests

- Merge the four 011 rows in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` with the other children's rows without dropping them.
- Update the parent 115 phase map row for `011-component-library-and-search-highlight` from Planned to Done at commit `8b2355280938b12866e7895fb9b0b1e15bbcfb0c`.
- Note that nineteen legacy component Swift files moved into `app/muesli-native/sources/muesli-native-app/design-system/atoms`, `molecules` or `organisms` (`muesli-icon`, `muesli-form-parts`, `muesli-segmented-control`, `muesli-underline-tabs`, `muesli-toolbar-tabs`, `muesli-stepped-slider`, `muesli-item-context-menu`, `muesli-inline-table`, `muesli-tile-grid`, `muesli-slider`, `muesli-sort-chip`, `meetings-folder-browser`, `muesli-person-card`, `muesli-menu-panel`, `muesli-date-field`, `sidebar-view`, `dashboard-sidebar-overlay`, `muesli-overlay-dismiss-layer`, `muesli-side-panel`). Children 004, 007, 008 and 010 read and edit some of these files, so their plans should use the new paths. The round 4 fix also moved `muesli-sort-chip.swift`, `muesli-date-field.swift`, `muesli-person-card.swift`, `muesli-side-panel.swift`, `muesli-setting-control.swift` and `muesli-setting-row.swift` into `design-system/organisms`, and the child 008 plan cells that name `design-system/molecules/muesli-sort-chip.swift` should read `design-system/organisms/muesli-sort-chip.swift`.
- The parent and child docs that cite flat `app/design-system/components/<name>.md` pages should point at `app/design-system/components/<name>/README.md`.

<!-- /ANCHOR:integrator -->
---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The shared design-system foundation, the four board copy and state fixes, the component folder conversion, the dedicated gallery renders, the docs and the first packet records landed in commit 8b235528 on branch bd-011. Commit e66a8b65 aligned the remaining packet records and board ledger rows. Each commit carries the packet Spec trailer. The build ran in the bd-011 cache, the two gate runs ran in the recovery app cache, and the render ran in the recovery app cache between the build and the gates.

<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

- One shared search highlight is named `MuesliSearchHighlight` with pure logic in `MuesliSearchHighlightLogic`, one theme role `searchHighlight` and one `MuesliMatchCount` wording.
- Chart roles and the sequential scale come from app palette primitives only, never an external chart hue.
- Legacy component implementations moved into the design-system atoms, molecules and organisms folders so every component folder relinks to real code inside the design system while the real Swift files stay tracked compiler inputs.
- Every component has one unique dedicated gallery PNG, and the earlier shared sheets remain as indexed extras.
- The four approved boards drive the shared component copy, keyboard roles, focus ring metrics and validation messages, with AppKit alert and form host differences recorded in `scratch/side-by-side.md`.

<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- The operator manual and VoiceOver checks in `scratch/manual.md` await an installed build and are not ticked.
- Custom static card layouts for the Recording and Validation sheets, the rebuilt six-column Button matrix and the remaining Medium and Low component polish findings are listed as partial or open in `scratch/findings-coverage.md`.
- Old private search highlight helpers outside the design system remain for children 001 to 010 to delete as the parent consumer ledger assigns.

<!-- /ANCHOR:limitations -->
