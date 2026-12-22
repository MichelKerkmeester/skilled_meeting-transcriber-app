---
title: "Implementation Plan: Phase 78: fork-rebrand-and-sponsor-removal"
description: "How the fork removes upstream sponsor and support material first, then takes the rebrand in three tiers: user-visible name, identity with fixture-proven migration, and internal renames after 074-flatten-app-layout."
trigger_phrases:
  - "fork rebrand and sponsor removal plan"
  - "fork rebrand phases"
  - "sponsor removal plan"
  - "rebrand migration plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 78: fork-rebrand-and-sponsor-removal

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift/SwiftUI macOS app, shell and Python scripts, Markdown and HTML docs, JSON metadata |
| **Planning files** | Seven documents under `specs/system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal/` only |
| **Later build surfaces** | App sources, tests, scripts, assets, website/docs, README, catalog, playbook, `.github` paths, root skill docs and scripts |
| **Testing** | Fixture library migration tests, screenshot renders from synthetic data, app gate twice, `scripts/fork.sh build`, conversion tool tests |
| **Owners** | DeepSeek for logic and docs; Opus medium for visual items such as About, app icon and share card |

### Overview

Phase 1 removes upstream sponsor, donation and TelemetryDeck material first, because it needs no name. Phase 2 replaces user-visible branding with Skilled Transcriber. Phase 3 changes identity only where the operator's Q1 to Q5 answers require it, with a migration proven on a fixture library before any real data is touched. Phase 4 renames internal symbols, files and folders after `074-flatten-app-layout`. Phase 5 finishes docs, screenshots and changelog. The name, bundle ID, CLI name, skill name and repo rename stay open in `spec.md` section 8.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] Baseline gate, checker and render counts captured from the current tree
- [ ] Q1 to Q7 answered, with the chosen name, casing and domain
- [ ] Tier 1 and tier 2 file lists confirmed against the inventories in `spec.md`
- [ ] Fixture library design reviewed and real library explicitly out of bounds

### Definition of Done
- [ ] Sponsor inventory remove and replace rows are all gone outside legal and historical records
- [ ] Legal attribution check passes: LICENSE, NOTICE, DCO and credits present
- [ ] Tier 1 renders reviewed: About, menu bar, onboarding, settings, share card, export footer, icon
- [ ] Tier 2 fixture migration passes loss, duplication, idempotence and rollback checks
- [ ] Tier 3 lands only after 074, or deferral is recorded in a decision record
- [ ] Gate passes twice, build prints `ok`, `acceptance-criteria.md` rows are all Met or named not done
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- **Sponsor layer**: user-facing sponsor and donation surfaces live in About, contribution milestone prompt, README, docs site, design specimens and assets; telemetry sends through TelemetryDeck app IDs in scripts and Info.plist. Remove those surfaces and IDs while keeping LICENSE, NOTICE, DCO, third-party acknowledgements and upstream credit.
- **Name layer**: `AppIdentity` reads `CFBundleName`, `CFBundleDisplayName` and `TranscriberSupportDirectoryName`; `TranscriberPaths` builds the support directory from that name. Tier 1 changes copy and assets only. Tier 2 changes identity only behind migration and an operator decision.
- **Migration layer (tier 2)**: a new migration step reads old support path and keychain namespace, writes new path or keys with a sentinel marker, verifies counts and readback, and keeps the old copy as read-only fallback until operator confirms. It is idempotent: a second run with the sentinel does nothing. It never deletes the only copy.
- **Compatibility layer**: old URL scheme and old CLI name or skill symlink can remain aliases for one release. Old bundle ID and old signing identity cannot remain aliases: TCC, Keychain ACL, login item, Shortcuts and Sparkle feed follow the active bundle and signature.
- **Tier separation**: tier 1 touches only visible strings, images, docs and site. Tier 2 touches identity and storage. Tier 3 touches internal names only. Tier 3 waits for `074-flatten-app-layout` so file and folder renames do not collide.
- **Fixture boundary**: every migration, permission, keychain and render test runs with a synthetic support directory, synthetic database, synthetic config and fake keys under a temp HOME or `CFFIXED_USER_HOME`. The real `~/Library/Application Support/Skilled Transcriber` is never read, copied or opened by this plan's tests.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 0: Name decision (logic owner, DeepSeek; decision by operator)
Confirm the shortlist link and record the operator's name, casing and domain in `spec.md` Q1. Freeze the placeholder Skilled Transcriber and lower-case `skilled-transcriber` until then. No code or doc outside the packet changes. Records: updated Q1 answer in `spec.md`.

