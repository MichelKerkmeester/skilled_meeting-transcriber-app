---
title: "Feature Specification: Phase 81: public-readme-and-docs-marketing"
description: "Market Skilled Transcriber properly: a root README in the house style of the Skilled and AI Systems public system repos, with a hero, badges, feature screenshots taken from the maintained fixture-only screenshot library, credits and license, plus an inventory and plan for every other user-facing doc, the GitHub metadata, the About tagline and SKILL.md description. Landed as 68b33f5, 948cc3e, 6ee7dad and b1640c6, with the hidden install deferred to the operator and the metadata apply and social preview upload parked for the operator."
trigger_phrases:
  - "public readme and docs marketing"
  - "phase 81 public readme"
  - "skilled transcriber readme"
  - "root readme marketing style"
  - "readme screenshots"
  - "stale readme image check"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 81: public-readme-and-docs-marketing

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, the operator asked for it on 2026-12-14 |
| **Status** | Done for the public README and docs, landed as 68b33f5, 948cc3e, 6ee7dad and b1640c6. Hidden install deferred to the operator. T051 metadata apply and T052 social preview upload parked for the operator. Closing alignment waived by the overnight directive default, 2026-12-17 |
| **Created** | 2026-12-14 |
| **Branch** | main, landed as 68b33f5, 948cc3e, 6ee7dad and b1640c6 |
| **Parent Spec** | ../spec.md |
| **Phase** | 81 of 81 |
| **Predecessor** | 080-public-history-privacy-scan, by packet numbering |
| **Successor** | None |
| **Owner** | DeepSeek for the style study, README draft, docs and the stale-image check; Opus medium only for picking or framing hero visuals if needed |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, the operator answers Q1 to Q4, and a later build can write the README and docs from the outline, screenshot plan and doc inventory recorded here. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the public face of the repository: the root README, the other user-facing docs, the README screenshots wired to the maintained screenshot library, the stale-image check, the About screen tagline and the SKILL.md description, and the GitHub repository description, topics and social preview.

It does **not** edit any README or doc now. It does not change the screenshot render harness, the app source, the skill scripts, the license terms, the repository name or the git history. It does not apply GitHub metadata. It does not read or copy any local screenshot or meeting content. The style reference repos are read only.

**Dependencies**:

- `078-fork-rebrand-and-sponsor-removal` tier 1, which makes `Skilled Transcriber` the visible name and re-renders the screenshot set with the new name.
- `074-flatten-app-layout`, which renames `transcriber-app/` to `app/` and moves the screenshot library to `app/assets/screenshots/`.
- `072-app-docs-to-skill-references`, which rewrites the front pages (`README.md`, `app/README.md`), moves `USER-GUIDE.md` to `references/user-guide.md` by Q8's default and deletes 48 of the 58 files under `app/docs/`. It also requires the root README H2s to lose their emoji (`072 tasks.md` T060), so this packet adopts `^## [0-9]+\. [A-Z]` headings.
- `073-prerelease-version-renumber`, which sets the pre-release changelog line at `0.1.0.0`.
- `079-public-release-and-licensing`, which creates `THIRD-PARTY-NOTICES`, adds the upstream MIT notice to root `LICENSE`, adds the root community files and fixes the credits block (T010 to T012).
- `076-retire-upstream-repin`, which keeps `convention_check.py`, `check_catalog_anchors.py` and `check_playbook_scenarios.py` and retires the repin tools. The new image check sits beside those three checkers.
- The screenshot library at `transcriber-app/assets/screenshots/` (after 074: `app/assets/screenshots/`), rendered from fixtures only by `ScreenshotReferenceRenderTests` and re-rendered after every UI change.
- `077-sk-code-transcriber-local-mode`, whose `docs-alignment` reference names screenshots and README alignment, where this packet adds the README screenshot rule.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request (verbatim, 2026-12-14)

> "Also include root readme same marketing style as skilled repo or other public ai system repo's but also any other repo user facing repo doc to properly advertise it as Skilled Transcriber also in root readme etc include screenshots, picked from our screenshot library of app that we maintain and keep updated after every ui/ux change"

### Problem Statement

The repository is public on GitHub as `MichelKerkmeester/meeting-transcription-agent-cli-skill`, and its front page does not advertise the product. The root `README.md` is the skill's operator README: its title is `Skilled Transcriber Meeting Transcriptions - Agent Skill` (`README.md:3`), its sections describe the private setup (`README.md:42-253`), and its last 27 lines paste the upstream project's README block with upstream's image, Trendshift badge and sponsor badge (`README.md:384-410`). It shows no app screenshot. The app README is still the upstream project's (`transcriber-app/README.md:1-35`, `:218-298`), with upstream's sponsor logos and Star History. GitHub reports no repository topics (`repositoryTopics: null`) and a homepage that points at upstream (`https://github.com/the upstream project`). The repository already owns a maintained, fixture-only screenshot library of 149 PNGs with an index (`transcriber-app/assets/screenshots/screens/index.md`), re-rendered after every UI change, and none of it reaches the front page.

### Purpose

