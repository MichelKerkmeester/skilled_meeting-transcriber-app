---
title: "Tasks: Phase 79: public-release-and-licensing"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "public release and licensing tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 79: public-release-and-licensing

<!-- SPECKIT_LEVEL: 2 -->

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

`L` is logic work (DeepSeek). `V` is visual work (Opus medium), used only
when phase 3 or 5 builds the About or UI change. `A` is `app/muesli-native` in
the live flattened tree (product name Skilled Transcriber). Paths in this file
are written for the settled tree under `app/`. Tasks T002, T003, T030, T032 and
the static CI job are implemented in the overnight pass; T010, T011, T013 and
T020 to T022 were applied on 2026-12-17 at the operator's request with the
evidence below; the lawyer review L1-L12 and T062 stay parked in `spec.md`
section 15, and the rest wait for the operator or phase 6.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-0 -->
## Phase 0: Inventory and visibility check

- [ ] T001 L Confirm repository visibility and baseline (`specs/system/010-app-fork-improvements/079-public-release-and-licensing/spec.md`). Verify: `gh repo view MichelKerkmeester/meeting-transcription-agent-cli-skill --json visibility` prints `PUBLIC`, and `git rev-list --count HEAD` prints `189` on the live 2026-12-17 tree (153 was the 2026-12-14 baseline).
- [x] T002 L Read every package pin, bundled license file, LocalVQE/ggml runtime and model card and fill every UNKNOWN row (`specs/system/010-app-fork-improvements/079-public-release-and-licensing/spec.md` section 4). Verify: each package in `app/muesli-native/Package.resolved` and each model has a named license and source.
- [x] T003 L Record operator answers to Q1 to Q8 and the lawyer review timing (`specs/system/010-app-fork-improvements/079-public-release-and-licensing/spec.md` section 13). Verify: each question has a dated answer or a named default.
<!-- /ANCHOR:phase-0 -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: License layout and THIRD-PARTY-NOTICES

- [x] T010 L Create one top-level `THIRD-PARTY-NOTICES` from the inventory with full license and NOTICE texts or pointers and Apache 4(b) change statements (`THIRD-PARTY-NOTICES`). Applied 2026-12-17 at the operator's request: commit `b074d23` `docs(app): add the upstream notice and complete the third-party notices`. Verify: `bash scripts/check_licenses.sh` prints `pins=24`, `notices_source=root`, `notices=complete`, `missing=0`, exit 0; the Cohere, Gemma and MedASR terms are factual pointers and stay with lawyer point L6.
- [x] T011 L Add the upstream MIT notice block verbatim to root `LICENSE`, keep `app/LICENSE` and all Apache LICENSE/NOTICE files intact, and add the license check script (`LICENSE`, `app/NOTICE`, `scripts/check_licenses.sh`). Applied 2026-12-17 at the operator's request: commit `b074d23`. Verify: `LICENSE` lines 22-45 are the labeled verbatim `app/LICENSE` block; `scripts/check_licenses.sh` asserts both MIT grants and the upstream-only `app/LICENSE` copy and exits 0.
- [ ] T012 L Credit upstream Muesli in README and link LICENSE and THIRD-PARTY-NOTICES (`README.md`, `app/README.md`). Verify: both READMEs name upstream, MIT, Copyright (c) 2026 Pranav Hari and the notice file.
- [x] T013 L Coordinate NOTICE path and label updates with `074` and `078` (`app/NOTICE`, `app/ai-elements-swift/NOTICE`). Applied 2026-12-17 at the operator's request: commit `b074d23` changed only lines 1, 6, 13, 16, 17, 19 and 57 of `app/NOTICE` to the Skilled Transcriber label and `app/` paths. Verify: `git diff` shows every copyright line, license term and attribution byte-identical.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: SPDX headers

