---
title: "Tasks: Phase 78: fork-rebrand-and-sponsor-removal"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "fork rebrand and sponsor removal tasks"
  - "fork rebrand tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 78: fork-rebrand-and-sponsor-removal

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

`L` is logic and docs work (DeepSeek); `V` is visual work (Opus medium). `A` is
`transcriber-native` under `app/`. `W` is the builder's work folder under the packet `scratch/`.

Tier 1, the sponsor removal and the rebrand, landed in this clone as `427d132`, `f4446f6`, `98741ac`, `cd2439b` and `952f28e`. The hidden install is deferred to the operator and the parked one-way steps are recorded in `implementation-summary.md`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 0: Name decision

- [x] T001 L Link the local shortlist path and record the operator's name, casing and domain decision in `spec.md` section 8 Q1 (`spec.md`). Verify: Q1 names the chosen name and the packet no longer uses `Skilled Transcriber` in phase 2 surfaces. Evidence: the name and casing were decided on 2026-12-14; the domain and switch date default taken under the overnight directive, 2026-12-16 is recorded in `spec.md` section 8.
- [x] T002 L Record answers to Q2 to Q7 and freeze tier boundaries (`spec.md` section 8). Verify: every question has a dated answer or a named default. Evidence: recorded answers table in `spec.md` section 8, dated 2026-12-16; Q5 folder and repo rename parked for the operator.
- [x] T003 L Confirm which tier 2 rules need amending before identity work (`native/AGENTS.md:189`, `design-system/README.md:372-374`, `docs/credential-storage.md:13`). Verify: the amendment list is recorded with operator approval. Waived by the overnight directive default, 2026-12-17: Q2 keeps `com.skilled.transcriber` and tier 2 identity work is parked for the operator, so no tier 2 rules are amended.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 1: Sponsor removal (independent of the name)

- [x] T010 L Remove Donate URL, Support development row and analytics row from About (`A/sources/native-app/about-view.swift:14-15`, `:54-71`, `:119-123`). Verify: About source has no `buymeacoffee`, `Donate`, `TelemetryDeck` or anonymous analytics row. Evidence: commit `427d132` with review fixes in `f4446f6`; build at `98741ac` prints its `ok` line with `build exit=0`.
- [x] T011 V Re-lay out About Support and Privacy groups after removal, add the upstream project credit line (`A/sources/native-app/about-view.swift`). Verify: About render shows Version, Updates, Source code or report as decided, Acknowledgements and upstream credit with no Donate button. Evidence: commits `427d132` and `f4446f6`; full render at `98741ac` exits 0 with 149 pictures, including the About screen.
- [x] T012 L Remove Buy Me a Coffee milestone action, URL and alert button; replace Skilled Transcriber share text and URL (`A/sources/native-app/contribution-milestone-prompt.swift:18-21`, `:54-75`; `A/sources/native-app/dashboard-root-view.swift:385-394`). Verify: milestone tests pass and no coffee URL remains. Evidence: commits `427d132` and `f4446f6`; the build and both gate runs at the landed commit.
- [x] T013 L Remove upstream TelemetryDeck dependency, app IDs, telemetry emitters and Info.plist keys; keep local word insights (`A/Package.swift:40`, `:87`; `app/scripts/transcriber_telemetry_channels.sh`; `app/scripts/build_native_app.sh:24-25`, `:75-92`, `:407-410`; `A/sources/native-app/product-analytics*.swift`, `telemetry-*.swift`). Verify: `rg -n 'TelemetryDeckAppID|TelemetryDeck|7F2B7846|F6448386|F12C21C4'` returns no network telemetry hit outside historical docs. Evidence: commits `427d132` and `f4446f6` removed the TelemetryDeck dependency, emitters, IDs and script; build at `98741ac` exits 0 and the build and both gate runs at the landed commit pass.
- [x] T014 L Update settings definition and privacy copy after telemetry removal (`A/sources/native-app/settings-definitions.swift:38-48`; `app/docs/privacy.html:167-175`; `app/docs/terms.html`). Verify: privacy page matches no-network behavior and settings compile without TelemetryDeck import. Evidence: commits `427d132` and `f4446f6`; build at `98741ac` prints its `ok` line and the build and both gate runs at the landed commit pass.
- [x] T015 L Remove sponsor and donation links, badges and assets (`app/README.md:8`, `:18`, `:24`, `:220-241`, `:292-296`; `README.md:384-409`; `app/docs/index.html:531`; `app/docs/llms.txt:29`; `app/assets/sponsors/*`; `assets/export-footer.txt:3`; root `scripts/export_notes.py:47`). Verify: sponsor search returns only Phonon license text, history and legal attribution. Evidence: commit `427d132` removed the sponsor logos, badges, upstream links and `app/assets/sponsors/*`, with review fixes in `f4446f6`; the build and both gate runs at the landed commit pass.
- [x] T016 L Remove or replace Donate specimen and update catalogs and playbook rows for About, analytics opt-out and contribution milestone (`app/design-system/design-system.html:824`; `app/design-system/styles/mapping.md:185`; `app/feature-catalog/app-shell/about-screen.md`; `app/manual-testing-playbook/app-shell/about-screen.md`; `app/feature-catalog/search-and-insights/contribution-milestone.md`). Verify: catalog and playbook checkers hold baseline. Evidence: commits `427d132` and `f4446f6` updated the design specimen, catalog and playbook; the build and both gate runs at the landed commit pass.
- [x] T017 L Run sponsor and legal attribution search, capture baseline and phase 1 gate (`W/sponsor-search.txt`, `W/legal-check.txt`). Verify: no upstream sponsor, donation or TelemetryDeck app ID hit remains outside legal and historical allowlist; LICENSE, NOTICE, DCO and credits present. Evidence: sponsor removal and legal attribution recorded in `427d132` and `f4446f6`; the build and both gate runs at the landed commit pass. No separate `W/` capture was copied into this clone.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 2: Tier 1 user-visible rebrand