Give Skilled Transcriber one public face in the house marketing style of the operator's other public repositories: a centered hero with name, tagline and badges, a hero screenshot, a feature grid with screenshots from the maintained library, privacy, the agent skill and CLI, install and quick start, how it works, shortcuts, a roadmap link, credits and the license. Wire the README to the library so every re-render updates the page, add a check that fails when a README image is missing or stale, and list every other user-facing doc, the GitHub metadata and the in-app copy that needs the same rebrand and polish.

### Operator Decisions Already Settled

| Decision | Source |
|----------|--------|
| The app is named `Skilled Transcriber`, short label `Transcriber`, CLI `skilled-transcriber` | `078-fork-rebrand-and-sponsor-removal` spec section 8 Q1 |
| The app folder becomes `app/` with every path reference updated | Operator, 2026-12-14 ("when we renamed we should also rename transcriber-app folder to /app"), 074 |
| The style references are the Skilled README, the Product Owner README and the Prompt Improver README | Operator request and this packet's brief |
| README screenshots come from the maintained library and stay current after every UI/UX change | Operator request, 2026-12-14 |
| Credits name the upstream project and the Apache-2.0 components, license links `LICENSE` and `THIRD-PARTY-NOTICES` | 078 Q7, 079 section 8 |
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read on 2026-12-14, planning only. The three style references are sibling checkouts outside this repository and stay read only:

```text
Skilled/README.md                       765 lines  hero 1-13, nav 11, summary 17-37, diagram 129-186, FAQ 704, related 732
Product Owner/README.md                 703 lines  hero 1-13, nav 11, overview 17-39, diagram 56-85, FAQ 585, related 679
Prompt Improver/README.md               863 lines  hero 1-13, nav 11, overview 17-34, diagram 51-95, FAQ 742, related 830
Skilled Transcriber Meeting Transcriptions/README.md 410 lines  skill pitch 17-40, pasted upstream block 384-410
transcriber-app/README.md                    298 lines  upstream hero 1-35, sponsors 229-241, star history 290-298
transcriber-app/assets/screenshots           149 PNGs, screens/index.md lists 121 screen states (Dark only)
```

```text
$ gh repo view MichelKerkmeester/meeting-transcription-agent-cli-skill --json name,description,homepageUrl,repositoryTopics,licenseInfo,visibility
{"description":"AI meeting assistant Skill focused on Skilled Transcriber, with daily and weekly recaps, rule-based filing of new meetings and notes export. Guarded CLI tools back up the database before every change.","homepageUrl":"https://github.com/the upstream project","licenseInfo":{"key":"mit","name":"MIT License"},"name":"meeting-transcription_agent-skill","repositoryTopics":null,"visibility":"PUBLIC"}
```

Two hard constraints shape the plan. The app has one appearance, Dark (`transcriber-app/AGENTS.md`, Typography and design system: "Skilled Transcriber has one appearance, Dark"), so every library render is Dark and a light-mode hero does not exist. The screenshot index marks one picture as moving (`19d-chat-answering`), and its index states that the status bar menu and every AppKit menu are not captured, so the menu bar has no render and only the notch has one (`48`, `49`, `50`).
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:style-study -->
## 3. STYLE STUDY

### 3.1 What the three reference READMEs do well

Citations are line numbers in each repository's `README.md`.

| Pattern | Skilled | Product Owner | Prompt Improver | Take for Skilled Transcriber |
|---------|---------|---------------|-----------------|------------------------------|
| Centered hero: H1 as `Name - Descriptor`, badges, support badge, one nav line | `:1-13`, H1 `:3`, badges `:5-7`, coffee `:9`, nav `:11` | `:1-13`, H1 `:3`, badges `:5-7`, nav `:11` | `:1-13`, H1 `:3`, badges `:5-7`, nav `:11` | Yes, same block shape and shield style (`style=for-the-badge`, dark `labelColor=222222`) |
| Badges: stars, license, a liveness badge | Stars, License, Latest Release (`:5-7`) | Stars, License, Last Commit (`:5-7`) | Stars, License, Last Commit (`:5-7`) | License, platform macOS, Swift, on-device, plus the repo liveness badge |
| One-sentence pitch, then an audience or runtime line | `:19-23` | `:19-25` | `:19-23` | Tagline, one plain sentence of what it is, one line naming macOS and the agent runtimes |
| "What's inside" bold-name dash benefit list | `:25-37` | `:27-39` | `:27-33` | Keep the short list under the overview beside the hero screenshot |
| Quick start early with real commands and an expected result | `:41-105`, install `:49-59`, check `:63-71` | `:148-224`, verify `:159-165` | `:169-214`, verify `:182-195` | Minimum install commands, a verify command with its expected output, first use |
| How it works with three named building blocks and one ASCII diagram | `:111-186`, blocks `:113-125`, diagram `:129-186` | `:42-145`, blocks `:46-52`, diagram `:56-85` | `:37-167`, blocks `:41-47`, diagram `:51-95` | One short pipeline diagram: record on device, library on disk, agent skill files and recaps |
| Feature sections with a short bold lead sentence | Long per-hook entries (`:320-560`) | "Built to be ticked off." `:89`, `:95`, `:101`, `:107`, `:117`, `:123` | "One request, one mode." `:99`, `:109`, `:119`, `:129`, `:139`, `:149`, `:159` | One short lead sentence per feature tile, no hype |
| At a glance table with facts and License row | Summary bullets `:27-37` | `:136-144`, License MIT `:144` | Repository tree with `LICENSE  MIT license` `:709` | License, platform, on-device and version facts in short tables |
| FAQ as one H3 question per heading | `:704-728` | `:585-625` | `:742-780` | Each FAQ question its own H3, two to three sentence answer |
| Troubleshooting as one H3 problem per heading | None | `:629-677` | `:782-828` | Optional short troubleshooting block for the CLI and models |
| Grouped Related Documents at the end | `:732-761` | `:679-703` | `:830-863` | Grouped links to user guide, skill, app docs, changelog, roadmap, license |
| Tone and length | Plain declarative sentences, concrete counts, no hype, 765 lines | Same, 703 lines | Same, 863 lines | About 350 to 500 lines, scannable, no em dash, no semicolon, no Oxford comma (sk-create-readme section 8) |