- [x] T020 L Write the file-to-SPDX mapping and apply it in a scratch copy first (`A/sources`, `app/scripts`, root `scripts/`). Applied 2026-12-17 at the operator's request: commit `0ccf614` `chore(app): add SPDX licence identifiers to the source files` adds one line to all 1,059 tracked `.swift`, `.sh`, `.py`, `.m`, `.h` and `.c` files outside `specs/`: `MIT` 1,025, `Apache-2.0` 33, `ISC` 1. Verify: every source file has exactly one SPDX line with the expected identifier; `git diff --numstat` shows 0 deletions and every added line matches the SPDX pattern.
- [x] T021 L Apply the SPDX pass after `074` and `078` settle paths, placing the line after the MODULE header per `app/fork/code-conventions.md:343-348` and preserving provenance comments byte-identical (`A/sources/**/*.swift`). Applied 2026-12-17 at the operator's request: commit `0ccf614` keeps every existing line byte-identical; `logic_diff.py` was retired by `076` and is absent, so the 0-deletion diff, `convention_check.py` and the anchor checker prove the comment-only pass. Verify: `python3 -I app/fork/conversion/check_catalog_anchors.py --catalog app/feature-catalog --root app` prints `entries=276 anchors=991 violations=0` after the repoint in commit `e6d14270`.
- [x] T022 L Update `convention_check.py` and its tests to expect SPDX and prove no packet id appears in a comment (`app/fork/conversion/convention_check.py`). Applied 2026-12-17 at the operator's request: commit `0ccf614` adds the `spdx-missing` rule with fixtures and line assertions, and the review-pass id rejection stays. Verify: `python3 -I app/fork/conversion/convention_check.py app` prints `spdx-missing=0` and `violations=0`; `python3 -m unittest test_convention_check` runs 70 tests OK and full discovery runs 118 tests OK.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: About-screen acknowledgements

- [x] T030 L Build one acknowledgements source from `THIRD-PARTY-NOTICES` and a parity test (`A/sources/muesli-native-app/about-view.swift`, `A/tests/muesli-tests/about-acknowledgements-tests.swift`). The parity test reads the root `THIRD-PARTY-NOTICES` or the scratch draft until the operator places the root file. Verify: the parity test fails when a component is missing from either side and passes on the tree.
- [ ] T031 V Update About to show our MIT plus upstream MIT credit, complete third-party acknowledgements, full notices access, our repository link and model terms entry points, with no upstream donate or GitHub links (`A/sources/muesli-native-app/about-view.swift`). Verify: the About render shows the new sections and test output passes.
- [x] T032 L Update the About feature catalog and manual playbook rows and changelog (`app/feature-catalog/app-shell/about-screen.md`, `app/manual-testing-playbook/app-shell/about-screen.md`, `app/changelog`). Verify: catalog and playbook checkers hold their baseline.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Privacy history scan

- [ ] T040 L Follow `080-public-history-privacy-scan` for the read-only secret scan over all refs and the working tree and record its report (`specs/system/privacy-scan.md`). Verify: the 080 report shows the tool output, exit status and counts, and every finding has a resolution.
- [ ] T041 L Follow `080-public-history-privacy-scan` for the run-time blocklist from `muesli-cli` in temporary files outside the repository and the scan of tracked files, full history, commit messages, screenshots and audio (`specs/system/privacy-scan.md`). Verify: the 080 report shows hits per source class and zero unresolved hits, with no raw names in a tracked file.
- [ ] T042 L Record the operator's Q2 and 080 Q6 decision on history rewrite or fresh repository (`specs/system/010-app-fork-improvements/080-public-history-privacy-scan/spec.md` section 6 and 11). Verify: the decision names the method, approval date, rollback backup location and GitHub support step if a rewrite runs, or the fresh repository name and old-repository handling if (c) runs.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Optional rewrites, ordered

- [ ] T050 L Rewrite the release and update pipeline fresh for our repository, identity, download URL, appcast and Sparkle key (`app/scripts/release.sh`, `release-preprod.sh`, `build_native_app.sh`, `verify_update_flow.sh`). Verify: `verify_update_flow.sh` passes against the new feed and no `Muesli-HQ` or upstream sign identity remains.
- [ ] T051 L Pilot replacing vendored FluidAudio Qwen3 ASR with FluidAudio `0.17.3` plus a thin adapter behind parity tests (`A/sources/muesli-core/qwen3-asr/`, `A/Package.swift`). Verify: streaming and model parity tests match the vendored path before the old files are removed.
- [ ] T052 L Decide and record whether the UI component, chat/Markdown and About rewrites are in `061`, `064` to `071` or deferred; keep notices for anything not rewritten (`specs/system/010-app-fork-improvements/079-public-release-and-licensing/spec.md` section 7). Verify: the record names each candidate with do, defer or drop and the reason.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Public release after 078

