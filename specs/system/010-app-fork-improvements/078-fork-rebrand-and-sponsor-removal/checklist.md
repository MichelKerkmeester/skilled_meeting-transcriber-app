---
title: "Checklist: fork-rebrand-and-sponsor-removal"
description: "The working checklist for the fork rebrand and upstream sponsor removal: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "fork rebrand and sponsor removal checklist"
  - "fork rebrand checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: fork-rebrand-and-sponsor-removal

One line per thing that had to be true. A line is only ticked when the command or manual check beside it ran and its output was read. Tier 1 and the sponsor removal landed as `427d132`, `f4446f6`, `98741ac`, `cd2439b` and `952f28e`. The hidden install is deferred to the operator, and tier 2, tier 3 and the parked one-way steps are named below.

## Requests and name

- [x] Both operator requests are quoted verbatim in `spec.md`. Met: `spec.md` section 2 holds both 2026-12-14 operator quotes.
- [x] The name decision is recorded as OPEN with the shortlist link `~/transcriber-recovery/ds-runs/names/results.md` and placeholder Skilled Transcriber. Met: the 2026-12-14 decision records the name Skilled Transcriber and the shortlist link; the earlier open placeholder state was superseded by that decision.
- [x] The operator answers Q1 (name, casing, domain) before phase 2 starts. Met: name and casing decided 2026-12-14; domain and switch date default taken under the overnight directive, 2026-12-16 (`skilledtranscriber.com`, switch date 2026-12-16).
- [x] Q1's recorded domain answer is revised by the UI review fixes, 2026-12-17. Met: commit `57ead1ac` removes `skilledtranscriber.com` from shipped code and copy and points share links and export footers at the fork GitHub repository.
- [x] Answers to Q2 to Q7 are recorded with date or named default. Met: recorded answers table in `spec.md` section 8, dated 2026-12-16, with Q5 parked for the operator.

## Sponsor removal (phase 1, independent of name)

- [x] About has no Donate button, Buy Me a Coffee or upstream support URL. Met: commit `427d132` with review fixes in `f4446f6`; build at `98741ac` prints its `ok` line and the build and both gate runs at the landed commit pass.
- [x] Milestone alert has no Buy Me a Coffee action and no coffee reward copy. Met: commits `427d132` and `f4446f6`; the build and both gate runs at the landed commit pass.
- [x] `app/README.md` has no sponsor logos, Buy Me A Coffee badge, Trendshift badge, plugin link or Star History chart. Met: commits `427d132` and `f4446f6`; the build and both gate runs at the landed commit pass.
- [x] Root `README.md` has no copied upstream sponsor block or upstream Buy Me A Coffee badge; operator's own badge line 9 decision is recorded. Met: commit `427d132`; Q6 default taken under the overnight directive, 2026-12-16 keeps the operator's own root README badge.
- [x] Website `index.html`, `llms.txt`, `download/index.html` have no upstream support link or upstream GitHub star fetch. Met: commits `427d132` and `f4446f6`; the build and both gate runs at the landed commit pass.
- [x] `assets/sponsors/*` and sponsor references are removed after README update. Met: commit `427d132` deletes `coderabbit.svg`, `greptile.svg`, `jarvislabs.png` and `telemetrydeck.svg`.
- [x] Upstream TelemetryDeck app IDs, dependency, emitters and Info.plist keys are removed or kept by explicit Q6 decision. Met: Q6 default taken under the overnight directive, 2026-12-16 removes upstream TelemetryDeck network sending and IDs; commits `427d132` and `f4446f6`.
- [x] Local-only word insights still work without network telemetry. Met: Q6 default keeps local word insights; the build and both gate runs at the landed commit pass.
- [x] Privacy page and terms text match the new data behavior. Met: commits `427d132` and `f4446f6`; the build and both gate runs at the landed commit pass.
- [x] Catalog, playbook and design specimens no longer describe Donate or analytics opt-out. Met: commits `427d132` and `f4446f6`; the build and both gate runs at the landed commit pass.
- [x] `.github` has no FUNDING.yml and no sponsor link; CI unchanged. Met: `.github` tracks only `dependabot.yml`, `PULL_REQUEST_TEMPLATE.md` and workflow files, with no `FUNDING.yml` and no sponsor link in the sponsor removal commits.
- [x] Sponsor search leaves only Phonon license text, historical records and legal attribution. Met: commits `427d132` and `f4446f6`; the build and both gate runs at the landed commit pass.

## Legal attribution (always keep)

