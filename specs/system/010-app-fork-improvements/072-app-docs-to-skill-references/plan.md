---
title: "Implementation Plan: Phase 72: app-docs-to-skill-references"
description: "How each transcriber-app/docs item is re-written in the sk-create-skill formats: the eight references and their index, the APP route, the inbound links, then the deletions including the upstream site, appcast and release notes, the checks and the changelog."
trigger_phrases:
  - "app docs to skill references plan"
  - "phase 72 app docs plan"
  - "app references rewrite"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 72: app-docs-to-skill-references

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Markdown in the `sk-create-skill` formats, plus one JSON edit and one Python docstring line |
| **Files** | `references/app/` (9 new files), `SKILL.md`, `ROUTER.md`, `references/README.md`, `references/system-map.md`, 8 files under `app/`, `changelog/` |
| **Testing** | `package_skill.py --check`, `validate_document.py`, `check-markdown-links.cjs`, the three conversion checkers, the cleanup catalog test, `check_changelog_shape.py`, then `validate.sh --strict` |

### Overview

Nothing here compiles. The work is one pass per document group, in an order that keeps every intermediate state readable: the new references land first, so the route has somewhere to point; the route lands second, so a session can reach the files; the links land third, so no reader follows a dead path; the deletions land fourth, once each has a replacement; the widening then runs by mode, references and assets, then READMEs and architecture, then the catalog and playbook trees, then the changelogs after packet 073; validation and the packet gate close it.

The first technical decision runs through the app folder: a routed topic lives under `references/` or `assets/`, because `ROUTER.md` section 1 says so and `discover_markdown_resources()` only walks those two folders. That is why a note inside `app/docs/` (read today as `transcriber-app/docs/`) cannot be routed from where it sits.

The second technical decision runs through the widening: a document is written to the `sk-doc` mode that has a template for its kind, and to the `sk-create-skill` reference or asset format when none does. That is why `ARCHITECTURE.md` has a fixed eight-section template while `REVIEW.md` has none, and why the playbook leaves stay where an app checker reads them.

The third is that the widening is recorded before it is executed. `inventory.md` holds the 704-file record with one work class per row, so a phase edits a list rather than a memory.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] Q1 to Q12 answered, with Q1, Q2, Q4 and Q8 to Q12 binding, and Q3 retired by the operator decision of 2026-12-14
- [ ] Every source fact re-read against the tree, since the audit's line numbers are the ones to check, not to trust
- [ ] The baseline in `spec.md` section 8 reproduced on the machine that will run the gate
- [ ] `inventory.md` re-counted against `git ls-files '*.md'` on the machine that will run the phases

### Definition of Done

- [ ] Nine files exist under `references/app/`, and `validate_document.py` reports no `render_*` warning on any of them
- [ ] `ROUTER.md` returns `references/app/README.md` for an app question and no app reference for a recap question
- [ ] Every inbound link resolves, or is reduced to a sentence where the target is gone
- [ ] 48 paths are gone from `app/docs`, 2 are untouched, and 9 were written from 8
- [ ] Every row of `inventory.md` with the work class `conform`, `rewrite` or `move` has its edit, and every `none`, `keep`, `delete` and `excluded` row is unchanged
- [ ] The gate passes, the three checkers hold the baseline, and every row of `acceptance-criteria.md` is `Met`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### The layout

```text
references/
├── README.md                     one row for app/
├── system-map.md                 DEFAULT_RESOURCE, unchanged role
└── app/
    ├── README.md                 the only app file the route loads by default
    ├── credential-storage.md
    ├── cleanup-model-updates.md
    ├── meeting-chat-architecture.md
    ├── history-skills.md
    ├── meeting-screen-recording.md
    ├── medasr.md
    ├── phonon-2-5.md
    └── typography.md
```

### The two load paths

`SKILL.md` section 2 names the app references in one sentence and links `ROUTER.md`. A request then matches one intent there, which loads `references/app/README.md`, whose own table says which of the eight answers what. Nothing changes for the eight operating documents: `system-map.md` stays the default, and at most two intents load.

### Why the eight cannot stay where they are

`discover_markdown_resources()` walks `references/` and `assets/` only, and `ROUTER.md` section 1 says every routed path stays inside those two folders. A file under `app/docs` is invisible to the router, and a `RESOURCE_MAP` entry pointing there would fail the `MISSING_RESOURCE` check it exists to satisfy.

### The shape each reference takes

A hook, an overview carrying Purpose and When to Use, sections that state the behaviour, and a related section last, per `assets/skill/skill-reference-template.md` section 2. Each app reference names its app-side source in Key Sources instead of copying it, so the app keeps one source of truth.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:format -->
## 4. THE FORMAT CONTRACT

These are the rules each new file is measured against, with the section that states each one. All citations are under `.skilled/skills/sk-doc/sk-create-skill/`.

### 4.1 Frontmatter

