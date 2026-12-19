---
title: "Acceptance Criteria: rename local code skill"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, waived or superseded."
trigger_phrases:
  - "rename local code skill acceptance criteria"
  - "identity cleanup rename local code skill acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: rename local code skill

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/116-identity-cleanup/006-rename-local-code-skill` |
| **Level** | 2 |
| **Status** | Planned: child planned in the identity lane on 2026-12-19, build not started |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, tests and command outputs named below, all pending the build |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the tree at the child predecessor head, When the change and its verification run, Then Rename the folder with `git mv local-skills/local-skilled-transcriber local-skills/sk-code-skilled-transcriber`. All 34 files stay present with history. `test ! -e local-skills/local-skilled-transcriber` and `test -d local-skills/sk-code-skilled-transcriber` pass. Set `name: sk-code-skilled-transcriber` in `SKILL.md` and `skill_id: sk-code-skilled-transcriber` in `graph-metadata.json`. Bump the skill version to `0.1.1.0` and update descriptions, keywords and trigger phrases to the new name. | `test ! -e local-skills/local-skilled-transcriber`, `grep -q '^name: sk-code-skilled-transcriber$' local-skills/sk-code-skilled-transcriber/SKILL.md`, `python3 -c 'import json; print(json.load(open("local-skills/sk-code-skilled-transcrib... | Unmet | - |
| AC-002 | R-002 | Given the tree at the child predecessor head, When the change and its verification run, Then Update `graph-metadata.json` path markers and content markers to the final renamed app: `app/native/`, `native/`, `scripts/checks/`, `scripts/app.sh`, `app/maintenance/`, `transcriber-cli`, the renamed module and design-system type names and `TEST_FILTERS`. Remove `muesli-native/`, `ai-elements-swift/`, `cotypist-input-method/` root marker and `muesli-xcode/` old markers. Keep surface detection working with the new names and add a marker test or documented check showing a fresh repo matches and an unrelated Swif... | `rg -n 'muesli-native\ | Unmet | - |
| AC-003 | R-003 | Given the tree at the child predecessor head, When the change and its verification run, Then Update every one of the 17 tracked files that names `local-skilled-transcriber` outside `specs/`: `app/AGENTS.md`, `app/CONTRIBUTING.md`, the relocated fork or maintenance README and checker README, `local-skills/sk-code-skilled-transcriber/benchmark/README.md`, `benchmark/reports/README.md`, `changelog/README.md`, `changelog/v0.1.0.0.md`, `manual-testing-playbook/manual-testing-playbook.md`, `manual-testing-playbook/routing/MU-001-workspace-surface-routing.md`, `manual-testing-playbook/routing/MU-002-advisor-ro... | `! git grep -q 'local-skilled-transcriber' -- ':!specs' ':!*/changelog/*'` exits 0, the loop search from `land-116` returns no hit, and all relative links in the renamed skill resolve | Unmet | - |
| AC-004 | R-004 | Given the tree at the child predecessor head, When the change and its verification run, Then Add `local-skills/sk-code-skilled-transcriber/changelog/v0.1.1.0.md` with a dated 2026-12-19 entry describing the rename from `local-skilled-transcriber` to `sk-code-skilled-transcriber`, the app path and type updates it carries and the proof commands. Update `changelog/README.md` and the known version references. The loop exclusion keeps old changelog history readable. | The new changelog file exists, its front matter parses, `rg -n 'v0.1.1.0' local-skills/sk-code-skilled-transcriber/changelog/README.md` finds it and `rg -n 'local-skilled-transcriber' local-skills/sk-code-skilled-transcriber/changelog/v0... | Unmet | - |
| AC-005 | R-005 | Given the tree at the child predecessor head, When the change and its verification run, Then Re-run the skill's own advisor-route playbook scenario `local-skills/sk-code-skilled-transcriber/manual-testing-playbook/routing/MU-002-advisor-route.md` under the new name and app paths. Record the scenario id, command or route run, verdict `PASS`, evidence output path and date in `scratch/advisor-route-rerun.md`. Record a dated 2026-12-19 timeline line in `references/history-and-open-items.md`. | `test -s scratch/advisor-route-rerun.md` exits 0, the file names `MU-002` and `PASS`, and `rg -n '2026-12-19.*sk-code-skilled-transcriber' references/history-and-open-items.md` prints one line | Unmet | - |
| AC-006 | R-005 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `scratch/done-check.log` | Unmet | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: No. The packet is planned and every build criterion is Unmet. Manual operator checks stay the operator to run after an install.
<!-- /ANCHOR:closure -->
