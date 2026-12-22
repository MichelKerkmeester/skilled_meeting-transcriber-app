---
title: "Feature Specification: Phase 010: specs and docs scrub"
description: "Rename the three spec folders and 26 tracked spec paths whose paths carry the inherited name, rewrite every mention across specs, changelogs, notices, licence files, READMEs, catalogs, playbooks, assets, root scripts, .gitignore files, app/maintenance and tests, reduce the inherited attribution in NOTICE, THIRD-PARTY-NOTICES and both LICENSE files to the MIT copyright line Copyright (c) 2026 Pranav Hari plus the full permission text with no project name and no Oldname-HQ link, keep every other third-party notice intact, scrub the local working folder names cited in spec docs and close with a done-check running both whole-tree zero-hit commands with only the named A10 exception in the one model source table."
trigger_phrases:
  - "specs and docs scrub"
  - "spec folder rename"
  - "licence notice reduction"
  - "whole tree zero hit"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 010: specs and docs scrub

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator amendments A9 and A10 finish rule and credit rule |
| **Status** | Done: closed on 2026-12-22 in the identity lane at head `6261b280`. The rename of the local folders stays with the orchestrator. |
| **Created** | 2026-12-20 |
| **Branch** | `identity-010` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/116-identity-cleanup` |
| **Phase** | 010 of 012, builds after 009-own-download-mirror |
| **Predecessor** | 009-own-download-mirror |
| **Successor** | 011-history-rewrite-plan |
| **Handoff Criteria** | The three spec folders and 26 tracked spec paths whose paths carry the inherited name are renamed and validate strictly. Every mention across `specs/`, changelogs, notices, licence files, READMEs, catalogs, playbooks, assets, root scripts, `.gitignore` files, `app/maintenance` and tests is rewritten, with the inherited attribution reduced to the MIT copyright line `Copyright (c) 2026 Pranav Hari` plus the full permission text, no project name and no `Oldname-HQ` link, and every other third-party notice kept intact. Local working folder names cited in spec docs are scrubbed under the orchestrator rename. Both `git grep -i oldname` and `git ls-files | grep -i oldname` return no output over the whole tree except the named A10 exception: the 7 blocked model groups' upstream Hugging Face repository IDs (MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini) in the one model source table, `specs/` included. Checkers, licences, `check_set.py`, build, previews, two full gates with `Suite "Identity migration" passed`, and strict validation of the parent and all twelve children pass. Strict validation prints `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

Children 001 to 009 remove the inherited name from code, paths, identity values, downloads and active docs, but the whole-tree count at head `d0eb685a` is still 1130 tracked paths and 50578 case-insensitive content occurrences on 34070 lines in 2911 files. Inside `specs/` alone there are 26 tracked paths carrying the name in three folders and 22489 occurrences on 12749 lines in 1167 files. The three spec folders are `specs/system/001-oldname-meetings-skill` with 8 files, `specs/system/010-app-fork-improvements/058-oldname-cli-ui-inspection` with 7 files and `specs/system/010-app-fork-improvements/077-sk-code-oldname-local-mode` with 11 files including its `scripts/done-check.sh`. Outside specs, 28089 occurrences remain across 1744 files in changelogs, references, feature catalogs, playbooks, notices, licence text and tests. `NOTICE` carries `Oldname by Pranav Hari` and a `https://github.com/Oldname-HQ/oldname` link, `THIRD-PARTY-NOTICES` carries the project name 61 times including paths and model conversion credits, `app/NOTICE` and retained licence texts name the old project or its `Oldname-HQ` conversions, and the plan docs and tests still cite local working folders such as `~/oldname-recovery`, `~/Developer/oldname`, `~/Library/Caches/oldname-fork`, `~/Library/Application Support/oldname-fork/backups`, `~/Library/Application Support/Oldname`, `~/.cache/oldname/models` and `oldname.db`. Amendment A9 sets the finish rule: `git grep -i oldname` and `git ls-files | grep -i oldname` both return nothing at the final head, `specs/`, changelogs, notices, licence files, tests and fixtures included, and the credit is reduced to the MIT copyright line plus the full permission text without the project name or the `Oldname-HQ` link. Amendment A10 records the one named exception: the 7 blocked model groups' upstream Hugging Face repository IDs live in the one model source table, are listed by name in this done-check, and no other hit is allowed. The moved skill library scripts under `sk-cli--skilled-transcriber/scripts/**`, the repository `scripts/**`, `sk-cli--skilled-transcriber/assets/**`, both `.gitignore` files, `sk-cli--skilled-transcriber/benchmark/**` and `app/maintenance/**` join the remaining-mention rewrite lists after the audits found them outside earlier child scopes and child 006 moved the agent skill into `sk-cli--skilled-transcriber/` and the code skill into `sk-code--skilled-transcriber/`.

### Purpose

