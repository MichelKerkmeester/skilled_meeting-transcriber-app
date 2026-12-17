---
title: "Implementation Summary"
description: "The 079 public release and licensing packet records the About notices view, resolved license inventory and CI checks in cca6eee6, the UI review fixes in 44ae18e9 and the open operator items. Shared evidence: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the final records commit, which adds the counts later."
trigger_phrases:
  - "public release and licensing implementation summary"
  - "phase 79 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/079-public-release-and-licensing"
    last_updated_at: "2026-12-17T10:30:00Z"
    last_updated_by: "worker"
    recent_action: "Recorded the 2026-12-17 licence layout and SPDX pass (commits b074d23, 0ccf614, e6d14270) in the packet documents"
    next_safe_action: "After the orchestrator pushes and records the landed build, screenshot render and both gate runs, the operator reviews the open UI review items, records the lawyer review L1-L12 and decides T062"
    blockers:
      - "Manual checks in the running app remain with the operator"
      - "Lawyer review L1-L12 and tagged release T062 remain parked in spec.md section 15"
    key_files:
      - "spec.md"
      - "tasks.md"
      - "checklist.md"
      - "scripts/done-check.sh"
      - "LICENSE"
      - "THIRD-PARTY-NOTICES"
      - "app/NOTICE"
      - "scripts/check_licenses.sh"
      - "app/fork/conversion/convention_check.py"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q079-ui-review-records-2026-12-17"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions:
      - "Q1: default taken under the overnight directive, 2026-12-16"
      - "Q2: default taken under the overnight directive, 2026-12-16"
      - "Q3: default taken under the overnight directive, 2026-12-16, revised by the UI review fixes, 2026-12-17"
      - "Q4: default taken under the overnight directive, 2026-12-16"
      - "Q5: default taken under the overnight directive, 2026-12-16"
      - "Q6: default taken under the overnight directive, 2026-12-16"
      - "Q7: default taken under the overnight directive, 2026-12-16"
      - "Q8: default taken under the overnight directive, 2026-12-16"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 079-public-release-and-licensing |
| **Completed** | 2026-12-17 |
| **Level** | 2 |
| **Status** | Implemented within the overnight directive, UI review fixes recorded, licence layout and SPDX pass applied 2026-12-17, manual checks open and lawyer review L1-L12 and T062 parked (spec.md section 15) |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The packet corrected the public release premise and recorded the license inventory, originality analysis, rewrite candidates, release checklist and phased plan. The overnight implementation in `cca6eee6` `feat(app): add About notices view, license inventory and CI checks` added the About notices view, resolved every package and model license in `spec.md` section 4, added `scripts/check_licenses.sh` and the convention and license checks workflow, and updated the About catalog, playbook, changelog and convention docs. Root `LICENSE`, `app/NOTICE`, root `THIRD-PARTY-NOTICES`, SPDX headers, NOTICE path edits and the phase 6 release steps stayed parked for the operator in `spec.md` section 15 at the overnight pass; on 2026-12-17 the operator approved and the worker applied the licence layout and SPDX items below, while the lawyer review L1-L12 and T062 stay parked.

The About screen shows both MIT licenses, the complete acknowledgements list and the notices sheet from one model with parity tests against `Package.resolved` and the bundled license files. The UI review of 2026-12-17 found the fixes below, landed in `44ae18e9` `fix(app): tidy the About licenses, acknowledgements and notices sheet`.
<!-- /ANCHOR:what-built -->

---

## UI review fixes (2026-12-17)

Review commit: `44ae18e9cf1ca6fc2ea48abd8dd6e4d993a00a34` (`fix(app): tidy the About licenses, acknowledgements and notices sheet`) on top of `cca6eee6`. Paths are under `app/muesli-native/` unless named otherwise.

### Findings fixed in 44ae18e9

