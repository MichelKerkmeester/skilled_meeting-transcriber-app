---
title: "Feature Specification: Phase 72: app-docs-to-skill-references"
description: "Every app/docs item (today transcriber-app/docs) gets one verdict in the sk-create-skill formats: eight notes rewritten as references under references/app/, forty-eight deleted, two kept because a script, test or app README resolves their path. Upstream is an ideas reference only, so the site, appcast and release-note keeps are deleted. The work landed in fcd1375 and the closing records are dated 2026-12-17."
trigger_phrases:
  - "app docs to skill references"
  - "phase 72 app docs"
  - "Skilled Transcriber app references"
  - "references app folder"
  - "docs audit verdicts"
  - "app docs move"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 72: app-docs-to-skill-references

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, the operator's request of 2026-12-14, built on the docs decision of the same day |
| **Status** | Closed: landed in fcd1375, closing records dated 2026-12-17, hidden install deferred to the operator |
| **Created** | 2026-12-14 |
| **Branch** | main, landed as fcd1375 |
| **Parent Spec** | ../spec.md |
| **Phase** | 72 of 72 |
| **Predecessor** | 071-models-list-row-fields |
| **Sibling** | 073-prerelease-version-renumber, which owns the changelog scheme this packet follows |
| **Successor** | None |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, every question Q1 to Q12 is answered, recorded as a default taken under the overnight directive, 2026-12-16, or superseded, every row of the 58-item mapping has a final verdict, and every row of `inventory.md` has a target, a conformance finding and a work class |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: two layers.

The first is the folder that started it: the 58 files under `app/docs` (read today at `transcriber-app/docs`), the eight new references under `references/app/`, the routing trio that can load them (`SKILL.md`, `ROUTER.md`, `references/README.md`), the inbound links and code comments that name a moved or deleted file, and the skill changelog.

The second is the widening of 2026-12-14: every other tracked markdown file in the repository that is not a spec, not `meeting-notes/`, not a build output, not a vendored tree and not the one docs keep the app README links. That is 695 files, recorded one row per file or folder group in `inventory.md`, each with one target: a dedicated sk-doc template where one exists, and the sk-create-skill reference or asset format where none does. It writes no app code, changes no test, and reads no meeting content.

**Dependencies**:

- The read-only audit at `../059-ui-ux-improvement-loop/scratch/app-docs-audit.md`, which this packet re-checks rather than repeats.
- The format authority at `.skilled/skills/sk-doc/sk-create-skill/` (version 1.16.4.0): `SKILL.md`, `references/skill/creation-workflow.md`, `references/shared/validation-and-packaging.md`, `assets/skill/skill-reference-template.md`, `skill-asset-template.md`, `skill-procedure-template.md`.
- The sibling modes of `sk-doc` for the widened scope, each with its own assets and validator: `sk-create-readme` (front page, code folder, contributing, architecture), `sk-create-changelog`, `sk-create-feature-catalog`, `sk-create-manual-testing-playbook`, `sk-create-repo-rule`, `sk-create-frontmatter`, and `sk-create-quality-control` for the audit pass.
- `sk-doc/mode-registry.json`, read to establish which document kinds have a dedicated template, and `sk-create-readme/assets/architecture-template.md` for the `ARCHITECTURE.md` answer.
- Packet `073-prerelease-version-renumber`, which owns the changelog scheme and the version strings, so this packet writes none of its own.
- `ROUTER.md` section 1, which states that every routed path stays inside `references/` and `assets/`.
- Packet `076-retire-upstream-repin`, which owns the retirement of `UPSTREAM.json` and the repin tooling. The operator decision of 2026-12-14 removes the repin constraint from this packet.
- `package_skill.py`, `validate_document.py`, the three conversion checkers and `check_changelog_shape.py`, all named with their invocations in `plan.md` section 4.
- The app's own libraries, `sk-design` and the app's catalog and playbook checkers, where a document's owner is not `sk-doc`.
- `078-fork-rebrand-and-sponsor-removal`, which names the app Skilled Transcriber, renames `transcriber-app/` to `app/` with 074 and updates path references; this packet waits for that rename so its planned paths are written once under `app/`.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request (verbatim, 2026-12-14)

> "scaffold that all items in app /docs are written as skill references / assets according to sk create skill"

### Earlier Decision (verbatim, 2026-12-14)

> "Move 8, delete 26"

Recorded the same day in the loop log as:

> Docs audit: the user chose "Move 8, delete 26" (8 notes into references/app/, 26 deleted, 24 kept in place). Landing order: transcript bubbles (gating), next-meeting, token tiers, DESIGN.md move, docs move, capture mode.

Source: `../059-ui-ux-improvement-loop/scratch/takeover-state.md:175`.

### Widened Request (verbatim, 2026-12-14)

> "Same for any other doc that doesnt already have another sk doc mode related tempalte, we have templates for architecture, readme's etc. Those without dedicated templates are written as skill docs"

### New Operator Decision (verbatim, 2026-12-14)

> "I do not expext to ever repin from source and only take ideas / logic from upstream if they improve a feature we use or add something new we want too"

The upstream project is no longer tracked as a source to repin or merge. It is a reference for ideas and logic only. Constraints that existed only to keep repins and merges working are gone. The 22 `KEEP-IN-PLACE` rows kept for upstream merges or the upstream website are re-judged here: only the paths a fork script or test still needs, or the fork's own release flow uses, stay. Retirement of the repin tooling is planned in `076-retire-upstream-repin`.

### New Operator Decisions (verbatim, 2026-12-14)

> "Skilled Transcriber will be the name of our app."

> "when we renamed we should also rename transcriber-app folder to /app"

> "And ofcourse update all path references"

The product is Skilled Transcriber, its short label is Transcriber and its CLI is `skilled-transcriber`; the bundle ID, the `transcriber-cli` binary, the skill name and the repository names stay open (078 Q2 to Q5). The app folder becomes `app/` with every path reference updated (074 and 078). Every future-state path in this packet is therefore written under `app/` and uses the flattened package paths (`app/native/...`); the measured blocks below keep the `transcriber-app/` paths they were read from on 2026-12-14. This packet waits for 074 and 078 so paths are written once.