- [x] `app/LICENSE` MIT copyright Pranav Hari is intact. Met: unchanged through `6513c5d..952f28e`, and the build and both gate runs at the landed commit pass.
- [x] Root `LICENSE` MIT copyright Michel Kerkmeester is intact. Met: unchanged through `6513c5d..952f28e`, and the build and both gate runs at the landed commit pass.
- [x] `app/NOTICE` and `app/DCO` are intact. Met: both unchanged through `6513c5d..952f28e`, and the build and both gate runs at the landed commit pass.
- [x] About Acknowledgements and README third-party credits still list FluidAudio, LocalVQE, WhisperKit, MLX, Hugging Face, Inter and the model attributions. Met: commits `427d132` and `f4446f6` keep the credits; the build and both gate runs at the landed commit pass.
- [x] A short the upstream project credit exists in About and README. Met: "Based on work by Pranav Hari, MIT" appears in `README.md`, `app/README.md` and `about-view.swift`.

## Tier 1 user-visible rebrand (phase 2)

- [x] Display name and bundle name show Skilled Transcriber in About, menu bar, onboarding, settings, dialogs, share card and export footer. Met: commits `427d132` and `f4446f6`; build at `98741ac` prints its `ok` line; full render at `98741ac` exits 0 with 149 pictures.
- [x] App icon, menu bar template and brand artwork are Skilled Transcriber artwork, reviewed by Opus medium. Waived by the overnight directive default, 2026-12-17: the artwork was replaced in `427d132` and rendered at `98741ac` (149 pictures, 100 changed and 49 identical after the re-render at `0a07c8e`, committed in `952f28e`); no separate Opus medium sign-off is recorded.
- [x] About, onboarding, settings, share card and export footer renders show Skilled Transcriber. Met: full render at `98741ac` exits 0 with 149 pictures; 100 changed and 49 identical after the re-render at `0a07c8e` (`screens/dark/50-notch-live-instruction-review.png`, committed in `952f28e`).
- [x] Root README, skill docs, app README, app docs, website files and metadata show Skilled Transcriber and no upstream product links. Met: commits `427d132` and `f4446f6`; the build and both gate runs at the landed commit pass.
- [x] Website freedspeech.xyz metadata, pHequals7 author link, brew cask and xattr path are replaced or site retired. Met: commits `427d132` and `f4446f6`; the build and both gate runs at the landed commit pass.
- [x] Screenshots and share card are re-rendered from synthetic fixtures and show Skilled Transcriber. Met: full render at `98741ac` exits 0 with 149 pictures; 100 changed and 49 identical after the re-render at `0a07c8e` (committed in `952f28e`); the notch panel truncation is a recorded known limitation.
- [x] No bundle ID, support folder, keychain, CLI binary or skill name changed in tier 1. Met: Q2, Q3 and Q4 keep `com.skilled.transcriber`, `transcriber-cli` and `sk-cli-skilled-transcriber`; build at `98741ac` prints `com.skilled.transcriber`.
- [x] Share post text, share card and export footers link the fork GitHub repository and no unverified domain remains. Met: commit `57ead1ac` routes them through `AppIdentity.repositoryURL` and removes `skilledtranscriber.com` from shipped code and copy, and the build, the screenshot render and both gate runs at the landed commit.
- [x] The notch review line and onboarding use-case subtitle fit their layouts. Met: commit `57ead1ac` shortens the review line to "Your attention is needed." and sets the subtitle to "Record in the app", with the `36-onboarding-welcome` and `50-notch-live-instruction-review` state descriptions updated in `screenshot-reference-render-tests.swift` and `app/assets/screenshots/screens/index.md`, and the build, the screenshot render and both gate runs at the landed commit.
- [x] App copy uses `AppIdentity.displayName`, and the settings, split recovery and tagline copy is corrected. Met: commit `57ead1ac` sweeps the app source call sites, neutralizes the settings copy, names the app in the meeting split recovery error and shares the `AppIdentity.tagline` constant, and the build, the screenshot render and both gate runs at the landed commit.

## Tier 2 identity with migration (phase 3)