| Rule | Value | Source |
|------|-------|--------|
| Required fields | `title`, `description`, 3 to 8 `trigger_phrases`, `importance_tier`, `contextType`, `version` | `assets/skill/skill-reference-template.md` section 2, "Title and Intro"; `references/skill/creation-workflow.md` step 4, "Frontmatter Completion" |
| `version` shape | Four parts, `X.Y.Z.W`. A new doc starts at `1.0.0.0`; a body change raises the third segment and resets the fourth | `references/skill/creation-workflow.md` step 4; `.skilled/skills/sk-doc/sk-create-frontmatter/references/frontmatter-versioning.md` section 4 |
| `trigger_phrases` | Lowercase, multi-word, drawn from the content | `assets/skill/skill-reference-template.md` section 2 |
| `importance_tier` | `normal`, and `important` only for a formal contract doc | `assets/skill/skill-reference-template.md` section 2 |
| `contextType` | One of `planning`, `research`, `implementation`, `general` | `assets/skill/skill-reference-template.md` section 2 |
| A README | Exempt from the five-field block, but carries `title`, `description` and `version` | `references/skill/creation-workflow.md` step 4, "Author the README" |

### 4.2 Body structure

| Rule | Value | Source |
|------|-------|--------|
| Order | H1, a one or two sentence hook, `---`, `## 1. OVERVIEW` with Purpose then When to Use, then Core Principle, Boundaries and Key Sources where each has content, then integer content sections | `assets/skill/skill-reference-template.md` section 2, "Reference Body Skeleton" |
| H2 numbering | Integers only, no letter suffix | `assets/skill/skill-reference-template.md` section 2, "Rules the skeleton encodes" |
| Intro | A hook, never a restatement of the Purpose, and never a pointer such as "This reference covers" | `assets/skill/skill-reference-template.md` section 2, the two warnings |
| Links | `[title](url)`, never a bare URL | `assets/skill/skill-reference-template.md` section 2, "Rules the skeleton encodes" |
| Dividers | A blank line above every `---` | `assets/skill/skill-reference-template.md` section 2, "Rules the skeleton encodes" |
| Related section | Last H2, when present | `assets/skill/skill-reference-template.md` section 2, "Rules the skeleton encodes" |
| Rule bullets | `- **Label:** text`, never two bold labels on consecutive lines | `assets/skill/skill-reference-template.md` section 2, "Rules the skeleton encodes" |

The render checker enforces the deterministic half of this list: the compound overview heading, the joined bold label, the setext underline, the bare URL, the repeated sentence or label, the letter-suffixed H2, the related section that is not last, and the intro that restates the Purpose (`references/shared/validation-and-packaging.md` section 2, "Comprehensive Validation", render checks).

### 4.3 Names

| Rule | Value | Source |
|------|-------|--------|
| File names | kebab-case, `.md` only | `assets/skill/skill-reference-template.md` section 2, "Location & Naming" |
| `phonon-2.5.md` | Becomes `phonon-2-5.md`, because a dot is not a kebab-case stem | same, and `SKILL.md` step 17 |
| Folders | `references/app/`, one flat level, no subfolder below it | the audit's layout in section 6, kept because `references/` is already flat |

`package_skill.py --strict` promotes a non-kebab generated path to a blocking error (`references/shared/validation-and-packaging.md` section 2, "Package Check"). Every new name here is kebab-case, but the skill's 81 existing non-kebab paths under `app/scripts/` are why `--strict` cannot be the gate for this repository yet (see 4.7).

### 4.4 Word and line limits

| Rule | Value | Source |
|------|-------|--------|
| Sentences | One idea each, split above about 30 words | `references/skill/creation-workflow.md` step 4, "Prose Clarity Checklist" |
| Prose lines | 400 characters or fewer outside code and tables | same |
| `SKILL.md` | 5000 words fails, 3000 recommends, 3000 lines warns | `assets/skill/skill-md-template.md` section 3, "Size Limits" |
| `SMART ROUTING` | 12 non-blank lines and 180 words, warned as `RS-001` | `assets/skill/skill-md-template.md` section 3; `references/shared/validation-and-packaging.md` section 2, "Routing Shape Check" |
| References | No limit. The 200-line reference threshold in `skill-reference-template.md` section 3 is guidance, and this skill's own references run from 40 to 300 lines | `assets/skill/skill-reference-template.md` section 3, "Create Reference File When" |

Current headroom: `SKILL.md` is 1584 words in 163 lines, and its `SMART ROUTING` is 6 non-blank lines and 114 words. One added sentence of about 25 words keeps both rows clear.

### 4.5 How a session reaches the new folder

| Surface | What changes | Rule it must keep |
|---------|--------------|-------------------|
| `SKILL.md` section 2 | One sentence naming the app references as a route, no pseudocode and no table | `RS-001` to `RS-005`; `SKILL.md` step 21 keeps the machine block in `ROUTER.md` |
| `ROUTER.md` section 2 | One `APP` intent bullet whose keywords match section 3 exactly | `ROUTER.md` section 3, closing note: "the bullets in section 2 list exactly the keywords of the machine block" |
| `ROUTER.md` section 3 | `INTENT_SIGNALS["APP"]` and `RESOURCE_MAP["APP"] = ["references/app/README.md"]`; the section stays last | `references/shared/validation-and-packaging.md` section 2, `RS-002` and `RS-003` |
| Path rule | Every routed path stays inside `references/` or `assets/`, and `discover_markdown_resources()` walks only those two | `ROUTER.md` section 1 and section 3 |
| Default | `DEFAULT_RESOURCE` stays `references/system-map.md`, so no app reference loads unasked | `ROUTER.md` section 3 |
| Scope | No app reference loads for a `RECAP`, `ACTIONS` or `FILING` request | `references/app/README.md` section 2, "When to Load", which the intent model enforces by weight |

