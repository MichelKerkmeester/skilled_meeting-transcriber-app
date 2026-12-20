---
title: "Checklist: rename local code skill"
description: "The working checklist for packet 116 child 006: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "rename local code skill checklist"
  - "identity cleanup rename local code skill checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: rename local code skill

One line per thing that must be true before packet 006 closes. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned and every box starts open. The work lands locally on the build lane, is never pushed or installed, and operator manual and installed-app checks stay for the operator.

## Requirements

- [ ] CHK-001 R-001: Rename the folder with `git mv local-skills/local-skilled-transcriber local-skills/sk-code-skilled-transcriber`. All 34 files stay present with history. `test ! -e local-skills/local-skilled-transcriber` and `test -d local-skills/sk-code-skilled-transcriber` pass. Set `name: sk-code-skilled-transcriber` in `SKILL.md` and `skill_id: sk-code-skilled-transcr... Met when built: `test ! -e local-skills/local-skilled-transcriber`, `grep -q '^name: sk-code-skilled-transcriber$' local-skills/sk-code-skilled-transcriber/SKILL.md`, `python3 -c 'import json; print(json.load(open....
- [ ] CHK-002 R-002: Update `graph-metadata.json` path markers and content markers to the final renamed app: `app/native/`, `native/`, `scripts/checks/`, `scripts/app.sh`, `app/maintenance/`, `transcriber-cli`, the renamed module and design-system type names and `TEST_FILTERS`. Remove `muesli-native/`, `ai-elements-swift/`, `cotypist-input-method/` root marker and `muesli-xco... Met when built: `rg -n 'muesli-native\.
- [ ] CHK-003 R-003: Update every one of the 17 tracked files that names `local-skilled-transcriber` outside `specs/`: `app/AGENTS.md`, `app/CONTRIBUTING.md`, the relocated fork or maintenance README and checker README, `local-skills/sk-code-skilled-transcriber/benchmark/README.md`, `benchmark/reports/README.md`, `changelog/README.md`, `changelog/v0.1.0.0.md`, `manual-testing... Met when built: `! git grep -q 'local-skilled-transcriber' -- ':!specs' ':!*/changelog/*'` exits 0, the loop search from `land-116` returns no hit, and all relative links in the renamed skill resolve.
- [ ] CHK-004 R-004: Add `local-skills/sk-code-skilled-transcriber/changelog/v0.1.1.0.md` with a dated 2026-12-19 entry describing the rename from `local-skilled-transcriber` to `sk-code-skilled-transcriber`, the app path and type updates it carries and the proof commands. Update `changelog/README.md` and the known version references. The loop exclusion keeps old changelog hi... Met when built: The new changelog file exists, its front matter parses, `rg -n 'v0.1.1.0' local-skills/sk-code-skilled-transcriber/changelog/README.md` finds it and `rg -n 'local-skilled-transcriber' local-skills/....
- [ ] CHK-005 R-005: Re-run the skill's own advisor-route playbook scenario `local-skills/sk-code-skilled-transcriber/manual-testing-playbook/routing/MU-002-advisor-route.md` under the new name and app paths. Record the scenario id, command or route run, verdict `PASS`, evidence output path and date in `scratch/advisor-route-rerun.md`. Record a dated 2026-12-19 timeline line... Met when built: `test -s scratch/advisor-route-rerun.md` exits 0, the file names `MU-002` and `PASS`, and `rg -n '2026-12-19.*sk-code-skilled-transcriber' references/history-and-open-items.md` prints one line.

## Build, gates and review

- [ ] CHK-201 [P0] Build prints its `ok` line with the stage bundle identity before child 007, no update feed, LocalVQE, maintenance settings and markers and Shortcuts metadata. Met when built: done-check build leg.
- [ ] CHK-202 [P0] Two full gate runs print zero failures and equal counts at or above the recorded baseline. Met when built: done-check gate leg.
- [ ] CHK-203 [P0] All 119 checker tests in `scripts/checks` pass. Met when built: done-check checker leg.
- [ ] CHK-204 [P0] `scripts/done-check.sh` has no automated FAIL and only operator manual rows stay open. Met when built: done-check leg.
- [ ] CHK-205 [P0] Strict validation with `--strict --no-recursive` prints `RESULT: PASSED`. Met when built: validator output.
- [ ] CHK-206 [P0] Code comments explain the durable why only and name no packet, task, requirement or acceptance id. Met when built: convention checker.
- [ ] CHK-207 [P1] Prose, docs, notes and copy contain no em dash and no semicolon. Met when built: prose scan.
- [ ] CHK-208 [P0] No push and no install happen in the lane, and no unrelated file changes. Met when built: `git status --porcelain` and diff inspection.
- [ ] CHK-209 [P0] Operator manual and installed-app checks stay unticked for the operator. Met when built: `scratch/manual.md`.