Two conventions differ between the references and the validator:

- `sk-create-readme` section 5 and `assets/readme-template.md` section 7 require numbered ALL CAPS H2 headings (`## 1. OVERVIEW`), a nav line, install early and FAQ questions as H3. The reference READMEs put decorative emoji on their numbered H2s (`Skilled README:17,41`). `072 tasks.md` T060 requires the root README H2s to carry no emoji (`^## [0-9]+\. [A-Z]`). This packet follows 072: numbered ALL CAPS H2s with no emoji. The nav line sits under the hero as in all three references (`Skilled README:11`), which matches today's root README (`README.md:11`). The template's scaffold puts it under `1. OVERVIEW`. Either passes the anchor check, and phase 2 validates with `validate_document.py`.
- The app screenshot convention comes from the upstream project's README (`transcriber-app/README.md:1-35`): centered image, H1, bold tagline with a subline (`:11-14`), badges (`:16-21`), then a centered screenshot with a short caption (`:35`). It is the only README in this repository with an image and the closest precedent to the hero layout we want. Its brand, badges and links stay out. The `sk-create-readme` rules for front pages (no Table of Contents, no anchor comments, no placeholders, relative links, HVR voice) bind our draft.

### 3.2 Target outline for the Skilled Transcriber root README

Hero (centered HTML block, above the H1 line in the same shape as `Skilled README:1-13`):

- H1: `Skilled Transcriber - Private Meeting Notes and Dictation for macOS` (draft, phase 2 may shorten).
- One-line tagline from Q1 under the H1.
- Badges: License MIT (shields, `7bd88f` on `222222`), platform macOS 14.2+ (`logo=apple`), Swift, on-device. Optional stars and last-commit liveness badges in the reference style. The operator's own Buy Me a Coffee badge (`README.md:9`) stays unless the operator says remove (`078` Q6).
- Nav line with bold Quick Start, matching the three references.

| Section | Heading (no emoji, per 072 T060) | Content |
|---------|----------------------------------|---------|
| 1 | `## 1. OVERVIEW` | Tagline sentence, what the app is and who it is for, the runtime line (macOS app plus agent skill in Claude Code, OpenCode and Pi), the hero screenshot `01-meetings-list.png` with a centered caption, and a short "What's inside" list |
| 2 | `## 2. WHAT IT DOES` | Feature grid with one screenshot per tile: Today band, meeting notes and summaries, transcript bubbles, live recording, Ask Meetings chat, dictation and notch, local models, people and search, action panel. Screens in section 4 |
| 3 | `## 3. PRIVACY AND ON-DEVICE PROCESSING` | On-device speech by default, no bot joins a call, recordings stay on the Mac, screen capture off, optional hosted providers are the one exception, iCloud sync carries text only. Screenshot `14c-meetings-privacy-on.png` and `26-settings-general.png` |
| 4 | `## 4. AGENT SKILL AND CLI` | The skill in Claude Code, OpenCode and Pi (plus any CLI that reads `AGENTS.md`): recaps, open action items, filing rules, guarded moves, notes edits. The CLI (`skilled-transcriber` alias per 078 Q3, `transcriber-cli` binary until renamed): read meetings, status, dictionary export. Links to `SKILL.md`, `references/user-guide.md` and `references/` |
| 5 | `## 5. INSTALL AND QUICK START` | Requirements table (Apple Silicon, macOS 14.2+, Xcode 26 for a source build, an agent CLI for the skill). Install the app (tagged release download from this repository once 079 phase 6 publishes one, and the source build `bash scripts/fork.sh build` and `bash scripts/fork.sh install` today). No invented download URL. Clone the repo, open it in the agent CLI, run the verify command (`bash scripts/fork.sh status` and `bash scripts/status.sh`) with expected output, first task `daily recap` |
| 6 | `## 6. HOW IT WORKS` | Three building blocks and a short ASCII flow: record on device, transcription and notes on the Mac, library on disk, the skill reads through the CLI and writes with a backup. Link `ARCHITECTURE.md` and `app/ARCHITECTURE.md` |
| 7 | `## 7. SHORTCUTS` | Compact table of the shortcuts a new reader needs (Command K actions, Command J chat, Command F search, Command 1 to 9 pages, Command N new meeting, Command R regenerate, Command T template, Command E export, Option Command 1 and 2 Notes and Transcript). Screenshot `22-shortcuts.png`, full list in the user guide |
| 8 | `## 8. FAQ` | H3 questions: Is my meeting content sent anywhere? Does it join calls with a bot? Do I need an API key? What Mac does it need? Can I use the skill without the app? How do the README screenshots stay current? |
| 9 | `## 9. ROADMAP` | Short paragraph and link to root `ROADMAP.md` (new file, phase 4) plus the skill and app changelogs. No internal packet ids, no dates that age |
| 10 | `## 10. CREDITS` | `Based on work by Pranav Hari, MIT` with the upstream repository link, the Apache-2.0 components named in 079 (FluidAudio Qwen3 ASR, AI Elements Swift adapted from Vercel AI Elements, the Hugging Face Gemma audio evaluation port), other third-party libraries and models, and a link to `THIRD-PARTY-NOTICES`. No upstream logos, sponsor badges or donate links (078 Q7, 079) |
| 11 | `## 11. LICENSE` | MIT for our code (`LICENSE`, Copyright (c) 2026 Michel Kerkmeester), the upstream MIT notice block per 079 Q4, Apache-2.0 files stay under Apache-2.0, models under their own terms. Link `THIRD-PARTY-NOTICES` |
| 12 | `## 12. RELATED DOCUMENTS` | Grouped: Start here (User Guide, Skill, Agent bootstrap), App (app README, architecture, screenshot library), Contributing and security, Releases (changelogs, roadmap), Legal (LICENSE, THIRD-PARTY-NOTICES) |