Close the whole-tree zero-hit rule in one last deterministic scrub: rename the three spec folders and their 26 files, rewrite every mention in specs, changelogs, notices, licence files, READMEs, catalogs, playbooks and tests with the same name maps the code used, reduce only the inherited attribution while keeping every other third-party notice intact, scrub the local working folder names cited in spec docs under the orchestrator rename, rerun the full build, checks and gates, and prove both zero-hit commands in the done-check.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At head d0eb685a on 2026-12-20
$ git grep -i oldname | wc -l
34070
$ git grep -oi oldname | wc -l
50578
$ git grep -il oldname | wc -l
2911
$ git grep -oi oldname -- . ':!specs' | wc -l
28089
$ git grep -il oldname -- . ':!specs' | wc -l
1744
$ git grep -oi oldname -- specs | wc -l
22489
$ git grep -il oldname -- specs | wc -l
1167
$ git ls-files | grep -ic oldname
1130
$ git ls-files | grep -v '^specs/' | grep -ic oldname
1104
$ git ls-files specs | grep -i oldname | wc -l
26
$ git ls-files specs | grep -i oldname
specs/system/001-oldname-meetings-skill/acceptance-criteria.md
specs/system/001-oldname-meetings-skill/description.json
specs/system/001-oldname-meetings-skill/goal.md
specs/system/001-oldname-meetings-skill/graph-metadata.json
specs/system/001-oldname-meetings-skill/implementation-summary.md
specs/system/001-oldname-meetings-skill/plan.md
specs/system/001-oldname-meetings-skill/spec.md
specs/system/001-oldname-meetings-skill/tasks.md
specs/system/010-app-fork-improvements/058-oldname-cli-ui-inspection/acceptance-criteria.md
specs/system/010-app-fork-improvements/058-oldname-cli-ui-inspection/description.json
specs/system/010-app-fork-improvements/058-oldname-cli-ui-inspection/graph-metadata.json
specs/system/010-app-fork-improvements/058-oldname-cli-ui-inspection/implementation-summary.md
specs/system/010-app-fork-improvements/058-oldname-cli-ui-inspection/plan.md
specs/system/010-app-fork-improvements/058-oldname-cli-ui-inspection/spec.md
specs/system/010-app-fork-improvements/058-oldname-cli-ui-inspection/tasks.md
specs/system/010-app-fork-improvements/077-sk-code-oldname-local-mode/acceptance-criteria.md
specs/system/010-app-fork-improvements/077-sk-code-oldname-local-mode/baseline.txt
specs/system/010-app-fork-improvements/077-sk-code-oldname-local-mode/checklist.md
specs/system/010-app-fork-improvements/077-sk-code-oldname-local-mode/description.json
specs/system/010-app-fork-improvements/077-sk-code-oldname-local-mode/goal.md
specs/system/010-app-fork-improvements/077-sk-code-oldname-local-mode/graph-metadata.json
specs/system/010-app-fork-improvements/077-sk-code-oldname-local-mode/implementation-summary.md
specs/system/010-app-fork-improvements/077-sk-code-oldname-local-mode/plan.md
specs/system/010-app-fork-improvements/077-sk-code-oldname-local-mode/scripts/done-check.sh
specs/system/010-app-fork-improvements/077-sk-code-oldname-local-mode/spec.md
specs/system/010-app-fork-improvements/077-sk-code-oldname-local-mode/tasks.md
$ git grep -il 'oldname-recovery' -- specs | wc -l
188
$ for p in oldname-recovery Developer/oldname 'Application Support/Oldname' oldname-fork oldname-spm 'oldname\.db'; do git grep -i -c -- "$p" specs | awk -F: '{s+=$2} END{print p, s+0}'; done
oldname-recovery 347
Developer/oldname 31
Application Support/Oldname 154
oldname-fork 356
oldname-spm 13
oldname\.db 43
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Rename the three spec folders carrying the inherited name with `git mv` and update their `description.json` and `graph-metadata.json` `specFolder`, `folderSlug`, `packet_id` and `parent_id` fields:
  - `specs/system/001-oldname-meetings-skill/` to `specs/system/001-skilled-transcriber-meetings-skill/` (8 files).
  - `specs/system/010-app-fork-improvements/058-oldname-cli-ui-inspection/` to `specs/system/010-app-fork-improvements/058-transcriber-cli-ui-inspection/` (7 files).
  - `specs/system/010-app-fork-improvements/077-sk-code-oldname-local-mode/` to `specs/system/010-app-fork-improvements/077-sk-code-transcriber-local-mode/` (11 files).
  Update every reference to these folder paths in other specs, graphs, descriptions and indexes. Run `repair-derived.cjs --folder <renamed-folder> --apply` and strict validation on each renamed folder.
