---
title: "Feature Specification: Phase 78: fork-rebrand-and-sponsor-removal"
description: "Give the Skilled Transcriber fork its own name and remove the upstream project sponsor and support material: a full sponsor inventory with decisions, a counted rename inventory grouped by tier, risks, open questions and a phased plan. Tier 1 landed as Skilled Transcriber with the sponsor and network telemetry removal; the hidden install is deferred to the operator and tier 2 and tier 3 are parked."
trigger_phrases:
  - "fork rebrand and sponsor removal"
  - "rename Skilled Transcriber fork"
  - "remove Skilled Transcriber sponsor material"
  - "app fork rebrand plan"
  - "fork name decision"
  - "sponsor inventory"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 78: fork-rebrand-and-sponsor-removal

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, the operator asked for both changes on 2026-12-14 |
| **Status** | Done for tier 1, landed as 427d132, f4446f6, 98741ac, cd2439b and 952f28e; hidden install deferred to the operator; tier 2 and tier 3 parked |
| **Created** | 2026-12-14 |
| **Branch** | main; landed as 427d132, f4446f6, 98741ac, cd2439b and 952f28e |
| **Parent Spec** | ../spec.md |
| **Phase** | 78 of 78 |
| **Predecessor** | 077-sk-code-transcriber-local-mode |
| **Successor** | None |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, the operator answers Q1 to Q7 including the name, and a later build can execute phase 1 alone and tiers 1 to 3 with the fixture-library proof named here. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the fork's user-visible name, identity and internal names, and every piece of the upstream project sponsor, support, donation, analytics and branding material left in the repository. It records the inventories, the per-hit decisions, the risks, the questions and the phase plan. It does not rename, delete, stage or commit anything now.

**Dependencies**:

- `074-flatten-app-layout`, which moves the app folder layout; tier 3 waits for it so files are not renamed twice.
- `~/transcriber-recovery/ds-runs/names/results.md`, the local name shortlist. It is not copied into the repository.
- `071-models-list-row-fields`, whose seven-document shape this packet copies.
- `scripts/fork.sh` and the app gate, which the later build runs before closing each phase.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

> Link decision, 2026-12-15 (verbatim): "we should update those links to point to our repo / coffee". The operator saw the upstream milestone notification ("transcribed 175 meetings", with GitHub and Buy Me a Coffee buttons). The support links are REPOINTED, not removed. That overrides the "remove" verdicts for these rows in section 4:
> - `about-view.swift:14` and `contribution-milestone-prompt.swift:17` (`github.com/the upstream project`) point to `https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app`, which is the repo's current GitHub name; GitHub redirects the old one.
> - `about-view.swift:15` and `contribution-milestone-prompt.swift:19` (`buymeacoffee.com/phequals7`) point to `https://www.buymeacoffee.com/michelkerkmeester`, the operator's own page, as used in the root `README.md:9`.
> - `diagnostic-incident.swift:242,250` (upstream `issues/new`) point to the fork's issues page, so bug reports stop going upstream.
> - `iphone-bridge-links.swift:8` (`the upstream project-ios`) stays an open question: there is no fork iOS app, so hide or remove it.
> The milestone prompt keeps working with our links. This is the first tier 1 item, independent of the rest of the rename. Its tests (contribution milestone tests and models tests) stay green.
>
> Landed and installed, 2026-12-16. The repointed links shipped in fork commit `80af3d2`, and the iPhone pairing sheet dropped its upstream iOS link. The staged build was installed at 17:27 local after a no-recording check (meetings 189, 188 and 187 completed), with the app quit by AppleScript and relaunched hidden (`open -g -j`). `codesign --verify --deep --strict` passed, the installed binary carries the fork repo and issues URLs, `transcriber-cli meetings list` answers, and `fork.sh status` reports the 0.8.6 fork build. The app and config backups are under `~/Library/Application Support/transcriber-fork/backups/` and `~/Library/Application Support/Skilled Transcriber/`, stamped `2026-12-16-1727`.

> Name decision, 2026-12-14 (verbatim): "Skilled Transcriber will be the name of our app". The name joins the operator's Skilled family. It replaces the earlier placeholder everywhere in this packet. The bundle ID, CLI and skill-name questions (Q2 to Q5) stay open with their defaults.

> Operator decision, 2026-12-14: "when we renamed we should also rename transcriber-app folder to /app". The `transcriber-app/` folder becomes `app/` as part of the rename, so the folder name no longer carries the old product name. The flatten and the rebrand coordinate: the flatten moves the packages up into the app folder, and the rename makes that folder `app/`. Do both moves in the same release window, so paths change once.
>
> Operator, 2026-12-14: "And ofcourse update all path references". Every reference to `transcriber-app/`, `native/` and the old package paths is updated in the same change: scripts, Package.swift, the Xcode project, .gitignore, the build cache layout, the screenshot harness commands, the docs, catalog and playbook, the skill references, AGENTS.md, the READMEs, the spec docs and the loop scripts. Done means `rg -n "transcriber-app/|/native/"` over the tracked tree returns only intended history lines, the doc link checkers pass, and the build, both gates and the install pass on the new paths.

### User Request (verbatim, 2026-12-14)

> "actually I want to give our Skilled Transcriber fork a unique name other than Skilled Transcriber."

> "And remove all Skilled Transcriber sponsor stuff that might still be in any folders".

### Problem Statement

The app under `transcriber-app/` is a fork of the upstream project. It still carries upstream's identity: the display name `Skilled Transcriber`, the bundle ID `com.skilled.transcriber`, the `transcriber-cli` executable, the `sk-cli-skilled-transcriber` skill name and thousands of `Skilled Transcriber` names in source, docs, catalog, playbook, website files and screenshots. It also still carries upstream's support and sponsor material: a Donate button and Buy Me a Coffee link in About and in the milestone prompt, upstream README sponsor logos and badges, a website support link, upstream TelemetryDeck analytics and its sponsor logo, and brand and website assets from upstream.

### Purpose

Remove upstream sponsor, donation and analytics material first, since that work does not depend on the new name. Then offer a tiered rebrand so the user-visible name can change without risking the user's real library, credentials, permissions or update path. Keep legal attribution intact: LICENSE, NOTICE, DCO, third-party acknowledgements and upstream credit stay.

### Name Decision (recorded 2026-12-14)