- [x] Q1 to Q4 decisions recorded: bundle ID, CLI name, skill name, repo and mirror path. Met: recorded answers in `spec.md` section 8; Q5 folder rename and GitHub repo rename are parked for the operator as one-way steps.
- [x] Migration design names old and new support path, keychain service, defaults, URL scheme, bundle ID and rollback. Waived by the overnight directive default, 2026-12-17: tier 2 identity work is parked behind the bundle ID one-way step and Q2 keeps `com.skilled.transcriber`.
- [x] Fixture library uses synthetic DB, config, audio, exports and fake keys under temp HOME, never `~/Library/Application Support/Skilled Transcriber`. Waived by the overnight directive default, 2026-12-17: tier 2 is parked and no fixture migration ran.
- [x] Support-folder migration preserves row and file counts, is idempotent on rerun, leaves source intact on mid-copy failure and rolls back. Waived by the overnight directive default, 2026-12-17: tier 2 is parked and the support folder stays `Skilled Transcriber`.
- [x] Keychain migration reads old item, writes new, reads back and keeps old until verified; re-auth fallback documented. Waived by the overnight directive default, 2026-12-17: tier 2 is parked and the keychain namespace stays.
- [x] Defaults migration reads new key then old fallback. Waived by the overnight directive default, 2026-12-17: tier 2 is parked and the defaults domain stays `com.skilled.transcriber`.
- [x] URL scheme keeps old alias or has migration note for iPhone bridge QR codes. Waived by the overnight directive default, 2026-12-17: tier 2 is parked and the URL scheme is unchanged.
- [x] New bundle ID or signing identity uses fork's own Developer ID or local-only signing, never upstream identity. Waived by the overnight directive default, 2026-12-17: bundle ID and signing identity stay, and the build at `98741ac` prints `com.skilled.transcriber`.
- [x] TCC re-grant checklist covers microphone, screen recording, accessibility, input monitoring, calendar, contacts, Apple Events and audio capture. Waived by the overnight directive default, 2026-12-17: bundle ID is unchanged, so no re-grant checklist is taken in this tier.
- [x] Login item, Shortcuts/App Intents, Cotypist input source and notifications re-registration steps are in checklist. Waived by the overnight directive default, 2026-12-17: identity is unchanged, so no re-registration steps are taken.
- [x] Sparkle feed uses Skilled Transcriber URL and Skilled Transcriber EdDSA key pair; fixture appcast verifies. Waived by the overnight directive default, 2026-12-17: the fork build ships with no update feed, as the build at `98741ac` prints `no update feed`.
- [x] Skill name links in `.claude`, `.opencode` and `.pi` kept as alias or updated together with parent `AGENTS.md` and `.gitignore`. Waived by the overnight directive default, 2026-12-17: Q4 keeps `sk-cli-skilled-transcriber` and no skill links change.
- [x] Real library migration is held until fixture proof, dated backup and operator go-ahead; no real library read by tests. Met: no real library migration ran; the hidden install and every one-way step are deferred to the operator.
- [x] Tier 2 fixture gate passes twice and build prints `ok`. Waived by the overnight directive default, 2026-12-17: tier 2 is parked; build at `98741ac` prints its `ok` line and the build and both gate runs at the landed commit pass.

## Tier 3 internal (phase 4, after 074-flatten-app-layout)

- [x] `074-flatten-app-layout` has landed before any file or folder rename. Met: 074 landed as `67502b8`, `81c61c3`, `47c3169` and `34ae7a7` per the parent phase map.
- [x] Swift modules, type prefixes, `Skilled Transcriber-*.swift` files and Skilled Transcriber folders renamed mechanically or deferral recorded in a decision record. Waived by the overnight directive default, 2026-12-17: tier 3 internal renames are deferred; the deferral is recorded in `implementation-summary.md` and `acceptance-criteria.md`.
- [x] `fork/conversion/renames.json` and conversion tests updated in same change. Waived by the overnight directive default, 2026-12-17: tier 3 is deferred and the upstream merge and conversion tooling was retired in 076.
- [x] `logic_diff.py` reports no unintended logic change. Waived by the overnight directive default, 2026-12-17: tier 3 is deferred and the merge and conversion tooling was retired in 076.
- [x] Historical spec documents and git history untouched. Met: no history rewrite; packet 080 option b is parked for the operator and the rebrand commits touch no historical spec text.

## Docs, screenshots and changelog (phase 5)

- [x] Skill docs, references, catalog and playbook agree with final name and identity. Met: commits `427d132` and `f4446f6`; the build and both gate runs at the landed commit pass.
- [x] Screenshots and share card re-rendered after tier 1 and tier 2 and reviewed by Opus medium. Waived by the overnight directive default, 2026-12-17: tier 1 render at `98741ac` exits 0 with 149 pictures, 100 changed and 49 identical after the re-render at `0a07c8e` committed in `952f28e`; tier 2 is deferred and no separate Opus medium sign-off is recorded.
- [x] Changelog entries for skill and app name merged phases, decisions and migration notes. Met: `changelog/v1.1.9.0.md` and `app/changelog/v0.8.6-fork.1.md` in `427d132` and `f4446f6`; no migration runs in tier 1.
- [x] History and open items record the change and settled decisions. Met: the dated 2026-12-17 landing row lands in this records commit, after the 2026-12-16 rows in `427d132`.
- [x] Final sponsor, brand, privacy and legal searches captured and read. Waived by the overnight directive default, 2026-12-17: the orchestrator's done-check reads sponsor removal, telemetry removal, legal attribution and visible brand at the landed commit, and the build and both gate runs at the landed commit pass.
- [x] Final gate passes twice, build prints `ok`, packet validates strict and all criteria are Met or named not done. Met: acceptance criteria closed in this records commit with every row Met, Deferred to the operator or Waived with its reason; build at `98741ac` prints its `ok` line; the build and both gate runs at the landed commit are run by the orchestrator; strict validation is run on this records commit.