### 3.3 Three tagline options (Q1)

| Option | Tagline | Strength | Risk |
|--------|---------|----------|------|
| T1 (proposed default) | `Private meeting transcription and dictation for your Mac.` | Mirrors the accurate product promise and the on-device badge, short and plain | Close to upstream's positioning, less about the agent skill |
| T2 | `Your Mac records and transcribes. Your agent files and recaps.` | Names the two halves a reader gets: the app and the agent skill | Two sentences in a tagline, "agent" may need a second line to explain |
| T3 | `Record, transcribe and file your meetings on your Mac.` | Action verbs, lists the workflow in one line | "File" is the skill concept and may read as filing cabinets |
<!-- /ANCHOR:style-study -->

---

<!-- ANCHOR:scope -->
## 4. SCREENSHOT PLAN

The library lives at `transcriber-app/assets/screenshots/` today and at `app/assets/screenshots/` after 074. Its index is `app/assets/screenshots/screens/index.md`, and every picture is `app/assets/screenshots/screens/dark/<shot>.png`. All renders are drawn from invented fixtures by `ScreenshotReferenceRenderTests` with a synthetic home folder, so no real meeting, person or setting can appear. The README never copies a local screenshot (`context/` stays local-only).

### 4.1 Picked screens

| README slot | Shot file under `app/assets/screenshots/screens/dark/` | Size | Why this one |
|-------------|--------------------------------------------------------|------|--------------|
| Hero | `01-meetings-list.png` | 1225x800 | One frame shows the sidebar, search, Today band, one-line meeting list, detail pane and action bar. The whole product in one picture |
| Hero alternative (Q2 and Opus pick) | `02-meetings-today.png` | 1225x800 | Today band with a live recording, processed meetings, notes ready and coming-up calendar cards. Warmer, but hides the notes pane |
| What it does: Today | `02-meetings-today.png` | 1225x800 | Today band with a live meeting, two finished meetings and three calendar events to join |
| What it does: Meeting notes | `04-meeting-notes.png` | 1225x800 | A finished meeting on its notes: summary, decisions, action items, Notes and Transcript tabs |
| What it does: Transcript bubbles | `05-meeting-transcript.png` | 1225x800 | One bubble per turn, your turns on the right, speaker chips above each run |
| What it does: Live recording | `07-meeting-recording-side-by-side.png` | 1225x800 | Recording live with notes and live transcript side by side |
| What it does: Ask Meetings | `04c-meeting-chat-panel.png` | 1225x800 | Chat composer floating over the action bar by Command-J |
| What it does: Dictation | `15-dictations.png` | 1225x800 | One-line dictations under the search field, Return to copy |
| Notch indicator | `49-notch-live-instruction.png` | 420x128 | The notch, a spoken instruction in progress. The menu bar status menu is in the index "Not captured" list and is not referenced until the harness renders it |
| What it does: Models | `31-models-dictation.png` | 1225x800 | Every model in one list by category with Parakeet active. Re-rendered after 071 changes the model rows, and the direct path follows it |
| What it does: Action panel | `04b-meeting-action-panel.png` | 1225x800 | Action panel open on every action of a finished meeting |
| Privacy | `14c-meetings-privacy-on.png` | 1225x800 | Meetings with Privacy switched on and the note under the line |
| Settings | `26-settings-general.png` | 1225x800 | Settings, General section. `28-settings-meetings.png` is the backup if privacy needs a second picture |
| Shortcuts | `22-shortcuts.png` | 1225x800 | Every shortcut in one table grouped by area |
| Optional: People | `12-people.png` | 1225x800 | Named voices and an unnamed voice waiting for a name |
| Optional: Search | `46g-panel-global-search-overlay.png` | 1225x800 | Global search floating over the dimmed meetings list |
| Optional: Onboarding | `36-onboarding-welcome.png` | 640x520 | First onboarding step |