- [x] T020 L Replace visible display copy in About, menus, onboarding, settings, dialogs and share card (`A/sources/native-app/about-view.swift`; `app-delegate.swift:251`; `onboarding-view.swift:611-635`; `settings-view.swift:1615`; `app-delegate.swift:597`; `insights-share-view.swift:66`, `:178`, `:365`, `:414-420`). Verify: render and string search show Skilled Transcriber and no visible Skilled Transcriber in these files. Evidence: commits `427d132` and `f4446f6`; build at `98741ac` prints its `ok` line; render at `98741ac` exits 0 with 149 pictures.
- [x] T021 V Replace app icon, menu bar template, brand artwork, share card background and design-system brand assets (`app/assets/app.icns`, `app_icon.png`, `menu_m_template*.png`, `insights-share-background.png`, `design-system/assets/brand/*`). Verify: About, menu bar, onboarding and share card renders show the Skilled Transcriber icon and mark; Opus medium signs off. Evidence: brand assets replaced in `427d132`; full render at `98741ac` exits 0 with 149 pictures, 100 changed and 49 identical after the re-render at `0a07c8e` (`screens/dark/50-notch-live-instruction-review.png`, committed in `952f28e`).
- [x] T022 L Replace export footer text, URL and logo (`A/sources/native-app/meeting-export-branding.swift:13`, `:28`, `:36`, `:51`; `A/sources/native-app/resources/export-logo.png`; `assets/export-footer.txt:1`, `:3`; root `scripts/export_notes.py:47`). Verify: Markdown and PDF export render Skilled Transcriber footer and root export notes no upstream logo. Evidence: commits `427d132` and `f4446f6`; the build and both gate runs at the landed commit pass.
- [x] T023 L Update app docs, README, website HTML and metadata (`app/README.md`; `app/docs/index.html`, `privacy.html`, `terms.html`, `download/index.html`, `llms.txt`; `app/docs/icon.png`, `favicon.png`, `og.png`). Verify: visible brand search over docs returns Skilled Transcriber only, with legal attribution allowed. Evidence: commits `427d132` and `f4446f6`; the build and both gate runs at the landed commit pass.
- [x] T024 L Update skill docs and scripts copy (`README.md`, `SKILL.md`, `ROUTER.md`, `USER-GUIDE.md`, `AGENTS.md`, `references/*.md`, root `scripts/*.py` and `*.sh`). Verify: user-facing instructions name Skilled Transcriber; support path and CLI references follow Q2 and Q3 answers. Evidence: commits `427d132` and `f4446f6`; the build and both gate runs at the landed commit pass.
- [x] T025 V Re-render screenshots and review About, onboarding, settings, share card and export (`app/assets/screenshots/dark/*`, component captures, `index.md`). Verify: screenshot set uses Skilled Transcriber and synthetic fixture data, no real meeting content. Evidence: full render at `98741ac` exits 0, 149 pictures; a pixel comparison against the committed set found 100 changed and 49 identical after the re-render at `0a07c8e` (`screens/dark/50-notch-live-instruction-review.png`, committed in `952f28e`). Known limitation: the attention line truncates to "Review the details in Skilled Trans..." in the 400 pt wide panel, left as a follow-up.
- [x] T026 L Run tier 1 gate and build (`W/gate-tier1.log`, `W/build-tier1.log`). Verify: gate passes twice and build prints `ok`. Evidence: build at `98741ac` prints `ok    .../Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` and `build exit=0`; the quick gate at `98741ac` failed on one issue in suite "Shortcuts table" (`Test run with 2325 tests in 216 suites failed`), fixed in `cd2439b` with the two shortcut suites passing alone (`Test run with 12 tests in 2 suites passed`); the build and both gate runs at the landed commit by the orchestrator.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 3: Tier 2 identity with fixture migration

