---
title: "Tasks: Phase 1: Token tiers"
description: "Outline task list for phase 1 of the Skilled Transcriber component library. Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "Skilled Transcriber token tiers tasks"
importance_tier: "normal"
contextType: "planning"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 1: Token tiers

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`A` is `transcriber-app/native/sources/native-app`. `T` is `transcriber-app/native/tests/transcriber-tests`. `C` is the clone cache `~/Library/Caches/transcriber-fork-recovery-ct`. `W` is `~/transcriber-recovery/ct-work`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the parent research and this spec (`../research.md`, `spec.md`). Verify: the parent spec's "Operator decisions" answers folder layout (design-system subfolder), catalog (render sheet plus debug screen), enforcement (ratchet) and off-scale values ("add few roles, snap rest"); the exempt-surface and switch decisions stay at the research recommendation.
- [x] T002 Render the screenshot reference set before any change (`T/screenshot-reference-render-tests.swift`). Verify: `scratch/render-before.log` at base `c2c8f05` printed `SCREENSHOT-RENDER wrote 149 pictures` and `Test run with 1 test in 1 suite passed after 441.737 seconds`. The earlier `W/render-before.log` run wrote 143 pictures and passed.
- [x] T003 [P] Rerun the measured-behavior commands in `spec.md`. Verify: `grep -cE "static let [A-Za-z]+Hex = 0x" theme.swift` printed 24 before the move; the same pattern now matches only `design-system/tokens/palette.swift`, whose 20 unique values serve the 26 semantic hex names, and `contentsOfDirectory` at `ui-polish-convention-tests.swift:67` is replaced by `subpathsOfDirectory`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T004 Add `TranscriberPalette` and alias the hex constants (`A/design-system/tokens/palette.swift`). Verify: `nice -n 10 swift build` from `transcriber-app/native` printed `Build complete! (186.19s)` and exit 0; `rg -n 'Hex = 0x' A` lists only `design-system/tokens/palette.swift`.
- [x] T005 Add the missing semantic roles (`A/design-system/tokens/theme.swift`). Verify: `rg -n 'paneTitle|controlHeight|compactControlHeight|hairline|iconSmall|iconMedium|iconLarge'` prints each role; `TranscriberTokenTierTests` checks 28, 22, 1, 12, 14 and 16 at actual size. `PageTitle`, `PageHeader` and `transcriberPage` moved to `A/page-layout.swift`.
- [x] T006 Make the convention readers recursive (`T/ui-polish-convention-tests.swift`). Verify: a planted `design-system/tokens/ratchet-probe.swift` with `.buttonStyle(.bordered)` failed the suite with `design-system/tokens/ratchet-probe.swift:6: .buttonStyle(.bordered)`; after removal `Test run with 13 tests in 1 suite passed`.
- [x] T007 Write the baseline (`T/design-system-baseline.tsv`). Verify: the rows sum to font 412, radius 75, padding 343, spacing 446 and color 32, total 1308 over 72 files. The same count on the pre-change tree `HEAD` is 1308, so this change adds none; `../research.md` section 2.4 measured 1299 at `dd126b6`, and the 9 later literals belong to screens that landed since. The file is excluded in `Package.swift` so SwiftPM treats it as data. Follow-up: the baseline TSV is 5 literals behind main, and `scripts/done-check.sh` pins 1308. Packet 061/006 recaptures it before its ratchet test.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T008 Run the suite (`transcriber-app/native`). Verify: `swift test --filter 'TranscriberModeStyleTests|TranscriberColorRolesTests|TranscriberTokenTierTests|UIPolishConventionTests'` printed `Test run with 36 tests in 4 suites passed` and the token suite alone printed 3 tests passed. Earlier gate tries in the clone failed only MeetingHookRunner, Dictionary CLI write, Dictionary external change and StreamingVadController under machine load 10 to 26. The same suites pass alone and the unpatched base fails the same way under the same load. The final gate ran twice on landed commit `5056175` without nice: `scratch/gate1.log` and `scratch/gate2.log` each report `Test run with 2321 tests in 213 suites passed` and end `gate exit=0`, head-bound to `5056175330456727e24473ff7fe1d9bb581b402f`. One load-induced failed try preceded gate run 1.
- [x] T009 Render the reference set again and compare (`transcriber-app/assets/screenshots/`). Verify: `scratch/render-after.log` at head `5056175` printed `SCREENSHOT-RENDER wrote 149 pictures` and passed. `scratch/render-compare-pixels.log` printed `pictures=149 differing=0 known_moving=0 unapproved=0`, with `pixel_identical=149`. The byte compare in `scratch/render-compare-bytes.log` flags all 149 only because each PNG embeds the display ICC profile, which changed between runs. Pixels and every other metadata field are identical. The earlier 143-picture run had `unapproved=0` with two known moving shots. No re-rendered picture was committed.
- [x] T010 Update component pages, catalogs, playbooks and the pending app changelog (`transcriber-app/design-system/components/`, `transcriber-app/changelog/`). Verify: `mapping.md` section 8 names the three tiers and the seven new roles, the design-system README and `feature-catalog/app-shell/theme.md` describe the tiers, the moved file paths in `zoom.md`, the catalog, the app sources README and the components index point at the new files, and `transcriber-app/changelog/v0.8.6-fork.1.md` carries the pending line. `DESIGN.md` needed no edit because no role name changed.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Every P0 requirement in `spec.md` passes its acceptance check
<!-- /ANCHOR:completion -->