- Rewrite every mention in `specs/` (1167 tracked files, 22489 occurrences at head `d0eb685a`) with the deterministic name map from children 002, 003, 007 and 009: `oldname-native` to `native`, `oldname-xcode` to `xcode`, `oldname-cli` to `transcriber-cli`, `OldnameCore` to `TranscriberCore`, `oldname.db` to `transcriber.db`, `com.oldname.app` to `com.skilled.transcriber`, `com.oldname.credentials.` to `com.skilled.transcriber.credentials.`, `OldnameSyncZone`, `OldnameTextRecord` and `OldnameBridgeDevice` to the dropped cloud wording, `oldname-templates` to `transcriber-templates`, `oldname-history` to `transcriber-history`, `Oldname-HQ/oldname` to the operator repo, `assets.oldname.works` and `oldname-hq.github.io` to the mirror wording, `sk-oldname-meetings` to `sk-cli-skilled-transcriber`, `local-skilled-transcriber` to `sk-code-skilled-transcriber`, and the remaining old identifiers to their new names. Historical specs keep their documented facts with the new names, anchors, front matter titles and `SPECKIT_TEMPLATE_SOURCE` headers intact. The 116 packet's own planning docs, the legacy rename map and every closed packet are included. The only content allowed to keep the old name is the named A10 exception: the 7 blocked model groups' upstream Hugging Face repository IDs inside the one model source table.
- Rewrite every mention in changelogs, READMEs, catalogs, playbooks, assets, scripts, ignore files and app maintenance data: `README.md`, `AGENTS.md`, `sk-cli--skilled-transcriber/ROUTER.md`, `sk-cli--skilled-transcriber/SKILL.md`, `sk-cli--skilled-transcriber/changelog/**`, `app/changelog/**`, `sk-cli--skilled-transcriber/references/**`, `sk-cli--skilled-transcriber/feature-catalog/**`, `sk-cli--skilled-transcriber/manual-testing-playbook/**`, `app/feature-catalog/**` (280 entries plus index), `app/manual-testing-playbook/**` (280 scenarios plus index), `app/design-system/**`, `app/docs/**`, `scripts/**` including the repository wrapper and check scripts, `sk-cli--skilled-transcriber/scripts/**` including the library scripts' code, docs and comments, `sk-cli--skilled-transcriber/assets/**` including `sk-cli--skilled-transcriber/assets/README.md`, `sk-cli--skilled-transcriber/assets/config-snapshot/README.md` and `sk-cli--skilled-transcriber/assets/config-snapshot/custom-words.json`, `.gitignore` and `app/.gitignore` including prose comments and the `oldname_app_icon_traced` pattern, `sk-cli--skilled-transcriber/benchmark/**` and `app/maintenance/**` including `app/maintenance/markers.json`, `.github/**`, `sk-code--skilled-transcriber/**`, and the remaining tests in `app/native/tests/**`, `sk-cli--skilled-transcriber/tests/**`, `scripts/checks/test_*.py`, `app/scripts/test_*.py`. Preserve catalog anchors, playbook scenario ids, counts and relative links. Run the four checkers and `check_set.py` after the rewrite.
- Licence and notice reduction:
  - Rewrite `NOTICE` so the inherited attribution is exactly the MIT copyright line `Copyright (c) 2026 Pranav Hari` plus the full MIT permission text, with no project name and no `Oldname-HQ` link. Keep the first-party project copyright line and Apache-2.0 reference in `NOTICE` without any old name.
  - Rewrite `THIRD-PARTY-NOTICES` so every mention of the old project name, the `Oldname-HQ` owner, its repositories, its paths and its model conversion credits is removed or rewritten to neutral wording, the upstream credit is exactly the MIT copyright line plus the full permission text with no project name and no `Oldname-HQ` link, and every other third-party notice stays intact byte for byte: Vercel AI Elements Apache-2.0, Phosphor MIT, FluidAudio, SwiftTerm, Gemma audio port, LLM.swift, WhisperKit SegmentSeeker, Meeting Transcriber, XGrammar, all 24 package pins, the runtime notices, the model terms and the verbatim appendix texts.
  - Treat both `LICENSE` files under the same credit rule: `app/LICENSE` is already exactly the MIT copyright line plus the full permission text with no project name and no link and stays byte-identical, and the root `LICENSE` is the project's own Apache-2.0 text that carries neither the project name nor a `Oldname-HQ` link, so it stays unchanged unless the operator directs a different licence treatment. No `LICENSE` or `NOTICE` file carries the old name or the link after this child.
  - Rewrite `app/NOTICE`, `app/ai-elements-swift/NOTICE` equivalents if any copy survived child 004, retained licence and notice texts that mention the old project or its conversions (`app/ai-elements-swift/licenses` equivalents, `resources/licenses/Phonon-2.5-NOTICE.txt:59`, `med-asr-license.swift`, `about-acknowledgements.swift` and its tests), and `scripts/check_licenses.sh` so it checks the reduced credit line, the permission text, the absence of project name and link, and every other third-party name it checked before.
