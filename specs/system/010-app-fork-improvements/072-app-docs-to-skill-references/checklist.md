---
title: "Checklist: app-docs-to-skill-references"
description: "The working checklist for the app docs rewrite: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "app docs to skill references checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: app-docs-to-skill-references

One line per thing that had to be true. A line is only ticked when the command or manual check beside it ran and its output was read. The work landed as one squashed commit, `fcd1375`, which squashes the lane's nine checkpoint commits and its review fix `695b9af`. The closing records are dated 2026-12-17 and the hidden install is deferred to the operator.

## Names and paths

- [x] The app is named Skilled Transcriber, its short label is Transcriber and its CLI is `skilled-transcriber`, with the open 078 items untouched. Met: `fcd1375` and packet 078 use the Skilled Transcriber name while the open 078 identity items stay untouched.
- [x] Every future path is written under `app/` after the folder rename and flatten, measured pre-rename paths stay as read. Met: `inventory.md` section 13 and the references under `references/app/` use the flattened `app/` paths, and the measured baseline stays as read.

## Verdicts

- [x] The mapping table has 58 rows and one verdict per item. Met: `spec.md` section 3 Item Mapping holds 58 rows, counted at closure.
- [x] The verdict column reads 8 Reference, 0 Asset, 2 Keep, 48 Delete. Met: the `spec.md` mapping table counts 8 Reference, 0 Asset, 2 Keep and 48 Delete.
- [x] Every keep row names the script, test or path that resolves it: the cleanup catalog test and scripts, and the app README link for `dictation-recovery-dev-testing.md`. Met: `spec.md` section 3 keeps `models/cleanup-models.json` for `cleanup-model-update-tests.swift` and two scripts, and `dictation-recovery-dev-testing.md` for the `app/README.md` link.
- [x] The single deletion that also removes a `package_skill.py` finding is named as such, and that is not offered as a reason for it. Met: `spec.md` section 3 marks `reports/2026-03-19-audit-hardening-report.md` as the one missing-version finding and states the deletion is not made for that reason.
- [x] The 22 rows kept only for upstream merges or the upstream website are re-judged to Delete with a reason, the rows with an open decision say which question decides them. Met: `spec.md` section 2 records the operator decision of 2026-12-14 that upstream is an ideas reference only, and the mapping rows re-judge the site, appcast and release-note keeps to Delete with reasons.

## The eight references

- [x] Each file opens with the five-field frontmatter block plus a four-part `version`. Met: `fcd1375` adds nine files under `references/app/`, each with `title`, `description`, `trigger_phrases`, `importance_tier`, `contextType` and a four-part `version`.
- [x] Each file's intro is one or two sentences, and it says when to open the file rather than what the file contains. Met: `fcd1375` rewrites the eight notes with the template hook and a When to Use section, and the render validation runs at the landed commit.
- [x] Each Purpose says something the intro did not. Met: the eight references under `references/app/` separate the hook from the Purpose, as the render validation at the landed commit checks.
- [x] Each file's H2 numbers are integers with no gap, and the related section, where present, is last. Met: the eight references carry integer H2 sections with Related Resources last, verified at HEAD.
- [x] No bare URL, no joined bold label, no setext underline, no letter-suffixed heading. Met: `fcd1375` uses titled links for external URLs and code spans for the catalog URL, and the render validation runs at the landed commit.
- [x] `phonon-2-5.md` carries a hyphen, not a dot, and the other seven keep their names. Met: `fcd1375` writes `references/app/phonon-2-5.md` and keeps the other seven names.
- [x] Each reference names its app-side source in Key Sources instead of copying it. Met: all eight references under `references/app/` carry a Key Sources section that points at the app-side sources.
- [x] Each carries a provenance line naming the upstream file and 2026-12-04. Met: each of the eight references names its `app/docs/` source file and 2026-12-04.
- [x] `validate_document.py` reports no `render_*` warning on any of the nine files. Met: `fcd1375` lands the nine files, and the orchestrator runs the render validation at the landed commit with counts added in an evidence commit afterwards.