- [ ] T060 L Replace upstream identity constants, bundle ID and CloudKit container, and generate a new Sparkle EdDSA key pair (`app/scripts/build_native_app.sh`, `release.sh`, `release-preprod.sh`, `verify_update_flow.sh`). Verify: `git grep -n 'Muesli-HQ\\|58W55QJ567\\|muesli-hq.github.io\\|ok9CQBJ3f0MJ2GXuGBubc6VyeWyb5exmqP2b9DceqH4'` outside specs and docs returns only intended historical lines.
- [ ] T061 L Run CI, the license check, gitleaks, the app gate, build, sign, notarize, staple and update-flow verification after `078` and 080's chosen option (`app/scripts/release.sh`, `.github/workflows/`). Verify: every check passes from the final tree and the signed bundle and DMG pass Gatekeeper and `verify_update_flow.sh`.
- [ ] T062 L Publish the tagged release after operator go-ahead with upstream credit, license links and notice file (`docs/release-notes`, GitHub release). Verify: release notes name upstream Muesli MIT and link LICENSE and THIRD-PARTY-NOTICES.
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:ui-review-fixes -->
## UI review fixes

Review commit `44ae18e9` recorded the fixes of the 2026-12-17 Opus medium UI review of the About licenses, acknowledgements and notices sheet. Paths are under `app/muesli-native/` unless named otherwise.