### Scope Rule That Follows (2026-12-14)

Every tracked markdown document in this repository has one target. Where an `sk-doc` mode has a dedicated template for that kind of document, the document is written to that template. Where none fits, the document is written as a skill document in the `sk-create-skill` reference format, or as an asset when it is a table, sample or template rather than an explanation. The records that must stay at their path, because a runtime loads them or a script resolves them, keep the path and conform in place.

### Problem Statement

Every tracked markdown document reaches one sk-doc target. A dedicated template comes first where a mode ships one, and the skill reference or asset format where none does.

`transcriber-app/docs` holds 58 files in 1.3 MB, carried whole from upstream at `v0.8.6` in commit `fad49d6`. It has no index, so nothing in it says which note still describes this fork. It has no format contract either: no frontmatter, no trigger phrases, no section order, so the router cannot see any of it and a reader reaches a file only by following a link that happens to exist.

Three kinds of file sit in it. Eight hold facts a session operating the installed app would act on. Two are kept in place: the cleanup catalog a Swift test and scripts resolve, and one app note the app README links. The remaining forty-eight are one-off records, upstream planning, marketing, an upstream website, an appcast and release notes for a release flow the fork does not run, or notes for features the operator keeps off, and every one of them teaches something the fork no longer does.

The same question applies to the other 666 markdown files outside that folder. They were written at different times under three different conventions. The skill core, the references and the assets follow `sk-create-skill`. The catalog and playbook trees follow `sk-create-feature-catalog` and `sk-create-manual-testing-playbook`. The app's README and contributing guide follow the upstream repository, its architecture document already follows the eight sections of the `sk-create-readme` architecture template, and its code-folder READMEs follow a fourth shape. Four documents fit no template at all, and several indexes are one field short of the frontmatter their own template asks for. No file says which mode governs it, so a reader cannot tell a conforming document from an abandoned one.

Two of the skill's own statements contradict a note in this folder. `references/system-map.md` section 3 says `config.json` "also holds API keys", while `docs/credential-storage.md` records that the saved JSON has empty credential fields and the secrets live in the login Keychain. The privacy line says nothing leaves the Mac except the summary call, while the cleanup catalog is fetched over HTTPS at launch and when the Models page opens. A note that corrects the skill is worth more than the 8 KB it occupies, but only once the skill points at it.

### Purpose

Give every item in the folder one verdict, written in the format the skill authoring contract defines, so a session can load the eight notes that matter through the same router that loads every other reference, and so the two kept paths stay where their script, test or app README expects them. Then make the folder's own content honest: the eight references carry the current behaviour, and the inbound links point at the copy a reader will find.

Then extend the same discipline to the rest of the repository. `inventory.md` gives every tracked markdown file one row, one owner and one work class. A document with a dedicated template is measured against that template. A document with none is written as a reference or an asset. A document that a runtime, a script or a test resolves keeps its path and conforms in place. Nine changelog and version files wait on packet 073, so this packet plans the work and writes no competing scheme.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read on 2026-12-14, planning only, nothing moved:

```text
$ find transcriber-app/docs -type f | wc -l
58

$ python3 .../package_skill.py "AI Systems/Skilled Transcriber Meeting Transcriptions" --check
FAIL: Frontmatter name 'sk-cli-skilled-transcriber' must match folder name 'Skilled Transcriber Meeting Transcriptions'
Result: FAIL

$ python3 .../package_skill.py <copy named sk-cli-skilled-transcriber> --check
Result: PASS
   92 findings: 81 non-kebab paths, 9 docs without a version, 2 render citations

$ wc -w SKILL.md; wc -l SKILL.md
1584
163

$ grep -c '"docs/' transcriber-app/fork/conversion/renames.json
0

$ git ls-files '*.md' | wc -l
1267

$ git ls-files '*.md' | grep -vc '^specs/'
704
```

The folder count is 58, which is 8 Reference plus 48 Delete plus 2 Keep. The one `docs/` finding `package_skill.py` reports is the audit report in the Delete list, so that finding falls out; the deleted release notes remove any findings they carried too. The repository count is 1267 tracked markdown files, of which 704 are outside `specs/`: 695 in rewrite scope after the 8 vendored trees and the 1 docs keep are set aside. `inventory.md` section 1 records the arithmetic and section 11 records the work classes.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- One verdict per item, re-checked against the sk-create-skill format rules and against whether a session using this skill would need it.
- Eight references under `references/app/`, each started from `skill-reference-template.md`, with the five-field frontmatter block and a version.
- A `references/app/README.md` index in the shape of `references/README.md`.
- One `APP` intent in `ROUTER.md`, one sentence in `SKILL.md` section 2, and one row in `references/README.md` section 2.
- The inbound link and code-comment updates in `app/` that name a moved or deleted file, plus the two `../database-schema.md` links inside the moved chat note.
- No edit to `app/fork/` repin tooling; `076-retire-upstream-repin` owns its retirement.
- The changelog entry and the skill version bump.
- `inventory.md`, one row per tracked markdown file or folder group outside the exclusions, with its current kind, its sk-doc mode and template, its conformance finding and its work class.
- Conformance of the documents with a dedicated template: the front page, the app front page, the contributing guide, the 23 code-folder READMEs, the architecture document, and the mode-specific leaves of the catalog and playbook trees.
- Conversion of the documents with no dedicated template into the reference or asset format, or a recorded keep with the reason, decided by Q8 to Q12.
- The changelog plan, written to follow packet 073 rather than a scheme of this packet's own.

### Out of Scope