Not picked: `19d-chat-answering` (the one picture the index marks as moving), every shot of a sheet or a page taller than 1225x800 that would dominate the page, and anything not listed in `index.md`. All picks are Dark because the app has one appearance.

### 4.2 How README images stay current

1. **Reference the library files directly.** The README embeds `app/assets/screenshots/screens/dark/<shot>.png` by relative path, in markdown or a centered `<img src="...">` block. A re-render overwrites the same PNG paths, so the README updates with no edit and no copy. Because 074 makes `app/` the stable path, direct reference is the default. A script that copies into a `docs/readme-images/` folder is the fallback only if a later need (resized or cropped hero) cannot be met from the library, and that script must regenerate every copy and be covered by the same check.
2. **Add one check: `app/fork/conversion/check_readme_images.py`.** It sits beside `convention_check.py`, `check_catalog_anchors.py` and `check_playbook_scenarios.py`, which 076 keeps. It parses local image references in `README.md` (markdown images and HTML `src`), resolves each path from the README folder, and fails with `missing` when the file is absent. It fails with `unlisted` when a referenced image is not under the screenshot library or its shot id is not linked in `screens/index.md`. It fails with `moving` when the shot is marked moving in the index. It fails with `stale` when the `Head:` commit in `screens/index.md` is older than the newest commit touching `app/native/sources/native-app` (`git rev-list -1 HEAD -- <ui path>` is not equal to or an ancestor of `Head:`), which is exactly the state a UI change leaves behind before a re-render. It prints one line, for example `readme_images=10 missing=0 unlisted=0 moving=0 stale=0` and `RESULT: PASS`.
3. **Wire the check into the gate and CI.** Run it in the gate's checker step where 074 and 076 leave the three checkers, and in the doc-check CI job planned by 079 Q7. Add one line to `local-skills/local-skilled-transcriber/references/docs-alignment.md` when 077 lands, so the docs-alignment step of every UI packet includes the screenshot re-render, the library index rebuild and this check. A UI change that skips the re-render fails `stale`. The PR template gains one checklist line for the same rule.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:docs-inventory -->
## 5. OTHER USER-FACING DOCS AND METADATA

Paths after 074 (`transcriber-app/` becomes `app/`). "Today" paths name the measured file.