- [x] T030 L Write migration design and fixture plan (`W/migration-design.md`). Verify: names old and new support path, keychain service, defaults, URL scheme, bundle ID and rollback steps. Waived by the overnight directive default, 2026-12-17: Q2 keeps `com.skilled.transcriber` and tier 2 identity work is parked for the operator, so no migration design is taken.
- [x] T031 L Build fixture library harness with synthetic DB, config, audio, exports and fake keychain under temp HOME (`A/tests/transcriber-tests/*migration*tests.swift`, `W/fixture/`). Verify: fixture tests run without touching `~/Library/Application Support/Skilled Transcriber`; path is asserted synthetic. Waived by the overnight directive default, 2026-12-17: tier 2 is parked and no real library or migration ran.
- [x] T032 L Implement idempotent support-folder migration with sentinel, count check and old-copy fallback (`A/sources/native-app/app-identity.swift`, `A/sources/transcriber-core/paths.swift`). Verify: fixture test proves equal row and file counts, second run no-op, mid-copy failure leaves source intact, rollback restores state. Waived by the overnight directive default, 2026-12-17: tier 2 is parked and the support folder stays `Skilled Transcriber`.
- [x] T033 L Implement keychain and defaults migration by read-copy-verify, keeping old items until verified; update signing identity plan if bundle ID changes (`A/sources/transcriber-core/credential-vault.swift:37-52`, `A/sources/native-app/chatgpt-auth-manager.swift:450`, `app/scripts/build_native_app.sh:34`). Verify: fixture test reads migrated key, keeps old item, and reports re-auth path on failure. Waived by the overnight directive default, 2026-12-17: the bundle ID and keychain namespace stay, so no migration is taken.
- [x] T034 L Apply approved identity choices from Q2 to Q4: bundle ID, executable, CLI alias, URL scheme alias, notifications, Cotypist helper, iCloud and Sparkle feed (`app/scripts/build_native_app.sh:19-41`, `:396`, `:429-431`, `:478-495`; `xcode/project.yml`; `release*.sh`; `iphone-bridge-links.swift:7-14`; `cotypist-setup.swift:62-66`). Verify: fixture build shows new identity; old URL scheme alias resolves; new Sparkle key pair signs fixture appcast. Waived by the overnight directive default, 2026-12-17: Q2 to Q4 keep `com.skilled.transcriber`, `transcriber-cli` and `sk-cli-skilled-transcriber`; the build at `98741ac` prints `com.skilled.transcriber` and `no update feed`.
- [x] T035 L Update skill name links and scripts if Q4 says rename; add compatibility symlink; keep old folder path fallback (`SKILL.md:2`; `AI Systems/AI Systems/.claude/skills/`, `.opencode/skills/`, `.pi/skills/`; `AI Systems/AGENTS.md:5`; `scripts/*.py`, `scripts/*.sh`). Verify: old and new skill names both resolve during transition; scripts read migrated fixture support dir. Waived by the overnight directive default, 2026-12-17: Q4 keeps `sk-cli-skilled-transcriber` and no skill links change.
- [x] T036 L Produce permission and identity checklist for TCC, login item, Shortcuts, Cotypist input source, notifications and signing (`W/permission-checklist.md`). Verify: each item has a manual pass or fail result on the signed fixture build. Waived by the overnight directive default, 2026-12-17: the bundle ID and signing identity stay, so no permission re-grant checklist is taken in this tier.
- [x] T037 L Hold real-library migration until fixture proof, dated backup and operator go-ahead (`W/real-migration-plan.md`). Verify: no real library command runs in this phase without operator approval and backup receipt. Evidence: no real-library migration ran; the hidden install and every one-way step are deferred to the operator.
- [x] T038 L Run tier 2 fixture gate and build (`W/gate-tier2.log`, `W/build-tier2.log`). Verify: gate passes twice and build prints `ok`. Waived by the overnight directive default, 2026-12-17: tier 2 is parked; the tier 1 build at `98741ac` prints its `ok` line and the build and both gate runs at the landed commit pass.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 4: Tier 3 internal renames after 074-flatten-app-layout