- Any edit under `app/docs/` until phase 1e, and only after the operator's go-ahead: this packet moves and deletes nothing.
- App source, tests, build scripts, the release scripts, and any meeting content.
- The eight vendored or third-party documents and `docs/dictation-recovery-dev-testing.md`, the only remaining docs keep. The upstream site, appcast and release-note files are now delete rows.
- The repin tooling and its tests, which `076-retire-upstream-repin` retires.
- A second changelog scheme. Packet `073-prerelease-version-renumber` owns the 0.1.x line, and this packet writes no `v1.1.5.0.md` and no `1.1.5.0` string until 073 lands.
- The skill's meeting procedures (`filing.md`, `recaps-and-actions.md`, `data-model.md` and the rest), apart from the one `system-map.md` sentence that Q4 decides.
- `AGENTS.md` section 1 and its boundary text, which Q4 keeps as the operator's own decision, and `AGENTS.md` itself, which no template fits and the runtime loads at that path.
- Any new script, any new asset, and any change to the eight reference topics the operator already fixed.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `inventory.md` | Create | The 704-file record, its exclusions and its work classes |
| `references/app/*.md` | Create | Eight references and the index, from `skill-reference-template.md` |
| `ROUTER.md` | Modify | One `APP` intent in section 2, its signals in section 3, version raise |
| `SKILL.md` | Modify | One routing sentence, one row in the reference list, version per packet 073 |
| `references/README.md` | Modify | One row for `app/`, a usage sentence, the missing `version` field |
| `references/system-map.md` | Modify | The credential sentence and the cleanup catalog fetch, per Q4 |
| `app/ARCHITECTURE.md` | Modify | Two sentences, one link, at lines 150 and 219 |
| `app/README.md` | Modify | Four lines: 48, 49, 64 and 251, then the front-page rewrite of phase 2 |
| `app/database-schema.md` | Modify | Four links: 139, 221, 455 and 924, then the conform-in-place pass |
| `app/AGENTS.md` | Modify | Line 112, the link after the sentence, per Q2 |
| `README.md` | Modify | H2 titles lose the emoji prefix, sections mapped to the front-page scaffold |
| `app/CONTRIBUTING.md` | Modify | Rewrite to the contributing scaffold |
| `USER-GUIDE.md`, `app/REVIEW.md`, `app/fork/code-conventions.md` | Modify or move | Q8 to Q10 decide the target |
| `app/native/README.md` and 15 folder READMEs | Modify | Three gain frontmatter, thirteen are checked |
| `changelog/README.md`, `changelog/*.md`, `app/changelog/*` | Modify | Follow 073, then one entry for this change |
| `app/native/sources/native-app/models.swift` | Modify | One comment at line 1245 |
| `app/native/sources/native-app/settings-row-layout.swift` | Modify | One comment at line 6 |
| `app/scripts/cleanup_model_catalog.py` | Modify | One docstring line at line 8 |

### Item Mapping

One row per item, 58 in total. `Reference` builds from `assets/skill/skill-reference-template.md` section 2. `Asset` would build from `assets/skill/skill-asset-template.md` section 4 and no row takes it; the candidates are examined in `plan.md` section 5.3. Counts after the re-check and the operator decision of 2026-12-14: 8 Reference, 0 Asset, 2 Keep, 48 Delete.

#### Root of `docs/` (25 files)

| Source Path | Verdict | Target | Template | Notes |
|-------------|---------|--------|----------|-------|
| `appcast.xml` | Delete | DELETE | - | Only upstream's Sparkle release scripts resolve it. The fork build disables Sparkle, `scripts/fork.sh` never reads it, and no fork script or test needs it |
| `appcast-preprod.xml` | Delete | DELETE | - | Only upstream's preprod release script writes it; the fork release flow does not use an appcast |
| `cleanup-model-updates.md` | Reference | `references/app/cleanup-model-updates.md` | skill-reference-template.md section 2 | The only model download outside the app bundle, and the fetch the privacy line does not name |
| `credential-storage.md` | Reference | `references/app/credential-storage.md` | skill-reference-template.md section 2 | The highest-value note: it contradicts `references/system-map.md` section 3. Q4 decides the matching sentence fix |
| `cua-local-planner.md` | Delete | DELETE | - | Teaches a Settings path that no longer exists; `app/AGENTS.md` sets the order General, Dictations, Meetings, Appearance, Experimental |
| `dictation-paste-pipeline.md` | Delete | DELETE | - | Clipboard internals with a dead upstream PR number and no session path |
| `dictation-recovery-dev-testing.md` | Keep | KEEP-IN-PLACE | - | `app/README.md:214` links it and it stays true for the Dev C lane |
| `favicon.png` | Delete | DELETE | - | Asset of the upstream marketing site, which the fork never deploys |
| `feedback-capture.md` | Delete | DELETE | - | Vidshot capture, which the operator keeps off; `SKILL.md` section 1 says so |
| `history-skills.md` | Reference | `references/app/history-skills.md` | skill-reference-template.md section 2 | Operator-facing Chat contracts a session may be asked about. One sentence sends a recap through Time Turner, which is off, so the rewrite fixes it |
| `icon.png` | Delete | DELETE | - | Site asset of the upstream marketing site, which the fork never deploys |
| `index.html` | Delete | DELETE | - | Upstream site page and release metadata check only; the fork's release flow is `fork.sh build` and `install` and never deploys it |
| `llms.txt` | Delete | DELETE | - | Part of the upstream site and release metadata loop; stale and unused by the fork |
| `medasr.md` | Reference | `references/app/medasr.md` | skill-reference-template.md section 2 | Terms gate, CLI commands and runtime facts. The commands overlap `references/cli-capabilities.md`, so the rewrite does not restate them |
| `meeting-chat-architecture.md` | Reference | `references/app/meeting-chat-architecture.md` | skill-reference-template.md section 2 | 411 lines, the largest rewrite. The only written contract for Chat over meetings. Q3 holds the cost of owning it |
| `meeting-screen-recording.md` | Reference | `references/app/meeting-screen-recording.md` | skill-reference-template.md section 2 | 17 lines, a limits table a session needs when the mode is explained or checked |
| `og.png` | Delete | DELETE | - | Share image of the upstream marketing site, which the fork never deploys |
| `phonon-2.5.md` | Reference | `references/app/phonon-2-5.md` | skill-reference-template.md section 2 | The dot becomes a hyphen, because a kebab-case file name takes no dot. Model ids, revisions, cache and the preparation contract |
| `privacy.html` | Delete | DELETE | - | Upstream website page linked only from the removed site; never shown by the app |
| `quill-assistant.md` | Delete | DELETE | - | Accurate design note for a dictation assistant with no meeting path |
| `terms.html` | Delete | DELETE | - | Upstream website page linked only from the removed site |
| `time-turner-context.md` | Delete | DELETE | - | Time Turner is off, and the symbol it names has no hit in the tree |
| `typography.md` | Reference | `references/app/typography.md` | skill-reference-template.md section 2 | The fork's own type rules, the one note rewritten in substance. Its scale duplicates `app/AGENTS.md`, so the rewrite points there instead of restating. Q1 holds the weakest case in the set |
| `vercel.json` | Delete | DELETE | - | Deploy config of the upstream site, which this fork never deploys |
| `visual-memory.md` | Delete | DELETE | - | Its meeting-video opening repeats `meeting-screen-recording.md`; the rest documents the disabled feature |