Trigger phrases for the `APP` intent, chosen as words a person types: `app reference`, `Skilled Transcriber app`, `fork`, `keychain`, `where are my api keys`, `chat architecture`, `ask meetings`, `history skills`, `slash skills`, `typography`, `font`, `medasr`, `phonon`, `cleanup model`, `cleanup models`, `screen recording`. Matching is whole-word with plural, past and `-ing` forms (`ROUTER.md` section 3, `_keyword_matches`), so `recording` and `recordings` both fire and `move` never fires on `remove`.

### 4.6 Indexes

| Index | Entry | Shape it follows |
|-------|-------|------------------|
| `references/app/README.md` | Lists all eight files, what each settles, and the upstream file and date each came from | `references/README.md` section 2, one table of File and What it covers |
| `references/README.md` section 2 | One row for `app/`, not eight | `references/README.md` section 2 |
| `references/README.md` section 3 | One sentence that the app references describe the app, not the library | `references/README.md` section 3 |
| `assets/README.md` | Unchanged, because no asset is added | `assets/README.md` section 2 |
| `changelog/README.md` section 2 | One row for `v1.1.5.0.md` | `changelog/README.md` section 2 |

### 4.7 Validation commands

Every command runs from the skill root unless it names another directory.

| Check | Command | Passing output |
|-------|---------|----------------|
| Package check | `python3 .skilled/skills/sk-doc/sk-create-skill/scripts/package_skill.py <copy named sk-cli-skilled-transcriber> --check` | `Result: PASS`, no finding past the recorded baseline of 92 or lower as deleted docs drop findings |
| Completion gate | `python3 .skilled/skills/sk-doc/sk-create-skill/scripts/validate_skill_package.py <copy named sk-cli-skilled-transcriber>` | clean, or only the pre-existing findings |
| Doc render check | `python3 .skilled/skills/sk-doc/shared/scripts/validate_document.py references/app/<name>.md --json` | no `render_*` warning |
| Link check | `node .skilled/skills/system-spec-kit/runtime/cli/check-markdown-links.cjs` | no broken link |
| Catalog anchors | `python3 -I app/fork/conversion/check_catalog_anchors.py --catalog app/feature-catalog --root app` | `violations=0` |
| Playbook scenarios | `python3 -I app/fork/conversion/check_playbook_scenarios.py --playbook app/manual-testing-playbook --catalog app/feature-catalog` | `violations=0` |
| Convention check | `python3 -I app/fork/conversion/convention_check.py app` | `violations=0` |
| Changelog shape | `python3 .skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py changelog/*.md` | one `PASS` per file, `fail=0` |
| Rewrite guard | `python3 .skilled/skills/sk-doc/shared/scripts/doc-rewrite-guard.py --base HEAD references/app app` | no `HARD` line, every `ADVISORY` read |
| Packet gate | `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh <this folder> --strict` | `RESULT: PASSED` |

Two facts behind the workaround in the first two rows, measured on 2026-12-14:

1. Run against this folder, `package_skill.py --check` fails with one line, because the frontmatter name `sk-cli-skilled-transcriber` does not match the folder name `Skilled Transcriber Meeting Transcriptions`. The skill is deployed through a symlink whose target resolves to the same name, so the symlink does not help either.
2. Copied to a directory named `sk-cli-skilled-transcriber` with `meeting-notes/`, `local-settings.json`, `config.json`, `specs/` and `.worktrees/` left out, the same check prints `Result: PASS` with 92 findings: 81 non-kebab paths under `app/scripts/` (measured today under `transcriber-app/scripts/`), 9 documents without a `version`, and 2 render citations in `references/history-and-open-items.md`.

So the gate is that copy, and the rule is "no finding the baseline does not already carry". `--strict` is not usable as the gate: the 81 upstream script paths would each become a blocking error, and renaming them is app work outside this packet. That is a standing divergence from `references/shared/validation-and-packaging.md` section 2, named here rather than absorbed.

### 4.8 The mode map for the widened scope

`mode-registry.json` in `sk-doc` lists 15 modes and no mode is reached by file name. A document reaches a mode because that mode ships a template for its kind. This is the map `inventory.md` applies, read from each mode's `SKILL.md` and assets on 2026-12-14.