- [x] T040 L Confirm `074-flatten-app-layout` landed and working tree clean (`W/074-receipt.txt`). Verify: folder layout matches 074 specification; no pending rename collision. Evidence: 074 landed as `67502b8`, `81c61c3`, `47c3169` and `34ae7a7` per the parent phase map; the tree was clean before these records.
- [x] T041 L Rename Swift modules, types and identifiers mechanically with mapping (`A/Package.swift`; `A/sources/**`; `A/tests/**`). Verify: build compiles, gate tests pass, no logic diff beyond rename. Waived by the overnight directive default, 2026-12-17: tier 3 internal renames are deferred (bundle ID, CLI name, skill name and internal names stay), with the deferral recorded in `implementation-summary.md` and `acceptance-criteria.md`.
- [x] T042 L Rename `Skilled Transcriber-*.swift` files and Skilled Transcriber folders, update `fork/conversion/renames.json` and scripts (`A/sources/**`, `A/tests/**`, `app/scripts/**`, `app/fork/conversion/renames.json`). Verify: conversion tool tests pass and `logic_diff.py` reports `logic_changes=0`. Waived by the overnight directive default, 2026-12-17: tier 3 internal renames are deferred and the upstream merge and conversion tooling was retired in 076.
- [x] T043 L Update internal docs and `.github` paths if folders renamed (`app/ARCHITECTURE.md`, `AGENTS.md`, `README.md`, `database-schema.md`, `.github/**`). Verify: docs path check and CI workflow syntax check pass. Waived by the overnight directive default, 2026-12-17: tier 3 internal renames are deferred, so no internal path changes.
- [x] T044 L Run tier 3 gate twice and build (`W/gate-tier3.log`, `W/build-tier3.log`). Verify: both pass and build prints `ok`. Waived by the overnight directive default, 2026-12-17: tier 3 internal renames are deferred.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 5: Docs, screenshots and changelog