- Fixed (079-1): About full render height raised from 1430 to 3960 in `tests/muesli-tests/screenshot-reference-render-tests.swift`, with `app/assets/screenshots/screens/index.md` giving 1225x3960.
- Fixed (079-2): `AboutNoticesFocus` carries the sheet target in `sources/muesli-native-app/about-acknowledgements.swift`, and `about-view.swift` uses `.sheet(item:)` so "View notices" opens at the top and "View terms" opens at the model terms through `ScrollViewReader`. The Model terms row button is now "View terms" with the `cpu` icon.
- Fixed (079-3): About lists `aboutPageSections()` from `about-acknowledgements.swift` in `about-view.swift`, with the existing group headings in order, the two entries the Licenses card shows dropped, the now-empty "App and upstream" group left out, and Swift packages drawn as one-line rows with the license on the right. The full detail stays in the sheet and every other entry is listed in About.
- Fixed (079-4): sheet titles in `about-acknowledgements.swift` are in sentence case: "All notices", "Third-party notices", "Skilled Transcriber license" and "Upstream Muesli license". The source-string test expectation in `tests/muesli-tests/about-acknowledgements-tests.swift` became a value test.
- Fixed (079-5): the notices sheet size in `about-acknowledgements.swift` uses `rem(620)` and `rem(520)`, with render cases 23b, 23c and 23d added.
- Fixed (079-6): `about-acknowledgements.swift` binds "Done" to `.keyboardShortcut(.cancelAction)`, so Escape closes the sheet, and Return is no longer bound so the secondary style stays.
- Fixed (079-7): `about-view.swift` and `about-acknowledgements.swift` combine each acknowledgement row into one VoiceOver stop while the sheet's disclosure groups stay separate.
- Fixed (079-8): `about-view.swift` adds `.multilineTextAlignment(.trailing)` on the two Licenses card stacks and `.layoutPriority(1)` on the shared row label so license values wrap right-aligned.
- Fixed (079-9): `about-acknowledgements.swift` loads bundled notice texts once into `@State` in `onAppear` through `bundledNoticeTexts()`.
- Fixed (078-6): About and onboarding share `AppTagline.text` in `sources/muesli-native-app/app-tagline.swift`, read by `about-view.swift` and `onboarding-view.swift`, and the onboarding playbook line is updated in `app/manual-testing-playbook/app-shell/onboarding.md`. The one-line onboarding edit may meet the 078 onboarding worker's changes at merge.
- Fixed (078-7): the About title in `about-view.swift` names the app through `AppIdentity.displayName`: "About Skilled Transcriber".
- Fixed (078-8): the upstream summary in `about-acknowledgements.swift` now reads "The open-source macOS app this fork is based on. MIT license." and the entry appears only in the notices sheet.
- Fixed (078-9): the Coffee button in `about-view.swift` uses the shared secondary `actionButton` on a "Support development" row, with button "Coffee".

### Open and default items

- Default taken under the review-fix pass, 2026-12-17: the "about" full height is 3960, raised from 1430 as an estimate of the regrouped page. Nothing was rendered in the review-fix pass, so the orchestrator's full screenshot render confirms the bottom edge and trims or raises the height (079-1).
- Open for the operator: press Escape in the running app to confirm the notices sheet closes (079-6).
- Open for the operator: run a VoiceOver pass to confirm each acknowledgement row on About and in the notices sheet reads as one stop (079-7).
- Open for the operator: check the Licenses card values wrap right-aligned at a narrow window width, since no narrow render was made (079-8).
- Open for the operator: confirm the re-rendered 36-onboarding-welcome picture after the orchestrator's full screenshot render, since that picture changes with the tagline (078-6).
- Fixed in the integration (`aacc6115`, `about-acknowledgements.swift`, `about-acknowledgements-tests.swift`): the two MIT texts in the notices sheet wrapped every line twice, because their 80 column breaks are wider than the sheet. The sheet now joins the breaks inside each paragraph for display only, the stored texts stay byte for byte, and a test covers the join.
- Open for the operator: `23c-about-notices-license-open` draws the same top of the sheet as 23b, so it does not yet show the Inter entry with its license open. A second scroll pass was tried and taken out again in `ccd3601b` because it did not move the render. The entry focus is used only by this render, so the running app is not affected.

### Tests

- `tests/muesli-tests/about-acknowledgements-tests.swift`: new tests for the About grouping (happy path plus the empty-group edge), the focus scroll anchors, the once-loaded notice texts, sentence-case titles and the upstream summary. Source-string expectations updated.
- `tests/muesli-tests/about-tagline-tests.swift`: title expectation updated and new test that onboarding uses `AppTagline.text`.
- No new suite, so `TEST_FILTERS` is unchanged.

### Docs updated in 44ae18e9

- `app/feature-catalog/app-shell/about-screen.md`
- `app/manual-testing-playbook/app-shell/about-screen.md`
- `app/manual-testing-playbook/app-shell/onboarding.md`
- `app/changelog/v0.1.1.0.md`
- `app/assets/screenshots/screens/index.md`