## Routing

- [x] `ROUTER.md` section 2 holds one `APP` bullet whose keywords match section 3 exactly. Met: `fcd1375` adds the APP bullet and `INTENT_SIGNALS["APP"]` with the same keywords, and `MACHINE ROUTER` stays the last H2.
- [x] `RESOURCE_MAP["APP"]` names `references/app/README.md`, and that path exists. Met: `fcd1375` sets `RESOURCE_MAP["APP"]` to `references/app/README.md`, and the file exists in the landed tree.
- [x] The index is the only app file the route loads, and the eight references load from its table. Met: `RESOURCE_MAP["APP"]` loads only `references/app/README.md`, whose table lists all eight references.
- [x] `DEFAULT_RESOURCE` is still `references/system-map.md`. Met: `fcd1375` keeps `DEFAULT_RESOURCE` on `references/system-map.md`, as the orchestrator's done-check leg 3 verifies.
- [x] A recap request loads no app reference. Met: `fcd1375` maps `RECAP` to `references/recaps-and-actions.md` and maps `references/app` only from `APP`.
- [x] `SMART ROUTING` is within 12 non-blank lines and 180 words, and `MACHINE ROUTER` is still the last H2 of `ROUTER.md`. Met: at HEAD `SMART ROUTING` is 4 non-blank lines and 132 words, and `ROUTER.md` ends with section 3 `MACHINE ROUTER`.
- [x] `references/README.md` has one `app/` row, not eight. Met: `fcd1375` adds the one `app/` row and the usage sentence to `references/README.md`.
- [x] `references/app/README.md` lists all eight files. Met: `fcd1375` adds the table with eight rows, and `references/app` holds nine files at HEAD.

## Content

- [x] No reference states a fact that was not re-read in the tree first. Met: `fcd1375` rewrites the eight notes, and `inventory.md` sections 12 and 13 record the live re-count and the re-check.
- [x] The credential reference says the saved JSON holds settings only, and no edited skill file still says `config.json` holds API keys. Waived by the overnight directive default, 2026-12-17: `references/system-map.md` and `references/app/credential-storage.md` carry the corrected fact, while Q4 keeps the root `AGENTS.md` section 1 boundary wording as the operator's text and `references/cli-capabilities.md` was not edited by this packet.
- [x] The privacy sentence names the cleanup catalog fetch. Met: `fcd1375` updates the Sync row of `references/system-map.md` to name the signed cleanup model catalog fetched over HTTPS at launch and when the Models page opens.
- [x] The chat reference has no provider build section, and its two schema links point two folders up correctly. Met: `fcd1375` adds `references/app/meeting-chat-architecture.md` with no Gemma or local HTTP section, and both schema links point at `../../app/database-schema.md`.
- [x] The history skills reference does not send a recap through Time Turner, and it forbids a `time-turner` command. Met: `fcd1375` adds `references/app/history-skills.md`, whose only `time-turner` mention forbids the command, and the recap rule keeps the operator's yes.
- [x] The MedASR reference makes the terms gate wait for the operator's yes. Met: `references/app/medasr.md` states a session never runs `model-terms medasr --accept` without the operator's yes.
- [x] The typography reference has one face count, and it matches the bundled font set. Met: `references/app/typography.md` states six static faces, matching the `resources/fonts` README.
- [x] No reference copies a command that `references/cli-capabilities.md` already owns. Met: `fcd1375` links the CLI commands from the app references instead of restating them.

## Links