#### `docs/benchmarks/` (6 files, all Delete)

| Source Path | Verdict | Target | Template | Notes |
|-------------|---------|--------|----------|-------|
| `benchmarks/cua-gemma-e4b-settings-2026-10-05.csv` | Delete | DELETE | - | Raw rows of a 0/25 run against a setting the Dark-only build no longer has |
| `benchmarks/cua-gemma-e4b-settings-2026-10-05.json` | Delete | DELETE | - | Same run |
| `benchmarks/cua-gemma-e4b-settings-2026-10-05.md` | Delete | DELETE | - | Method of a replaced planner flow |
| `benchmarks/cua-gemma-e4b-settings-native-2026-10-05.csv` | Delete | DELETE | - | 25/25 follow-up on the same dead command set |
| `benchmarks/cua-gemma-e4b-settings-native-2026-10-05.json` | Delete | DELETE | - | Same run |
| `benchmarks/cua-gemma-e4b-settings-native-2026-10-05.md` | Delete | DELETE | - | Same run. The model id is still valid, the UI it measured is not |

#### `docs/download/`, `docs/models/` (2 files, one Delete, one Keep)

| Source Path | Verdict | Target | Template | Notes |
|-------------|---------|--------|----------|-------|
| `download/index.html` | Delete | DELETE | - | Target of the removed site's download link; no fork script or test reads it |
| `models/cleanup-models.json` | Keep | KEEP-IN-PLACE | - | `cleanup-model-update-tests.swift:115-121` walks to this exact path, and two scripts resolve it. Moving it breaks the suite |

#### `docs/plans/` (5 files, all Delete)

| Source Path | Verdict | Target | Template | Notes |
|-------------|---------|--------|----------|-------|
| `plans/2026-03-19-audit-hardening-execplan.md` | Delete | DELETE | - | Its premise is the reverse of the current design, which writes credentials to Keychain |
| `plans/granola-csv-import.md` | Delete | DELETE | - | Planning record for shipped work |
| `plans/plan-2026-06-20-nemotron-3.5-multilingual-asr.md` | Delete | DELETE | - | Shipped, and its own status line still says implementing |
| `plans/plan-2026-07-07-streaming-live-transcript.md` | Delete | DELETE | - | Argues against a design a later plan replaced |
| `plans/plan-2026-10-24-buffered-live-dictation.md` | Delete | DELETE | - | Names branches and a baseline commit, and nothing outside the folder links it |

#### `docs/product/`, `docs/reports/` (2 files, both Delete)

| Source Path | Verdict | Target | Template | Notes |
|-------------|---------|--------|----------|-------|
| `product/telemetry-measurement-plan.md` | Delete | DELETE | - | Upstream analytics plan with no fork decision and no session use |
| `reports/2026-03-19-audit-hardening-report.md` | Delete | DELETE | - | Its remaining-risk section says Keychain is future work, which has landed. It is also the one file under `docs/` that `package_skill.py` flags for a missing `version`, so the deletion lowers that advisory count by one |

#### `docs/release-notes/` (11 files, all Delete)

| Source Path | Verdict | Target | Template | Notes |
|-------------|---------|--------|----------|-------|
| `release-notes/0.8.1.md` | Delete | DELETE | - | Upstream release history at the default path of upstream's `release.sh:182`. The fork has no Sparkle release flow and no script or test reads it |
| `release-notes/0.8.2.md` | Delete | DELETE | - | Same |
| `release-notes/0.8.3.md` | Delete | DELETE | - | Same |
| `release-notes/0.8.4.md` | Delete | DELETE | - | Same |
| `release-notes/0.8.5-preprod.1.md` | Delete | DELETE | - | Same |
| `release-notes/0.8.5-preprod.2.md` | Delete | DELETE | - | Same |
| `release-notes/0.8.5.md` | Delete | DELETE | - | Same |
| `release-notes/0.8.6-preprod.1.md` | Delete | DELETE | - | Same |
| `release-notes/0.8.6-preprod.2.md` | Delete | DELETE | - | Same |
| `release-notes/0.8.6-preprod.3.md` | Delete | DELETE | - | Same |
| `release-notes/0.8.6.md` | Delete | DELETE | - | Same; the installed release is identified by `fork.sh status`, not by this upstream file |

#### `docs/screenshots/`, `docs/superpowers/` (7 files, all Delete)