| Document kind | Mode | Template | Validator |
|---------------|------|----------|-----------|
| `SKILL.md` | `sk-create-skill` | `assets/skill/skill-md-template.md` | `package_skill.py`, `validate_skill_package.py` |
| `ROUTER.md` | `sk-create-skill` | `assets/skill/skill-router-template.md` | `RS-001` to `RS-005` from `validation-and-packaging.md` section 2 |
| Reference | `sk-create-skill` | `assets/skill/skill-reference-template.md` | `validate_document.py`, the render checks |
| Asset or index table | `sk-create-skill` | `assets/skill/skill-asset-template.md` | the asset criteria in section 1 and the 30-line floor in section 13 |
| Repository or app front page | `sk-create-readme` | `assets/readme-template.md` section 7 | the scaffold checklist in the template, HVR rules |
| Source folder README | `sk-create-readme` | `assets/readme-code-template.md` | the section order and the final checklist in section 6 |
| General README (release guide) | `sk-create-readme` | `assets/readme-template.md` section 6, no dedicated template by design | same as the front page |
| Contributing guide | `sk-create-readme` | `assets/contributing-template.md` | the validation checklist in section 5 and the related resources in section 6 |
| `ARCHITECTURE.md` | `sk-create-readme` | `assets/architecture-template.md` | the eight fixed sections of section 2, in order, none dropped |
| Changelog entry | `sk-create-changelog` | `assets/changelog-template.md` | `check_changelog_shape.py`, `fail=0` |
| Feature catalog root and leaf | `sk-create-feature-catalog` | `feature-catalog-template.md` sections 4 and 5, `feature-catalog-snippet-template.md` | the root and H3 bijection, and `check_catalog_anchors.py` for the app tree |
| Playbook root and leaf | `sk-create-manual-testing-playbook` | `manual-testing-playbook-template.md` sections 5 and 7 | the 9-column contract, and `check_playbook_scenarios.py` for the app tree |
| Repo rule card | `sk-create-repo-rule` | `assets/repo-rule-template.md` | the decision tests and the standards gate |
| Frontmatter block | `sk-create-frontmatter` | `assets/frontmatter-templates.md`, `frontmatter-values.json` | the field and class resolution, the description budget |
| A document already written | `sk-create-quality-control` | no template, an audit mode | the structure, DQI evidence and optimization rules |

Two consequences drive the phases. A mode that ships no template does not create a new document kind: `sk-create-quality-control` validates what another mode wrote, and `sk-create-with-human-voice` changes voice, not shape. And a document kind with no template in any mode becomes a reference or an asset, which is why `REVIEW.md` and `USER-GUIDE.md` need a decision and the playbook leaves do not.
<!-- /ANCHOR:format -->

---

<!-- ANCHOR:rewrite -->
## 5. REWRITE GUIDANCE

Every reference keeps the facts that are still true, in the app's own vocabulary, and cuts the history that produced them. Each one names its app-side source in Key Sources instead of copying it, because `app/ARCHITECTURE.md`, `app/database-schema.md` and the app's own `feature-catalog/` stay the app's sources of truth.

### 5.1 Cuts that apply to all eight

- Dated audit history, upstream PR and issue numbers, commit ids, and "not yet implemented" status lines. A status token in the body fails the review in `references/skill/creation-workflow.md` step 5.
- Any sentence whose only purpose is to explain how upstream built the feature.
- Tool-specific developer paths that no session runs (fixture generators, opt-in integration tests, `TRANSCRIBER_*` test flags), kept only where a session might be asked to run one.
- Duplication: a command already in `references/cli-capabilities.md` is linked, not restated; a limit already in `app/AGENTS.md` is attributed, not repeated.

### 5.2 Per note

| Reference | Keeps | Cuts | Fork update |
|-----------|-------|------|-------------|
| `cleanup-model-updates.md` | The slot and release model, the signed catalog fetched at most every six hours, the app-side validation rules, the swap after every digest verifies, the rollback by a higher sequence, the historical slot ids | The publish-a-model walkthrough as a PR flow, since this fork does not publish; the `asr-finetune` evaluation step; the pre-marker `unmarkedLegacy` paragraph | The catalog path is `app/docs/models/cleanup-models.json` after the app rename and stays there (read today as `transcriber-app/docs/models/cleanup-models.json`). The update pill sits on the sidebar Models row. The fetch is named in the privacy line per Q4 |
| `credential-storage.md` | Secrets in the login Keychain, the `com.skilled.transcriber.credentials.` plus SHA-256 service name, the four accounts, empty credential fields in the saved JSON, the automatic migration with read-back before the old file goes, the failure rules, the settings edit on Return or focus loss | The legacy login-Keychain API justification, the signing-identity validation narrative, the ChatGPT refresh-token internals beyond one sentence, the test-fixture note | The namespace must not be renamed, which matters in a repository that renames broadly. One added line: the saved `config.json` therefore holds settings only |
| `history-skills.md` | The slash picker, the five built-ins, the portable `$follow-ups` tag, that `read_skill` grants no data access, "last week" as the previous local calendar week, up to ten meetings, sampled evidence, invalidation on a source change | The Time Turner recap sentence, the `time-turner` commands, the screen-history source list, the Quill and Cotypist detail | The skill never runs a `time-turner` or `captures` command, so the reference says so where the external-agent commands are listed |
| `medasr.md` | What MedASR is, that it is not offered for meeting transcription, the terms acceptance and the acknowledgement file, the FluidAudio cache path, the bounded windows, that it is not a clinical certification | The regression-coverage section, the fixture generator, the anonymous-download flag, the Hugging Face conversion history | The terms gate waits for the operator's yes, and the commands are linked from `references/cli-capabilities.md` rather than repeated |
| `meeting-chat-architecture.md` | The task runner and what it does not own, chat permissions, citation validation, thread identity and evidence dependencies, the 12,000 byte evidence cap, bounded retrieval, privacy mode, a short attachments section | Native on-device Gemma chat, native local HTTP tool calling, recap reuse and task reconciliation, upstream ids, and the prose that a table states better | Two relative links point two folders deeper once the file moves. The line 29 link targets a Time Turner section, so it becomes a sentence. The link to `history-skills.md` survives, because both move together |
| `meeting-screen-recording.md` | How the mode starts, the announcement behaviour, the limits, the 2 GB free-space requirement, pause and lock behaviour, where the clips live, `meeting_video_clips`, the deletion rule | The AVKit crash rationale, the DevB validation paragraph, the test script name beyond one line | The limits become a table. The reference states that the operator starts this mode in the app and the skill never starts it |
| `phonon-2-5.md` | What Phonon is, macOS 15 and FluidAudio 0.17.3, the weights and revisions, the five components, the cache folder, the model id kept distinct from Parakeet v3, the preparation and warmup contract, the CLI command | Future Neural Engine support, the 83-clip validation numbers, the smoke timings, the integration-test flag | The bare URL becomes a titled link, because the render check flags a bare URL. The license and logo attribution sentence stays |
| `typography.md` | Inter through `TranscriberTheme` and `AppFonts`, the roles table, the settings hierarchy and copy rules, lowercase `Skilled Transcriber` with stable identifiers, the intentional exceptions, lazy registration and the bounded cache | The October audit baseline, the commit id, the three-paths history, the measurement narrative | It already matches `app/AGENTS.md`, so Key Sources names that file and `app/design-system/mapping.md`. Two internal facts disagree and are reconciled in the rewrite: line 4 says six faces, line 95 says seven static faces |