| Path (after 074) | Today | Kind | Change |
|------------------|-------|------|--------|
| `README.md` | `README.md` (410 lines) | Public front page | Rewrite to the section 3.2 outline. Remove the pasted upstream block (`README.md:384-410`). Replace the skill-only pitch (`README.md:17-40`) with the product hero and screenshots. Keep the operator's Buy Me a Coffee badge (`README.md:9`) unless 078 Q6 removes it. Coordinate 072 T060 (no emoji in H2) |
| `app/README.md` | `transcriber-app/README.md` (298 lines) | App package front page | Today the upstream project's README: hero with OG image and badges (`:1-25`), sponsor block (`:229-242`), upstream Resources (`:271-286`), Star History (`:290-298`). 078 T015 and T023 and 072 T061 rewrite it. This packet settles Q4: default keep it as a short developer and build front page that links the root README for the product story, with upstream credit per 079 T012 and no sponsor or upstream promo links |
| `app/CONTRIBUTING.md` | `transcriber-app/CONTRIBUTING.md` (246 lines) | App contributing guide | Rebrand to Skilled Transcriber and `app/` paths. Keep the contribution license (`:191-204`), DCO (`:206-235`) and AI-assistance disclosure (`:237-246`). Conform to the contributing template in 072 |
| `CONTRIBUTING.md` (new root) | none | Repository contributing guide | Created by 079 Community Files from `app/CONTRIBUTING.md` with our identity. This packet checks brand voice and links to `LICENSE`, `DCO` and `THIRD-PARTY-NOTICES` |
| `SECURITY.md`, `CODE_OF_CONDUCT.md` (new root) | none | Community files | Created by 079. This packet checks wording and the private reporting route, with no personal email unless the operator chooses one |
| `SKILL.md` | `SKILL.md` (163 lines) | Skill public face | Frontmatter description at `SKILL.md:3` becomes `Run your Skilled Transcriber meeting library: file meetings, write daily and weekly recaps, roll up action items, edit notes safely.` H1 at `SKILL.md:10` becomes the Skilled Transcriber operator title. Keep the skill name `sk-cli-skilled-transcriber` until 078 Q4 decides a rename. Link the root README and user guide. Coordinate 072 routing edits |
| `references/user-guide.md` | `USER-GUIDE.md` (89 lines) | Operator guide | Move per 072 Q8 default. Rebrand the title (`USER-GUIDE.md:1`) and product references to Skilled Transcriber. Commands follow 078 Q3 (CLI alias). Keep every operator step accurate |
| `ROUTER.md`, `AGENTS.md`, `references/*.md` | same | Skill operating docs | Bulk path and brand pass belongs to 078 T024 and 072. This packet checks that user-facing sentences name Skilled Transcriber and link the new user guide and README. Not a marketing rewrite |
| `references/app/*.md` (8 files) | `transcriber-app/docs/` | Technical app notes | Moved by 072: `credential-storage`, `cleanup-model-updates`, `history-skills`, `medasr`, `meeting-chat-architecture`, `meeting-screen-recording`, `phonon-2-5`, `typography`. Only brand name and links checked |
| `app/docs/dictation-recovery-dev-testing.md`, `app/docs/models/cleanup-models.json` | same under `transcriber-app/` | App docs keeps | Kept by 072. Brand check only. The other 48 `app/docs/` items (site HTML, privacy and terms pages, appcast, release notes, plans, benchmarks, reports, OG and brand images) are deleted by 072 and get no marketing polish here. 078 T023 touches them only because it lands before 072 |
| `changelog/README.md` and `changelog/v*.md` | same | Skill release notes | Rebrand title (`changelog/README.md:2`) and entries. Follow 073's `0.1.x` scheme. Add the entry for this change |
| `app/changelog/README.md` | `transcriber-app/changelog/README.md` | App release notes | Rebrand title (`:2` "Skilled Transcriber Fork Changelog") and description. 073 renumbers to `0.1.0.0`, 076 drops repin wording. Add one entry |
| `app/assets/screenshots/screens/index.md` | `transcriber-app/assets/screenshots/screens/index.md` | Screenshot library index | Regenerated from each render (078 T025, T051). Product name in title and description becomes Skilled Transcriber. Linked from the README |
| `.github/PULL_REQUEST_TEMPLATE.md` | same (19 lines) | PR template | Rebrand and update commands from `transcriber-app/` to `app/` (`:12-13`). Add one checklist line: UI change re-renders screenshots and `check_readme_images.py` passes |
| `.github/workflows/README.md`, `.github/workflows/conversion-tools.yml` | same | CI docs | Path and brand follows 074 and 076. Add the doc-check job per 079 Q7 |
| `LICENSE`, `app/LICENSE`, `app/NOTICE`, `THIRD-PARTY-NOTICES` | root `LICENSE`, `transcriber-app/LICENSE`, `transcriber-app/NOTICE`; no top-level notices file | Legal | Not rewritten here. The README credits and license sections link them per 079 T010 to T012 |
| App copy: `app/native/sources/native-app/about-view.swift` | `transcriber-app/native/sources/native-app/about-view.swift` | About screen | Current title `About` (`:30`), upstream GitHub and donate URLs (`:14-15`), Support row (`:55-75`), "Share Skilled Transcriber" (`:104-112`), Acknowledgements (`:149`). 078 tier 1 and 079 T031 rebuild it. This packet adds one tagline line under the About title, the Q1 tagline, and checks it against the README hero tagline |
| App naming: `app/xcode/project.yml:40`, `app/scripts/build_native_app.sh:16-18`, `assets/export-footer.txt`, `scripts/export_notes.py:40-47` | `transcriber-app/native/xcode/project.yml:40`, `transcriber-app/scripts/build_native_app.sh:16-18` | Bundle and export copy | Display name, CLI alias and export footer become Skilled Transcriber in 078 T020 to T024. Brand check only |

### GitHub metadata (applied by the operator, or via gh after approval)

| Item | Today | Proposed |
|------|-------|----------|
| Description | "AI meeting assistant Skill focused on Skilled Transcriber, with daily and weekly recaps, rule-based filing of new meetings and notes export. Guarded CLI tools back up the database before every change." | `Skilled Transcriber: private dictation and meeting transcription on your Mac, with an agent skill and CLI that file meetings, write recaps and roll up action items.` |
| Homepage URL | `https://github.com/the upstream project` | Clear it, or point to the project site once 078 decides one. Never leave upstream's URL |
| Topics | `null` | `skilled-transcriber`, `macos`, `swift`, `swiftui`, `meeting-transcription`, `dictation`, `speech-to-text`, `on-device`, `local-first`, `ai-agent`, `agent-skill`, `claude-code`, `opencode`, `pi-agent` |
| Social preview | None set; upstream `transcriber-app/assets/repository-open-graph*.png` and `docs/og.png` are deleted by 078 and 072 | A 1280x640 PNG made in `scratch/` from a library screenshot and the hero tagline, reviewed by the operator. GitHub's REST API has no social preview upload endpoint, so the operator uploads it in repository Settings. Do not reuse the upstream Open Graph images |
| License detection | MIT from root `LICENSE` | Stays MIT after 079 adds the upstream notice block |
| Repository name | `meeting-transcription-agent-cli-skill` | Renamed to `skilled_meeting-transcriber-app` on GitHub outside the session (seen 2026-12-17). The old name redirects, so remotes keep working |
<!-- /ANCHOR:docs-inventory -->

---