---

## Hand-back

- [x] Release build: `scratch/build.log` line 2 carries `head=5056175330456727e24473ff7fe1d9bb581b402f` and the log prints `ok    .../stage/Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata`, exit 0. The first clone attempt stopped on module caches copied from another cache path; after removing the release module caches it rebuilt clean.
- [x] Patch: `scratch/token-tiers.patch` (59,754 bytes) applies to `main` at `1dde569` with a temporary index and `git apply --cached --check`, exit 0. Landed as commit `5056175` on origin/main (fork) and mirrored as `7f722acb8` in AI Systems, both pushed.
- [x] Review fix: the DeepSeek review in `scratch/ds-q061/review.md` said FIX FIRST for the stale `renames.json` path and drifted catalog line numbers. A DeepSeek high worker fixed both and added `TranscriberTokenTierTests` to the `fork.sh` TEST_FILTERS. The orchestrator spot-checked the result, which is recorded in `scratch/ds-q061-fix/`.
- [x] Hidden install: installed on 2026-12-16 at 20:52 local after a no-recording check (watchdog self-test idle, no audio file open, latest meeting completed). `codesign --verify --deep --strict` passed, the installed binary byte-matches the staged build, and `transcriber-cli info` answers. Backups are stamped `2026-12-16-2052`, with paths in `scratch/install.log`.
- [x] Packet check: `validate.sh <this folder> --strict` printed `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED`.
- [x] Outcome check: `scripts/done-check.sh` printed 15 OK rows and exit 0.

## Closing Alignment

- [x] CHK-092 [P1] After this work lands, run `/local-skilled-alignment` report-only from the repository root on the landed commits, once the sk-code alignment work has taught the command and the comment checker Swift (see 075-sk-code-alignment, CHK-091). Fix or record every P0 and P1 finding, and keep the report path in implementation-summary.md. Operator decision 2026-12-14. Verify: report-only run `20261216T195245Z` on `5056175` recorded in `scratch/alignment-report.md`: pass 4, fail 1, P0 0, P1 0. The one failure is P2 `S13-env-tokens` because the fork has no `.env.example`. The same failure appears in the earlier `20261216T181426Z` run, so it predates this packet. No P0 or P1 finding to fix, and the report path is in implementation-summary.md.

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `../research.md`
<!-- /ANCHOR:cross-refs -->