| Source Path | Verdict | Target | Template | Notes |
|-------------|---------|--------|----------|-------|
| `screenshots/ask-meetings/ai-settings.png` | Delete | DELETE | - | Pre-redesign UI and the largest file in the folder. An asset would teach the wrong look |
| `screenshots/ask-meetings/chat.png` | Delete | DELETE | - | Same |
| `screenshots/ask-meetings/context-picker.png` | Delete | DELETE | - | Same |
| `screenshots/ask-meetings/empty-history-before.png` | Delete | DELETE | - | A before image for a follow-up that shipped |
| `screenshots/ask-meetings/README.md` | Delete | DELETE | - | Index for images nothing shows |
| `superpowers/plans/2026-10-06-ask-meetings.md` | Delete | DELETE | - | Implementation plan with branch names and per-task checkboxes for shipped work |
| `superpowers/specs/2026-10-06-ask-meetings-design.md` | Delete | DELETE | - | Still says implementation had not started |

#### The rest of the repository (the widened scope)

`inventory.md` holds the full record. This table is the count per target, so the spec, the plan and the acceptance criteria can agree on one set of numbers.

| Target | Mode | Files |
|--------|------|-------|
| SKILL.md and ROUTER.md | `sk-create-skill` core | 2 |
| Skill references in place, existing | `sk-create-skill` `skill-reference-template.md` | 14 (9 under `references/` and 5 converted) |
| Skill references moved from `docs/` | same | 8 source rows, producing 8 new files and an index |
| Skill assets | `sk-create-skill` `skill-asset-template.md` | 4 |
| Repository and app front pages | `sk-create-readme` `readme-template.md` | 2 |
| Code-folder READMEs | `sk-create-readme` `readme-code-template.md` | 23 |
| General README (release guide) | `sk-create-readme` section 6 | 1 |
| Contributing guide | `sk-create-readme` `contributing-template.md` | 1 |
| Architecture | `sk-create-readme` `architecture-template.md` | 1 |
| Changelogs | `sk-create-changelog` | 9, after 073 |
| Feature catalog trees | `sk-create-feature-catalog` | 289 |
| Playbook trees | `sk-create-manual-testing-playbook` | 301 |
| Repo rule, proposed | `sk-create-repo-rule` | 1 |
| Keep in place, no fitting template | - | 10 |
| Delete | - | 29 |
| Excluded, listed | - | 9 |
| **Total tracked** | | **704** |

The 704 are existing files. The 29 Delete rows are the 18 earlier markdown deletes plus the 11 upstream release notes that the new decision turns into deletes. The 9 excluded are the 8 vendored files and `docs/dictation-recovery-dev-testing.md`, the one docs markdown keep. Beyond them this packet creates 9 files under `references/app/` and one changelog entry after 073.

The four documents with no template and an open target are `USER-GUIDE.md`, `app/REVIEW.md`, `app/database-schema.md` and `app/fork/code-conventions.md`. The five app-bundled `SKILL.md` files under `app/native/sources/transcriber-core/resources/skills/`, the two `AGENTS.md` files, the pull request template and the two design-system documents are keeps. Q8 to Q12 decide each one.

**Live re-count on 2026-12-17.** After the flattened layout, packets 074, 076, 078 and 081, and phases 2 and 3 of this packet, `git ls-files '*.md'` prints 1372 tracked markdown files, 688 outside `specs/`. The catalog trees hold 290 files (skill 19 = root + 18 leaves; app 271 = root + 270 leaves) and the playbook trees hold 302 files (skill 31 = root + 30 leaves; app 271 = root + 270 leaves, 300 leaf scenarios). The target table above keeps the 2026-12-14 baseline record; packet 078 removed the app `analytics-opt-out` catalog leaf and scenario (each app tree 272 to 271 files), and later packets added 2 skill catalog leaves and 2 skill playbook leaves. `inventory.md` section 13 records the live counts, the Q9 playbook adaptation and the `MUE-221` gap fix; no work-class row changed class.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Every one of the 58 items carries one verdict and, where it moves, a target path and a template, and the count per verdict is 8 Reference, 0 Asset, 2 Keep and 48 Delete, summing to 58 |
| REQ-002 | Each of the eight references carries the five-field frontmatter block plus a four-part `version`, drawn from `assets/skill/skill-reference-template.md` section 2, and its name is kebab-case |
| REQ-003 | Each reference follows the body skeleton: H1, a one or two sentence hook, `## 1. OVERVIEW` with Purpose and When to Use, then integer sections, with Related Resources last when present. No intro restates the Purpose, and no bare URL appears |
| REQ-004 | `references/app/README.md` lists all eight files and answers what each one settles, in the shape of `references/README.md` section 2 |
| REQ-005 | One `APP` intent loads `references/app/README.md` through `ROUTER.md`, the `RESOURCE_MAP` path resolves, and `SKILL.md` section 2 names it in one sentence. No `APP` reference loads for a recap, actions or filing request |
| REQ-006 | Every inbound link and code comment that names a moved or deleted file is updated or reduced to a sentence, and `check-markdown-links.cjs` resolves the new paths |
| REQ-007 | The 2 kept paths (`docs/models/cleanup-models.json` and `docs/dictation-recovery-dev-testing.md`) are unchanged in place, and `publishedCatalogMatchesBundledV14` still resolves the cleanup catalog |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-008 | No file under `app/fork/` is edited and no `remove` entry is added; the repin tooling is retired by `076-retire-upstream-repin` |
| REQ-009 | `package_skill.py --check` on a copy named `sk-cli-skilled-transcriber` reports no new finding past the recorded baseline, and each new doc clears `validate_document.py` |
| REQ-010 | The catalog anchor, playbook scenario and convention checkers print the same counts as the baseline, and the changelog shape checker passes on the new file |
| REQ-011 | `SKILL.md` reaches the version packet 073 sets, and the one release entry this packet creates follows 073's file naming, with `changelog/README.md` listing it |