### 5.3 Asset candidates examined, and why none becomes one

`assets/skill/skill-asset-template.md` section 1 creates an asset for a template applied repeatedly, self-contained reference data over 50 lines, several examples of one pattern, or a lookup table. Section 13's "DON'T" list refuses an asset for a snippet under 30 lines.

| Candidate | Why it was considered | Verdict |
|-----------|----------------------|---------|
| The typography roles table | A lookup table a UI task copies | Stays in `references/app/typography.md`. Nine rows, under the 30-line floor, and the surrounding copy rules do not stand alone |
| The five built-in skills | A lookup a session quotes | Stays. Five rows, and each needs its behaviour sentence |
| The MedASR and Phonon fact tables | Pinned revisions and sizes, easy to copy wrongly | Stay. Each is under 30 lines of table, and the revision belongs beside the behaviour it explains |
| The six benchmark files, CSV, JSON and MD | A real table and a real sample | Delete. They measure a Settings command set the Dark-only build no longer has, so an asset would teach a flow that fails |
| The four `ask-meetings` PNGs | Images are asset-class content (`SKILL.md` step 9) | Delete. They show the pre-redesign UI, and the skill's existing assets are current snapshots |
| `models/cleanup-models.json` | A real JSON sample of the catalog contract | Stays in place. A Swift test resolves that exact path, and the reference describes the contract without copying the file |

Result after the operator decision of 2026-12-14: 8 references, 0 assets, 2 in place, 48 deleted. The 22 rows kept only for upstream merges or the upstream website are re-judged to Delete; `docs/models/cleanup-models.json` and `docs/dictation-recovery-dev-testing.md` stay.
<!-- /ANCHOR:rewrite -->

---

<!-- ANCHOR:links -->
## 6. LINK AND MERGE CONSEQUENCES

### 6.1 Inbound links and code comments

`app/` sits inside the skill folder, so a link from it to `references/app/` resolves as `../references/app/<name>.md`. A link from `references/app/` back into the app resolves as `../../app/<name>`.

