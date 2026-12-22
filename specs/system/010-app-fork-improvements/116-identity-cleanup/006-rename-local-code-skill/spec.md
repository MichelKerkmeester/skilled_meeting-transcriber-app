---
title: "Feature Specification: Phase 006: move and rename both root skills"
description: "Move the agent skill files from the repository root into sk-cli--skilled-transcriber/ and the code skill from local-skills/local-skilled-transcriber/ into sk-code--skilled-transcriber/ at the repository root with git mv, rename both skills to sk-cli-skilled-transcriber and sk-code-skilled-transcriber, update every referencing file, the runtime skill links, the root README skill links, the GitHub workflow paths that run the skill tests and the parent-repo link destinations, leave no SKILL.md at the repository root and no local-skills/ folder, add the code skill changelog and re-run the advisor-route playbook scenario."
trigger_phrases:
  - "move and rename both root skills"
  - "sk-cli-skilled-transcriber"
  - "sk-code-skilled-transcriber"
  - "two root skill folders"
  - "rename local code skill"
  - "identity cleanup move root skill"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 006: move and rename both root skills

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator amendment A5 and the operator decision of 2026-12-20 that creates two root skill folders, `sk-cli--skilled-transcriber/` and `sk-code--skilled-transcriber/` |
| **Status** | Done: closed on 2026-12-21 in the identity lane at head `09d21191`, build and both gates green at 3883 tests in 334 suites, the advisor-route PASS verdict deferred to the operator wiring in scratch/manual.md row M6, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `identity-006` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/116-identity-cleanup` |
| **Phase** | 006 of 012, builds after 005-move-input-method and before 007-identity-migration |
| **Predecessor** | 005-move-input-method |
| **Successor** | 007-identity-migration |
| **Handoff Criteria** | `sk-cli--skilled-transcriber/` at the repository root holds the agent skill that teaches an AI to run the CLI and the app: its `SKILL.md`, `ROUTER.md`, `references/`, `assets/`, `benchmark/`, `changelog/`, `feature-catalog/`, `manual-testing-playbook/`, library scripts and their tests and `local-settings.example.json`, moved with `git mv` and renamed to `name: sk-cli-skilled-transcriber`. `sk-code--skilled-transcriber/` at the repository root holds the code skill moved from `local-skills/local-skilled-transcriber/` with the 34 moved files plus the rename's changelog entry (35 tracked files at the close head) and `name: sk-code-skilled-transcriber` in `SKILL.md` and `graph-metadata.json`. `local-skills/` and the repository-root `SKILL.md` are gone, every referencing file uses the new paths, runtime skill links name `sk-cli-skilled-transcriber`, the root README skill links resolve, the GitHub workflow paths that run the skill tests name `sk-cli--skilled-transcriber/tests`, `scratch/parent-repo-renames.md` records that `.claude/skills`, `.opencode/skills` and `.pi/skills` links in the parent repos point at the `sk-cli--skilled-transcriber` folder instead of the repository root, the code skill changelog entry records the rename, the advisor-route scenario is re-run and recorded, and strict validation prints `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

The repository root is itself the agent skill `sk-oldname-meetings`. Its `SKILL.md`, `ROUTER.md`, `references/`, `assets/`, `benchmark/`, `changelog/`, `feature-catalog/`, `manual-testing-playbook/`, eight library scripts in `scripts/`, five tests in `tests/` and `local-settings.example.json` are mixed with the repository plumbing at the root: `README.md`, `LICENSE`, `NOTICE`, `THIRD-PARTY-NOTICES`, `ROADMAP.md`, `AGENTS.md`, `.github/`, `.gitignore`, `app/`, `specs/` and the build and repository check scripts that live under `scripts/`. The code skill lives at `local-skills/local-skilled-transcriber/` with `name: local-skilled-transcriber` in `SKILL.md`, `skill_id: local-skilled-transcriber` in `graph-metadata.json` and 17 tracked files that name it. The app source `app/native/sources/native-app/agent-terminal-folder-preparer.swift` hardcodes the skill name `sk-oldname-meetings` and its guide names the links `.claude/skills/sk-oldname-meetings`, `.opencode/skills/sk-oldname-meetings` and `.pi/skills/sk-oldname-meetings`, the root README links `SKILL.md`, `ROUTER.md` and `references/` at the root, and `.github/workflows` paths and the parent repos' runtime links assume the same layout. On 2026-12-20 the operator decided: "Shouldnt we have 2 skills? the one that is now local-skilled-transcriber should be called sk-code-skilled-transcriber. And the one that teaches ai how to use the cli and the app should be called sk-cli-skilled-transcriber. Containing references and assets etc currently living in folder root." Then: "also no need to place it in a local-skills folder" and "those 2 sk folders can live in root".

### Purpose