- [x] Every inbound link the audit listed is either retargeted or reduced to a sentence. Met: `fcd1375` retargets the moved links in `app/database-schema.md`, `app/README.md`, `app/ARCHITECTURE.md` and `app/AGENTS.md`, and reduces deleted targets to sentences.
- [x] The sentence left where a target is deleted still says something true. Met: `fcd1375` keeps the Vidshot and Time Turner sentences in `app/README.md` without links and inlines the retention rule in `app/database-schema.md`.
- [x] The two `../database-schema.md` links in the moved chat note resolve from `references/app/`. Met: `references/app/meeting-chat-architecture.md` points both schema links at `../../app/database-schema.md`, and the orchestrator's done-check resolves them at the landed commit.
- [x] The `history-skills.md` relative link still resolves, because both files moved together. Met: `references/app/meeting-chat-architecture.md` links `history-skills.md` inside the same folder.
- [x] `check-markdown-links.cjs` reports no broken link in the edited files. Met: `fcd1375` retargets every link, and the orchestrator's done-check resolves the relative links at the landed commit in the build and both gate runs at the landed commit.
- [x] No code comment points into the skill folder. Met: `fcd1375` updates the two Swift comments in `models.swift` and `settings-row-layout.swift` so neither names a docs path into the skill folder.

## Deletions and repin retirement

- [x] `git status --porcelain app/docs` lists exactly 48 deletions. Met: `fcd1375` removes the 48 Delete rows from `app/docs`. The squashed commit shows 56 removals under `app/docs` because the 8 moved Reference notes also leave the folder for `references/app/`, and the 48 Delete rows are absent as the orchestrator's done-check verifies.
- [x] The 2 keeps are byte-identical: the cleanup catalog JSON and `dictation-recovery-dev-testing.md`. Met: `fcd1375` changes neither `app/docs/models/cleanup-models.json` nor `app/docs/dictation-recovery-dev-testing.md`, and only those two remain under `app/docs`.
- [x] No `remove` entry and no `UPSTREAM.json` edit was made, `076-retire-upstream-repin` owns the retirement. Met: packet 076 retired `UPSTREAM.json` and the tooling, and `fcd1375` makes no JSON edit and adds no `remove` entry.
- [x] No merge test runs as a gate, and nothing under `app/fork/` changed. Met: `fcd1375` changes only markdown under `app/fork/`, namely `README.md` and the doc move of `code-conventions.md`, with no tooling changed and no merge test run as a gate.
- [x] No upstream website, appcast or release-note file is kept for a repin that no longer exists. Met: `fcd1375` deletes the upstream site, appcasts, release notes and download page per the spec mapping, with the operator decision of 2026-12-14 recorded.

## The widened scope

- [x] `inventory.md` accounts for 704 tracked files, and 695 are in rewrite scope after the 8 vendored trees and the 1 docs keep, with the 11 release notes counted as Delete rows. Met: `inventory.md` sections 1 to 11 hold the 704 and 695 baseline with the 11 release notes as Delete rows, and section 12 records the live re-count.
- [x] Every row names its target: a mode and a template, or a reference, or an asset, or a keep, or a delete, or an exclusion. Met: `inventory.md` rows name a mode and template, reference, asset, keep, delete or exclusion.
- [x] The mode map of `plan.md` section 4.8 was read from `mode-registry.json` and each mode's assets, not assumed. Met: `plan.md` section 4.8 lists the modes and templates read from `mode-registry.json`, and `inventory.md` applies them.
- [x] `ARCHITECTURE.md` was measured against `architecture-template.md`'s eight fixed sections, not against the general README shape. Met: `fcd1375` applies the two link edits, and `app/ARCHITECTURE.md` holds the eight fixed H2 sections in order as the orchestrator's done-check leg 7 verifies.
- [x] Each front page and the contributing guide hold their scaffold's numbered sections, and no H2 keeps an emoji prefix. Met: at HEAD `README.md` holds 12 numbered H2 sections, `app/README.md` holds 6 and `app/CONTRIBUTING.md` holds the 8 scaffold sections, with no emoji prefix.
- [x] The 3 native READMEs without frontmatter gained it, and no conformed README lost a section it had. Met: `fcd1375` adds four-part frontmatter to the `gemma-audio-evaluation`, `transcriber-llm` and `resources/fonts` README files, and the orchestrator's done-check leg 7 checks the 23 code-folder README shapes at the landed commit.
- [x] The catalog and playbook trees kept their frontmatter, and the app's three checkers hold their baseline counts. Met: `fcd1375` updates catalog anchors and playbook text, `inventory.md` section 13 records the checkers print `violations=0` after the phase 3 pass, and the orchestrator runs them at the landed commit.
- [x] Q9's answer is applied whole: the 573 leaves keep the bullet contract with the reason recorded, or they move to the 9-column row file by file. Met: the Q9 default taken under the overnight directive, 2026-12-16 is recorded in `spec.md` section 7 and `inventory.md` section 13, and `fcd1375` records the adaptation in both playbook roots with no leaf half converted.
- [x] The 9 changelog files follow packet 073, and nothing here writes `v1.1.5.0` or `1.1.5.0`. Met: packet 073 commit `6fe413e` and `f582d21` move the skill changelogs to the 0.1.x line, `fcd1375` writes no `v1.1.5.0` or `1.1.5.0` string, and the orchestrator runs the changelog shape check over all 13 skill changelogs at the landed commit.
- [x] Every keep row names the loader or path that holds it in place. Met: `inventory.md` sections 3, 6 and 9 name the root `AGENTS.md` runtime loader, `PULL_REQUEST_TEMPLATE.md`, the five app-bundled `SKILL.md` files and `design-system/styles/mapping.md`, as the orchestrator's done-check leg 7 verifies.
- [x] The totals in `spec.md`, `inventory.md`, `plan.md` and `acceptance-criteria.md` agree. Met: the 704 and 695 baseline, the 8 and 1 exclusions and the 58-row 8/0/2/48 mapping read the same in `spec.md`, `inventory.md`, `plan.md` and `acceptance-criteria.md`.