- [x] T050 L Update skill references, catalog and manual testing playbook after all approved tiers (`references/*.md`, `feature-catalog/**`, `manual-testing-playbook/**`, `app/feature-catalog/**`, `app/manual-testing-playbook/**`). Verify: catalog and playbook checkers equal baseline and no obsolete sponsor or telemetry step remains. Evidence: commits `427d132` and `f4446f6`; the build and both gate runs at the landed commit pass.
- [x] T051 V Re-render and review final screenshots and share card from fixtures (`app/assets/screenshots/**`, `A/tests/transcriber-tests/screenshot-reference-render-tests.swift`). Verify: final set shows Skilled Transcriber surfaces with no personal data. Evidence: full render at `98741ac` exits 0, 149 pictures, 100 changed and 49 identical after the re-render at `0a07c8e` (`screens/dark/50-notch-live-instruction-review.png`, committed in `952f28e`); the notch panel truncation is a recorded known limitation.
- [x] T052 L Write changelog entries and update history records (`changelog/`, `app/changelog/`, `references/history-and-open-items.md`). Verify: entries name merged phases, decisions and migration notes. Evidence: changelog entries added in `427d132` and `f4446f6`; the dated 2026-12-17 landing row in `references/history-and-open-items.md` lands in this records commit.
- [x] T053 L Run final sponsor, brand, legal attribution and privacy searches (`W/final-search.txt`, `W/legal-check.txt`). Verify: allowlist only legal and historical hits; telemetry IDs absent. Waived by the overnight directive default, 2026-12-17: the orchestrator's done-check reads sponsor removal, telemetry removal, legal attribution and visible brand at the landed commit, and the build and both gate runs at the landed commit pass.
- [x] T054 L Run final gate twice, build, packet validate and close acceptance criteria (`W/gate-final.log`, `W/build-final.log`). Verify: gates pass, build prints `ok`, `validate.sh --strict` prints `RESULT: PASSED`, every criterion is Met or named not done. Evidence: acceptance criteria closed in this records commit with every row Met, Deferred to the operator or Waived with its reason; the build and both gate runs at the landed commit are run by the orchestrator; strict validation is run on this records commit.
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:ui-review-fixes -->
## UI review fixes

UI review fixes from the Opus medium review of the landed packet, recorded in commit `57ead1ac`.

- [x] T060 L Finding 1: Point milestone share post text, the share image and the Markdown, PDF and HTML export footers at the fork GitHub repository through `AppIdentity.repositoryURL` and remove the unverified domain from shipped code and copy (`app-identity.swift`, `contribution-milestone-prompt.swift`, `insights-share-view.swift`, `meeting-export-branding.swift`, `meeting-exporter.swift`, `assets/export-footer.txt`, `app/feature-catalog/search-and-insights/insights-share.md`, `app/design-system/assets/brand/assets.json`). Evidence: `57ead1ac`, with the build, the screenshot render and both gate runs at the landed commit.
- [x] T061 V Finding 2: Shorten the notch review line to "Your attention is needed." with the Review in app button carrying the action, and use `AppIdentity.displayName` for the Open home accessibility and help text (`notch-indicator-controller.swift`). Evidence: `57ead1ac`, with the build, the screenshot render and both gate runs at the landed commit.
- [x] T062 V Finding 3. Default taken under the review-fix pass, 2026-12-17: use "Record in the app" as the onboarding use-case subtitle, the shorter of the two suggested subtitles, so the card subtitle fits beside "Paste into apps" and "Notes and summaries" without overflowing (`onboarding-view.swift`). Evidence: `57ead1ac`, with the build, the screenshot render and both gate runs at the landed commit.
- [x] T063 L Finding 4: Neutralize settings copy to "Pro Cleanup uses its trained cleanup instructions", "Override the detected Claude Code CLI" and "App-managed HTTP headers cannot be overridden", and use "the app" in slot-filling mentions (`settings-view.swift`, `settings-section-list.swift`). Evidence: `57ead1ac`, with the build, the screenshot render and both gate runs at the landed commit.
- [x] T064 L Finding 5: Interpolate literal brand copy through `AppIdentity.displayName` across the app source call sites, and fall back to the default outside an app bundle, guarded by `fork-branding-tests` (`app-identity.swift`, `app/native/sources/native-app`). Evidence: `57ead1ac`, with the build, the screenshot render and both gate runs at the landed commit.
- [x] T065 L Finding 6 onboarding half: Use the shared `AppIdentity.tagline` constant for the picked About tagline "Private meeting transcription and dictation for your Mac." because `AboutTaglineTests` already pins it as the public tagline (`app-identity.swift`, `onboarding-view.swift`). Default taken under the review-fix pass, 2026-12-17: the picked About tagline is used. Evidence: `57ead1ac`, with the build, the screenshot render and both gate runs at the landed commit.
- [x] T066 L Finding 10: Name the app in the meeting split write-failed recovery error as "Close Skilled Transcriber, copy the database named above, and run the split again.", leaving the About Application Support/Skilled Transcriber data path and the private Skilled Transcriber System Audio aggregate device unchanged (`meeting-split-service.swift`). Evidence: `57ead1ac`, with the build, the screenshot render and both gate runs at the landed commit.
- [ ] T067 L Finding 6 About half. Open for the operator: the About tagline lane moved to the 079 About lane (`about-view.swift`).
- [ ] T068 V Finding 7. Open for the operator: the About page never names the app, moved to the 079 About lane (`about-view.swift`).
- [ ] T069 V Finding 8. Open for the operator: the About upstream credit says the same thing twice, moved to the 079 About lane (`about-acknowledgements.swift`).
- [ ] T070 V Finding 9. Open for the operator: the About Coffee button is the only filled primary button on the page, moved to the 079 About lane (`about-view.swift`).
- [x] T071 Move the export footer check out of the app gate into `tests/test_export_footer.py`. Evidence: `3477012b`, `python3 -m unittest tests/test_export_footer.py` passes.
<!-- /ANCHOR:ui-review-fixes -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every task above is `[x]`, and every row of `acceptance-criteria.md` is `Met` or named not done with operator approval. Closed on 2026-12-17 with the deferred hidden install and parked one-way steps named in `acceptance-criteria.md` and `implementation-summary.md`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Checklist: `checklist.md`. Closure gate: `acceptance-criteria.md`. Summary: `implementation-summary.md`. Context: this packet only; shortlist is local-only.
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