Move both skills to their root folders with `git mv` so history is kept, rename both skills, update every referencing file, the runtime skill links, the root README skill links, the GitHub workflow paths that run the skill tests and the parent-repo links, add the code skill changelog entry and re-run its advisor-route scenario, and leave the repository root with only repository-level files and the two skill folders at the root.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At planning head cec9c84c on 2026-12-20
$ git ls-files SKILL.md ROUTER.md references assets benchmark changelog feature-catalog manual-testing-playbook local-settings.example.json tests scripts/README.md scripts/collect_meetings.py scripts/export_notes.py scripts/file_new_meeting.py scripts/move_meetings.py scripts/render_summary.py scripts/resummarize_meetings.py scripts/status.sh scripts/vocabulary.py | wc -l
112
$ git ls-files local-skills | wc -l
34
$ rg -l 'sk-oldname-meetings' --hidden -g '!.git' -g '!specs/**' . | wc -l
26
$ rg -l 'local-skilled-transcriber' --hidden -g '!.git' -g '!specs/**' . | wc -l
17
$ head -2 SKILL.md
---
name: sk-oldname-meetings
$ head -2 local-skills/local-skilled-transcriber/SKILL.md
---
name: local-skilled-transcriber
$ ls -la
.github/, .gitignore, AGENTS.md, LICENSE, NOTICE, README.md, ROADMAP.md, ROUTER.md, SKILL.md, THIRD-PARTY-NOTICES, app/, assets/, benchmark/, changelog/, feature-catalog/, local-settings.example.json, local-skills/, manual-testing-playbook/, references/, scripts/, specs/, tests/
```

Live re-measurement at the move head 497192fa on 2026-12-21 found one deviation from the planning counts: the root agent skill held 111 tracked files, not the 112 measured at planning head cec9c84c, because `eb465e95` removed Time Turner and Vidshots and deleted `manual-testing-playbook/safety/time-turner-request.md` before this child ran. The code skill held 34 files as planned. The move therefore moved 111 and 34 files, and the code folder holds 35 tracked files at the close head because the rename commit added `changelog/v0.1.1.0.md` as R-004 requires. Every operational count in this packet and in the done-check names the live numbers.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Move the repository-root agent skill into `sk-cli--skilled-transcriber/` with `git mv`, preserving history and the internal layout: `SKILL.md`, `ROUTER.md`, `references/` (23 files), `assets/` (6 files), `benchmark/` (2 files), `changelog/` (13 files), `feature-catalog/` (19 files), `manual-testing-playbook/` (31 files), `local-settings.example.json`, `tests/` (5 files), the eight library scripts `scripts/collect_meetings.py`, `scripts/export_notes.py`, `scripts/file_new_meeting.py`, `scripts/move_meetings.py`, `scripts/render_summary.py`, `scripts/resummarize_meetings.py`, `scripts/status.sh` and `scripts/vocabulary.py`, and `scripts/README.md`, 111 tracked files in total.
- Move `local-skills/local-skilled-transcriber/` to `sk-code--skilled-transcriber/` at the repository root with `git mv`, preserving all 34 files and history, and remove the empty `local-skills/` folder.
- Rename the root agent skill `sk-oldname-meetings` to `sk-cli-skilled-transcriber`: set `name: sk-cli-skilled-transcriber` in `sk-cli--skilled-transcriber/SKILL.md`, update its keywords and prose, update `ROUTER.md` frontmatter and prose, the titles, frontmatter and prose of `feature-catalog/feature-catalog.md`, `manual-testing-playbook/manual-testing-playbook.md`, `benchmark/README.md`, `benchmark/reports/README.md`, `references/README.md`, `changelog/README.md`, `AGENTS.md`, `README.md`, the dated historical rows in `sk-cli--skilled-transcriber/references/history-and-open-items.md`, and every other active mention outside existing changelog entries.
- Update the runtime skill links in `app/native/sources/native-app/agent-terminal-folder-preparer.swift` and `app/native/tests/transcriber-tests/agent-terminal-folder-preparer-tests.swift`: `skillName` becomes `sk-cli-skilled-transcriber`, the guide text names the skill `sk-cli-skilled-transcriber`, and the links `.claude/skills/sk-cli-skilled-transcriber`, `.opencode/skills/sk-cli-skilled-transcriber` and `.pi/skills/sk-cli-skilled-transcriber` point at the `sk-cli--skilled-transcriber` folder.
- Rename the code skill `local-skilled-transcriber` to `sk-code-skilled-transcriber`: set `name: sk-code-skilled-transcriber` and version `0.1.1.0` in `sk-code--skilled-transcriber/SKILL.md`, set `skill_id: sk-code-skilled-transcriber` in `sk-code--skilled-transcriber/graph-metadata.json`, update its path markers and content markers to the final renamed app (`app/native/`, `native/`, `scripts/checks/`, `scripts/app.sh`, `app/maintenance/`, `transcriber-cli`, renamed modules and design-system types, `TEST_FILTERS`), update its README, benchmark docs, changelog README, manual-testing-playbook scenarios and references, add `sk-code--skilled-transcriber/changelog/v0.1.1.0.md` and update the 17 referencing files outside `specs/` to the new path and name.
- Update every tracked file outside `specs/` that names a moved skill path or relative link: `README.md` skill links, `AGENTS.md`, `app/AGENTS.md`, `app/CONTRIBUTING.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/database-schema.md`, app docs, catalogs and references, `sk-code--skilled-transcriber` docs, the moved skill docs whose relative links climb to the repository root, and the moved `sk-cli--skilled-transcriber/scripts/README.md`. Existing changelog entries keep old skill names as dated history until child 010 scrubs them.
- Update the moved library scripts and tests so they still resolve their sibling files and the repository-root paths after the move: `export_notes.py` keeps `meeting-notes/` at the repository root and reads `assets/export-footer.txt` from the skill folder, `file_new_meeting.py` keeps `local-settings.json` at the repository root, `status.sh` names the new hook and export paths, `scripts/README.md` links resolve, and the tests under `sk-cli--skilled-transcriber/tests/` pass unchanged in meaning.
- Update the GitHub workflow paths that run the skill tests or name a moved skill path: `.github/workflows/*.yml` path filters, working directories and commands move from root skill paths or `tests/` to `sk-cli--skilled-transcriber/**` and `sk-cli--skilled-transcriber/tests/`, while the checker workflows stay pointed at `scripts/checks` after child 001. Record the audit and every before and after path in `PKT/scratch/workflow-paths.md`.
- Record the parent-repo changes in `PKT/scratch/parent-repo-renames.md`: the `AI Systems/AGENTS.md` skill name line, the `.claude/skills/`, `.opencode/skills/` and `.pi/skills/` links in the parent repos that must point at the `sk-cli--skilled-transcriber` folder instead of the repository root, and the shared `Skilled/.skilled/skills/local-skilled-transcriber` symlink that becomes `Skilled/.skilled/skills/sk-code-skilled-transcriber` pointing at the `sk-code--skilled-transcriber` folder. The parent repos are outside this repository and are listed only.
- Re-run the code skill's own advisor-route playbook scenario `sk-code--skilled-transcriber/manual-testing-playbook/routing/MU-002-advisor-route.md` under the new name and path, record the scenario id, command or route run, verdict `PASS`, evidence output path and date in `PKT/scratch/advisor-route-rerun.md`, and add a dated 2026-12-20 timeline entry for the move and rename in `sk-cli--skilled-transcriber/references/history-and-open-items.md`.
- Leave the repository root with only repository-level paths: `README.md`, `LICENSE`, `NOTICE`, `THIRD-PARTY-NOTICES`, `ROADMAP.md`, `AGENTS.md`, `.github/`, `.gitignore`, `app/`, `specs/`, `scripts/app.sh`, `scripts/gate-config.sh`, `scripts/check_licenses.sh`, `scripts/checks/` and the two root skill folders `sk-cli--skilled-transcriber/` and `sk-code--skilled-transcriber/`.

### Root path classification

Every repository-root path is classified here with its destination after 116 and the reason. `sk-cli--skilled-transcriber/` and `sk-code--skilled-transcriber/` are the two new root skill folders.

| Root path | Destination after 116 | Reason |
|-----------|-----------------------|--------|
| `.github/` | Stays at `.github/` | Repository CI workflows, pull request template and dependabot configuration are repository plumbing and serve neither skill |
| `.gitignore` | Stays at `.gitignore` | Repository ignore rules for local settings, exports, databases and runtime links belong to the repository |
| `.skilled` | Stays at `.skilled` | Untracked, git-ignored local harness symlink, never part of either skill |
| `AGENTS.md` | Stays at `AGENTS.md` | Repository-level agent instructions and entry pointer for this repository, listed as root-level in the target layout |
| `LICENSE` | Stays at `LICENSE` | Project licence for the repository |
| `NOTICE` | Stays at `NOTICE` | Repository notice file |
| `README.md` | Stays at `README.md` | Repository front page. Its skill links are updated to the new skill folder paths |
| `ROADMAP.md` | Stays at `ROADMAP.md` | Repository roadmap |
| `ROUTER.md` | `sk-cli--skilled-transcriber/ROUTER.md` | Skill router that tells an AI which skill references to load |
| `SKILL.md` | `sk-cli--skilled-transcriber/SKILL.md` | Definition of the agent skill that teaches an AI to run the CLI and the app |
| `THIRD-PARTY-NOTICES` | Stays at `THIRD-PARTY-NOTICES` | Repository licence and notice compliance file |
| `app/` | Stays at `app/` | Application source tree |
| `assets/` | `sk-cli--skilled-transcriber/assets/` | Config snapshots, checklists and templates the agent skill uses |
| `benchmark/` | `sk-cli--skilled-transcriber/benchmark/` | Benchmark docs and reports for the agent skill |
| `changelog/` | `sk-cli--skilled-transcriber/changelog/` | Release notes for the agent skill |
| `feature-catalog/` | `sk-cli--skilled-transcriber/feature-catalog/` | Catalog of what the agent skill does |
| `local-settings.example.json` | `sk-cli--skilled-transcriber/local-settings.example.json` | Example of the operator settings file the agent skill reads |
| `local-skills/` | Removed. Its child `local-skills/local-skilled-transcriber/` moves to `sk-code--skilled-transcriber/` | The operator said the code skill does not need the `local-skills` folder and both skill folders can live in root |
| `manual-testing-playbook/` | `sk-cli--skilled-transcriber/manual-testing-playbook/` | Manual testing playbook for the agent skill |
| `references/` | `sk-cli--skilled-transcriber/references/` | Operating references the agent skill loads by topic |
| `scripts/` | Split. Repository scripts stay at `scripts/`, library scripts and their README move to `sk-cli--skilled-transcriber/scripts/` | Build and repository check scripts are repository plumbing, library helpers teach running the CLI and app and move with the agent skill. See the member table below |
| `specs/` | Stays at `specs/` | Spec packets and build history for the repository |
| `tests/` | `sk-cli--skilled-transcriber/tests/` | Unit tests of the agent skill library scripts |

The `scripts/` folder member classification follows. Child 001 creates `scripts/checks/` and `scripts/gate-config.sh` at the root and keeps `scripts/app.sh` there.

| Path under `scripts/` | Destination after 116 | Reason |
|----------------------|-----------------------|--------|
| `scripts/README.md` | `sk-cli--skilled-transcriber/scripts/README.md` | Documents the skill library scripts and links `../SKILL.md` and `../references/` inside the skill |
| `scripts/check_licenses.sh` | Stays at `scripts/check_licenses.sh` | Repository licence and notice check |
| `scripts/collect_meetings.py` | `sk-cli--skilled-transcriber/scripts/collect_meetings.py` | Library helper that collects meetings for recaps and filing |
| `scripts/export_notes.py` | `sk-cli--skilled-transcriber/scripts/export_notes.py` | Library helper that moves and rewrites meeting notes exports |
| `scripts/file_new_meeting.py` | `sk-cli--skilled-transcriber/scripts/file_new_meeting.py` | Post-meeting filing hook run by the app for the skill |
| `scripts/fork.sh` | `scripts/app.sh` under child 001, stays at root | App build wrapper, repository plumbing |
| `scripts/move_meetings.py` | `sk-cli--skilled-transcriber/scripts/move_meetings.py` | Guarded folder move helper used by the skill |
| `scripts/render_summary.py` | `sk-cli--skilled-transcriber/scripts/render_summary.py` | Summary renderer helper used by the skill |
| `scripts/resummarize_meetings.py` | `sk-cli--skilled-transcriber/scripts/resummarize_meetings.py` | Batch re-summarize helper used by the skill |
| `scripts/status.sh` | `sk-cli--skilled-transcriber/scripts/status.sh` | Library status check the skill runs first |
| `scripts/vocabulary.py` | `sk-cli--skilled-transcriber/scripts/vocabulary.py` | Vocabulary helper used by the skill |
| `scripts/checks/` | Stays at `scripts/checks/` after child 001 | Repository script checkers and their 119 tests |
| `scripts/gate-config.sh` | Stays at `scripts/gate-config.sh` after child 001 | Shared package path and test filter definition for repository gates |

### Out of Scope

- Renaming app source paths, Swift symbols, modules or identifiers beyond the runtime skill name and link literals in `agent-terminal-folder-preparer.swift` and its test. Children 002 to 005 own those renames and their `app/native` names are inputs to this child.
- Rewriting old skill names or paths inside existing changelog entries and closed specs as history. Child 010 owns the whole-tree deterministic scrub of every remaining mention.
- Changing skill behavior beyond the path, name, link and script path-resolution updates this child needs.
- Editing the parent repository, creating symlinks outside this repository or creating the parent-repo links here. This child only writes `PKT/scratch/parent-repo-renames.md`.
- Pushing, installing or uploading anything from the lane.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `SKILL.md`, `ROUTER.md`, `references/`, `assets/`, `benchmark/`, `changelog/`, `feature-catalog/`, `manual-testing-playbook/`, `local-settings.example.json`, `tests/`, the eight library scripts in `scripts/` and `scripts/README.md` | Move | 111 tracked files move to `sk-cli--skilled-transcriber/` with `git mv`, internal layout preserved |
| `local-skills/local-skilled-transcriber/` to `sk-code--skilled-transcriber/` | Move | 34 tracked files move to the repository root with `git mv`, `local-skills/` removed |
| `sk-cli--skilled-transcriber/SKILL.md`, `ROUTER.md`, `references/README.md`, `references/history-and-open-items.md`, `feature-catalog/feature-catalog.md`, `manual-testing-playbook/manual-testing-playbook.md`, `benchmark/README.md`, `benchmark/reports/README.md`, `changelog/README.md` | Modify | Root agent skill renamed to `sk-cli-skilled-transcriber` in frontmatter, titles, trigger phrases and prose |
| `sk-code--skilled-transcriber/SKILL.md`, `graph-metadata.json`, `README.md`, `benchmark/README.md`, `benchmark/reports/README.md`, `changelog/README.md`, `changelog/v0.1.1.0.md`, `manual-testing-playbook/`, `references/`, `assets/` | Modify/Create | Code skill renamed to `sk-code-skilled-transcriber`, version `0.1.1.0`, updated markers, docs and the dated changelog entry |
| `app/native/sources/native-app/agent-terminal-folder-preparer.swift`, `app/native/tests/transcriber-tests/agent-terminal-folder-preparer-tests.swift` | Modify | Runtime skill name and links become `sk-cli-skilled-transcriber` and point at its folder |
| `README.md`, `AGENTS.md`, `app/AGENTS.md`, `app/CONTRIBUTING.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/database-schema.md`, app docs, catalogs, playbooks, references and moved skill docs | Modify | Every referencing file uses the new skill paths, names and resolving relative links. The root README skill links point into `sk-cli--skilled-transcriber/` |
| `sk-cli--skilled-transcriber/scripts/export_notes.py`, `file_new_meeting.py`, `status.sh`, `README.md`, `sk-cli--skilled-transcriber/tests/` | Modify | Repository-root path resolution and sibling paths stay correct after the move and the tests keep passing |
| `.github/workflows/*.yml`, `.github/PULL_REQUEST_TEMPLATE.md` | Modify | Workflow paths that run the skill tests or name a moved skill path point at the new folders |
| `PKT/scratch/parent-repo-renames.md`, `PKT/scratch/advisor-route-rerun.md`, `PKT/scratch/workflow-paths.md`, `PKT/scratch/marker-check.md` | Create at build | Parent-repo rename list with the runtime link destinations, advisor-route evidence, workflow path audit and marker check evidence under the ignored packet scratch root |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Verification | Priority |
|----|-------------|--------------|----------|
| R-001 | Move the repository-root agent skill into `sk-cli--skilled-transcriber/` with `git mv`, keeping 111 tracked files and history: `SKILL.md`, `ROUTER.md`, `references/` (23 files), `assets/` (6 files), `benchmark/` (2 files), `changelog/` (13 files), `feature-catalog/` (19 files), `manual-testing-playbook/` (31 files), `local-settings.example.json`, `tests/` (5 files), the eight library scripts `collect_meetings.py`, `export_notes.py`, `file_new_meeting.py`, `move_meetings.py`, `render_summary.py`, `resummarize_meetings.py`, `status.sh` and `vocabulary.py` and `scripts/README.md`. The internal layout and relative paths among those files stay the same. | `test -f sk-cli--skilled-transcriber/SKILL.md && test -f sk-cli--skilled-transcriber/ROUTER.md && test -f sk-cli--skilled-transcriber/local-settings.example.json && test -d sk-cli--skilled-transcriber/references && test -d sk-cli--skilled-transcriber/assets && test -d sk-cli--skilled-transcriber/benchmark && test -d sk-cli--skilled-transcriber/changelog && test -d sk-cli--skilled-transcriber/feature-catalog && test -d sk-cli--skilled-transcriber/manual-testing-playbook && test -d sk-cli--skilled-transcriber/scripts && test -d sk-cli--skilled-transcriber/tests && test "$(git ls-files sk-cli--skilled-transcriber \| wc -l \| tr -d ' ')" = 111 && test ! -e SKILL.md && test ! -e ROUTER.md && test ! -e references && test ! -e assets && test ! -e benchmark && test ! -e changelog && test ! -e feature-catalog && test ! -e manual-testing-playbook && test ! -e local-settings.example.json && test ! -e tests && test ! -e scripts/README.md && test "$(git log --follow --oneline -- sk-cli--skilled-transcriber/SKILL.md \| wc -l \| tr -d ' ')" -ge 2` exits 0 | P0 |
| R-002 | Move `local-skills/local-skilled-transcriber/` to `sk-code--skilled-transcriber/` at the repository root with `git mv`, keeping all 34 tracked files and their history (35 tracked files at the close head after the rename added `changelog/v0.1.1.0.md`), and remove the empty `local-skills/` folder. The internal layout of the code skill stays the same. | `test -d sk-code--skilled-transcriber && test -f sk-code--skilled-transcriber/SKILL.md && test -f sk-code--skilled-transcriber/graph-metadata.json && test ! -e local-skills && test "$(git ls-files sk-code--skilled-transcriber \| wc -l \| tr -d ' ')" = 35 && test "$(git log --follow --oneline -- sk-code--skilled-transcriber/SKILL.md \| wc -l \| tr -d ' ')" -ge 2` exits 0 | P0 |
| R-003 | Rename the root agent skill `sk-oldname-meetings` to `sk-cli-skilled-transcriber` in `sk-cli--skilled-transcriber/SKILL.md` (`name: sk-cli-skilled-transcriber`), its keywords and prose, `ROUTER.md` frontmatter and prose, `feature-catalog/feature-catalog.md`, `manual-testing-playbook/manual-testing-playbook.md`, `benchmark/README.md`, `benchmark/reports/README.md`, `references/README.md`, `changelog/README.md`, `AGENTS.md`, `README.md`, the dated historical rows in `sk-cli--skilled-transcriber/references/history-and-open-items.md` and every other active mention outside existing changelog entries. Update the runtime skill links in `agent-terminal-folder-preparer.swift` and its test: `skillName` is `sk-cli-skilled-transcriber` and the links are `.claude/skills/sk-cli-skilled-transcriber`, `.opencode/skills/sk-cli-skilled-transcriber` and `.pi/skills/sk-cli-skilled-transcriber` pointing at the `sk-cli--skilled-transcriber` folder. | `grep -q '^name: sk-cli-skilled-transcriber$' sk-cli--skilled-transcriber/SKILL.md && ! git grep -q 'sk-oldname-meetings' -- ':!specs' ':!*/changelog/*' && grep -q 'sk-cli-skilled-transcriber' app/native/sources/native-app/agent-terminal-folder-preparer.swift && grep -q '\.claude/skills/sk-cli-skilled-transcriber' app/native/tests/transcriber-tests/agent-terminal-folder-preparer-tests.swift && grep -q '\.opencode/skills/sk-cli-skilled-transcriber' app/native/tests/transcriber-tests/agent-terminal-folder-preparer-tests.swift && grep -q '\.pi/skills/sk-cli-skilled-transcriber' app/native/tests/transcriber-tests/agent-terminal-folder-preparer-tests.swift && grep -q 'Suite "Agent terminal folder preparer" passed' PKT/scratch/gate1.log && grep -q 'Suite "Agent terminal folder preparer" passed' PKT/scratch/gate2.log` exits 0 | P0 |
| R-004 | Rename the code skill `local-skilled-transcriber` to `sk-code-skilled-transcriber`: set `name: sk-code-skilled-transcriber` and version `0.1.1.0` in `sk-code--skilled-transcriber/SKILL.md`, set `skill_id: sk-code-skilled-transcriber` in `sk-code--skilled-transcriber/graph-metadata.json`, update keywords, trigger phrases, domains and descriptions, add `sk-code--skilled-transcriber/changelog/v0.1.1.0.md` with the dated 2026-12-20 rename entry, update its `changelog/README.md` and update every one of the 17 tracked files that names `local-skilled-transcriber` outside `specs/` to the new path `sk-code--skilled-transcriber/` and name. | `grep -q '^name: sk-code-skilled-transcriber$' sk-code--skilled-transcriber/SKILL.md && grep -q '^version: 0.1.1.0$' sk-code--skilled-transcriber/SKILL.md && test -s sk-code--skilled-transcriber/changelog/v0.1.1.0.md && rg -q 'v0.1.1.0' sk-code--skilled-transcriber/changelog/README.md && python3 -m json.tool sk-code--skilled-transcriber/graph-metadata.json >/dev/null && grep -q '"skill_id": "sk-code-skilled-transcriber"' sk-code--skilled-transcriber/graph-metadata.json && ! git grep -q 'local-skilled-transcriber' -- ':!specs' ':!*/changelog/*'` exits 0 | P0 |
| R-005 | Update every tracked file outside `specs/` that names a moved skill path or relative link: the root `README.md` skill links (`Skill`, `Router`, `User Guide`, `CLI capabilities`, `system map`, reference links and the skill changelog link), `AGENTS.md`, `app/AGENTS.md`, `app/CONTRIBUTING.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/database-schema.md`, app docs, catalogs, playbooks and references, the moved skill docs whose relative links climb to the repository root and `sk-cli--skilled-transcriber/scripts/README.md`. No active file outside `specs/` keeps `local-skills/` or a root-relative moved library script or library README path. | `! git grep -q 'local-skills' -- ':!specs' ':!*/changelog/*' && ! git grep -qE '(^\|[[:space:]`(])scripts/(collect_meetings\|export_notes\|file_new_meeting\|move_meetings\|render_summary\|resummarize_meetings\|vocabulary)\.py\|(^\|[[:space:]`(])scripts/status\.sh\|(^\|[[:space:]`(])scripts/README\.md' -- ':!specs' ':!*/changelog/*' && grep -q 'sk-cli--skilled-transcriber/SKILL.md' README.md && grep -q 'sk-cli--skilled-transcriber/references/user-guide.md' README.md && python3 -I PKT/scratch/check-links.py` exits 0 and the link check prints `broken=0` | P0 |
| R-006 | Update `sk-code--skilled-transcriber/graph-metadata.json` path markers and content markers to the final renamed app: `app/native/`, `native/`, `scripts/checks/`, `scripts/app.sh`, `app/maintenance/`, `transcriber-cli`, the renamed module and design-system type names and `TEST_FILTERS`. Remove `oldname-native/`, `ai-elements-swift/`, `cotypist-input-method/` root marker, `oldname-xcode/`, `scripts/fork.sh` and `local-skilled-transcriber` old markers. Keep surface detection working with the new names and add a documented marker check showing a fresh repo matches and an unrelated Swift repository does not. | `! rg -n 'oldname-native\|ai-elements-swift\|cotypist-input-method\|oldname-xcode\|scripts/fork\.sh\|local-skilled-transcriber' sk-code--skilled-transcriber/graph-metadata.json && rg -q '"app/native/"' sk-code--skilled-transcriber/graph-metadata.json && rg -q '"scripts/checks/"' sk-code--skilled-transcriber/graph-metadata.json && rg -q '"scripts/app.sh"' sk-code--skilled-transcriber/graph-metadata.json && rg -q '"transcriber-cli"' sk-code--skilled-transcriber/graph-metadata.json && python3 -m json.tool sk-code--skilled-transcriber/graph-metadata.json >/dev/null && test -s PKT/scratch/marker-check.md && grep -q 'fresh=matched' PKT/scratch/marker-check.md && grep -q 'unrelated=rejected' PKT/scratch/marker-check.md` exits 0 | P0 |
| R-007 | Update the moved library scripts, tests and README for the new layout so they keep resolving the repository root and their sibling files: `sk-cli--skilled-transcriber/scripts/export_notes.py` keeps `meeting-notes/` at the repository root and reads `assets/export-footer.txt` inside `sk-cli--skilled-transcriber/`, `sk-cli--skilled-transcriber/scripts/file_new_meeting.py` keeps `local-settings.json` at the repository root, `sk-cli--skilled-transcriber/scripts/status.sh` names the new hook path and the repository-root `meeting-notes/`, `sk-cli--skilled-transcriber/scripts/README.md` links resolve, and the tests under `sk-cli--skilled-transcriber/tests/` pass with unchanged meaning. | `python3 -I -m unittest discover -s sk-cli--skilled-transcriber/tests -p 'test_*.py' && bash -n sk-cli--skilled-transcriber/scripts/status.sh && python3 -I -m py_compile sk-cli--skilled-transcriber/scripts/collect_meetings.py sk-cli--skilled-transcriber/scripts/export_notes.py sk-cli--skilled-transcriber/scripts/file_new_meeting.py sk-cli--skilled-transcriber/scripts/move_meetings.py sk-cli--skilled-transcriber/scripts/render_summary.py sk-cli--skilled-transcriber/scripts/resummarize_meetings.py sk-cli--skilled-transcriber/scripts/vocabulary.py && python3 -I sk-cli--skilled-transcriber/scripts/file_new_meeting.py --help >/dev/null && python3 -I sk-cli--skilled-transcriber/scripts/vocabulary.py --help >/dev/null && grep -q 'sk-cli--skilled-transcriber/scripts/file_new_meeting.py' sk-cli--skilled-transcriber/scripts/status.sh && grep -q 'sk-cli-skilled-transcriber' sk-cli--skilled-transcriber/scripts/README.md` exits 0 | P0 |
| R-008 | Update the GitHub workflow paths that run the skill tests or name a moved skill path. `.github/workflows/*.yml` path filters, working directories and commands that name a moved skill path or run the skill library tests point at `sk-cli--skilled-transcriber/**` and `sk-cli--skilled-transcriber/tests/`, while the checker workflows stay at `scripts/checks` after child 001. Record the audit and every before and after path in `PKT/scratch/workflow-paths.md`. | `test -s PKT/scratch/workflow-paths.md && ! rg -n 'sk-oldname-meetings\|local-skilled-transcriber\|local-skills\|(^\|[^a-z-])tests/' .github && ruby -ryaml -e 'ARGV.each { \|f\| YAML.load_file(f) }' .github/workflows/*.yml` exits 0 | P0 |
| R-009 | Record the parent-repo changes in `PKT/scratch/parent-repo-renames.md`: the `AI Systems/AGENTS.md` skill name line, the `.claude/skills/`, `.opencode/skills/` and `.pi/skills/` links in the parent repos that must point at the `sk-cli--skilled-transcriber` folder instead of the repository root and link names `sk-cli-skilled-transcriber`, and the shared `Skilled/.skilled/skills/local-skilled-transcriber` symlink that becomes `Skilled/.skilled/skills/sk-code-skilled-transcriber` pointing at the `sk-code--skilled-transcriber` folder. The parent repos are never edited in this lane. | `test -s PKT/scratch/parent-repo-renames.md && grep -q '.claude/skills/sk-cli-skilled-transcriber' PKT/scratch/parent-repo-renames.md && grep -q '.opencode/skills/sk-cli-skilled-transcriber' PKT/scratch/parent-repo-renames.md && grep -q '.pi/skills/sk-cli-skilled-transcriber' PKT/scratch/parent-repo-renames.md && grep -q 'sk-cli--skilled-transcriber folder' PKT/scratch/parent-repo-renames.md && grep -q 'instead of the repo root' PKT/scratch/parent-repo-renames.md && grep -q 'sk-code-skilled-transcriber' PKT/scratch/parent-repo-renames.md` exits 0 | P0 |
| R-010 | Re-run the code skill's own advisor-route playbook scenario `sk-code--skilled-transcriber/manual-testing-playbook/routing/MU-002-advisor-route.md` under the new name and path, and record the scenario id, command or route run, verdict `PASS`, evidence output path and date in `PKT/scratch/advisor-route-rerun.md`. Update the MU-001, MU-002 and MU-003 scenario paths and expectations to `sk-code--skilled-transcriber/` and add a dated 2026-12-20 timeline entry in `sk-cli--skilled-transcriber/references/history-and-open-items.md` for the move and rename. | `test -s PKT/scratch/advisor-route-rerun.md && grep -q 'MU-002' PKT/scratch/advisor-route-rerun.md && grep -q 'PASS' PKT/scratch/advisor-route-rerun.md && rg -q '2026-12-20.*sk-code-skilled-transcriber' sk-cli--skilled-transcriber/references/history-and-open-items.md && grep -q 'sk-code-skilled-transcriber' sk-code--skilled-transcriber/manual-testing-playbook/routing/MU-002-advisor-route.md` exits 0 | P0 |
| R-011 | Leave the repository root with repository-level paths only and both skills in their root folders: no `SKILL.md`, `ROUTER.md`, `references/`, `assets/`, `benchmark/`, `changelog/`, `feature-catalog/`, `manual-testing-playbook/`, `local-settings.example.json`, `tests/`, `local-skills/` or `scripts/README.md` remains at the root, no library script remains under `scripts/`, and `scripts/app.sh`, `scripts/gate-config.sh`, `scripts/check_licenses.sh` and `scripts/checks/` remain. | `test ! -e SKILL.md && test ! -e ROUTER.md && test ! -e references && test ! -e assets && test ! -e benchmark && test ! -e changelog && test ! -e feature-catalog && test ! -e manual-testing-playbook && test ! -e local-settings.example.json && test ! -e tests && test ! -e local-skills && test ! -e scripts/README.md && test ! -e scripts/collect_meetings.py && test ! -e scripts/export_notes.py && test ! -e scripts/file_new_meeting.py && test ! -e scripts/move_meetings.py && test ! -e scripts/render_summary.py && test ! -e scripts/resummarize_meetings.py && test ! -e scripts/status.sh && test ! -e scripts/vocabulary.py && test -f scripts/app.sh && test -f scripts/gate-config.sh && test -f scripts/check_licenses.sh && test -d scripts/checks && test -d sk-cli--skilled-transcriber && test -d sk-code--skilled-transcriber` exits 0 | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `sk-cli--skilled-transcriber/` exists at the repository root with 111 tracked files moved by `git mv` and history kept, and the repository root has no `SKILL.md`, `ROUTER.md`, `references/`, `assets/`, `benchmark/`, `changelog/`, `feature-catalog/`, `manual-testing-playbook/`, `local-settings.example.json`, `tests/` or library scripts.
- **SC-002**: `sk-code--skilled-transcriber/` exists at the repository root with the 34 files moved by `git mv` plus the changelog entry the rename added (35 tracked files at the close head) and history kept, and `local-skills/` is gone.
- **SC-003**: The agent skill is named `sk-cli-skilled-transcriber` in its `SKILL.md`, router, catalog, playbook, benchmark docs, references, `AGENTS.md`, `README.md` and runtime skill links, and no active mention of `sk-oldname-meetings` remains outside existing changelog entries.
- **SC-004**: The code skill is named `sk-code-skilled-transcriber` in its `SKILL.md` and `graph-metadata.json`, version `0.1.1.0`, with a dated changelog entry and every referencing file updated, and no active mention of `local-skilled-transcriber` remains outside existing changelog entries.
- **SC-005**: Every referencing file uses the new skill paths, the root README skill links resolve, the moved skill docs relative links resolve, the moved library scripts keep the repository-root and sibling paths correct and the skill library tests pass.
- **SC-006**: The code skill graph metadata markers point at the final renamed app, match a fresh repo and reject an unrelated Swift repo.
- **SC-007**: The GitHub workflow paths that run the skill tests or name a moved skill path point at the new folders, and `scratch/parent-repo-renames.md` records the parent repo links pointing at the `sk-cli--skilled-transcriber` folder instead of the repository root.
- **SC-008**: The advisor-route scenario re-run is recorded with `PASS`, the dated timeline entry exists, strict validation prints `RESULT: PASSED`, both gates pass with equal counts at or above baseline and `scripts/done-check.sh` has no automated FAIL.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Old skill name or old path left in a doc, runtime link or graph metadata | High | Run the exact `git grep` scans in R-003, R-004 and R-005 and the link check in R-005, excluding only existing changelog history until child 010 scrubs it |
| Risk | A relative link inside the moved skill climbs one level too few after the move | High | Check every relative Markdown link in `sk-cli--skilled-transcriber`, `sk-code--skilled-transcriber`, the root README, AGENTS.md and changed app docs and record `broken=0` |
| Risk | Moved library scripts resolve `local-settings.json`, `meeting-notes/` or `assets/` from the wrong root | Medium | Update the path expressions in `export_notes.py`, `file_new_meeting.py` and `status.sh`, keep repository-root paths at the repository root and sibling skill paths inside `sk-cli--skilled-transcriber`, and run the tests under `sk-cli--skilled-transcriber/tests` |
| Risk | Runtime skill links keep the old name or point at the repository root | Medium | Update `agent-terminal-folder-preparer.swift` and its test to `sk-cli-skilled-transcriber` and the `sk-cli--skilled-transcriber` folder and check the suite line in both gate logs |
| Risk | Parent repo links keep pointing at the repository root | Medium | Record `.claude/skills`, `.opencode/skills` and `.pi/skills` destinations in `scratch/parent-repo-renames.md` for the orchestrator to apply at landing |
| Risk | A workflow path filter or command still names `tests/` or a moved skill path | Medium | Audit `.github/workflows/*.yml` in this child, update paths to `sk-cli--skilled-transcriber/tests/` and `sk-cli--skilled-transcriber/**`, parse the YAML and record `scratch/workflow-paths.md` |
| Risk | Historical mentions in existing changelog entries look like leftover hits | Low | Exclude `*/changelog/*` from the active scan and hand every historical mention to child 010 for the whole-tree scrub |
| Dependency | Children 002 to 005 | Green before this child | Build after 005 so app paths, symbols and wrapper names are final before runtime link and graph metadata updates |
| Dependency | Parent repo link updates | Operator or orchestrator applied at landing | This child lists the exact links and folders in `scratch/parent-repo-renames.md` and never edits the parent repo |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

### Target layout after child 006

```text
<repo root>
  .github/  .gitignore
  AGENTS.md  LICENSE  NOTICE  README.md  ROADMAP.md  THIRD-PARTY-NOTICES
  app/  specs/
  scripts/app.sh  scripts/gate-config.sh  scripts/check_licenses.sh  scripts/checks/
  sk-cli--skilled-transcriber/
    SKILL.md  ROUTER.md  local-settings.example.json
    references/ (23)  assets/ (6)  benchmark/ (2)  changelog/ (13)
    feature-catalog/ (19)  manual-testing-playbook/ (32)
    scripts/ (9 library files and README)  tests/ (5)
  sk-code--skilled-transcriber/
    SKILL.md  graph-metadata.json  README.md
    references/  assets/  benchmark/  changelog/  manual-testing-playbook/
```

`sk-cli--skilled-transcriber/` is the agent skill that teaches an AI to run the CLI and the app: its router, references, assets, benchmark docs, changelog, feature catalog, playbook, library scripts, tests and settings example move with it. `sk-code--skilled-transcriber/` is the code skill that teaches writing the app's code: its SKILL.md, graph metadata, references, checklists, templates, benchmark docs and changelog move with it. `local-skills/` disappears and the repository root keeps only repository-level files, the app, the specs and the app build and repository check scripts.

### Moves and renames

Every move uses `git mv` with pathspecs so history follows each file. No file body changes in the move commit except the relative link depths the move demands. The skill names then change in a separate reviewable commit: `sk-oldname-meetings` to `sk-cli-skilled-transcriber` in the agent skill files and active references, and `local-skilled-transcriber` to `sk-code-skilled-transcriber` in the code skill files and the 17 referencing files. Existing changelog entries of both skills stay as dated history until child 010 scrubs them.

### Relative links and the root README

Files inside `sk-cli--skilled-transcriber/` that linked a repository-root path with one `..` now climb one more level, for example `../app/...` becomes `../../app/...` and `../README.md` becomes `../../README.md`. Files inside the repository root that linked the skill with `SKILL.md`, `ROUTER.md` or `references/...` now link `sk-cli--skilled-transcriber/SKILL.md`, `sk-cli--skilled-transcriber/ROUTER.md` and `sk-cli--skilled-transcriber/references/...`. The root README skill links in sections 4, 6, 8 and 12 now resolve into `sk-cli--skilled-transcriber/`, including the Skill, Router, User Guide, CLI capabilities, system map, reference and skill changelog links. The root README stays the repository front page and is not moved. App docs that pointed at `../references/...` or `../SKILL.md` now point at `../sk-cli--skilled-transcriber/...` with matching relative depth. All changed relative Markdown links resolve and are recorded by `scratch/check-links.py` as `broken=0`.

### Runtime skill links and parent repos

`agent-terminal-folder-preparer.swift` names the skill in `skillName` and its `agentsGuide` text and creates links `.claude/skills/<skillName>`, `.opencode/skills/<skillName>` and `.pi/skills/<skillName>` pointing at the chosen skill folder. It becomes `sk-cli-skilled-transcriber` and the folder passed is the repository's `sk-cli--skilled-transcriber/` folder. Its test updates the three link paths and the SKILL.md fixture name. The parent repos are outside this repository: `scratch/parent-repo-renames.md` records that `.claude/skills`, `.opencode/skills` and `.pi/skills` links in the parent repos must point at the `sk-cli--skilled-transcriber` folder instead of the repository root, that their link names are `sk-cli-skilled-transcriber`, that the `AI Systems/AGENTS.md` skill line uses the new name, and that the shared `Skilled/.skilled/skills/local-skilled-transcriber` symlink becomes `Skilled/.skilled/skills/sk-code-skilled-transcriber` pointing at the root `sk-code--skilled-transcriber` folder.

### Library scripts, tests and README after the move

The moved skill preserves sibling layout: `sk-cli--skilled-transcriber/scripts/`, `sk-cli--skilled-transcriber/tests/`, `sk-cli--skilled-transcriber/assets/` and `sk-cli--skilled-transcriber/local-settings.example.json` keep the same relative positions they had at the repository root, so the tests' `ROOT = Path(__file__).resolve().parent.parent` resolves to the skill root and finds `assets/export-footer.txt`, `local-settings.example.json` and `scripts/`. The three scripts that climbed to the repository root update their path expressions: `export_notes.py` keeps `DEFAULT_OUT` at repository-root `meeting-notes/` and reads `assets/export-footer.txt` from the skill root, `file_new_meeting.py` keeps `local-settings.json` at the repository root, and `status.sh` computes the hook path inside the skill and the export folder at the repository root. `scripts/README.md` links inside the skill still resolve and its root app-script references point at `../../scripts/app.sh`, `../../scripts/check_licenses.sh` and `../../scripts/checks/README.md`.

### GitHub workflow paths

`.github/workflows/*.yml` runs the repository checks and, when a workflow names the skill library tests or a moved skill path, must point at the new layout. Child 001 already moved the checker working directories and triggers to `scripts/checks` and child 002 updated the app path triggers. This child updates every path filter, working directory or run command that names `tests/`, a moved skill folder or a root skill file so it points at `sk-cli--skilled-transcriber/**` or `sk-cli--skilled-transcriber/tests/`, leaves the checker workflows at `scripts/checks`, keeps `.github/PULL_REQUEST_TEMPLATE.md` commands current, validates the YAML and records the audit in `scratch/workflow-paths.md`.

### Rollback

Revert the two or more local commits of this child in reverse order on branch `identity`: the code skill moves back to `local-skills/local-skilled-transcriber/`, the agent skill files move back to the repository root, the rename edits in docs and runtime links revert and the original names return. No app data changes and the pre-116 reference and scratch evidence stay. Nothing is pushed or installed from the lane.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. The two root skill folder names are exactly `sk-cli--skilled-transcriber/` and `sk-code--skilled-transcriber/` (two hyphens after the prefix), per the operator decisions of 2026-12-21, while the `name:` field in each `SKILL.md` stays `sk-cli-skilled-transcriber` and `sk-code-skilled-transcriber` (single hyphens, valid under the Agent Skills name rule). The mismatch between the folder name and the name field is deliberate, per the operator's "Just folder name is enough tho", and the runtime skill links use the single-hyphen name while pointing at the double-hyphen folder. `local-skills/` is removed.
2. The agent skill's `SKILL.md` version stays `0.1.11.0` while its name changes to `sk-cli-skilled-transcriber`, and the code skill version bumps from `0.1.0.0` to `0.1.1.0` with changelog file `sk-code--skilled-transcriber/changelog/v0.1.1.0.md`.
3. The code skill keeps its internal reference, checklist, template, benchmark and playbook layout, only names, paths, markers and commands change.
4. Old-name entries in existing changelog files of both skills stay as dated history and child 010 scrubs them. Active docs and dated timeline rows use the new names.
5. `MU-002-advisor-route.md` is the advisor-route scenario. If `MU-001-workspace-surface-routing.md` is the active route in the landed playbook, run both and record both results.
6. The parent repos are never edited in this lane. `scratch/parent-repo-renames.md` lists every external link and line for the orchestrator to apply at landing.
7. `scripts/README.md` moves with the skill library scripts because it documents them and links `../SKILL.md` and `../references/`. The repository-root `scripts/` keeps only the build and repository check scripts.
8. The root `LICENSE` stays untouched. Skill docs that link `../README.md` now link the repository root README with the extra relative climb.

Open questions for the operator: none blocking.
<!-- /ANCHOR:questions -->
