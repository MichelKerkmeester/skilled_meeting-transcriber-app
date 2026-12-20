---
title: "Feature Specification: Phase 006: rename local code skill"
description: "Rename local-skills/local-skilled-transcriber to local-skills/sk-code-skilled-transcriber, set name sk-code-skilled-transcriber in SKILL.md and graph-metadata.json, update the 17 referencing files, add the changelog entry and re-run the skill's own advisor-route playbook scenario."
trigger_phrases:
  - "rename local code skill"
  - "sk-code-skilled-transcriber"
  - "local skill rename"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 006: rename local code skill

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator amendment A5 "rename local-skills/local-skilled-transcriber to sk-code-skilled-transcriber" |
| **Status** | Planned: child planned in the identity lane on 2026-12-19, build not started |
| **Created** | 2026-12-19 |
| **Branch** | `identity-006` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/116-identity-cleanup` |
| **Phase** | 006 of 008, builds after 005-move-input-method |
| **Predecessor** | 005-move-input-method |
| **Successor** | 007-identity-migration |
| **Handoff Criteria** | `local-skills/local-skilled-transcriber` is gone, `local-skills/sk-code-skilled-transcriber` holds the 34 files, `SKILL.md` declares `name: sk-code-skilled-transcriber`, `graph-metadata.json` matches, the 17 referencing files are updated, the changelog entry is added, the advisor-route playbook scenario is re-run and recorded, no old name remains outside `specs/` and `*/changelog/*`, and strict validation prints `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

The private local sk-code surface lives at `local-skills/local-skilled-transcriber/` with `name: local-skilled-transcriber` in `SKILL.md`, skill id `local-skilled-transcriber` in `graph-metadata.json`, and 17 tracked files across its own docs and the app docs that name the old path or name. The operator asked to rename it to `sk-code-skilled-transcriber` and the loop check `land-116` fails if `local-skilled-transcriber` still appears outside `specs/` and changelog folders.

### Purpose

Rename the skill folder, its `SKILL.md` name and its graph metadata, update every referencing file, add a changelog entry, re-run the skill's own advisor-route playbook scenario and record the result.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At planning head fb963158
$ find local-skills/local-skilled-transcriber -type f | wc -l
34
$ rg -l 'local-skilled-transcriber' . --hidden -g '!.git' -g '!specs/**' | wc -l
17
$ head -6 local-skills/local-skilled-transcriber/SKILL.md
---
name: local-skilled-transcriber
description: "sk-code TRANSCRIBER surface: Skilled Transcriber Swift, SwiftUI, testing, build, privacy and docs rules."
allowed-tools: [Read, Bash, Grep, Glob]
version: 0.1.0.0
$ rg -n 'local-skilled-transcriber' local-skills/local-skilled-transcriber/manual-testing-playbook/routing/MU-002-advisor-route.md
78: ... advisor-route scenario ...
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- `git mv local-skills/local-skilled-transcriber local-skills/sk-code-skilled-transcriber`.
- Set `name: sk-code-skilled-transcriber` in `local-skills/sk-code-skilled-transcriber/SKILL.md` and update its frontmatter version and keywords, title descriptions and references to the skill name. Set `skill_id: sk-code-skilled-transcriber` in `graph-metadata.json`, update path and content markers to the final app paths (`app/native/`, `sources/native-app/`, `scripts/checks/`, `scripts/app.sh`, `transcriber-cli`, `TranscriberTheme` or renamed design-system names, `TEST_FILTERS`) and update its trigger phrases and domains to the new name.
- Update all 17 tracked files that mention `local-skilled-transcriber`: `app/AGENTS.md`, `app/CONTRIBUTING.md`, the relocated fork or checker docs (`scripts/checks/README.md` and `app/maintenance/README.md` after child 001), `local-skills/sk-code-skilled-transcriber/benchmark/README.md`, `benchmark/reports/README.md`, `changelog/README.md`, `changelog/v0.1.0.0.md`, `manual-testing-playbook/manual-testing-playbook.md`, `manual-testing-playbook/routing/MU-001-workspace-surface-routing.md`, `manual-testing-playbook/routing/MU-002-advisor-route.md`, `manual-testing-playbook/verification/MU-003-mode-checks.md`, `README.md`, `SKILL.md`, `references/code-conventions.md`, `references/history-and-open-items.md` and `references/system-map.md`.
- Update references inside the renamed skill to the new app names from children 002 to 005: package path `app/native`, Xcode `app/xcode`, checkers `scripts/checks`, wrapper `scripts/app.sh`, CLI `transcriber-cli`, module names `TranscriberCore`, `TranscriberApp`, `TranscriberCLI`, `TranscriberTests`, new `TEST_FILTERS` location and design-system names. Keep historical benchmark and changelog facts accurate and dated.
- Add a changelog entry `local-skills/sk-code-skilled-transcriber/changelog/v0.1.1.0.md` recording the rename, the version bump in `SKILL.md` from `0.1.0.0` to `0.1.1.0`, and update `changelog/README.md`.
- Rename the root agent skill `sk-muesli-meetings` to `sk-skilled-transcriber` (operator decision, 2026-12-20): the `name:` in root `SKILL.md`, `ROUTER.md`, root `feature-catalog/` and `manual-testing-playbook/` entries, root `benchmark/README.md` and `benchmark/reports/README.md` titles, front matter and prose, README and reference mentions, and the skill name in `graph-metadata.json` and `description.json` where present. The parent repo's `AI Systems/AGENTS.md` line and the `.claude/skills/`, `.opencode/skills/` and `.pi/skills/` links are outside this repo, so list them in `scratch/parent-repo-renames.md` for the orchestrator to apply at landing. The `muesli-history` skill id is a former compatibility value renamed to `transcriber-history` in child 007 with migration of its stored config references per `../compatibility-map.tsv`.
- Re-run the skill's own advisor-route playbook scenario `MU-002-advisor-route.md` (and record the exact scenario id and verdict plus command output path in `scratch/advisor-route-rerun.md`). Update `references/history-and-open-items.md` with a dated 2026-12-19 timeline entry for the rename and its proof.

### Out of Scope

- Renaming `app/muesli-native` or any app source, owned by children 002 to 005.
- Creating a new skill or adding new reference documents beyond updating existing names and paths.
- Changing the old changelog history entries in other packets.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `local-skills/local-skilled-transcriber/` to `local-skills/sk-code-skilled-transcriber/` | Move | Entire 34-file folder renamed with `git mv` |
| `local-skills/sk-code-skilled-transcriber/SKILL.md` | Modify | `name: sk-code-skilled-transcriber`, version `0.1.1.0`, path and type references |
| `local-skills/sk-code-skilled-transcriber/graph-metadata.json` | Modify | Skill id, path markers, content markers |
| `local-skills/sk-code-skilled-transcriber/README.md`, `benchmark/`, `changelog/`, `manual-testing-playbook/`, `references/` | Modify | Skill name and updated app paths and commands |
| `local-skills/sk-code-skilled-transcriber/changelog/v0.1.1.0.md` | Create | Dated rename entry |
| `app/AGENTS.md`, `app/CONTRIBUTING.md`, `scripts/checks/README.md`, `app/maintenance/README.md`, `references/code-conventions.md`, `references/system-map.md`, `references/history-and-open-items.md` | Modify | Pointer paths and names |
| `benchmark/README.md`, `benchmark/reports/README.md` | Modify | Root skill name `sk-skilled-transcriber` in titles, front matter and prose, preserving benchmark facts |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Verification | Priority |
|----|-------------|--------------|----------|
| R-001 | Rename the folder with `git mv local-skills/local-skilled-transcriber local-skills/sk-code-skilled-transcriber`. All 34 files stay present with history. `test ! -e local-skills/local-skilled-transcriber` and `test -d local-skills/sk-code-skilled-transcriber` pass. Set `name: sk-code-skilled-transcriber` in `SKILL.md` and `skill_id: sk-code-skilled-transcriber` in `graph-metadata.json`. Bump the skill version to `0.1.1.0` and update descriptions, keywords and trigger phrases to the new name. | `test ! -e local-skills/local-skilled-transcriber`, `grep -q '^name: sk-code-skilled-transcriber$' local-skills/sk-code-skilled-transcriber/SKILL.md`, `python3 -c 'import json; print(json.load(open("local-skills/sk-code-skilled-transcriber/graph-metadata.json"))["skill_id"])'` prints `sk-code-skilled-transcriber`, and `find local-skills/sk-code-skilled-transcriber -type f \| wc -l` prints 34 | P0 |
| R-002 | Update `graph-metadata.json` path markers and content markers to the final renamed app: `app/native/`, `native/`, `scripts/checks/`, `scripts/app.sh`, `app/maintenance/`, `transcriber-cli`, the renamed module and design-system type names and `TEST_FILTERS`. Remove `muesli-native/`, `ai-elements-swift/`, `cotypist-input-method/` root marker and `muesli-xcode/` old markers. Keep surface detection working with the new names and add a marker test or documented check showing a fresh repo matches and an unrelated Swift repository does not. | `rg -n 'muesli-native\|ai-elements-swift\|cotypist-input-method\|muesli-xcode\|scripts/fork\.sh\|local-skilled-transcriber' local-skills/sk-code-skilled-transcriber/graph-metadata.json` prints no line except reviewed compat and `python3 -m json.tool` parses the file | P0 |
| R-003 | Update every one of the 17 tracked files that names `local-skilled-transcriber` outside `specs/`: `app/AGENTS.md`, `app/CONTRIBUTING.md`, the relocated fork or maintenance README and checker README, `local-skills/sk-code-skilled-transcriber/benchmark/README.md`, `benchmark/reports/README.md`, `changelog/README.md`, `changelog/v0.1.0.0.md`, `manual-testing-playbook/manual-testing-playbook.md`, `manual-testing-playbook/routing/MU-001-workspace-surface-routing.md`, `manual-testing-playbook/routing/MU-002-advisor-route.md`, `manual-testing-playbook/verification/MU-003-mode-checks.md`, `README.md`, `SKILL.md`, `references/code-conventions.md`, `references/history-and-open-items.md`, `references/system-map.md`. The root skill rename covers `benchmark/README.md` and `benchmark/reports/README.md` as well, including the title `sk-muesli-meetings Benchmark Artifacts` at `benchmark/README.md:2` that no earlier child named. Use the new path and name everywhere and refresh app path references inside the skill to `app/native`, `scripts/checks`, `scripts/app.sh`, `transcriber-cli` and new Swift names. | `! git grep -q 'local-skilled-transcriber' -- ':!specs' ':!*/changelog/*'` exits 0, `! git grep -q 'sk-muesli-meetings' -- benchmark SKILL.md ROUTER.md README.md 'references'` exits 0 outside historical changelogs, the loop search from `land-116` returns no hit, and all relative links in the renamed skill resolve | P0 |
| R-004 | Add `local-skills/sk-code-skilled-transcriber/changelog/v0.1.1.0.md` with a dated 2026-12-19 entry describing the rename from `local-skilled-transcriber` to `sk-code-skilled-transcriber`, the app path and type updates it carries and the proof commands. Update `changelog/README.md` and the known version references. The loop exclusion keeps old changelog history readable. | The new changelog file exists, its front matter parses, `rg -n 'v0.1.1.0' local-skills/sk-code-skilled-transcriber/changelog/README.md` finds it and `rg -n 'local-skilled-transcriber' local-skills/sk-code-skilled-transcriber/changelog/v0.1.1.0.md` records the rename as history | P1 |
| R-005 | Re-run the skill's own advisor-route playbook scenario `local-skills/sk-code-skilled-transcriber/manual-testing-playbook/routing/MU-002-advisor-route.md` under the new name and app paths. Record the scenario id, command or route run, verdict `PASS`, evidence output path and date in `scratch/advisor-route-rerun.md`. Record a dated 2026-12-19 timeline line in `references/history-and-open-items.md`. | `test -s scratch/advisor-route-rerun.md` exits 0, the file names `MU-002` and `PASS`, and `rg -n '2026-12-19.*sk-code-skilled-transcriber' references/history-and-open-items.md` prints one line | P0 |
| R-006 | Rename the root agent skill `sk-muesli-meetings` to `sk-skilled-transcriber` across root `SKILL.md`, `ROUTER.md`, root catalogs, playbook, references and root `benchmark/README.md` and `benchmark/reports/README.md`, keeping benchmark facts, report rows and titles otherwise intact. | `! git grep -q 'sk-muesli-meetings' -- benchmark SKILL.md ROUTER.md README.md references` exits 0 outside historical changelogs and `rg -n 'sk-skilled-transcriber' benchmark/README.md` prints the new title | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The skill folder is `local-skills/sk-code-skilled-transcriber` and `SKILL.md` declares `name: sk-code-skilled-transcriber`, version `0.1.1.0`, with matching `graph-metadata.json`.
- **SC-002**: All 17 referencing files use the new name and path, and no old name appears outside `specs/` and changelog folders.
- **SC-003**: The skill graph metadata markers point at the final renamed app and match a renamed repo while rejecting an unrelated Swift repo.
- **SC-004**: The new changelog entry records the rename, and the advisor-route scenario re-run is recorded with PASS and evidence.
- **SC-005**: Strict validation prints `RESULT: PASSED` and both gates pass at equal counts.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Old name left in a doc or graph metadata | High | Run the exact `land-116` `git grep` exclusion and a path and content scan |
| Risk | References inside the skill still point at `muesli-native`, `muesli-cli` or `scripts/fork.sh` | Medium | Update every reference to the new paths and types and run a link check |
| Risk | Advisor-route scenario cannot run without the installed skill path | Medium | Run the scenario against the renamed folder in place and record the exact command and output. If an operator tool step is required, record it as operator row and keep automated route proof |
| Dependency | Children 002 to 005 rename app paths, types, package and input method | Green before this child | Build after 005 and update all skill references to the final names |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The skill is a private local sk-code surface. Its folder name and frontmatter name become `sk-code-skilled-transcriber`, its id and trigger phrases follow, and its graph metadata path markers point at `app/native/`, `scripts/checks/` and `scripts/app.sh` with content markers for the renamed design-system and CLI symbols. The root `sk-muesli-meetings` skill is renamed to `sk-skilled-transcriber` in this child per the operator decision of 2026-12-20, as its scope and requirement R-003 already state, and the `muesli-history` skill id moves to child 007.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. Version bump is `0.1.1.0` and the changelog file is `changelog/v0.1.1.0.md`.
2. The skill folder keeps its internal reference layout and playbook scenario ids, only the names, paths and commands change.
3. Old name entries in existing changelogs stay as history and the new changelog entry records the rename.
4. `MU-002-advisor-route.md` is the advisor-route scenario. If `MU-001-workspace-surface-routing.md` is the active route in the landed playbook, run both and record both results.
5. Root `sk-muesli-meetings` is renamed to `sk-skilled-transcriber` by this child, per the operator's 2026-12-20 decision. Old-name mentions in existing changelogs stay as dated history.

Open questions for the operator: none blocking.
<!-- /ANCHOR:questions -->