The name is chosen: `Skilled Transcriber`, with lowercase form `skilled-transcriber`. The earlier shortlist lives at `~/transcriber-recovery/ds-runs/names/results.md` (100 names checked on 2026-12-14: 52 TAKEN, 14 CROWDED, 34 LIKELY FREE). The operator chose the name and its casing in Q1. The domain and switch date follow the 2026-12-16 default recorded in section 8. This answer is revised by the UI review fixes, 2026-12-17: the unverified domain was removed from shipped code and copy, and shipped links point at the fork GitHub repository `https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app`.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read on 2026-12-14 with `git grep` and `rg` over the working tree, excluding `meeting-notes/`, `.git/`, `.worktrees/`, build output, `local-settings.json` and `config.json`. Nothing outside the repository was read; `~/Library/Application Support/Skilled Transcriber` was not opened.

```text
tracked non-spec "Skilled Transcriber" occurrences, case-insensitive: 26,281 in 1,575 files
spec documents (working tree, ignored machinery excluded): 14,474 in 760 files
sponsor logo links in transcriber-app/README.md: 4 (lines 233, 237, 239, 241)
upstream Buy Me a Coffee links: 16 across README, docs, app UI and prompt code
TelemetryDeck package references in Package.swift: 2 (lines 40, 87)
Skilled Transcriber-*.swift files under sources and tests: 51
distinct Skilled Transcriber* identifiers in sources: 173
folders whose name contains Skilled Transcriber outside specs: 9
com.skilled.transcriber.* and com.transcriber identifiers: 250 occurrences
transcriber-cli references: 1,541 occurrences
sk-cli-skilled-transcriber references in this repository: 141 occurrences
```

The app source and test trees alone hold 10,720 occurrences in 798 files. The repo name on GitHub is `MichelKerkmeester/meeting-transcription-agent-cli-skill`; the AI Systems mirror folder is `AI Systems/Skilled Transcriber Meeting Transcriptions`.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Sponsor and support inventory with remove, replace or keep per hit, across the app About view, menu bar, onboarding, settings, share card, export footer, update feed, website files, README badges, docs, assets, catalogs and `.github`.
- Telemetry and analytics removal as upstream-support material (TelemetryDeck app IDs and sponsor logo), while retaining local-only word insights.
- Rename inventory, counted and grouped, with a three-tier recommendation.
- Risks, open questions, phased plan with owners and concrete first tasks.
- Legal attribution kept: both LICENSE files, `transcriber-app/NOTICE`, `transcriber-app/DCO`, About Acknowledgements, third-party credits and upstream credit.

### Out of Scope

- Choosing the name now.
- Editing, renaming, moving or deleting any file outside this packet.
- Reading or touching the real library, `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Skilled Transcriber`.
- Rewriting historical spec packets, changelog entries or git history.
- Signing, notarizing, releasing, staging or committing anything.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `spec.md` | Create | This document: requests, sponsor inventory, rename inventory, risks and questions |
| `plan.md` | Create | The tiered architecture, phases with owners and rollback |
| `tasks.md` | Create | Concrete tasks for phases 0 to 5 and the verification checklist |
| `checklist.md` | Create | One line per thing that must be true before the rebrand is called done |
| `acceptance-criteria.md` | Create | The closure gate for this packet |
| `description.json` | Create | Packet metadata |
| `graph-metadata.json` | Create | Packet graph metadata, repaired by the spec tooling |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:sponsor-inventory -->
## 4. SPONSOR AND SUPPORT INVENTORY

### Search Terms and Counts