<!-- ANCHOR:requirements -->
## 6. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The root README is rewritten as the Skilled Transcriber public front page in the house marketing style, started from the `sk-create-readme` front-page template with `/create:readme`, validated by `validate_document.py` and `check_readme_references.py`, and passes the Human Voice Rules |
| REQ-002 | The style study cites the Skilled, Product Owner and Prompt Improver READMEs with file:line, records the target outline and drafts three taglines, and the operator picks one (Q1) |
| REQ-003 | The screenshot plan names concrete shots from `screens/index.md` for the hero and every feature section (Today, meeting notes, transcript bubbles, action panel, Settings, Models, dictation, notch, shortcuts), all fixture-only and all from the library |
| REQ-004 | The README embeds library image paths directly, and a check fails when a README image is missing, unlisted in the index, marked moving or stale after a UI change |
| REQ-005 | The docs-alignment step of every UI packet includes the README screenshots, and the gate and CI run the image check |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-006 | Every other user-facing doc in section 5 has a path and a change: app README, contributing guides, community files, SKILL.md, user guide, changelog READMEs, screenshot index, GitHub templates and kept app docs |
| REQ-007 | The GitHub description, homepage, topics and social preview are prepared with proposed copy, and applied by the operator or via gh only after approval |
| REQ-008 | The About screen tagline matches the picked README tagline, and the SKILL.md description names Skilled Transcriber |
| REQ-009 | The phased plan runs 0 to 6 with workers named (DeepSeek for docs, Opus medium only for hero visuals if needed), concrete first tasks, a changelog entry and a closing `/local-skilled-alignment` run (CHK-092 style) |
| REQ-010 | This planning packet validates strict with `RESULT: PASSED`, and one queue line is added to `wednesday-queue.md` after 078 tier 1 with the open question ids |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 7. SUCCESS CRITERIA

- **SC-001**: The root README viewed on GitHub shows the hero, tagline, four badges, hero screenshot, a feature grid with screenshots, privacy, skill and CLI, install, how it works, shortcuts, roadmap, credits and license, with no upstream sponsor badge or copied upstream block.
- **SC-002**: Every README image resolves to a file under `app/assets/screenshots/screens/dark/` that `screens/index.md` lists, and none is marked moving.
- **SC-003**: `check_readme_images.py` prints `RESULT: PASS` on the final tree and `RESULT: FAIL` with `stale` when the UI source changed after the index `Head:` commit without a re-render.
- **SC-004**: Every row of section 5 names a path and a change, and the GitHub metadata is ready to apply with one command and one manual upload.
- **SC-005**: Images render from fixtures only, no real name, meeting title, email or local screenshot appears anywhere in the tracked files.
- **SC-006**: The packet validates strict, the queue line is in `wednesday-queue.md`, and a later build ran the closing alignment and recorded its report path.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 8. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | 072 and this packet edit the same `README.md` and `app/README.md` | Double rewrite, lost sections, H2 emoji check fails | Phase 0 confirms the 072 state. If 072 has not landed, this packet adopts the no-emoji numbered H2 rule itself and leaves the other 072 conformance edits alone. Land one fully before the other starts |
| Risk | 078 T023 edits site HTML and app docs that 072 deletes | Wasted edits on files about to go | Polish only the docs that stay in section 5. Leave the 48 deleted items to 072 |
| Risk | A README image points at a shot whose name changes when 071 or a later UI packet lands | Broken image or outdated picture | The direct path plus `missing`, `unlisted` and `stale` checks catch a rename and a missed re-render. Fix the path and re-render in the same change |
| Risk | A hero shows the old `Skilled Transcriber` wordmark or sponsor UI in a sidebar | Public page misrepresents Skilled Transcriber | Phase 0 waits for the 078 tier 1 re-render. The check and a manual read of the picked pictures confirm the new name |
| Risk | README becomes 900 lines like the longest reference | Readers scroll past install and the page reads as a manual | Target 350 to 500 lines, put detail behind links, keep FAQ answers to two or three sentences |
| Risk | Marketing copy claims privacy stronger than reality | Hosted providers or iCloud sync make a "never leaves your Mac" claim false | Say "on-device by default", "hosted providers are optional", "iCloud sync carries text only". Check against the privacy copy 078 and 079 settle |
| Risk | GitHub topic or description change happens without approval | Public metadata changes without the operator | Phase 5 prepares the exact `gh repo edit` command and the social preview PNG, and applies only after approval |
| Risk | A screenshot is taken from the live app to get a nicer hero | Real meeting or person content could enter a tracked file | Every README image comes from the fixture-only library. Never capture the running app for a tracked doc |
| Dependency | 074, 078 tier 1, 072, 073, 079 | Paths, name and legal text all change before the README is written | Phase 0 waits for 074 and 078 tier 1. Read the landed 072, 073 and 079 state before drafting |
| Dependency | `ScreenshotReferenceRenderTests` and `build_index.py` | The library must be re-rendered after every UI change, and the index rebuilt | The harness already exists (037, 039). This packet adds the check and the docs-alignment rule, no harness code |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 9. OPEN QUESTIONS