### P0b - Blockers for the widened scope (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-012 | `inventory.md` gives every tracked markdown file outside `specs/` one row or one folder group, and the work classes plus the excluded groups sum to 704 |
| REQ-013 | The 8 vendored or third-party files and the 1 remaining docs keep (`docs/dictation-recovery-dev-testing.md`) are listed as excluded with their reason, and none is edited |
| REQ-014 | Every document with a dedicated template is written to that template: `ARCHITECTURE.md` to the eight-section architecture template, a front page to the front-page scaffold, a source folder to the code-folder scaffold, a contributing guide to the contributing scaffold, and each tree to its catalog or playbook template |
| REQ-015 | Every document with no dedicated template is written as a `sk-create-skill` reference, or as an asset when it is a table or index, except where a runtime loads the path or a script resolves it, and each exception names its reason |
| REQ-016 | The nine changelog and version files follow packet 073: no `v1.1.5.0.md` and no `1.1.5.0` string is written by this packet, and the one release entry it does create uses 073's scheme |
| REQ-017 | Each rewritten file clears `validate_document.py` with no `render_*` warning, and the mode's own validator where one exists: the catalog anchor checker, the playbook scenario checker, the convention check or `check_changelog_shape.py` |
| REQ-018 | No document is rewritten on an unanswered question: Q8 to Q12 bind before their class is touched |

### P1b - Required for the widened scope (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-019 | The three candidate keep-in-place classes (`AGENTS.md` twice, the pull request template, the five app-bundled skills, the design mapping) each name the path or loader that holds them there |
| REQ-020 | The work class counts in `inventory.md` section 11 agree with the targets in `spec.md` section 3 and with the phases in `plan.md` section 7 |
| REQ-021 | A conformance pass changes no fact: each rewritten document's statements are re-read against the tree, and no rewrite introduces a second source of truth beside the one it points at |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The mapping table has 58 rows, and the verdict column reads 8 Reference, 0 Asset, 2 Keep, 48 Delete.
- **SC-002**: `references/app/` holds nine files: eight references and the index. Each reference opens with the full frontmatter block, and `python3 .skilled/skills/sk-doc/shared/scripts/validate_document.py` reports no `render_*` warning on any of them.
- **SC-003**: `ROUTER.md` section 3 returns `references/app/README.md` for a phrase such as "where are my API keys stored" and returns no app reference for "daily recap".
- **SC-004**: `node .skilled/skills/system-spec-kit/runtime/cli/check-markdown-links.cjs` resolves every link in the edited files, and `app/README.md` line 48, `database-schema.md` line 139 and the chat note's own two `database-schema.md` links all reach a file that exists.
- **SC-005**: The three conversion checkers print `violations=0`, or the same finding count as the baseline, and `check_changelog_shape.py` prints `fail=0`.
- **SC-006**: `package_skill.py --check` on the `sk-cli-skilled-transcriber` copy prints `Result: PASS` with no finding that the baseline does not already carry.
- **SC-007**: `inventory.md` holds 704 files across its rows and groups, and its excluded groups read 8 vendored trees and 1 docs keep.
- **SC-008**: `ARCHITECTURE.md` still holds the eight fixed sections in order after its link edit, and a fresh front page and contributing guide carry the numbered section shape of their scaffolds.
- **SC-009**: Every rewritten or created markdown file adds no `render_*` warning, and the catalog, playbook and convention checkers print the same counts as the baseline.
- **SC-010**: No file this packet writes carries `v1.1.5.0` or `1.1.5.0`, and the harness reads the release entry from 073's scheme instead.
- **SC-011**: The four no-template documents and the six keep classes each name a target, and no target rests on an unanswered question.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A deleted path is still named by a fork script or test | A broken script or a failing suite | The 2 keeps are the paths a test, scripts or the app README resolve. `publishedCatalogMatchesBundledV14` is the one test to rerun |
| Risk | Deleting the upstream site, appcast or release notes removes a legal notice | Attribution could be lost | None of the 48 deleted files is a licence, notice or attribution file; `LICENSE`, `NOTICE` and `DCO` stay and 076 inventories them |
| Risk | A repin constraint is preserved by mistake | Work is spent keeping merge compatibility for a flow the operator retired | The decision of 2026-12-14 removes it, this packet edits no fork tooling, and 076 retires the tooling |
| Risk | A moved reference repeats the doc it came from | The copy doubles the maintenance surface and drifts | Each rewrite keeps the current facts and cuts the upstream history, per `plan.md` section 5 |
| Risk | The eight references grow into a second app manual | Context cost on every load, and a second source of truth beside `app/ARCHITECTURE.md` and the app's catalog | Each reference names its app-side source in Key Sources and points there rather than copying it |
| Risk | `package_skill.py` cannot pass on the folder as named | The gate looks red for a reason unrelated to this change | The baseline is recorded in `plan.md` section 4.7, and the gate runs on a copy named `sk-cli-skilled-transcriber` |
| Risk | A reference copies a value that has since changed | A session states a stale fact with confidence | Each note's facts are re-read against the source before the rewrite, and the audit's line numbers are re-checked first |
| Risk | The widened scope turns into a 695-file rewrite that changes no behaviour | Weeks of edits, a large diff and a second drift surface | Work is grouped by target, the 636 catalog and playbook files are a spot check plus their checkers, and only the 5 rewrites and 317 conforms are edited |
| Risk | A conformance edit to a catalog or playbook leaf breaks the app's own checker | A red lane for a formatting change | `check_catalog_anchors.py`, `check_playbook_scenarios.py` and `convention_check.py` run after each tree, and the baseline counts are recorded first |
| Risk | Two templates disagree about one document | A file that satisfies neither | Q8 to Q12 decide the owner, and the decision is recorded in `inventory.md` before the edit |
| Risk | This packet writes a version string that packet 073 then renumbers | A second renumber of a file written days apart | REQ-016 and SC-010 forbid a version string here, and the changelog phase waits for 073 |
| Dependency | `sk-create-skill` 1.16.4.0 and its templates | The format rules this packet cites | Read in full before the first write; the section numbers are cited in `plan.md` section 4 |
| Dependency | The sibling mode templates under `sk-doc` | The widened targets | `mode-registry.json` and each mode's assets, read before the phase that uses them |
| Dependency | Packet 073 | The changelog scheme and the version line | Phase 4 starts only after 073's decision is recorded |
| Dependency | The operator decision of 2026-12-14 | Upstream is an ideas reference only | No `remove` entry, no `UPSTREAM.json` edit and no merge test in this packet |
| Dependency | `076-retire-upstream-repin` | Retirement of the repin tooling | This packet leaves `app/fork/` untouched |
| Dependency | `074-flatten-app-layout` and `078-fork-rebrand-and-sponsor-removal` | Folders and paths move to `app/` and flattened packages | Wait for both to land, then write every planned path under `app/` |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