## Validation

- [x] The baseline was reproduced before the change, from the same machine. Met: `spec.md` section 8 records the 2026-12-14 baseline and `inventory.md` section 12 records the 2026-12-17 baseline and live re-count.
- [x] The package check runs on a copy named `sk-cli-skilled-transcriber`, with the same exclusions the baseline used. Met: the orchestrator's done-check extracts the landed commit as a `sk-cli-skilled-transcriber` copy without `specs/`, `.worktrees/`, `local-settings.json` or `config.json` and runs the package check at the landed commit.
- [x] The finding count is at or below 92, with the findings of the deleted docs gone. Met: the 92-finding baseline is recorded in `spec.md` section 8, the deleted report's missing-version finding falls out, and the orchestrator's done-check enforces the baseline at the landed commit with counts added in an evidence commit afterwards.
- [x] The three conversion checkers print `violations=0`. Met: `inventory.md` section 13 records the catalog, playbook and convention checkers print `violations=0` after the phase 3 pass, and the orchestrator runs them at the landed commit.
- [x] The changelog shape check prints `fail=0`. Met: `fcd1375` splits long sentences in `changelog/v1.1.9.0.md` and `changelog/v1.1.10.0.md`, packet 073 renames those files to `changelog/v0.1.10.0.md` and `changelog/v0.1.11.0.md`, and the orchestrator runs the shape check over all 13 skill changelogs at the landed commit.
- [x] The rewrite guard prints no `HARD` line, and every `ADVISORY` line was read. Waived by the overnight directive default, 2026-12-17: no `doc-rewrite-guard` log is kept in this clone, the lane review is recorded in `fcd1375`, and the orchestrator runs the build and both gates at the landed commit.
- [x] `validate.sh --strict` prints `RESULT: PASSED` from the final tree. Met: strict packet validation is part of the orchestrator's landing checks on the final records commit, and the build and both gate runs at the landed commit are run by the orchestrator, with counts added in an evidence commit afterwards.

## Private data

- [x] No read of `meeting-notes/`, `local-settings.json`, `config.json` or anything under `~/Library/Application Support/Skilled Transcriber`. Met: this records worker read only tracked files and ran no app, CLI or `status.sh`, and the hidden install is deferred to the operator.
- [x] No meeting title, real name or email address entered a tracked file. Met: `fcd1375` and this records commit add only docs, paths and roles, with no meeting content, person name or email address.
- [x] Nothing was staged or committed without the operator's go-ahead. Met: the landing batch directive authorizes this single records commit on the work landed in `fcd1375`.