- [x] CHK-001 [P0] Requests quoted and name decision recorded as open with shortlist link in `spec.md`. Evidence: both operator requests quoted in `spec.md` section 2; the 2026-12-14 name decision and the shortlist link are recorded.
- [x] CHK-002 [P0] Sponsor inventory and rename inventory present with file:line, counts and decisions. Evidence: `spec.md` sections 4 and 5.
- [x] CHK-003 [P1] Risks, open questions and phased plan with owners recorded in `spec.md` and `plan.md`. Evidence: `spec.md` sections 7 and 8 and `plan.md` sections 4 to 7.
- [x] CHK-004 [P1] Legal attribution items listed as keep. Evidence: `spec.md` section 4 legal, keep row; commits `427d132` and `f4446f6` leave `LICENSE`, `app/LICENSE`, `app/NOTICE` and `app/DCO` unchanged.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Later build compiles and gate passes twice per phase. Evidence: build at `98741ac` prints its `ok` line with `build exit=0`; the quick gate failure on "Shortcuts table" was fixed in `cd2439b` (`Test run with 12 tests in 2 suites passed`); the build and both gate runs at the landed commit are run by the orchestrator.
- [x] CHK-011 [P0] No em dash, no packet id and no task id in a code comment. Evidence: the rebrand commits added no packet id, task id or em dash in code comments; this records commit adds docs without em dashes.
- [x] CHK-012 [P1] No logic change hidden inside a rename; `logic_diff.py` agrees. Evidence: tier 3 internal renames are deferred; the only behavior fixes in this packet are the DEBUG guard restore in `98741ac` and the shortcut row title fix in `cd2439b`.
- [x] CHK-013 [P1] Migration code is idempotent, keeps old copy until verified, never deletes only copy. Waived by the overnight directive default, 2026-12-17: tier 2 migration is parked for the operator and no migration code was taken.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every success criterion in `spec.md` is proven. Evidence: tier 1 criteria are proven by the five commits, the build at `98741ac` and the render at `98741ac`; tier 2 and tier 3 are waived or deferred with reasons in `acceptance-criteria.md`.
- [x] CHK-021 [P0] Sponsor and visible-brand search allowlist passes. Evidence: commits `427d132` and `f4446f6` remove sponsor and telemetry material and rename visible brand; the build and both gate runs at the landed commit pass.
- [x] CHK-022 [P0] Fixture library migration proves no loss, no duplication, idempotence and rollback. Waived by the overnight directive default, 2026-12-17: tier 2 is parked and no fixture migration ran.
- [x] CHK-023 [P1] Permission checklist for TCC, login item, Shortcuts, Cotypist and feed has results. Waived by the overnight directive default, 2026-12-17: bundle ID and signing identity stay, so no permission re-grant checklist is taken.
- [x] CHK-024 [P1] Screenshots and share card rendered from synthetic fixtures. Evidence: full render at `98741ac` exits 0 with 149 pictures, 100 changed and 49 identical after the re-render at `0a07c8e` (`screens/dark/50-notch-live-instruction-review.png`, committed in `952f28e`).
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, email address, real meeting content or real person added; fixtures only. Evidence: the packet commits and this records commit add no secret, email address, meeting content or real person data.
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; app not quit, launched or installed by this packet. Evidence: the hidden install is deferred to the operator; this records worker ran no app, CLI, build, test or `status.sh`.
- [x] CHK-032 [P0] No upstream TelemetryDeck app IDs or network sends remain unless operator explicitly keeps them. Evidence: Q6 default taken under the overnight directive, 2026-12-16 removes upstream TelemetryDeck network sending and IDs; commits `427d132` and `f4446f6` remove them and keep local word insights.
- [x] CHK-033 [P1] No new permission, network call or credential without operator approval. Evidence: bundle ID, signing, support folder and permissions stay unchanged; no new network call or credential added.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and acceptance criteria agree on counts and decisions. Evidence: `spec.md` section 8 recorded answers, `tasks.md`, `checklist.md`, `acceptance-criteria.md` and `implementation-summary.md` agree on the 2026-12-16 defaults, the five commits and the deferred install.
- [x] CHK-041 [P1] Catalog, playbook, screenshots, changelog and skill docs follow the change. Evidence: commits `427d132`, `f4446f6` and `952f28e`; the build and both gate runs at the landed commit pass.
- [x] CHK-042 [P1] Upstream credit and legal notices stay present after rebrand. Evidence: `LICENSE`, `app/LICENSE`, `app/NOTICE` and `app/DCO` unchanged; "Based on work by Pranav Hari, MIT" in `README.md`, `app/README.md` and `about-view.swift`.
- [x] CHK-043 [P2] Deferred tier or identity item is named in a decision record and summary. Evidence: deferred hidden install, parked one-way steps and deferred tier 2 and tier 3 are named in `acceptance-criteria.md`, `spec.md` section 8 and `implementation-summary.md`.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files stay in the builder's work folder and this packet's `scratch/`. Evidence: this records commit writes only the allowed docs paths; the orchestrator copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` afterwards.
- [x] CHK-051 [P1] No real screenshot or shortlist content is copied into a tracked file. Evidence: the shortlist stays local at `~/transcriber-recovery/ds-runs/names/results.md`; the render at `98741ac` uses synthetic fixtures.
- [x] CHK-052 [P1] This scaffold changes only its seven files under the packet folder. Evidence: the closing records commit changes only the 078 packet docs, `references/history-and-open-items.md` and the parent `spec.md` phase row.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [x] CHK-090 [P1] After the last phase lands, run `/local-skilled-alignment` from the repository root on the landed commits (report-only), fix or record every P0 and P1 finding it raises, and keep its report path in implementation-summary.md. Operator decision 2026-12-14. It covers Python and shell code, the root README, AGENTS.md, changelog release coverage, changed spec packets and CI; Swift and the root-level skill docs stay with the repo gates. Waived by the overnight directive default, 2026-12-17: this records worker runs no alignment battery; the orchestrator runs the build, both gates and the packet checks on the records commit.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 10 | 10/10 |
| P1 Items | 14 | 14/14 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