| ID | Question | Why it matters | Proposed default |
|----|----------|----------------|------------------|
| Q1 | Which tagline does the operator pick for the README hero and the About screen: T1 `Private meeting transcription and dictation for your Mac.`, T2 `Your Mac records and transcribes. Your agent files and recaps.` or T3 `Record, transcribe and file your meetings on your Mac.`, or an operator rewrite? | It sets the first line a visitor reads and the About line beside it | T1: accurate, short, matches the on-device badge and echoes upstream's own positioning without copying it |
| Q2 | Does the hero show dark-mode screenshots only? | It decides whether the hero needs a extra frame or a light backdrop to sit on a white GitHub page | Yes, Dark only. The app has one appearance and every library render is Dark. Use a centered dark picture on a subtle rounded frame, no light-mode mockup. Opus medium reviews the framing if the operator wants one |
| Q3 | A GIF or video, or stills only? | Motion would show the app better, but the library holds stills only and a capture of the live app is forbidden | Stills only at v1. Any GIF or video later must come from the fixture render harness, never a recording of the real app or library, and stays outside the tracked README images unless the check allows it |
| Q4 | Does the README live at the root only, or does the app package keep its own README? | Two READMEs risk drift, one README leaves the package without build orientation | Both. The root README is the marketing front page. `app/README.md` stays a short developer and build front page that links the root README for the product story, with upstream credit and no sponsor links. This matches 072 T061 and 079 T012 |

- Q1 answered 2026-12-16 by the operator: the tagline is `Record, transcribe, recap. All on device.`, picked over T1 to T3 from a fresh set of three. It goes under the README H1 and on the About screen.
- Q1 default taken under the overnight directive, 2026-12-16: tagline T1 `Private meeting transcription and dictation for your Mac.` The README and About use T1 because parent goal D1 names T1 and the packet done check pins T1. The 2026-12-16 18:41 operator line above names a different tagline and is recorded as a conflict for the operator in this section and in `scratch/worker-report.md`.
- Q2 default taken under the overnight directive, 2026-12-16: Dark-only hero.
- Q3 default taken under the overnight directive, 2026-12-16: stills only.
- Q4 default taken under the overnight directive, 2026-12-16: both root `README.md` and `app/README.md`.
- Q5 default taken under the overnight directive, 2026-12-17: the done check skips a listed `app/docs/` site page that is absent at the landed commit. 072 deleted `index.html`, `privacy.html`, `terms.html`, `download/index.html` and `llms.txt` on its own approved rows, so they have no rebrand left to check. Every other listed doc must still exist.
<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:context -->
## 10. CONTEXT

### Sources Read

| Source | What it establishes |
|--------|---------------------|
| Skilled repository `README.md` | Hero, badges, nav, What's inside, quick start, ASCII diagram, FAQ, related docs (`:1-13`, `:27-37`, `:49-95`, `:129-186`, `:704-761`) |
| `Product Owner/README.md` | House hero, one-line feature leads, at a glance table with License (`:1-13`, `:89-123`, `:136-144`, `:585-703`) |
| `Prompt Improver/README.md` | House hero, compact feature leads, tree with license label, FAQ and related docs (`:1-13`, `:99-159`, `:701-740`, `:742-863`) |
| `sk-create-readme/SKILL.md` and `assets/readme-template.md` | Front-page shape, validation, HVR voice rules, front-page scaffold, `&nbsp;` separators for a root guide |
| `sk-create-readme/scripts/check_readme_references.py` | The existing link and path checker a README must pass. It reads markdown links and code spans, not image staleness, which is why one image check is added |
| `transcriber-app/assets/screenshots/screens/index.md` | Every screen state, sizes, the one moving shot, the Not captured list, the render command |
| `037-screenshot-reference` and `039-dark-only-raycast` scratch scripts | `build_index.py` and `check_set.py` live in gitignored scratch. The tracked image check is new and minimal |
| `README.md`, `transcriber-app/README.md`, `transcriber-app/CONTRIBUTING.md`, `SKILL.md`, `USER-GUIDE.md`, `changelog/README.md`, `.github/PULL_REQUEST_TEMPLATE.md` | The current user-facing docs in section 5 |
| `072`, `073`, `074`, `076`, `077`, `078`, `079`, `080` specs and tasks | Paths, name, docs verdicts, licenses, credits, docs-alignment wording and open items this packet depends on |
| `gh repo view` output of 2026-12-14 | Description, homepage, null topics, MIT detection, public visibility |
| `transcriber-app/native/sources/native-app/about-view.swift` | Current About title, upstream links, support and share rows, acknowledgements |

### Rules This Packet Keeps

- Nothing under `meeting-notes/`, `local-settings.json` or `config.json` and nothing under `~/Library/Application Support/Skilled Transcriber` was read.
- The Skilled repository and the other system repositories were read only.
- No screenshot from `context/` or the live app enters a tracked file. Every README image comes from the fixture-only library.
- This packet wrote only its seven files and one queue line. No README, doc, app file or screenshot was edited. Nothing was staged or committed.
- No credit names the Apache components as if they were MIT. MIT applies to our code and to the upstream project, Apache-2.0 to its own files, and model weights to their own terms.
<!-- /ANCHOR:context -->