| Term | Matches | Decision |
|------|---------|----------|
| `sponsor` | 5 | Remove 4 sponsor logo links in `transcriber-app/README.md`; keep 1 word in the Phonon CC BY 4.0 license text (`resources/licenses/Phonon-2.5-CC-BY-4.0.txt:185`) |
| `funding` / `FUNDING.yml` | 0 outside specs / 0 | Nothing to remove; new repo needs no funding file unless the operator adds one |
| `Buy me a coffee` / `buymeacoffee` | 17 occurrences in 9 files | Remove all upstream `phequals7` links and badge; keep root `README.md:9` (the operator's own badge) unless Q5 says remove |
| `Patreon` | 0 | None |
| `GitHub Sponsors` | 0 | None |
| `donate` / `donation` | 12 occurrences | Remove the About Donate row and URL; remove milestone support copy; update docs, catalog, playbook and design specimens |
| `support the project` | 0 | None |
| `Ko-fi` / `Open Collective` | 0 / 0 | None |
| `paywall` / `license key` / `premium` | 0 / 0 / 0 | No paid licensing or paywall code exists |
| `Pro` | 3 product hits | Replace `Skilled Transcriber Pro Cleanup` (`settings-view.swift:1615`); keep Bodhan tier `Pro` (`models-view.swift:1871`) and ChatGPT Plus or Pro (`onboarding-view.swift:1776`) |
| `upgrade` | update and changelog wording | Keep; no paid upgrade path exists |
| `telemetry` / `analytics` | 66 / 48 files outside docs, catalog, playbook and specs | Remove upstream TelemetryDeck network telemetry and IDs; keep local word count and timing that never leaves the Mac; update privacy text |
| Upstream links `Skilled Transcriber-HQ`, `transcriber.works`, `transcriber-hq.github.io`, `freedspeech.xyz`, `phequals7` | Many across UI, docs, README, site, scripts | Remove sponsor and donation links; replace product, repo, download, feed and website links with Skilled Transcriber's; keep upstream attribution links in NOTICE and credits |

### Per-Hit Inventory and Decisions

| Area | File:line | Finding | Decision |
|------|-----------|---------|----------|
| About view | `transcriber-app/native/sources/native-app/about-view.swift:14-15` | `githubURL` points to `the upstream project`; `donateURL` points to `buymeacoffee.com/phequals7` | Replace GitHub URL with Skilled Transcriber repo or remove until Q4; remove donate URL |
| About view | `about-view.swift:54-71` | Support development row with heart icon and Donate button | Remove whole row and section if empty |
| About view | `about-view.swift:75-78` | Source code GitHub button | Replace target with Skilled Transcriber repo, or remove if private |
| About view | `about-view.swift:98` and `:119-123` | Anonymized GitHub issue help text; Disable anonymous analytics row and TelemetryDeck note | Replace issue text with Skilled Transcriber repo wording; remove analytics row and note with telemetry |
| About view | `about-view.swift:105-113` | Share Skilled Transcriber row, Post on X and LinkedIn buttons | Replace Skilled Transcriber with Skilled Transcriber; keep sharing if the share URLs are updated |
| About view | `about-view.swift:149-173` | Third-party acknowledgements list | Keep; add a short the upstream project credit line |
| Menu bar | `app-delegate.swift:251` | Menu item What's New in Skilled Transcriber | Replace with What's New in Skilled Transcriber |
| Menu bar | `app-delegate.swift:597` | Download page URL `transcriber-hq.github.io/Skilled Transcriber/` | Replace with Skilled Transcriber download page or repo releases |
| Menu bar | `app-delegate.swift:146`, `build_native_app.sh:30`, `:429-431` | Sparkle feed URL and upstream EdDSA key | Replace with Skilled Transcriber feed and Skilled Transcriber key in tier 2; see update feed rows |
| Onboarding | `onboarding-view.swift:81`, `:611`, `:617`, `:632`, `:635` | Bundled `transcriber_app_icon` logo, bring Skilled Transcriber forward, accessibility label, Welcome to Skilled Transcriber | Replace copy and logo asset in tier 1; no sponsor link exists in onboarding |
| Onboarding | `onboarding-view.swift:1776` | Use your ChatGPT Plus or Pro subscription | Keep, provider requirement |
| Settings | `settings-view.swift:1615` | Skilled Transcriber Pro Cleanup uses its trained cleanup instructions | Replace with Skilled Transcriber Cleanup or neutral trained-cleanup wording |
| Settings | `settings-view.swift:8`, `settings-definitions.swift:38-48` | TelemetryDeck import and anonymous analytics definition | Remove with telemetry |
| Share card | `insights-share-view.swift:66`, `:178`, `:365`, `:414-420` | Skilled Transcriber activity file name, transcriber.works text and TranscriberShareMark wordmark | Replace with Skilled Transcriber name, domain and mark |
| Share card | `transcriber-app/assets/insights-share-background.png`, insights share renderer | Branded background and app icon | Replace assets; Opus medium reviews the new card |
| Export branding | `meeting-export-branding.swift:13`, `:28`, `:36`, `:51`; `resources/export-logo.png` | Exported with Skilled Transcriber Markdown and PDF footer, logo | Replace footer text, URL and logo, or disable footer if Q1 says so |
| Export branding | `assets/export-footer.txt:1`, `:3`; root `scripts/export_notes.py:47` | Skill export footer with upstream logo and transcriber.works link | Replace with Skilled Transcriber footer or no footer |
| Milestone prompt | `contribution-milestone-prompt.swift:18-21`, `:54-75`; `dashboard-root-view.swift:385-394` | Buy Me a Coffee action, URL, alert button, coffee reward copy | Remove coffee action and button; replace Skilled Transcriber brand and URL; GitHub star points to Skilled Transcriber repo or is hidden |
| Telemetry code | `Package.swift:40`, `:87`; `native-app/product-analytics*.swift`, `telemetry-*.swift`, `cotypist-analytics.swift`, `diagnostic-incident-reporter.swift`, `dictation-startup-telemetry.swift` | TelemetryDeck SDK and emitters | Remove upstream network telemetry; keep local-only word analytics |
| Telemetry config | `transcriber-app/scripts/transcriber_telemetry_channels.sh:7-9`; `build_native_app.sh:24-25`, `:75-92`, `:407-410`; `release*.sh` telemetry env | Upstream TelemetryDeck app IDs and Info.plist keys | Remove IDs, checks, keys and script; never send to upstream's account |
| Website | `transcriber-app/docs/index.html:523`, `:531`, `:619` | Star on GitHub link, support link to buymeacoffee, GitHub star fetch | Remove support link and upstream star fetch; replace GitHub links with Skilled Transcriber |
| Website | `transcriber-app/docs/index.html:6-25`, `:489-507`, `:541-548`, `:570-600`, `:632` | Title, metadata, freedspeech.xyz canonical and download, pHequals7 author, Skilled Transcriber name, brew cask, xattr path, FAQ | Replace with Skilled Transcriber website config and copy or take the site offline until ready |
| Website | `transcriber-app/docs/download/index.html:6`, `:8`, `:71-78` | Downloading Skilled Transcriber; redirect to Skilled Transcriber-HQ releases | Replace with Skilled Transcriber release page or remove page |
| Website | `transcriber-app/docs/privacy.html:116`, `:167-175`, `:181`, `:190` | freedspeech.xyz back link, Anonymous Usage Analytics and TelemetryDeck section, upstream GitHub links | Remove analytics section if telemetry is removed; replace name and links; keep MIT attribution |
| Website | `transcriber-app/docs/terms.html:116`, `:132`, `:164` | freedspeech.xyz back link, Skilled Transcriber MIT paragraph, upstream issue link | Replace name and links; keep MIT license statement |
| Website | `transcriber-app/docs/llms.txt:1-40` | Skilled Transcriber summary, upstream GitHub, download, Support line 29, Author | Regenerate for Skilled Transcriber; keep upstream author credit |
| Update feed | `transcriber-app/docs/appcast.xml`, `appcast-preprod.xml` | Upstream release enclosure URLs, Skilled Transcriber names and feed URLs | Replace with Skilled Transcriber feed entries and signing key, or retire old feed after cutover |
| Update feed | `transcriber-app/scripts/merge_appcast_item.py:32`; `release.sh:178`, `:251`, `:263`, `:326`, `:660-661`; `release-preprod.sh:17`, `:63`, `:398`; `release-alpha.sh:140`, `:348`; `verify_update_flow.sh:15`, `:160`; `test_merge_appcast_item.py` fixtures | Upstream repo, feed and DMG URLs | Replace with Skilled Transcriber repo, feed and DMG paths; keep fixtures synthetic |
| README badges | `transcriber-app/README.md:8`, `:18`, `:24` | Trendshift badge, Buy Me A Coffee badge, upstream ChatGPT plugin link | Remove badges and plugin link |
| README support | `transcriber-app/README.md:220-222` | Support guide link and Buy Me A Coffee badge | Remove upstream support link and badge; replace with Skilled Transcriber support path |
| README sponsors | `transcriber-app/README.md:229-241` | Sponsor block: Greptile, OpenAI Codex, TelemetryDeck, CodeRabbit, JarvisLabs logos | Remove the sponsor block and asset references |
| README links | `transcriber-app/README.md:33`, `:73`, `:87`, `:101-106`, `:126`, `:173`, `:192`, `:273-286`, `:292-296` | transcriber.works docs, blog, privacy and terms links; Skilled Transcriber-HQ repo, release and plugin links; Star History chart | Replace product links with Skilled Transcriber's; remove upstream promo links and Star History |
| README credits | `transcriber-app/README.md:244-261` | Third-party library and model attribution, including Skilled Transcriber-HQ Hugging Face conversion links | Keep; these are legal attribution |
| Root README | `README.md:9` | Operator's own Buy Me a Coffee badge (michelkerkmeester) | Keep unless Q5 says remove; not the upstream project material |
| Root README | `README.md:3`, `:21`, `:93`, `:100-102`, `:116`, `:376-378` | Skill title and the upstream project links | Replace with Skilled Transcriber skill and app; keep short upstream credit |
| Root README | `README.md:384-409` | Copied upstream README block: OG image, Trendshift, license badge, Buy Me A Coffee badge line 403, ChatGPT plugin link line 409 | Replace block with short upstream attribution; remove badges and sponsor links |
| Assets | `transcriber-app/assets/sponsors/coderabbit.svg`, `greptile.svg`, `jarvislabs.png`, `telemetrydeck.svg` | Four upstream sponsor logos | Remove after README sponsor block is gone |
| Assets | `transcriber-app/assets/app_icon.png`, `app.icns`, `github-ss.png`, `readme-og.jpg`, `repository-open-graph*.png`, `menu_m_template*.png`, `design-system/assets/brand/*`, `design-system/design-system.html` | Upstream app icon, logo, screenshots and brand specimens | Replace with Skilled Transcriber artwork; Opus medium owns icon and visual review |
| Design system | `transcriber-app/design-system/design-system.html:824`; `styles/mapping.md:185`; `README.md:443` | Donate button specimen and Donate mention; upstream brand source URL | Remove or replace Donate specimen; update brand source credit |
| Design system | `transcriber-app/design-system/assets/brand/assets.json` lines 2-143; `design-system.html:675`, `:728` | transcriber.works brand asset URLs and local brand files | Replace with Skilled Transcriber brand assets or mark as retired |
| Catalog | `transcriber-app/feature-catalog/app-shell/about-screen.md:31`, `:53` | Describes Donate, GitHub and analytics rows | Update after phase 1 |
| Catalog | `transcriber-app/feature-catalog/app-shell/analytics-opt-out.md`; `app-shell/feature-catalog.md` analytics entries; `search-and-insights/contribution-milestone.md:29` | Telemetry opt-out feature; Buy Me a Coffee and tweet buttons | Remove telemetry feature entry if telemetry is removed; remove coffee button from milestone entry |
| Playbook | `transcriber-app/manual-testing-playbook/app-shell/about-screen.md`, `analytics-opt-out.md`, `search-and-insights/contribution-milestone.md` | Scenarios check Support and Donate rows and analytics toggle | Update scenarios with the new About and milestone behavior |
| Docs | `transcriber-app/docs/product/telemetry-measurement-plan.md:38` and whole file; `docs/release-notes/*.md`; `docs/appcast*.xml` release notes | Telemetry plan, release-note names and upstream links | Remove or archive telemetry plan; keep historical release notes as history with branding accepted as old |
| `.github` | `.github/dependabot.yml:2-3`; `PULL_REQUEST_TEMPLATE.md:10-11`; `workflows/conversion-tools.yml:11-12`, `:24-28`; `workflows/README.md:3`, `:18` | No FUNDING.yml and no sponsor links; only `transcriber-app/` path mentions | Keep CI unchanged in phase 1; update paths in tier 3 or docs phase |
| Legal, keep | `transcriber-app/LICENSE`; `LICENSE`; `transcriber-app/NOTICE`; `transcriber-app/DCO`; `Phonon-2.5-CC-BY-4.0.txt:185`; `fork/UPSTREAM.json`; `fork/README.md:313`; About acknowledgements; `README.md:244-261` | MIT copyright Pranav Hari; root MIT copyright Michel Kerkmeester; vendored licenses; DCO text; upstream provenance | Keep verbatim; add the upstream project credit in README and About |
| Historical | `specs/**`, `changelog/**`, `transcriber-app/docs/reports/**`, old release notes | Records of earlier phases and releases | Keep as historical record; do not rewrite |
<!-- /ANCHOR:sponsor-inventory -->

---

<!-- ANCHOR:rename-inventory -->
## 5. RENAME INVENTORY

### Counts by Area

Counts are case-insensitive `Skilled Transcriber` occurrences in tracked non-spec files on 2026-12-14, excluding `meeting-notes/`, build output and ignored machinery. Spec documents are counted separately because they are historical records.

| Area | Hits | Files | Notes |
|------|------|-------|-------|
| App sources | 7,438 | 410 | 5,902 `Skilled Transcriber` + 1,413 `Skilled Transcriber`; 7,561 Skilled Transcriber* identifier occurrences; 173 distinct identifiers |
| App tests | 3,282 | 388 | 2,103 `Skilled Transcriber` + 952 `Skilled Transcriber`; 51 Skilled Transcriber-*.swift files across sources and tests |
| App scripts | 842 | 51 | Build, release, test and telemetry scripts |
| App docs | 555 | 43 | Website HTML, release notes, product and architecture docs |
| App catalog + playbook | 6,323 | 544 | 4,710 in app feature-catalog, 1,613 in app manual-testing-playbook |
| App root docs | 539 | 6 | README 104, ARCHITECTURE 287, AGENTS 55, CONTRIBUTING 48, database-schema 42, REVIEW 3 |
| App design system | 257 | 14 | Brand assets, specimens and mapping |
| App assets and screenshots | 164 text refs plus 121 PNG screens | 121 screenshots | transcriber-github-ss, readme-og, 121 dark screen captures, component captures and index.md |
| App fork docs and tools | 5,323 | 19 | renames.json 753, fork README 75, conversion scripts and tests |
| Root skill docs | 242 | 10 | README 101, SKILL 42, USER-GUIDE 35, ROUTER 19, AGENTS 14 and others |
| Root references, scripts, assets | 612 | 21 | references 403, scripts 193, assets 16 |
| Root catalog, playbook, changelog | 432 | 50 | 97 catalog, 276 playbook, 59 changelog |
| `.github` | 13 | 4 | Path references only |
| Spec documents | 14,474 | 760 | Historical; ignored machinery excluded |
| **Total non-spec** | **26,281** | **1,575** | **About 40,755 including spec documents** |

### Groups, Required Change and Safe Internals

| Group | Where | What must change for a clean rebrand | Tier | What can safely stay internal |
|-------|-------|--------------------------------------|------|-------------------------------|
| Display and bundle name | `build_native_app.sh:19-28` (`APP_NAME=Skilled Transcriber`, display `Skilled Transcriber`, `Skilled Transcriber.app`, executable `Skilled Transcriber`, support dir `Skilled Transcriber`); `about-view.swift`, `onboarding-view.swift:635`, `app-delegate.swift:251`, `settings-view.swift:1615`, `dashboard-root-view.swift`; `app-identity.swift:8-30`; `xcode/project.yml:28`, `:38-41`; Info.plist keys in `build_native_app.sh:378-431` | Display name, bundle name, About, menus, onboarding, dialogs, share card, export footer; Info.plist usage strings; menu bar title and app icon description | Tier 1 for visible strings and bundle name; Tier 2 for bundle ID | `AppIdentity` logic can stay; default fallback strings update with tier 1 |
| Bundle ID and container | `build_native_app.sh:23` `com.skilled.transcriber`; `project.yml:16`, `:38`, `:41`; dev lanes `com.skilled.transcriber.dev.a/b/c`; canary `com.skilled.transcriber.canary`; preprod `com.skilled.transcriber.preprod`; UTType `com.skilled.transcriber.sidebar-tab` at `build_native_app.sh:396`; CloudKit `iCloud.com.transcriberhq.transcriber` (21 refs); release scripts | New bundle ID if Q1 says change; or keep `com.skilled.transcriber` and document why | Tier 2 (open Q1) | Intermediate Xcode project bundle ID is throwaway; internal lane suffixes can stay |
| Executable and `transcriber-cli` | `Package.swift` product and target `transcriber-cli` and `TranscriberApp`; `sources/transcriber-cli`; 1,541 `transcriber-cli` references across skill docs, references, scripts, app help and tests | CLI name is in commands, docs, skill scripts and user habits; if renamed, add Skilled Transcriber alias and keep old alias for one release | Tier 2 (open Q2) | Internal target name `TranscriberCLI`, source folder and dispatch queue labels |
| Swift modules, packages, type prefixes | `Package.swift` (`TranscriberNative`, `TranscriberCore`, `TranscriberAppCore`, `TranscriberApp`, `TranscriberAppShell`, `TranscriberCLI`, `TranscriberLLM`); 7,561 `Skilled Transcriber*` identifier occurrences, 173 distinct (`TranscriberTheme` 3,293, `TranscriberAction` 195, `TranscriberController` 145, `TranscriberShortcut` 116, `TranscriberQwen3AsrConfig` 87) | Clean source rebrand only; mechanical rename after 074 | Tier 3 | Type prefixes and module names are internal and may stay; no user-visible effect |
| File names | 51 `Skilled Transcriber-*.swift` files in `sources/` and `tests/` | Rename only in tier 3 after 074; keep converter renames in sync | Tier 3 | Tests, fixtures, internal files, historical docs |
| Folder names | `transcriber-app`, `transcriber-app/native`, `xcode`, `sources/transcriber-cli`, `transcriber-core`, `transcriber-llm`, `transcriber-native-app`, `transcriber-native-app-shell`, `tests/transcriber-tests` (9 tracked folders outside specs) | Tier 3 after `074-flatten-app-layout`; do not fight the pending layout move | Tier 3 | Internal workspace folders; keep a compatibility symlink if needed |
| UserDefaults and Keychain | `telemetry-privacy.swift:12-13` defaults keys `transcriber.disableAnonymousAnalytics`, `transcriber.analyticsConsentGeneration` (removed with telemetry); defaults domain `com.skilled.transcriber`; `credential-vault.swift:41` service `com.skilled.transcriber.credentials.<sha256(support path)>`; `chatgpt-auth-manager.swift:450` `com.skilled.transcriber.chatgpt-auth`; `docs/credential-storage.md:10-15` warns not to change namespace as part of copy cleanup | If bundle ID or support path changes, migrate keychain items by reading old, writing new, reading back; keep old namespace until verified; re-authentication fallback when signing identity changes | Tier 2 | Defaults keys for non-identity prefs can stay; old keychain namespace may stay readable |
| Application Support folder | `~/Library/Application Support/Skilled Transcriber` holds the real library (`transcriber.db`, `config.json`, audio, exports). `TranscriberPaths.defaultSupportDirectoryURL` in `paths.swift`; `TranscriberSupportDirectoryName` Info.plist key; dev/preprod/canary folders; skill scripts point to it (`scripts/vocabulary.py:38-40`, `export_notes.py:40-41`, others) | Plan a guarded one-time migration: app closed, dated backup exists, copy or move with a sentinel, verify row and file counts, keep old folder as fallback until user confirms; never delete source before verified copy; run first on a fixture library, never the real one | Tier 2 | Database filename `transcriber.db` can stay if Q1 keeps data path; internal backup names |
| URL scheme, notifications | `iphone-bridge-links.swift:7-14` `transcriber://sync?source=mac_bridge`, `transcriberdev://`, install link `the upstream project-ios`; `paths.swift:17-20` `com.skilled.transcriber.dataChanged`, `:28` `com.skilled.transcriber.dictionaryChanged`; `com.skilled.transcriber.speakerNamesChanged`; `com.skilled.transcriber.uiInspection.request`; logger subsystem `com.skilled.transcriber.native` | Change scheme, distributed notification names and install URL in tier 2; keep old scheme as alias so existing iPhone bridge QR codes keep working | Tier 2 | Logger subsystem, dispatch queue labels, local notification identifiers can stay internal |
| LaunchAgents and login item | No LaunchAgents found in the repo; login item uses `SMAppService.mainApp` in `launch-at-login-manager.swift:73-98`; post-meeting hook configured in app and skill | New bundle ID means the user re-enables the login item and re-grants notification permission | Tier 2 | Hook script path and launchd plist names, if any outside repo |
| Cotypist input method | `cotypist-setup.swift:62` `Contents/Library/Input Methods/TranscriberCotypist.app`, `:65` input mode ID `$BUNDLE_ID.inputmethod.Cotypist.en`; `build_native_app.sh:478-495` `TranscriberCotypist`, display name `Skilled Transcriber Cotypist`, bundle ID `$BUNDLE_ID.inputmethod.Cotypist`; socket queue `transcriber.cotypist.socket` | Rename helper, bundle ID and display name with bundle ID; user must add the new input source in System Settings and remove the old one | Tier 2 | Helper source folder `cotypist-input-method`, controller class names |
| Signing, notarization, iCloud, APNs | `build_native_app.sh:34` upstream Developer ID `Pranav Hari Guruvayurappan (58W55QJ567)`; `release.sh:69`; `App.entitlements`, `LocalOnly.entitlements`; provisioning profile `com.skilled.transcriber`; `iCloud.com.transcriberhq.transcriber`; APNs and CloudKit tied to bundle ID | Fork must sign with its own Developer ID or local-only identity; new bundle ID needs new profiles, container and APNs setup; keychain ACL trust and TCC reset with identity change | Tier 2 | Entitlements file structure and notarization scripts stay |
| Sparkle update feed | `build_native_app.sh:30`, `:429-431` feed `transcriber-hq.github.io/Skilled Transcriber/appcast.xml` and upstream EdDSA key; `app-delegate.swift:597`; `docs/appcast*.xml`; release scripts; `merge_appcast_item.py` | New feed URL under Skilled Transcriber, new EdDSA key pair, new appcast; never reuse upstream key for Skilled Transcriber builds; old feed stops updating once bundle ID or signing changes | Tier 2 | Sparkle framework wiring and release checklist structure |
| Skill `sk-cli-skilled-transcriber` | `SKILL.md:2` name; 141 references across `ROUTER.md`, catalog, playbook, changelog, graph metadata and scripts; symlinks `AI Systems/AI Systems/.claude/skills/sk-cli-skilled-transcriber`, `.opencode/skills/sk-cli-skilled-transcriber`, `.pi/skills/sk-cli-skilled-transcriber`; `AI Systems/AGENTS.md:5`; `USER-GUIDE.md:22` path | Rename frontmatter and folder links if Q3 says yes; keep old symlink alias for one release; update parent `AGENTS.md`; skill scripts read support dir and `transcriber-cli`, so migrate with tier 2 | Tier 2 (open Q3) | Internal script names, historical changelog titles, spec docs |
| Docs, catalog, playbook, screenshots | App docs 555, catalogs and playbooks 6,323, root docs 497, references 403, changelog 59; 121 dark screenshots and component captures; design system 257; `assets/export-footer.txt` | Replace visible brand and links in phase 5; re-render screenshots from synthetic fixture data after tier 1 UI; keep historical changelog and specs | Tier 1 and 5 | Ignored renders, old release notes, specs history |
| GitHub repo and AI Systems mirror | GitHub `MichelKerkmeester/meeting-transcription-agent-cli-skill` in root README badges and clone line; AI Systems path `AI Systems/Skilled Transcriber Meeting Transcriptions` in `USER-GUIDE.md:22`, `AGENTS.md`, root `README.md`, `AI Systems/.gitignore:128-136`, skill symlinks, spec archives | Rename GitHub repo and folder only on operator go-ahead; GitHub keeps redirects; AI Systems folder rename requires updating `.gitignore`, 3 symlinks, parent AGENTS.md and docs; do not rewrite git history | Tier 2 (open Q4) | Git history, old commit messages, archived spec paths |
| Root skill scripts | `scripts/vocabulary.py:38-40`, `export_notes.py:40-41`, `collect_meetings.py`, `move_meetings.py`, `file_new_meeting.py`, `status.sh`, `fork.sh` | Update support-dir path, DB path, CLI name and any Skilled Transcriber identity after tier 2 migration; add a compatibility fallback to old path until user migrates | Tier 2 | Internal helper names, comments, log messages |
| Fork tooling and specs | `transcriber-app/fork/**` 5,323 hits; `specs/**` 14,474 hits in 760 docs | Leave historical specs and fork provenance alone; only update conversion tooling if tier 3 folder names change | Tier 3 / keep | `renames.json`, conversion scripts, historical specs and SPEC references |
<!-- /ANCHOR:rename-inventory -->

---

<!-- ANCHOR:requirements -->
## 6. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The operator chooses the name, casing and URL/domain in Q1, recorded in `spec.md` before phase 2; the packet stays on placeholder Skilled Transcriber until then |
| REQ-002 | Phase 1 removes every upstream sponsor, donation and support link, badge, logo, button and URL from app UI, prompt code, README, docs, website, design specimens, catalogs and playbook; the only remaining hits are legal attribution and historical records |
| REQ-003 | Upstream TelemetryDeck network telemetry and its app IDs are removed or explicitly kept by operator decision; local-only word insights remain; privacy text and settings match the behavior |
| REQ-004 | Legal attribution stays: both LICENSE files, `transcriber-app/NOTICE`, `transcriber-app/DCO`, third-party acknowledgements, Phonon license text, and a visible the upstream project credit |
| REQ-005 | Tier 1 replaces every user-visible name and brand asset with Skilled Transcriber, including About, menus, onboarding, settings, share card, export footer, icon, docs, README, website and screenshots |
| REQ-006 | Tier 2, if it changes bundle ID, support folder, keychain or defaults, ships a migration verified on a fixture library, never the real library: no data loss, no duplication, idempotent rerun and tested rollback; the real library is touched only on operator go-ahead after a dated backup |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-007 | Tier 2 identity items follow Q1 to Q4 decisions: bundle ID, CLI name, skill name, GitHub repo and AI Systems mirror path, with TCC, login item, Shortcuts, Cotypist input source and signing re-grant steps recorded |
| REQ-008 | Tier 3 internal renames (type prefixes, 51 files, 9 folders) happen only after `074-flatten-app-layout`, or are explicitly deferred with a decision record |
| REQ-009 | Docs, catalog, playbook, screenshots and changelog follow the change; searches for old sponsor terms and old visible brand in tier 1 surfaces return only legal or historical hits |
| REQ-010 | The packet validates strict, the later build passes its gates twice, and no em dash, meeting content, secret or real library data enters a tracked file |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:risks -->
## 7. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Support-folder or bundle-ID change loses or duplicates the real library | Meetings, transcripts, audio, exports or config disappear or fork into two libraries | App closed, dated backup, one-time migration with sentinel and count verification, old folder kept read-only until confirmed; test on fixture library only; never touch real folder in planning |
| Risk | Keychain items become unreadable after bundle-ID, support-path or signing change | Provider API keys and OAuth tokens look deleted; user re-authenticates | Keychain service name includes SHA-256 of support path (`credential-vault.swift:41`); migrate by read-copy-verify, keep old items until verified, document re-auth fallback; ACL trusts signing identity, so test a signed fixture build |
| Risk | TCC permissions reset for a new bundle ID | Microphone, screen recording, accessibility, input monitoring, calendar, contacts, Apple Events and audio capture must be granted again; dictation paste and meeting capture fail until then | Permission checklist and first-run guide in tier 2; test on a fresh fixture user home; tell operator each prompt is expected |
| Risk | Login item and Shortcuts stop working | App does not start at login; existing Shortcuts automations point at old bundle ID | Re-enable login item; re-create or re-bind App Intents/Shortcuts; list affected actions in release notes |
| Risk | New signing identity or upstream Developer ID cannot sign fork builds | Notarization, CloudKit, APNs and keychain ACL fail; fork cannot ship under upstream certificate | Configure own Developer ID or local-only signing; never reuse upstream Developer ID; test signed bundle; document iCloud/APNs fallback if no paid team |
| Risk | iPhone bridge URL scheme and upstream iOS install link | Existing QR codes and iPhone bridge sync stop; install link points to the upstream project iOS | Keep old scheme alias or migrate with versioned scheme; replace install link with Skilled Transcriber iOS or remove card until available |
| Risk | Cotypist input source and Sparkle update feed break | Input method missing after rename; auto-update points at upstream feed or rejects Skilled Transcriber builds | Rebuild helper under new bundle ID, instruct re-add in System Settings; generate new Sparkle key pair and feed; test update from old to new only on a copy |
| Risk | AI Systems mirror path and skill name used by other repos break | `AI Systems/AGENTS.md`, `.gitignore` lines 128-136 and three skill symlinks dangle; other tools fail to find `sk-cli-skilled-transcriber` | Keep old symlink alias for a release; update `.gitignore`, parent AGENTS and docs in one change; check parent tree references before rename |
| Risk | Repo rule conflict: `transcriber-app/AGENTS.md:189`, `design-system/README.md:372-374` and `docs/credential-storage.md:13` forbid renaming bundle IDs, executables, support folders or keychain namespace for copy cleanup | Tier 2 work contradicts a standing rule and may be rejected by reviewers | Treat this packet as operator-requested rebrand, not copy cleanup; amend those lines with an operator decision record when Q1 to Q4 are answered; keep tier 1 independent |
| Risk | Git history loses readability after file and folder renames | Blame and bisect become hard; upstream fork diffs get noisy | Use git moves or GitHub rename, never history rewrite; keep old names in specs and fork conversion map; tier 3 after 074; one mechanical commit per rename class |
| Risk | Upstream merge workflow (`fork/renames.json`, `logic_diff.py`, `conversion-tools.yml`) breaks | Fork tooling stops mapping files and CI fails | Run conversion tests after tier 3 rename; update renames.json in same change or defer tier 3 |
| Risk | Telemetry removal reduces crash visibility | Less usage and error data | Confirm Q6; keep local diagnostics and manual report; no upstream account sends |
| Dependency | `074-flatten-app-layout` | Tier 3 folder renames conflict with pending layout move | Land 074 first; tier 1 and phase 1 do not depend on it |
| Dependency | Name shortlist `~/transcriber-recovery/ds-runs/names/results.md` | Phase 2 cannot start without name, casing and domain | Operator answers Q1; do not copy shortlist into repo |
| Dependency | Fixture library and signed fixture build | Migration proof needs synthetic DB, audio, config, keychain and defaults | Build fixture under temp HOME / CFFIXED_USER_HOME; never point tests at real support dir |
| Dependency | App gate and `scripts/fork.sh` | Later build must prove no regression | Add suites to `TEST_FILTERS`; run gate twice and build |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS

| ID | Question | Why it matters | Proposed default |
|----|----------|----------------|------------------|
| Q1 | DECIDED 2026-12-14: the app is named "Skilled Transcriber" (operator: "Skilled Transcriber will be the name of our app"). Domain and switch date: default taken under the overnight directive, 2026-12-16: domain `skilledtranscriber.com` and switch date 2026-12-16 for the first public rebrand. This answer is revised by the UI review fixes, 2026-12-17: the unverified domain was removed from shipped links and they point at the fork GitHub repository | Everything in tiers 1 and 2 uses it | Display name `Skilled Transcriber`, short label `Transcriber`, CLI `skilled-transcriber`, kebab form `skilled-transcriber`. Checks on 2026-12-14 found no App Store app, no GitHub repo and unregistered skilledtranscriber.com and .app (not a trademark search) |
| Q2 | Do we keep the bundle ID `com.skilled.transcriber` for the first rebrand? | Keeping it preserves TCC permissions, Keychain ACL, login item, iCloud container, Sparkle update path and support folder; changing it needs full tier 2 migration | Keep `com.skilled.transcriber` for the first display rebrand, then change bundle ID only as an explicit second step with fixture migration |
| Q3 | Do we keep the CLI name `transcriber-cli`? | 1,541 references across skill scripts, docs and user habits; renaming breaks commands and external references | Keep `transcriber-cli` binary in first pass, add `skilled-transcriber` symlink alias, switch docs only after alias exists; or rename with alias if operator insists |
| Q4 | Do we keep the skill name `sk-cli-skilled-transcriber`? | 141 references and three symlinks in parent AI Systems; other repos and agent configs call it by name | Keep `sk-cli-skilled-transcriber` through first rebrand; if renamed, add compatibility symlink and update parent `AGENTS.md`, `.gitignore`, `.claude`, `.opencode`, `.pi` in one change |
| Q5 | PARTLY DECIDED 2026-12-14: the folder `AI Systems/Skilled Transcriber Meeting Transcriptions` (the AI Systems mirror path and the local checkout) is renamed to `AI Systems/Skilled Transcriber` (operator: "we also want to rename ~/MEGA/Development/AI Systems/AI Systems/Skilled Transcriber Meeting Transcriptions to Skilled Transcriber"). Still open: the GitHub repo rename | The folder rename touches the parent AI Systems repo (a mass rename, so the mass-deletion push gate needs an approved override), the parent .gitignore, the .claude, .opencode and .pi skill symlinks, ~/transcriber-recovery scripts, absolute paths in local loop files, memory notes and running sessions | Do it as one AI Systems commit with git mv once no session or worker runs inside the folder, after 078 tier 1; repoint every symlink and absolute path in the same change; verify the skill still loads and the gate script path resolves; the GitHub rename stays a separate decision |
| Q6 | Should upstream TelemetryDeck analytics be removed completely, and do we keep the root README badge at `README.md:9`? | Telemetry sends data to upstream's account and its sponsor logo is listed; root badge is operator's own, not the upstream project | Remove upstream TelemetryDeck network sending and IDs, keep local word insights; keep operator's own README line 9 badge unless operator says remove |
| Q7 | Do we keep an upstream credit line in About and README, and where? | MIT requires copyright and license notices; credit is also good practice and must not look like endorsement | Keep LICENSE, NOTICE, DCO and third-party acknowledgements unchanged; add one short "Based on work by Pranav Hari, MIT" line in About and README; no upstream logos or sponsor links |

### Recorded answers (2026-12-16)

| ID | Recorded answer | Kind | Date |
|----|-----------------|------|------|
| Q1 | Domain and switch date: default taken under the overnight directive, 2026-12-16: domain `skilledtranscriber.com`, short label `Transcriber`, kebab form `skilled-transcriber`, switch date 2026-12-16 for the first public rebrand. This answer is revised by the UI review fixes, 2026-12-17: the unverified domain was removed from shipped code and copy, and share links and export footers point at the fork GitHub repository `https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app`. The name and casing are Skilled Transcriber by the operator's decision of 2026-12-14 | Named default, revised by the UI review fixes, 2026-12-17 | 2026-12-17 |
| Q2 | Keep `com.skilled.transcriber` for the first display rebrand; default taken under the overnight directive, 2026-12-16. The bundle ID change stays a parked one-way step for the operator | Named default | 2026-12-16 |
| Q3 | Keep the `transcriber-cli` binary; default taken under the overnight directive, 2026-12-16. The `skilled-transcriber` symlink alias is left for a later tier | Named default | 2026-12-16 |
| Q4 | Keep `sk-cli-skilled-transcriber`; default taken under the overnight directive, 2026-12-16 | Named default | 2026-12-16 |
| Q5 | Folder rename and GitHub repo rename parked for the operator as one-way steps; the `AI Systems/Skilled Transcriber Meeting Transcriptions` folder and the GitHub repo keep their names in this packet | Parked for the operator | 2026-12-16 |
| Q6 | Remove upstream TelemetryDeck network sending and IDs, keep local word insights, and keep the operator's own root README badge; default taken under the overnight directive, 2026-12-16 | Named default | 2026-12-16 |
| Q7 | Keep legal attribution and add the short upstream credit "Based on work by Pranav Hari, MIT" in About and README; default taken under the overnight directive, 2026-12-16 | Named default | 2026-12-16 |

Q1 to Q4, Q6 and Q7 are the spec's recommended defaults, recorded as default taken under the overnight directive, 2026-12-16. Q5's folder rename and repo rename are parked one-way steps for the operator.
<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:success-criteria -->
## 9. SUCCESS CRITERIA

- **SC-001**: Q1 records a chosen name, casing and domain; no packet surface still uses `Skilled Transcriber` after phase 2.
- **SC-002**: Sponsor inventory rows marked remove or replace are gone from user-visible UI, README, website, docs and assets; only legal and historical hits remain.
- **SC-003**: Telemetry decision from Q6 is implemented and privacy copy, settings, tests and catalog agree.
- **SC-004**: LICENSE, NOTICE, DCO, Phonon license text, third-party credits and upstream credit are present and unchanged in substance.
- **SC-005**: Tier 1 renders show Skilled Transcriber in About, menu bar, onboarding, share card, export footer, icon and docs; screenshots are regenerated from fixtures.
- **SC-006**: Tier 2 migration proves on a fixture library that data, keychain and defaults survive without loss or duplication, reruns are idempotent, and rollback restores the old state.
- **SC-007**: Tier 2 permission steps (TCC, login item, Shortcuts, Cotypist input source, signing, Sparkle feed) are documented and checked on the fixture build.
- **SC-008**: Tier 3 renames land only after 074, or a decision record defers them; conversion tool tests and app gate pass.
- **SC-009**: Catalog, playbook, changelog and skill docs are updated; packet validates strict and later gates pass twice.

### Defaults taken under the overnight directive, 2026-12-16

- Q1 domain and switch date: default taken under the overnight directive, 2026-12-16: domain `skilledtranscriber.com`, short label `Transcriber`, kebab form `skilled-transcriber`, switch date 2026-12-16 for the first public rebrand. This answer is revised by the UI review fixes, 2026-12-17: the unverified domain was removed from shipped code and copy, and shipped links point at the fork GitHub repository.
- Q2 bundle ID: default taken under the overnight directive, 2026-12-16: keep `com.skilled.transcriber` for this tier.
- Q3 CLI name: default taken under the overnight directive, 2026-12-16: keep the `transcriber-cli` binary; the `skilled-transcriber` symlink alias is left for a later tier.
- Q4 skill name: default taken under the overnight directive, 2026-12-16: keep `sk-cli-skilled-transcriber`.
- Q5 folder and repo rename: parked for the operator; the `AI Systems` folder rename and the GitHub repo rename are one-way steps.
- Q6 telemetry and root README badge: default taken under the overnight directive, 2026-12-16: remove upstream TelemetryDeck network sending and IDs, keep local word insights, and keep the operator's own root README badge.
- Q7 upstream credit: default taken under the overnight directive, 2026-12-16: keep legal attribution and add the short upstream credit "Based on work by Pranav Hari, MIT" in About and README.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:context -->
## 10. CONTEXT

- This packet is planning and scaffold only; the seven files in `specs/system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal/` are its only writes.
- The shortlist is local-only at `~/transcriber-recovery/ds-runs/names/results.md`; no shortlist content beyond names and verdict counts is copied into the repository.
- Nothing under `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Skilled Transcriber` was read; the real library is only planned around, never inspected.
- The task numbering convention follows sibling 071: `L` is logic and docs (DeepSeek), `V` is visual (Opus medium), `W` is the later builder's work folder.
<!-- /ANCHOR:context -->