| File and line | Now | Action |
|---------------|-----|--------|
| `app/ARCHITECTURE.md:150` | Names `docs/meeting-chat-architecture.md` as "the reference" | A sentence naming the skill's `references/app/meeting-chat-architecture.md`, not a link, so the app tree stays self-contained when it is repinned |
| `app/ARCHITECTURE.md:219` | `[docs/meeting-chat-architecture.md](docs/meeting-chat-architecture.md)` | The same sentence, with the link dropped |
| `app/AGENTS.md:112` | `Read [docs/meeting-chat-architecture.md](docs/meeting-chat-architecture.md)` | Keep the sentence, drop the link. Per Q2, and the operator owns this file |
| `.../sources/native-app/models.swift:1245` | `// Verified model metadata; see docs/meeting-chat-architecture.md.` | Drop the path, keep the note. A code comment should not point into the skill |
| `.../sources/native-app/settings-row-layout.swift:6` | `/// ... documented in docs/typography.md.` | Drop the path, or keep it if Q1 leaves the file in place |
| `app/database-schema.md:139` | `[credential storage](docs/credential-storage.md)` | `../references/app/credential-storage.md` |
| `app/database-schema.md:221` | `[MedASR setup](docs/medasr.md)` | `../references/app/medasr.md` |
| `app/database-schema.md:455` | `[meeting chat architecture](docs/meeting-chat-architecture.md)` | `../references/app/meeting-chat-architecture.md` |
| `app/database-schema.md:924` | `[visual-memory.md](docs/visual-memory.md)` | The target is deleted. Inline the retention rule in one sentence and drop the link |
| `app/README.md:48` | `[meeting screen recording](docs/meeting-screen-recording.md)` | `../references/app/meeting-screen-recording.md` |
| `app/README.md:49` | `[Vidshot](docs/feedback-capture.md)` | Keep the feature sentence, drop the link |
| `app/README.md:64` | `[Time Turner](docs/visual-memory.md)` | Keep the sentence, drop the link |
| `app/README.md:251` | `[setup and runtime details](docs/medasr.md)` | `../references/app/medasr.md` |
| `app/README.md:214` | `[Dev C failure simulations](docs/dictation-recovery-dev-testing.md)` | No change. That file stays |
| `app/scripts/cleanup_model_catalog.py:8` | Docstring: `See docs/cleanup-model-updates.md.` | Name `references/app/cleanup-model-updates.md` as prose. Not a link, because a docstring is read by a person |
| `references/app/meeting-chat-architecture.md:29,135` | `../database-schema.md` with an anchor | `../../app/database-schema.md`. Line 29's anchor is a Time Turner section, so that one becomes a sentence |
| `references/app/meeting-chat-architecture.md:68` | `[history skills](history-skills.md)` | No change. Both files move together into one folder |
| `docs/reports/...:References`, `docs/benchmarks/*.md`, `docs/screenshots/.../README.md` | Links among items that are all deleted | Nothing to fix |

Not on the list, because nothing links them: `llms.txt`, both appcasts, `download/`, `privacy.html`, `terms.html`, `vercel.json`, the 11 `release-notes/` files, `quill-assistant.md`, `cua-local-planner.md`, `dictation-paste-pipeline.md`, `time-turner-context.md`, the benchmark data, the screenshots, `product/`, `superpowers/`.

Two references also carry a provenance line instead of relying on git: each names the upstream file it came from and the date it was taken, `fad49d6`, 2026-12-04. The write lands before the delete, so git records an add and a delete rather than a rename, and that line is what keeps the origin readable.

### 6.2 Upstream repin is retired (operator decision, 2026-12-14)

> "I do not expext to ever repin from source and only take ideas / logic from upstream if they improve a feature we use or add something new we want too"

Upstream is an ideas reference only. There is no merge, no `remove` list to maintain and no repin rehearsal to keep working. This packet adds no `remove` entry and edits no file under `app/fork/`. `076-retire-upstream-repin` owns the retirement of `UPSTREAM.json`, `upstream_merge.py` and its tests, the repin-only conversion tools and the `scripts/fork.sh repin` commands. A repin constraint is no longer a reason to keep an upstream website, appcast or release-note file: only a fork script, test or release-flow path keeps a file, and docs/models/cleanup-models.json and docs/dictation-recovery-dev-testing.md are the two that do.

### 6.4 What does not change, checked rather than assumed

| Surface | Finding |
|---------|---------|
| `logic_diff.py` and fork-delta | Repin-only tooling retired by `076-retire-upstream-repin`; this packet leaves it untouched |
| `convention_check.py` | Reads source comments only and skips `fork/`, so a markdown move cannot change its count |
| `check_catalog_anchors.py` | No entry in `app/feature-catalog/` names a `docs/` path, confirmed by grep, so no anchor breaks |
| `check_playbook_scenarios.py` | Checks catalog and playbook parity, and neither names the eight notes |
| `publishedCatalogMatchesBundledV14` | Walks to `docs/models/cleanup-models.json`, which stays |
| The release paths | Only `docs/models/cleanup-models.json` stays, because a Swift test and two scripts resolve it. Both appcasts, the release notes folder, `index.html` and `llms.txt` are deleted because the fork's own release flow is `fork.sh build` and `install` |
| `.worktrees/001-speaker-identification` | Holds its own copy of the app docs folder (today `transcriber-app/docs`, later `app/docs`). It is not the tracked tree, it is out of scope here, and it will diverge until that worktree is removed |
<!-- /ANCHOR:links -->

---

<!-- ANCHOR:phases -->
## 7. IMPLEMENTATION PHASES

The owner of every phase is DeepSeek. The phases run in mode order: references and assets first, then READMEs and architecture, then the catalog and playbook trees, then the changelogs after packet 073. No phase runs before the previous one has its record, because phase 1B points at files phase 1A writes and 1D deletes files 1C has already unlinked. The repin mapping phase is gone: upstream is an ideas reference only and `076-retire-upstream-repin` retires the tooling.