### Phase 1: Sponsor removal (independent of the name; logic owner DeepSeek, visual owner Opus medium for About)
Remove the About Donate row and URL, milestone Buy Me a Coffee action and button, README sponsor block, sponsor logos, website support link, export footer upstream link, and TelemetryDeck network analytics and app IDs. Update catalogs, playbook, privacy and terms text. Keep legal attribution. Visual owner re-lays out About after removing the Support and Privacy rows. Records: sponsor search output with zero non-legal hits, About render, updated catalog and playbook.

### Phase 2: Tier 1 user-visible rebrand (logic owner DeepSeek for strings and docs, visual owner Opus medium for About and icon)
Replace display name, About, menus, onboarding, settings, share card, export footer, app icon, menu bar template, brand assets, README, website, skill docs, catalog, playbook and re-rendered screenshots. No bundle ID, support folder, keychain, CLI binary or skill name change in this tier. Records: renders, screenshot set, docs diff, gate.

### Phase 3: Tier 2 identity with migration (logic owner DeepSeek; visual review only if icon treatment changes with bundle display)
Apply only the identity items the operator approves in Q2 to Q5. Build the fixture library and signed fixture build first. Implement support-folder, keychain, defaults and URL scheme migration; new bundle ID and signing team if approved; TCC, login item, Shortcuts, Cotypist input source and Sparkle feed changes. Verify against the fixture library, never the real one. The real library step is held until operator go-ahead and a dated backup. Records: fixture migration test log, rollback test log, permission checklist, signed fixture build log.

### Phase 4: Tier 3 internal renames after 074 (logic owner DeepSeek)
Wait for `074-flatten-app-layout` to land. Then rename modules, type prefixes, `Skilled Transcriber-*.swift` files, folder names and internal labels mechanically, update `fork/conversion/renames.json` and tests. This phase is optional if operator keeps internal names; deferral needs a decision record. Records: conversion tool tests, app gate twice, build.

### Phase 5: Docs, screenshots and changelog (logic owner DeepSeek for docs, visual owner Opus medium for screenshots)
Update skill docs, references, catalog, playbook, changelog and history records. Re-render screenshots and share card from synthetic fixtures after tier 1 and tier 2 land. Final sponsor and visible-brand searches, legal attribution check, validation and closure. Records: screenshot set, catalog/playbook checkers, changelog entries, `acceptance-criteria.md`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- **Fixture library**: create synthetic support directory with SQLite database built from schema and sample rows, sample config, fake audio file, exports and fake keychain entries under temp HOME. Never point at `~/Library/Application Support/Skilled Transcriber`.
- **Migration tests**: first run moves or copies to new path, returns counts equal to source; second run is a no-op; a simulated failure mid-copy leaves source intact; rollback restores old path state; no duplicated rows or files.
- **Keychain and defaults tests**: fake keychain or injectable vault converts old namespace to new, reads back, keeps old until verified. Defaults keys read new before old fallback.
- **Permission and identity checklist**: signed fixture build on a fresh test account or temp home checks microphone, screen recording, accessibility, input monitoring, calendar, contacts, Apple Events, login item, Shortcuts, Cotypist input source and Sparkle feed.
- **Search checks**: exact term searches for sponsor, donation, buy me a coffee, TelemetryDeck app IDs, upstream URLs and tier 1 visible brand; results limited to legal and historical allowlist.
- **Render checks**: About, menu bar, onboarding, settings, share card, export footer, app icon and one screenshot page from fixtures.
- **Gate and regression**: extend existing suites only; add new suite to `scripts/fork.sh` `TEST_FILTERS` if new; run gate twice from final tree and `scripts/fork.sh build`.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- `074-flatten-app-layout` for tier 3 folder renames.
- Name shortlist at `~/transcriber-recovery/ds-runs/names/results.md` for Q1.
- Operator answers to Q2 to Q7 before phase 3 changes identity.
- Fixture library harness, synthetic DB and temp HOME, never the real library.
- `transcriber-app/scripts/build_native_app.sh`, `release*.sh`, `xcode/project.yml` for bundle and signing changes.
- `transcriber-app/AGENTS.md:189`, `design-system/README.md:372-374` and `docs/credential-storage.md:13` rules to amend when tier 2 is approved.
- `scripts/fork.sh`, `transcriber-app/fork/conversion` tests and app gate.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

No branch is created by this packet and no stored data changes. Phase 1 and tier 1 changes are copy, asset and doc edits that revert cleanly by reverting their commits. Tier 2 migration keeps the old support folder and old keychain items until verified; rollback restores old bundle, old signing identity and old path, and removes only sentinel and new copies created by the migration. Tier 3 renames revert as one mechanical commit using the conversion map. The real library is backed up with a dated copy before any migration and is never deleted by the migration code.
<!-- /ANCHOR:rollback -->