### Render cases added or changed

- `23-about-full`: height changed to 3960.
- `23b-about-notices`: added, the notices sheet at the top.
- `23c-about-notices-license-open`: added, scrolled to Inter with `fonts/OFL.txt` open.
- `23d-about-notices-model-terms`: added, opened at the model terms.
- `23-about` and `36-onboarding-welcome`: cases unchanged, pictures change with the title, Coffee button and tagline. The `36-onboarding-welcome` picture needs a re-render in the full screenshot set.

### Verification

Shared evidence: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the final records commit, which adds the counts later. The review-fix pass recorded a clean compile with no error lines. Manual checks in the running app remain with the operator.

---

## Licence layout and SPDX pass (2026-12-17)

Applied at the operator's request, in order, with one commit per part:

1. **T010, T011, T013** in `b074d239c7d3a7ea4f5363eb439b031d56b33f26` `docs(app): add the upstream notice and complete the third-party notices`.
   - Root `LICENSE` lines 22-45 append a blank line, `Upstream Muesli MIT License`, a blank line and the verbatim `app/LICENSE` lines 1-21.
   - `app/NOTICE` lines 1, 6, 13, 16, 17, 19 and 57 use the Skilled Transcriber label and `app/` paths only; every copyright line, licence term and attribution is byte-identical.
   - Root `THIRD-PARTY-NOTICES` lists every section 4 component and all 24 `Package.resolved` pins, with pointers to bundled copies and an appendix of verbatim pinned package licence and notice texts. The Cohere, Gemma and MedASR terms are stated factually with pointers and remain for lawyer point L6; no DRAFT label remains.
   - `scripts/check_licenses.sh` asserts `Copyright (c) 2026 Pranav Hari` and a second `Permission is hereby granted` grant in root `LICENSE`, and keeps `app/LICENSE` checked as the upstream-only copy.
   - Evidence: `bash scripts/check_licenses.sh` prints `pins=24`, `notices_source=root`, `notices=complete`, `missing=0`, exit 0.
2. **T020, T021, T022** in `0ccf614430d5086d08b5bba8bee6a1be9598f939` `chore(app): add SPDX licence identifiers to the source files`.
   - All 1,059 tracked `.swift`, `.sh`, `.py`, `.m`, `.h` and `.c` files outside `specs/` gained one `SPDX-License-Identifier` line after the `MODULE:`/`COMPONENT:` header, after a shebang, or at the top where no header exists: `MIT` 1,025 files, `Apache-2.0` 33 files and `ISC` 1 file (`ai-icon.swift`, whose provenance header names the Lucide ISC/MIT notices). The icon generator template emits the ISC line.
   - Every existing line stayed byte-identical: `git diff --numstat` shows 0 deletions for every source file and every added line matches the SPDX pattern (1,058 added lines across the 1,057 source files besides the checker and test edits).
   - `app/fork/conversion/convention_check.py` gains the `spdx-missing` rule with expected identifier per path, one-line requirement, ordering and output count; `app/fork/conversion/test_convention_check.py` gains fixtures and line assertions. Evidence: `python3 -m unittest test_convention_check` runs 70 tests OK; full discovery runs 118 tests OK; `python3 -I app/fork/conversion/convention_check.py app` prints `header-missing=0`, `spdx-missing=0`, `comment-lowercase=0`, `comment-trailing=0`, `comment-issue-id=0`, `comment-history=108 (advice)`, `files=1037 skipped=12`, `violations=0` and exits 0.
   - `logic_diff.py` was retired by `076` and is not in the tree; the 0-deletion diff, the convention checker and the catalogue anchors prove the comment-only pass.
3. **Feature catalog anchors** in `e6d14270dc11295699efbc8808aca328d9ced746` `docs(app): repoint the feature catalog anchors after the SPDX lines`.
   - Before the SPDX pass `python3 -I app/fork/conversion/check_catalog_anchors.py --catalog app/feature-catalog --root app` printed `entries=276 anchors=991 violations=0`, exit 0.
   - After the SPDX lines shifted source lines it reported 986 symbol findings (`violations=986`, exit 1). All 986 anchors in 276 entries were repointed one line down; the checker prints `entries=276 anchors=991 violations=0`, exit 0 again.

`app/LICENSE`, every third-party license file and `DCO` stayed unchanged. The lawyer confirmation list L1-L12 and the tagged release T062 stay parked in `spec.md` section 15.