- Local working folder names cited in spec docs: rewrite `~/oldname-recovery` and every other `oldname`-named local working path under the mapping the orchestrator publishes in `scratch/local-folder-map.tsv`. Default mapping: `~/oldname-recovery` to `~/transcriber-recovery`, `~/Developer/oldname` to `~/Developer/transcriber`, `~/Developer/oldname-build` to `~/Developer/transcriber-build`, `~/Library/Application Support/Oldname` to `~/Library/Application Support/Skilled Transcriber`, `~/Library/Application Support/oldname-fork/backups` to `~/Library/Application Support/Skilled Transcriber Backups`, `~/Library/Caches/oldname-fork` and `~/Library/Caches/oldname-spm` to `~/Library/Caches/transcriber/<tree>` and `~/Library/Caches/transcriber-spm/<channel>`, `~/.cache/oldname/models` to `~/.cache/transcriber/models`, `~/.config/oldname` to `~/.config/transcriber`, `oldname.db` to `transcriber.db`, `oldname-fork` and `oldname-spm` folder names to the new names, and `com.oldname.*` to `com.skilled.transcriber.*`. The orchestrator renames the actual folders at the end and records the executed mapping. This child rewrites the citations so no tracked file names them.

### Out of Scope

- Uploading upstream mirror release files. That is operator gated in child 009.
- Executing the public history rewrite. Child 011 plans it. The commit messages and old blobs in git history still carry the name until that rewrite runs after 116 closes.
- Changing the documented facts of closed packets, deleting historical records or receiving any exception beyond the named A10 blocked model source table rows. The rewrite replaces names and links only.
- Rewriting user dictionary words, transcripts, custom prompts or app behaviour.
- Scanning the 113 loop packet. The content scan and the path scan exclude exactly `specs/system/010-app-fork-improvements/113-loop-finish-all-open-and`, which the orchestrator owns.
- Editing the 113 loop verify contract. The orchestrator may widen `land-116` to the whole tree at landing.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `specs/system/001-oldname-meetings-skill/` to `specs/system/001-skilled-transcriber-meetings-skill/` | Move | 8 spec files renamed and metadata refreshed |
| `specs/system/010-app-fork-improvements/058-oldname-cli-ui-inspection/` to `specs/system/010-app-fork-improvements/058-transcriber-cli-ui-inspection/` | Move | 7 spec files renamed and metadata refreshed |
| `specs/system/010-app-fork-improvements/077-sk-code-oldname-local-mode/` to `specs/system/010-app-fork-improvements/077-sk-code-transcriber-local-mode/` | Move | 11 spec files including done-check renamed and metadata refreshed |
| `specs/**/*.md`, `specs/**/description.json`, `specs/**/graph-metadata.json`, `specs/**/scripts/done-check.sh` | Modify | Every mention rewritten and derived metadata refreshed |
| `NOTICE`, `THIRD-PARTY-NOTICES`, `LICENSE`, `app/LICENSE`, `app/NOTICE`, retained licence texts | Modify | Inherited attribution reduced to the MIT copyright line plus permission text, every other third-party notice intact |
| `README.md`, `AGENTS.md`, `sk-cli--skilled-transcriber/ROUTER.md`, `sk-cli--skilled-transcriber/SKILL.md`, `sk-cli--skilled-transcriber/changelog/**`, `app/changelog/**`, `sk-cli--skilled-transcriber/references/**`, `sk-cli--skilled-transcriber/feature-catalog/**`, `sk-cli--skilled-transcriber/manual-testing-playbook/**`, `app/feature-catalog/**`, `app/manual-testing-playbook/**`, `app/design-system/**`, `app/docs/**`, `sk-code--skilled-transcriber/**` | Modify | Every remaining mention rewritten |
| `app/native/tests/**/*.swift`, `app/scripts/test_*.py`, `scripts/checks/test_*.py`, `sk-cli--skilled-transcriber/tests/**` | Modify | Old literals removed or rebuilt from the encoded legacy table or fragments, assertions preserved |
| `scripts/check_licenses.sh`, `about-acknowledgements.swift` | Modify | Checks and text for the reduced credit and the scrubbed names |
| `scripts/**` repository scripts, `sk-cli--skilled-transcriber/scripts/**` library scripts, `sk-cli--skilled-transcriber/assets/**`, `.gitignore`, `app/.gitignore`, `sk-cli--skilled-transcriber/benchmark/**`, `app/maintenance/**` | Modify | Remaining old-name mentions, prose comments, sample words, ignore patterns and marker strings scrubbed with no file exempted beyond the named A10 model source table exception |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Verification | Priority |
|----|-------------|--------------|----------|
| R-001 | Rename the three spec folders whose paths carry the old name with `git mv`: `specs/system/001-oldname-meetings-skill` to `specs/system/001-skilled-transcriber-meetings-skill`, `specs/system/010-app-fork-improvements/058-oldname-cli-ui-inspection` to `specs/system/010-app-fork-improvements/058-transcriber-cli-ui-inspection` and `specs/system/010-app-fork-improvements/077-sk-code-oldname-local-mode` to `specs/system/010-app-fork-improvements/077-sk-code-transcriber-local-mode`. Update the 26 renamed files' `description.json`, `graph-metadata.json` `specFolder`, `slug`, `packet_id` and `parent_id` fields and every reference to the old folder paths in other specs, graphs and indexes. Refresh derived metadata with `repair-derived.cjs --apply` and validate each renamed folder strictly. | `git ls-files specs | grep -i oldname | wc -l` prints 0, the three new folders exist and the three old folders are gone, and `validate.sh <renamed-folder> --strict --no-recursive` prints `RESULT: PASSED` for each | P0 |
| R-002 | Rewrite every mention in `specs/` (1167 tracked files and 22489 occurrences at head `d0eb685a`) with the deterministic old to new name map from children 002, 003, 007 and 009, including the 116 planning docs, the legacy rename map, closed packets and this child folder. Keep documented facts, front matter titles, template source headers, anchors and relative links intact. Done-check scripts and tests in specs that scan for the old token are converted to fragment-built patterns during the rewrite so their checks stay meaningful after the zero-hit pass and keep the named A10 exception list. Run `repair-derived.cjs --apply` for every 116 folder and strict validation for the parent and all twelve children. | `git grep -i oldname -- specs` returns only the named A10 blocked model rows in the one model source table or nothing in specs, `validate.sh specs/system/010-app-fork-improvements/116-identity-cleanup --strict --no-recursive` and each of the twelve children print `RESULT: PASSED`, and a link check over changed spec markdown reports no new broken relative link | P0 |
| R-003 | Rewrite every remaining mention in changelogs, READMEs, catalogs, playbooks, references, design-system docs, repository scripts including code and comments, skill library scripts, assets, ignore files, benchmark docs, app maintenance data, scripts docs, GitHub files and code skill docs: `README.md`, `AGENTS.md`, `sk-cli--skilled-transcriber/ROUTER.md`, `sk-cli--skilled-transcriber/SKILL.md`, `sk-cli--skilled-transcriber/changelog/**`, `app/changelog/**`, `sk-cli--skilled-transcriber/references/**`, `sk-cli--skilled-transcriber/feature-catalog/**`, `sk-cli--skilled-transcriber/manual-testing-playbook/**`, `app/feature-catalog/**` (280 entries), `app/manual-testing-playbook/**` (280 scenarios), `app/design-system/**`, `app/docs/**`, `scripts/**` including `scripts/app.sh`, `scripts/gate-config.sh` and `scripts/check_licenses.sh`, `sk-cli--skilled-transcriber/scripts/**` including `sk-cli--skilled-transcriber/scripts/collect_meetings.py`, `sk-cli--skilled-transcriber/scripts/status.sh` and the other eight code scripts, `sk-cli--skilled-transcriber/assets/**` including `sk-cli--skilled-transcriber/assets/README.md`, `sk-cli--skilled-transcriber/assets/config-snapshot/README.md` and `sk-cli--skilled-transcriber/assets/config-snapshot/custom-words.json`, `.gitignore`, `app/.gitignore` including the `oldname_app_icon_traced` pattern at `:110`, `sk-cli--skilled-transcriber/benchmark/**` including `sk-cli--skilled-transcriber/benchmark/README.md:2`, `app/maintenance/**` including `app/maintenance/markers.json`, `app/scripts/README.md`, `.github/**`, `sk-code--skilled-transcriber/**`. Preserve catalog anchors, scenario ids, counts and reciprocal links. Run the four checkers and `check_set.py`. | `rg -l -i oldname -- README.md AGENTS.md sk-cli--skilled-transcriber/ROUTER.md sk-cli--skilled-transcriber/SKILL.md sk-cli--skilled-transcriber/changelog app/changelog sk-cli--skilled-transcriber/references sk-cli--skilled-transcriber/feature-catalog sk-cli--skilled-transcriber/manual-testing-playbook app/feature-catalog app/manual-testing-playbook app/design-system app/docs scripts sk-cli--skilled-transcriber/scripts sk-cli--skilled-transcriber/assets sk-cli--skilled-transcriber/benchmark sk-cli--skilled-transcriber/tests sk-cli--skilled-transcriber/local-settings.example.json sk-code--skilled-transcriber .gitignore app/.gitignore app/maintenance .github` returns no file, `git grep -i oldname` over the same paths returns no line, `check_catalog_anchors.py` reports entries=280 and violations at or below 40, `check_playbook_scenarios.py` reports scenarios=280 entries=280 violations=0, `convention_check.py` reports violations=0, and `check_set.py` prints `RESULT: PASS` for screens and components | P0 |
| R-004 | Reduce the inherited attribution to the MIT copyright line `Copyright (c) 2026 Pranav Hari` plus the full MIT permission text with no project name and no `Oldname-HQ` link in `NOTICE` and `THIRD-PARTY-NOTICES`, and treat both `LICENSE` files under the same credit rule: `app/LICENSE` stays byte-identical as the MIT copyright line plus permission text, and root `LICENSE` stays unchanged as the project's own Apache-2.0 text with no old name or link. Keep every other third-party notice intact byte for byte: Vercel AI Elements Apache-2.0, Phosphor MIT, FluidAudio, SwiftTerm, Gemma audio port, LLM.swift, WhisperKit SegmentSeeker, Meeting Transcriber, XGrammar, all 24 package pins, runtime notices, model terms and every verbatim appendix text. Rewrite `app/NOTICE`, retained licence texts that mention the old project or its conversions, `about-acknowledgements.swift`, its tests and `scripts/check_licenses.sh` to the reduced credit and absence checks while keeping every third-party check that existed. | `bash scripts/check_licenses.sh` exits 0 and prints `missing=0` and `notices=complete`, `grep -q 'Copyright (c) 2026 Pranav Hari' NOTICE THIRD-PARTY-NOTICES app/LICENSE` prints each file, `grep -q 'Permission is hereby granted'` passes for those files, `grep -q Vercel THIRD-PARTY-NOTICES && grep -qi phosphor THIRD-PARTY-NOTICES` exits 0, `cmp` proves `LICENSE` and `app/LICENSE` byte-identical to the child predecessor head, and every retained third-party notice block diff outside the old-name tokens is empty in `scratch/licence-redaction-diff.md` | P0 |
| R-005 | Scrub the local working folder names cited in spec docs and elsewhere under the orchestrator mapping in `scratch/local-folder-map.tsv`, with defaults `~/oldname-recovery` to `~/transcriber-recovery`, `~/Developer/oldname` to `~/Developer/transcriber`, `~/Developer/oldname-build` to `~/Developer/transcriber-build`, `~/Library/Application Support/Oldname` to `~/Library/Application Support/Skilled Transcriber`, `~/Library/Application Support/oldname-fork/backups` to `~/Library/Application Support/Skilled Transcriber Backups`, `~/Library/Caches/oldname-fork` and `~/Library/Caches/oldname-spm` to the new cache roots, `~/.cache/oldname/models` to `~/.cache/transcriber/models`, `~/.config/oldname` to `~/.config/transcriber`, `oldname.db` to `transcriber.db` and `com.oldname.*` to `com.skilled.transcriber.*`. Record the mapping and the orchestrator folder rename status in `scratch/local-folder-map.tsv` and `scratch/orchestrator-folder-renames.md`. | `rg -l -i oldname -- specs` returns no file, `rg -l 'oldname-recovery' -- .` returns no file, `scratch/local-folder-map.tsv` lists every replaced root with old and new path, and `scratch/orchestrator-folder-renames.md` names the rename the orchestrator runs at the end | P0 |
| R-006 | Rewrite the remaining tests and fixtures after children 001 to 009: `app/native/tests/**/*.swift`, `app/scripts/test_*.py`, `scripts/checks/test_*.py`, `sk-cli--skilled-transcriber/tests/**` and fixtures. Update old brand strings and host or path literals to the new names. Migration and mirror tests keep matching legacy values and upstream hosts only through the encoded legacy table or fragments, never as readable old literals. Never delete a test to hide a hit and keep every assertion meaning. Run build, previews, 119 checker tests, all ported and renamed suites, `ModelDownloadCoordinatorTests`, the mirror host tests, two full gates with `Suite "Identity migration" passed` and strict validation. | `rg -n -i oldname -- app/native/tests sk-cli--skilled-transcriber/tests scripts/checks/test_*.py app/scripts/test_*.py` returns no line, test count is at or above the child predecessor baseline, both gate logs end `gate exit=0 seconds=<n>` with zero failures and equal counts, the `Identity migration` and mirror host suite lines appear in both logs, and `validate.sh` prints `RESULT: PASSED` | P0 |
| R-007 | Run the final verification sweep and close with both whole-tree zero-hit commands. Confirm both commands return only the named A10 exception: the 7 blocked model groups' upstream Hugging Face repository IDs (MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini) inside the one model source table, and no other output over the whole tree, `specs/` included. Run the NUL-safe tracked path and symlink scan, a case-insensitive whole-tree content scan whose only rows are the named exception, compiled Info.plist and resource checks on the staged app, all four checkers, `check_licenses.sh`, `check_set.py`, build, previews and two full gates. Record every command, exit status and excerpt in `PKT/scratch/final-sweep.md`. The done-check builds the old token from shell fragments so the script itself never matches the scan, filters only the named model source table rows, lists the 7 group names, checks this folder's own docs are scrubbed last and reruns both commands. | `PKT/scripts/done-check.sh` exits 0 with `RESULT: PASS`, its zero-hit legs list the 7 group names and leave no hit outside the named exception in the model source table, `PKT/scratch/final-sweep.md` records every command and exit, and strict validation prints `RESULT: PASSED` for the parent and all twelve children | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The three spec folders and 26 tracked spec paths carrying the old name are renamed and validate strictly.
- **SC-002**: Every mention across `specs/`, changelogs, notices, licence files, READMEs, catalogs, playbooks, assets, root scripts, `.gitignore` files, `benchmark`, `app/maintenance` and tests is rewritten, and no tracked file content matches the old name case-insensitively at the final head except the named A10 blocked model rows in the one model source table.
- **SC-003**: Both whole-tree zero-hit commands return only the named A10 exception in the one model source table and list the 7 blocked group names, over the whole tree, `specs/` included.
- **SC-004**: `NOTICE` and `THIRD-PARTY-NOTICES` carry only the MIT copyright line `Copyright (c) 2026 Pranav Hari` plus the full permission text for the inherited credit with no project name and no `Oldname-HQ` link, both `LICENSE` files are clean, and every other third-party notice stays intact.
- **SC-005**: Local working folder names cited in spec docs are scrubbed under the orchestrator mapping and the rename status is recorded.
- **SC-006**: Tests keep their coverage and assertions, checkers, licences, `check_set.py`, build, previews, two gates with `Suite "Identity migration" passed` and strict validation all pass, and both zero-hit commands are proven in the 010 done-check.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Blind rewriting damages spec anchors, front matter or validator expectations | High | Deterministic map per token, preserve anchors and template headers, run repair-derived and strict validation after each batch, review diffs by folder |
| Risk | Historical facts change meaning | High | Replace names and links only, keep dates, numbers and decisions, add no new historical claims, record the redaction diff |
| Risk | Licence notice reduction drops a third-party notice | High | Reduce only the inherited attribution block, diff every other notice block and record `scratch/licence-redaction-diff.md`, keep Vercel, Phosphor and all pin checks |
| Risk | The done-check or tests match themselves through the old token literal | High | Build the old token in done-check and tests from fragments or the encoded legacy table. Check the script after scrubbing |
| Risk | The 010 folder's own docs or the rename map still carry the old token after the scrub | High | Scrub specs last including this folder and the legacy rename map, then rerun both zero-hit commands over the committed tree |
| Risk | Orchestrator folder rename names differ from the defaults | Medium | Read `scratch/local-folder-map.tsv` before the scrub, apply the supplied mapping and record the actual folder rename status |
| Risk | Root `LICENSE` treatment differs from the brief wording | Medium | Record the interpretation that the Apache-2.0 root LICENSE has no old name and stays unchanged, flag it in open questions and the planning summary for the operator |
| Dependency | Children 001 to 009 land first | Green before 010 | Scrub only the remaining mentions on the final names |
| Dependency | Orchestrator local folder rename at the end | External step | Defaults match the new names in `compatibility-map.tsv`, orchestrator confirms `scratch/local-folder-map.tsv` |
| Dependency | Child 011 history rewrite plan | Later in order | 010 closes the zero-hit tree that 011 plans the history rewrite over |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