All twelve questions are answered. Q3 is retired by the operator decision of 2026-12-14, Q7 is superseded by packet 073, and Q1, Q2 and Q4 to Q12 are answered by the defaults taken under the overnight directive, 2026-12-16, recorded below.

| ID | Question | Why it matters | Proposed default |
|----|----------|----------------|------------------|
| Q1 | Does `typography.md` belong in this skill at all? | A meeting task never needs the type scale. A task that changes the fork's UI does, and this repository runs those tasks. Its scale also duplicates `app/AGENTS.md` | Keep it as a reference (the operator's 8 stand), with Key Sources pointing at `app/AGENTS.md` and `app/design-system/README.md` and no duplicated scale. If the operator prefers, it stays in place as the app's own file and drops out of the 8 |
| Q2 | Does `app/AGENTS.md:112` keep its link into the skill? | The app's agent rules would point into the skill, which is the wrong direction, but the sentence is still right | Keep the sentence, drop the link, and say where the contract lives. The operator owns that file, so this needs a yes |
| Q3 | Do the eight moved paths go into `UPSTREAM.json` `remove`? | Superseded on 2026-12-14: the operator no longer expects any repin, so there is no merge to configure | Closed. No `remove` entry and no `UPSTREAM.json` edit; `076-retire-upstream-repin` retires the file and tooling instead |
| Q4 | Does this packet fix the two contradicting statements in the skill? | `references/system-map.md` section 3 says `config.json` holds API keys, and the privacy line omits the cleanup catalog fetch. A correct reference beside a wrong sentence helps nobody | Fix the `system-map.md` sentences here, and record the `AGENTS.md` section 1 wording as an operator open item, because that boundary is the operator's own text |
| Q5 | Is `meeting-chat-architecture.md` moved or kept in place, with the skill describing the behaviour in its own words? | Keeping it in place leaves a routed topic outside `references/`, which `ROUTER.md` section 1 rules out; upstream fixes no longer gate it | Move it. A routed topic has to live under `references/` or `assets/` |
| Q6 | Does the index carry one `references/app/README.md` or one row per file in `references/README.md`? | Two indexes double the upkeep | One `references/app/README.md`, because eight rows would dominate a table of eight operating documents, plus the single `app/` row in `references/README.md` |
| Q7 | Is 1.1.5.0 the patch bump the operator means? | The four-part rule raises the third segment and resets the fourth, and each of the five releases so far did exactly that | Superseded by packet 073. That packet renumbers the line to a pre-release 0.1.x scheme, so this packet writes no 1.1.5.0 file or string and follows 073 |
| Q8 | Where does `USER-GUIDE.md` live? | No sk-doc template fits an operator guide, so the widened rule makes it a skill document. Its current path is named by `AGENTS.md` section 2 and by the repository README | Move it to `references/user-guide.md` as a reference, add one row in `references/README.md` section 2, and retarget the two links. The alternative is a general README at the root, which keeps the path and breaks the widened rule |
| Q9 | Do the 573 playbook files move from the bullet contract to the template's 9-column row? | The template fixes a 9-column scenario contract, while both playbook trees use six labelled bullets in the leaf and a root index. The app's own scenario checker reads the bullet form | Keep the split layout and the bullets, record it as an accepted adaptation of the template's root section 7, and let `check_playbook_scenarios.py` stay the validator. Rewriting 573 files to one table adds no evidence and risks the app's lane |
| Q10 | Which of `REVIEW.md`, `database-schema.md` and `code-conventions.md` stay in `app/`? | No template fits a review guide, a schema reference or a code convention contract. `database-schema.md` is linked from the app tree and `code-conventions.md` describes the app's own source | `database-schema.md` stays and conforms in place to the reference body, because its links hold it there. `REVIEW.md` becomes `references/app/review-standards.md`. `code-conventions.md` becomes a repo rule card from `sk-create-repo-rule`, or a reference if the operator prefers one home for app rules |
| Q11 | Does the design-system folder belong to `sk-doc` at all? | `README.md` is a folder guide and `mapping.md` is a measured Style Reference that `sk-design` owns. The app's tests read the role map | Keep both in place. `README.md` conforms to the general README shape and keeps its content. `mapping.md` stays as the Style Reference, outside the sk-doc targets, because a rewrite would break `TranscriberModeStyleTests` |
| Q12 | Do the five app-bundled `SKILL.md` files follow this skill's format, or stay as the app ships them? | They are skills the app ships to its own users, 6 to 17 lines each, loaded by Skilled Transcriber rather than by this skill | Keep in place, unchanged. Their format is the app's, their content is shipped with the app, and this skill does not route them |

### Defaults taken under the overnight directive, 2026-12-16