- [x] T070 L Raise the About full render height from 1430 to 3960 and record 1225x3960 in the screenshot index (`app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift`, `app/assets/screenshots/screens/index.md`). Default taken under the review-fix pass, 2026-12-17: 3960 is an estimate and the orchestrator's full screenshot render confirms the bottom edge and trims or raises it. Evidence: `44ae18e9`.
- [x] T071 L Open the notices sheet at the part each About button names with AboutNoticesFocus and ScrollViewReader, and rename the Model terms row button to View terms with the cpu icon (`app/muesli-native/sources/muesli-native-app/about-view.swift`, `app/muesli-native/sources/muesli-native-app/about-acknowledgements.swift`). Evidence: `44ae18e9`.
- [x] T072 L Group About acknowledgements under the existing headings, drop the two entries the Licenses card shows and draw Swift packages on one line (`about-view.swift`, `about-acknowledgements.swift`). Evidence: `44ae18e9`.
- [x] T073 L Put the notices sheet titles in sentence case and replace the source-string test expectation with a value test (`about-acknowledgements.swift`, `app/muesli-native/tests/muesli-tests/about-acknowledgements-tests.swift`). Evidence: `44ae18e9`.
- [x] T074 L Size the notices sheet with rem() and add render cases 23b, 23c and 23d (`about-acknowledgements.swift`, `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift`, `app/assets/screenshots/screens/index.md`). Evidence: `44ae18e9`.
- [x] T075 L Bind Done to cancelAction so Escape closes the notices sheet and leave Return unbound so the secondary style stays (`about-acknowledgements.swift`). Evidence: `44ae18e9`.
- [x] T076 L Combine each acknowledgement row into one VoiceOver stop while the disclosure groups stay separate (`about-view.swift`, `about-acknowledgements.swift`). Evidence: `44ae18e9`.
- [x] T077 L Right-align wrapped license values on the Licenses card and give the shared row label layout priority (`about-view.swift`). Evidence: `44ae18e9`.
- [x] T078 L Load bundled notice texts once when the notices sheet appears through bundledNoticeTexts() (`about-acknowledgements.swift`). Evidence: `44ae18e9`.
- [x] T079 L Share AppTagline.text between About and onboarding and update the onboarding playbook line (`app/muesli-native/sources/muesli-native-app/app-tagline.swift`, `about-view.swift`, `app/muesli-native/sources/muesli-native-app/onboarding-view.swift`, `app/manual-testing-playbook/app-shell/onboarding.md`). Evidence: `44ae18e9`.
- [x] T080 L Name the app in the About page title through AppIdentity.displayName (`about-view.swift`). Evidence: `44ae18e9`.
- [x] T081 L Reword the upstream credit summary so it does not repeat itself and keep the entry only in the notices sheet (`about-acknowledgements.swift`, `app/muesli-native/tests/muesli-tests/about-acknowledgements-tests.swift`). Evidence: `44ae18e9`.
- [x] T082 L Use the shared secondary actionButton on a Support development row with the Coffee button (`about-view.swift`). Evidence: `44ae18e9`.
- [x] T083 L Update the About tests, feature catalog, playbook, changelog and screenshot index for the UI review fixes (`app/muesli-native/tests/muesli-tests/about-acknowledgements-tests.swift`, `app/muesli-native/tests/muesli-tests/about-tagline-tests.swift`, `app/feature-catalog/app-shell/about-screen.md`, `app/manual-testing-playbook/app-shell/about-screen.md`, `app/manual-testing-playbook/app-shell/onboarding.md`, `app/changelog/v0.1.1.0.md`, `app/assets/screenshots/screens/index.md`). Evidence: `44ae18e9`.
- [ ] T090 V Open for the operator: press Escape in the running app and confirm the notices sheet closes (manual check, `44ae18e9`). Evidence: pending.
- [ ] T091 V Open for the operator: run a VoiceOver pass and confirm each acknowledgement row on About and in the notices sheet reads as one stop (manual check, `44ae18e9`). Evidence: pending.
- [ ] T092 V Open for the operator: check the Licenses card values wrap right-aligned at a narrow window width (manual check, `44ae18e9`). Evidence: pending.
- [ ] T093 V Open for the operator: confirm the 23-about-full bottom edge and the re-rendered 36-onboarding-welcome picture in the full screenshot set (operator review, `44ae18e9`). Evidence: pending.
<!-- /ANCHOR:ui-review-fixes -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every task above is `[x]`, and every row of `acceptance-criteria.md` is `Met`.
- This packet closes when its documents validate, the operator answers Q1 to Q8 and the lawyer review L1-L12 is recorded; the licence layout and SPDX items were applied on 2026-12-17 at the operator's request and T062 stays parked in `spec.md` section 15; phases 0 to 6 continue under the approved overnight scope and later operator changes.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Checklist: `checklist.md`. Closure gate: `acceptance-criteria.md`.
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [ ] CHK-001 [P0] Requirements documented in `spec.md`
- [ ] CHK-002 [P0] Technical approach defined in `plan.md`
- [ ] CHK-003 [P1] Dependencies identified and the open questions recorded
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-010 [P0] License inventory names path, license, obligations, modification status and evidence for every component or carries an explicit phase 0 task
- [ ] CHK-011 [P0] The premise correction cites upstream MIT, vendored Apache-2.0, our root MIT and the PUBLIC repository observation with file:line or command evidence
- [ ] CHK-012 [P1] Rewrite candidates are ranked and tied to planned work with a not-worth-it list
- [ ] CHK-013 [P1] The phased plan names owner DeepSeek and concrete first tasks; the not-legal-advice disclaimer and lawyer list are present
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] The planned license layout covers root LICENSE with upstream notice, retained Apache LICENSE/NOTICE files, one top-level THIRD-PARTY-NOTICES and SPDX rules
- [ ] CHK-021 [P0] The originality analysis uses git history and classifies nineteen areas with counts and caveats
- [ ] CHK-022 [P0] The public release checklist covers privacy/history scan, trademarks, README credit, community files, releases/signing/update feed, About license display and CI
- [ ] CHK-040 [P1] `validate.sh <folder> --strict` prints `RESULT: PASSED`
- [ ] CHK-041 [P1] All seven packet documents agree on counts, class split, paths and status
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] Root LICENSE, root THIRD-PARTY-NOTICES, app/NOTICE and the SPDX headers were applied on 2026-12-17 at the operator's request (commits `b074d23`, `0ccf614`, `e6d14270`); third-party license files stay unchanged, and the lawyer review L1-L12 and T062 stay parked in `spec.md` section 15
- [ ] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Muesli`; Muesli was not quit, launched or installed
- [ ] CHK-060 [P2] Phase 4 scan findings and any history-rewrite decision are revisited at build time
- [ ] CHK-061 [P2] UNKNOWN license rows in the inventory are carried to phase 0 and resolved before THIRD-PARTY-NOTICES is written
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-042 [P1] Measured behavior records the commands and outputs for visibility, licenses, SPDX count and commit counts
- [ ] CHK-050 [P1] Packet documents align with the live flattened tree, the overnight implementation commit and the 2026-12-17 licence layout and SPDX pass; `app/LICENSE` and third-party license files remain unchanged while L1-L12 and T062 stay parked
- [ ] CHK-051 [P1] No em dash and no packet id or task id in a code comment is planned
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-052 [P1] Work files stay in the builder's work folder and this packet's `scratch/`
- [ ] CHK-053 [P1] The main tree holds the overnight implementation and review-fix changes plus the 2026-12-17 licence layout and SPDX pass approved by the operator; `app/LICENSE`, third-party license files and DCO stay untouched while L1-L12 and T062 stay parked
- [ ] CHK-054 [P1] No screenshot or local path from the machine is copied into a tracked document or the notice plan
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [ ] CHK-092 [P1] After this work lands, run `/local-skilled-alignment` report-only from the repository root on the landed commits, fix or record every P0 and P1 finding, and keep the report path in `implementation-summary.md`. Operator decision 2026-12-14.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 9 | 0/9 |
| P1 Items | 12 | 0/12 |
| P2 Items | 2 | 0/2 |

**Verification Date**: not yet verified
<!-- /ANCHOR:summary -->