### Spec folder renames

| Old folder | New folder | Files |
|------------|------------|-------|
| `specs/system/001-oldname-meetings-skill` | `specs/system/001-skilled-transcriber-meetings-skill` | 8 |
| `specs/system/010-app-fork-improvements/058-oldname-cli-ui-inspection` | `specs/system/010-app-fork-improvements/058-transcriber-cli-ui-inspection` | 7 |
| `specs/system/010-app-fork-improvements/077-sk-code-oldname-local-mode` | `specs/system/010-app-fork-improvements/077-sk-code-transcriber-local-mode` | 11 including `scripts/done-check.sh` |

Every file under the three old folders moves with `git mv`, its `description.json` and `graph-metadata.json` path fields follow, `repair-derived.cjs --folder <new> --apply` refreshes derived metadata, and `validate.sh <new> --strict --no-recursive` must print `RESULT: PASSED`.

### Rewrite order and deterministic map

The scrub runs in batches from code-adjacent to away: tests and fixtures, scripts and GitHub files, docs and catalogs and playbooks, changelogs, notices and licence texts, `specs/`, then this child folder and the legacy rename map last. The name map is shared with children 002, 003, 007 and 009 and is recorded in `scratch/scrub-map.tsv` before the first edit. Every replacement is checked for collisions after Unicode normalization and case folding. Anchors, front matter titles, template source comments and relative links are preserved, and every changed relative link is resolved by a link check. A file that still matches the old token after a batch fails the batch.