- **Q1:** default taken under the overnight directive, 2026-12-16. `typography.md` stays a reference at `references/app/typography.md`, with Key Sources naming `app/AGENTS.md` and `app/design-system/styles/mapping.md` (the live path; the question wrote `app/design-system/mapping.md`) and no duplicated type scale.
- **Q2:** default taken under the overnight directive, 2026-12-16. `app/AGENTS.md` keeps the sentence, drops the link and names the skill reference `references/app/meeting-chat-architecture.md` as the home of the contract.
- **Q4:** default taken under the overnight directive, 2026-12-16. `references/system-map.md` fixes the `config.json` credentials sentence and names the cleanup model catalog fetch; the `AGENTS.md` section 1 boundary wording stays the operator's text and is recorded as an operator open item in the worker report.
- **Q5:** default taken under the overnight directive, 2026-12-16. `meeting-chat-architecture.md` moves to `references/app/meeting-chat-architecture.md`; its two database links are corrected and the Time Turner anchor becomes a sentence.
- **Q6:** default taken under the overnight directive, 2026-12-16. One `references/app/README.md` index, plus one `app/` row and one usage sentence in `references/README.md`.
- **Q8:** default taken under the overnight directive, 2026-12-16. `USER-GUIDE.md` moves to `references/user-guide.md` as a reference and gains its row in `references/README.md`; all live links are retargeted (four in `README.md`, plus `SKILL.md`, `app/README.md` and two `AGENTS.md` mentions, because the tree moved on from the two links the question named).
- **Q9:** default taken under the overnight directive, 2026-12-16. Keep the split playbook layout and the bullet contract as the accepted adaptation of the template's root section 7; `check_playbook_scenarios.py` stays the validator (lane B, phase 3B).
- **Q10:** default taken under the overnight directive, 2026-12-16. `database-schema.md` stays in `app/` and conforms in place to the reference body. `REVIEW.md` becomes a reference at `references/review-standards.md`; it is placed under `references/` rather than `references/app/` so `references/app/` keeps the nine files (eight references and the index) its completion criterion and done-check require. `code-conventions.md` becomes the reference `references/code-conventions.md`: the `sk-create-repo-rule` decision tests refuse an action-specific conversion contract as a reply rule, and the task allows a reference instead.
- **Q11:** default taken under the overnight directive, 2026-12-16. Keep both `app/design-system/README.md` and `app/design-system/styles/mapping.md` in place; `mapping.md` stays the Style Reference owned by `sk-design`.
- **Q12:** default taken under the overnight directive, 2026-12-16. Keep the five app-bundled `SKILL.md` files in place and unchanged.
- **Q3 and Q7:** Q3 is retired by the operator decision of 2026-12-14; Q7 is superseded by packet 073.
<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:context -->
## 8. CONTEXT

### Sources Read

| Source | What it establishes |
|--------|---------------------|
| `../059-ui-ux-improvement-loop/scratch/app-docs-audit.md` | The 58 items, their authors, the machine dependencies and the verdicts this packet re-checks |
| `.skilled/skills/sk-doc/sk-create-skill/SKILL.md` | The frontmatter contract, the resource triage in step 6 to 9, and the validation gate |
| `.skilled/skills/sk-doc/sk-create-skill/references/skill/creation-workflow.md` | The prose checklist, the frontmatter completion rule and the doc gates |
| `.skilled/skills/sk-doc/sk-create-skill/references/shared/validation-and-packaging.md` | The gate, `RS-001` to `RS-005`, and the render and rewrite guards |
| `.skilled/skills/sk-doc/sk-create-skill/assets/skill/skill-reference-template.md` | The reference skeleton and the kebab-case naming rule |
| `.skilled/skills/sk-doc/sk-create-skill/assets/skill/skill-asset-template.md` | The asset criteria this packet tests the candidates against and finds none meet |
| `.skilled/skills/sk-doc/sk-create-skill/assets/skill/skill-procedure-template.md` | The procedure card shape, which this packet does not use: none of the eight is a triggerable process |
| `SKILL.md`, `ROUTER.md`, `references/README.md`, `assets/README.md` | How this skill routes and indexes today |
| `inventory.md` | The 704-file record this packet's widened scope rests on |
| `.skilled/skills/sk-doc/mode-registry.json` | The list of modes, and the fact that a document kind reaches a mode by template, not by name |
| `sk-create-readme/SKILL.md`, `assets/readme-template.md`, `readme-code-template.md`, `skill-readme-template.md`, `architecture-template.md`, `contributing-template.md`, `security-policy-template.md` | The README selection rule and the architecture answer: `ARCHITECTURE.md` does have a dedicated template, with eight fixed sections |
| `sk-create-changelog/assets/changelog-template.md` | The compact and expanded formats the 9 changelog files are measured against |
| `sk-create-feature-catalog/assets/*.md` | The root scaffold and the per-feature frontmatter contract |
| `sk-create-manual-testing-playbook/assets/*.md` | The 9-column scenario contract and the root scaffold |
| `sk-create-repo-rule/assets/repo-rule-template.md`, `references/agents-md-integration.md` | The rule card shape and how it attaches to `AGENTS.md` |
| `sk-create-skill/assets/skill/skill-asset-template.md` | Why the screenshot indexes are assets and the four no-template documents are not |

### Measured Baseline (2026-12-14)

| Check | Baseline |
|-------|----------|
| Tracked markdown files | 1267, of which 704 outside `specs/` and 695 in rewrite scope |
| Frontmatter coverage by group | catalog and playbook trees 100 percent, `references/` 9 of 9, `transcriber-app/` root 1 of 6, 3 of 16 native READMEs without frontmatter |
| `transcriber-app/docs` items | 58 files, 1.3 MB, `find` count confirmed |
| `package_skill.py --check` on a copy named `sk-cli-skilled-transcriber` | `Result: PASS`, 92 findings: 81 non-kebab paths under `transcriber-app/scripts`, 9 docs without `version`, 2 render citations in `references/history-and-open-items.md` |
| `package_skill.py --check` on this folder | `Result: FAIL`, one line: the frontmatter name `sk-cli-skilled-transcriber` does not match the folder name `Skilled Transcriber Meeting Transcriptions` |
| `SKILL.md` size | 1584 words, 163 lines, `SMART ROUTING` 6 non-blank lines and 114 words |
| Repin tooling | Retired by the operator decision of 2026-12-14; `076-retire-upstream-repin` owns the removal, and no merge test is a gate here |
| `transcriber-app/feature-catalog/` and `transcriber-app/manual-testing-playbook/` references to the eight notes | none |
<!-- /ANCHOR:context -->