| Phase | Mode | Files | Validator |
|-------|------|-------|-----------|
| 1A | `sk-create-skill` | 8 references and the index, new | `validate_document.py`, `package_skill.py` |
| 1B | `sk-create-skill` | `ROUTER.md`, `SKILL.md`, `references/README.md`, `references/system-map.md` | `RS-001` to `RS-005`, the router replay |
| 1C | `sk-create-skill` | 17 link rows across 7 app files | `check-markdown-links.cjs` |
| 1D | `sk-create-skill` | 48 deletions, no fork tooling | `git status`, cleanup catalog test |
| 1E | `sk-create-skill` | 14 reference-mode documents, 4 asset entries, `SKILL.md`, `ROUTER.md`, 3 no-template documents | `validate_document.py`, the reference and asset checklists |
| 2A | `sk-create-readme` | `README.md`, `app/README.md` | front-page scaffold and HVR checks |
| 2B | `sk-create-readme` | 23 code-folder READMEs, 3 of them without frontmatter | the code-folder checklist |
| 2C | `sk-create-readme` | `CONTRIBUTING.md`, `RELEASE_CHECKLIST.md`, `design-system/README.md` | the contributing checklist and the general README shape |
| 2D | `sk-create-readme` | `ARCHITECTURE.md` | the eight sections of `architecture-template.md` |
| 3A | `sk-create-feature-catalog` | 289 catalog files, grouped | root and H3 bijection, `check_catalog_anchors.py` |
| 3B | `sk-create-manual-testing-playbook` | 301 playbook files, grouped, Q9 | 9-column contract or the recorded adaptation, `check_playbook_scenarios.py` |
| 4 | `sk-create-changelog` | 9 changelog files, after 073 | `check_changelog_shape.py` |
| 5 | all | the final tree | the 4.7 commands, the packet gate |

### Phase 1: Skill references and assets (`sk-create-skill`)

Phase 1A, the eight references and the index. Read each source note, re-check every fact and line number it cites, then write `references/app/<name>.md` from `skill-reference-template.md` section 2. Write `references/app/README.md` last, so its table can name what each rewritten file answers.

Phase 1B, routing and indexes. One `APP` intent in `ROUTER.md` section 2, its signals in section 3, one sentence in `SKILL.md` section 2, one row and one sentence in `references/README.md`. Apply Q4 to `references/system-map.md` in the same pass, so the skill stops contradicting the reference it now routes to.

Phase 1C, link updates. The 17 rows of 6.1, in one pass, so no intermediate commit leaves a reader on a dead link. `check-markdown-links.cjs` after.

Phase 1D, deletions. Delete the 48 files and folders from `app/docs`, including the site files, both appcasts and the 11 release notes. No `UPSTREAM.json` or other fork tooling edit is made. The 2 keeps are not touched, and `git status` is read to prove it.

Phase 1E, conformance of everything already in the reference mode. The 9 reference files and the 4 asset entries gain the `version` fields they are missing. The 5 converted documents join them: `USER-GUIDE.md` moves to `references/user-guide.md` if Q8 says so, `REVIEW.md` becomes a reference and `code-conventions.md` a rule card per Q10, `database-schema.md` conforms in place, and the 2 benchmark indexes gain their `version`. `SKILL.md` and `ROUTER.md` are re-read against their templates. Add the row each converted document needs in `references/README.md` section 2.

Record per phase: the nine files and the line-number re-check in `scratch/fact-check.md`; the router replay; the checker output and the seven-file diff; the deletion status and the untouched fork-tree check; and for 1E, one render log and the frontmatter diff of each conformed file.

### Phase 2: READMEs and architecture (`sk-create-readme`)

Phase 2A, the two front pages. `README.md` keeps its sections and loses the emoji prefix from every H2, so the titles read `## 1. OVERVIEW` and a script can match them. `app/README.md` is rewritten to the front-page scaffold, keeping the install, model, permission and acknowledgement content, and the four lines 6.1 already retargets.

Phase 2B, the 23 code-folder READMEs. Three need frontmatter: `app/native/sources/gemma-audio-evaluation/README.md`, `sources/transcriber-llm/README.md` and `sources/native-app/resources/fonts/README.md`. The other 20 are read against the nine-section scaffold and edited only where a section is missing or misordered.

Phase 2C, the contributing guide and the two general READMEs. `CONTRIBUTING.md` is rewritten to the 8-section scaffold from its current content. `RELEASE_CHECKLIST.md` keeps its path and gains the general README shape, because a release guide has no dedicated template by design. `design-system/README.md` gains numbered sections if Q11 keeps it as a general README.

Phase 2D, the architecture document. `ARCHITECTURE.md` already holds the eight fixed sections in order, so this phase is a read against section 2 of the template and the two link edits of 6.1. No section is added or removed.

Validator for the phase: the scaffold checklist of each template, the HVR rules for prose and no em dashes, and `validate_document.py` on each rewritten file. Record: the diff per file and the section map from the template to the file.

### Phase 3: Catalog and playbook conformance

Phase 3A, the feature catalog trees. The 289 files already carry the snippet frontmatter and a four-part `version`, so this phase checks the root to H3 bijection, the `last_updated` field, and that no leaf's description drifts from its root H3. The app tree also runs `check_catalog_anchors.py`, whose count must match the baseline.

Phase 3B, the playbook trees. The roots are read against section 5 of the template, which fixes sections 1 to 6. Q9 then decides whether the 573 leaves keep the six labelled bullets or move to the 9-column row. If Q9 keeps them, the adaptation is recorded in the playbook root and in `inventory.md`, and `check_playbook_scenarios.py` stays the validator. If Q9 conforms them, the change is one table per leaf and it runs tree by tree.