### Licence and notice reduction

`NOTICE` keeps the first-party project identity and Apache-2.0 reference and carries the inherited credit only as:

```text
MIT License

Copyright (c) 2026 Pranav Hari

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

`THIRD-PARTY-NOTICES` replaces the upstream attribution entry with the same copyright line and permission text, neutralises old-project and old-owner mentions in paths, model conversion credits and prose without touching any other third-party block, and keeps the full appendix. `app/LICENSE` already equals the MIT copyright line plus permission text and stays byte-identical. Root `LICENSE` is the project's own Apache-2.0 text with no old name and no old link and stays byte-identical under the default recorded in open questions. `app/NOTICE`, retained licence texts, `about-acknowledgements.swift`, its tests and `scripts/check_licenses.sh` follow the same rule. `scratch/licence-redaction-diff.md` shows the reduced blocks and proves every other notice block is unchanged.

### Local working folder map

`scratch/local-folder-map.tsv` holds old path, new path and the orchestrator rename status. Default rows: `~/oldname-recovery` to `~/transcriber-recovery`, `~/Developer/oldname` to `~/Developer/transcriber`, `~/Developer/oldname-build` to `~/Developer/transcriber-build`, `~/Library/Application Support/Oldname` to `~/Library/Application Support/Skilled Transcriber`, `~/Library/Application Support/oldname-fork/backups` to `~/Library/Application Support/Skilled Transcriber Backups`, `~/Library/Caches/oldname-fork` to `~/Library/Caches/transcriber/<tree>`, `~/Library/Caches/oldname-spm` to `~/Library/Caches/transcriber-spm/<channel>`, `~/.cache/oldname/models` to `~/.cache/transcriber/models`, `~/.config/oldname` to `~/.config/transcriber`, `oldname.db` to `transcriber.db`, the old `oldname-*` scratch and backup prefixes to `transcriber-*` and `transcriber-backup-*.db`, and `com.oldname.*` to `com.skilled.transcriber.*`. The orchestrator renames the real folders at the end and writes the result into `scratch/orchestrator-folder-renames.md`.

### Self-safe zero-hit proof

The 010 done-check and every tracked test build the old token from fragments, for example `old_a="mu"` and `old_b="esli"` joined at runtime, or from encoded bytes in the legacy table. No script, test or document writes the old token as a readable literal after the scrub, including this spec, which is one of the files rewritten last. The done-check runs `git grep -i "$old"` and `git ls-files | grep -i "$old"` over the whole tree, reads both outputs and exit statuses, filters only the named A10 blocked model rows in `app/native/sources/transcriber-core/model-source-table.swift`, lists the 7 group names (MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini), and requires no output from either scan outside those rows. The path scan has no exception because the model source table path carries no old name. `PKT/scratch/final-sweep.md` records the NUL-safe path and symlink scans, the whole-tree content scan, compiled plist and resource values, the checkers, `check_licenses.sh`, `check_set.py`, build, previews, two gate logs and strict validation outputs.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. The three renamed spec folder names are `001-skilled-transcriber-meetings-skill`, `058-transcriber-cli-ui-inspection` and `077-sk-code-transcriber-local-mode`. The operator may choose different slugs before build.
2. The name map is shared with children 002, 003, 007 and 009 and recorded in `PKT/scratch/scrub-map.tsv`. Closed specs keep their facts with the new names. The only exception is the named A10 blocked model source table exception, whose 7 group names are listed in the done-check.
3. `app/LICENSE` stays byte-identical as the MIT copyright line plus permission text. Root `LICENSE` stays the project's Apache-2.0 text because it carries no old name and no old link. The brief wording about both `LICENSE` files is read as the upstream MIT credit in `NOTICE`, `THIRD-PARTY-NOTICES` and `app/LICENSE`. If the operator intends root `LICENSE` to become the MIT text too, record that decision before build and change the first-party licence notices with it.
4. `THIRD-PARTY-NOTICES` reduces only the inherited project attribution and removes old names from paths and model conversion credits with neutral wording. Every other third-party block and licence appendix stays byte for byte.
5. Local working folder replacements use the defaults in section 7 and the orchestrator may supply different names in `scratch/local-folder-map.tsv` before the scrub.
6. The 010 done-check and every tracked test use fragments or the encoded legacy table for the old token so nothing matches itself.
7. Notices and specs rewritten by this child lose every old mention, including old values quoted in the 116 planning docs and `compatibility-map.tsv`. The only allowed old-name content is the named A10 blocked model source table in `app/native/sources/transcriber-core/model-source-table.swift`. History before the rewrite is preserved in git history until child 011 plans its rewrite.

Open questions for the operator: none blocking. The root `LICENSE` interpretation and the exact renamed spec folder slugs are recorded for confirmation.
<!-- /ANCHOR:questions -->