Record: the checker counts before and after, the section map of each root, and Q9's decision with the row it settles.

### Phase 4: Changelogs, coordinated with packet 073

Packet 073 renumbers the skill line to a pre-release scheme. This phase starts only after 073's decision is recorded, then:

- writes one entry for this change in 073's file naming and compact or expanded format, whichever the change count meets;
- adds the row in `changelog/README.md`;
- raises `SKILL.md` and each edited skill reference by the segment 073's rule sets, not by a number this packet invents;
- leaves `app/changelog/` alone unless 073 selects an app scheme.

`check_changelog_shape.py` runs over `changelog/*.md` and prints `fail=0`. Record: the new file, the index row, and the version diff per file.

### Phase 5: Validation

The commands of 4.7, in order, each read for its output rather than its exit status. `package_skill.py` runs on the copy, with the same exclusions the baseline used.

Record: one log per command, and the finding-by-finding comparison against the baseline.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 8. VALIDATION STRATEGY

- Baseline first, from the same machine: the 92-finding copy run, the three checker counts, the cleanup catalog test, and the tracked markdown count of 1267 with 704 outside `specs/` and 695 in rewrite scope. A check that cannot be reproduced before the change cannot prove the change.
- Each phase carries the validator of its mode, per 4.8. A README is measured against its scaffold checklist, an architecture document against the eight fixed sections, a playbook against the 9-column contract or Q9's recorded adaptation, a changelog against `check_changelog_shape.py`, a reference against the render checks. `sk-create-quality-control` is the audit pass over a finished document, never the authoring contract.
- The packet gate runs last, from the final tree, and its `RESULT: PASSED` line is read, not inferred from an exit status.
- Judgment checks stay manual, because no script answers them: the intro and the Purpose say different things, the governing decision precedes the steps it governs, the index lists every file of its folder, no status token leaked into a body, and no paragraph packs several mechanisms (`references/skill/creation-workflow.md` step 5).
- `doc-rewrite-guard.py --base HEAD` runs before any commit, on the rewritten set. A `HARD` line means a claim changed that the guard can see; each is read and either accepted in the changelog or removed.
- The router replay is two phrases, not a suite: one app question that must load the index, and one recap question that must not. `ROUTER.md` section 3 already returns `MISSING_RESOURCE` when a mapped path is absent, so a typo in `RESOURCE_MAP` surfaces as a stop rather than a silent skip.
- `inventory.md` is re-counted before phase 1 and after phase 3. A row that gained a file or lost one is a changed total, and the totals in `spec.md` section 3 and `inventory.md` section 11 move together or the packet is not closeable.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 9. DEPENDENCIES

- The audit at `059-ui-ux-improvement-loop/scratch/app-docs-audit.md`, as input to re-check, never as a substitute for reading the file.
- `sk-create-skill` 1.16.4.0, read in full before the first draft.
- The sibling `sk-doc` modes named in 4.8, each read before the phase that uses it: `sk-create-readme` for the README family and the architecture template, `sk-create-changelog`, `sk-create-feature-catalog`, `sk-create-manual-testing-playbook`, `sk-create-repo-rule`, `sk-create-frontmatter` and `sk-create-quality-control`.
- `inventory.md`, the 704-file record each phase works from.
- Packet `073-prerelease-version-renumber`, whose decision gates phase 4 and forbids a version string here.
- Packet `076-retire-upstream-repin`, which retires the repin tooling this packet no longer edits.
- Packets `074-flatten-app-layout` and `078-fork-rebrand-and-sponsor-removal`, which rename `transcriber-app/` to `app/`, flatten the packages and name the app Skilled Transcriber; this packet waits for both so its paths are written once under `app/`.
- The skill's own `ROUTER.md`, whose contract the `APP` intent must not break: paths under `references/` or `assets/`, at most two intents plus the default, and the machine block last.
- Skilled Transcriber and its CLI `skilled-transcriber` (today `transcriber-cli` while 078 Q3 is open), only where a reference states a live fact a session may rely on (the `skills` and `history` commands, the terms gate). The status check proves the library is readable, and nothing here writes to it.
- The app's three checkers and the app's own test that reads the cleanup catalog, since phase 3 edits files they read.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 10. ROLLBACK PLAN

No branch is created and nothing writes to the database, so the rollback is the commit graph. Revert phases 6 to 1 in reverse order. The deleted files are recoverable from the import commit:

```bash
git show fad49d6:transcriber-app/docs/visual-memory.md > "${TMPDIR}visual-memory.md"
```

No fork tooling or `UPSTREAM.json` edit exists to revert. A reference that turns out to be wrong is corrected in place; it never needs the source note restored, because its provenance line names where the text came from.

The widened phases revert file by file, because each is an independent conformance edit. No widened file is touched before its phase, so `git diff --stat` before phase 2 is the record of what phases 1 and 5 own. A changelog entry written after 073 reverts with 073's renumber, since the two share one version line.
<!-- /ANCHOR:rollback -->
