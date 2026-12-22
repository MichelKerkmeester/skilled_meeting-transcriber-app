---
title: "Tasks: Phase 80: public-history-privacy-scan"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "public history privacy scan tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 80: public-history-privacy-scan

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |
| `[D]` | Waits on an operator decision |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`L` is logic and documentation work (DeepSeek). `W` is the later builder's work folder outside the repository. `R` is the repository root. The operator decides Q1 to Q9 and the option. The scan run of 2026-12-16 completed every task below and the closure of 2026-12-18 keeps them as the historical record. The work products named as `W/` lived in the git-ignored `scratch/` folder and are not in the fresh history. The tracked proof at closure is `fresh-tree-scan.md` with the adapted `scripts/done-check.sh` (`decision-record.md` ADR-004 to ADR-006).
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-0 -->
## Phase 0: Baseline and tool choice

- [x] T001 L Record the before-state: HEAD, branches, tags, remote refs and `git status --porcelain` (`W/baseline.txt`). Verify: the file names HEAD `154` commits on main, the worktree refs, zero tags and a clean status. Evidence 2026-12-16: HEAD had grown to 163 commits since planning, and the status held one modified file from a peer session, which the after-state matches.
- [x] T002 [D] L Answer Q1 to Q5 and record them in `spec.md` section 11 (`spec.md`). Verify: each question has a dated answer or accepted default, including the secret scanner install choice in Q1.
- [x] T003 L Create the temp output folder outside the repository and prove it is outside (`W/temp-path.txt`). Verify: the path starts with `${TMPDIR}` or another operator-approved location outside `R`.
- [x] T004 L Record tool and blocklist preconditions (`W/preconditions.txt`). Verify: `transcriber-cli` exists at `/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli`, and the approved scanner is installed outside the repository only after Q1 says yes.
<!-- /ANCHOR:phase-0 -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Read-only secret scan

- [x] T010 L Prove the secret scanner command on a temporary synthetic clone with a fake secret (`W/tool-check.txt`). Verify: the fake secret is reported and the repository is untouched.
- [x] T011 L Run the approved secret scanner read-only over all refs and the working tree, output to temp JSON outside the repository (`W/secrets-summary.txt`). Verify: exit status and rule counts are captured, commit ids are listed and no secret value is copied into `W/secrets-summary.txt`.
- [x] T012 L Check for any live secret hit and record rotation owner and status without the value (`W/rotation.txt`). Verify: if a live hit exists, rotation is marked first and no value appears in any tracked file.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Email, name, title and path scan

- [x] T020 L Build the temp blocklist at run time from `/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli speakers people` and `transcriber-cli meetings list` outside the repository (`W/blocklist/`). Verify: both temp files exist outside `R`, are unreadable in the report, and no blocklist word was written under `R`.
- [x] T021 L Run the email pattern over history, commit author and committer headers and the current tracked tree (`W/email-summary.txt`). Verify: counts, commit ids and triage classes are recorded; public GitHub noreply and `example.com` fixtures are classed harmless and personal addresses private.
- [x] T022 L Run the person, meeting title and company domain blocklist over every commit tree and the current tracked tree (`W/name-summary.txt`). Verify: counts and commit ids only are recorded, and zero raw names or titles appear.
- [x] T023 L Run the path and asset check for private local paths, screenshots and audio in history (`W/path-summary.txt`). Verify: count and commit ids only; known leads `aa87809`, `fad49d6` and the older history file titles are explicitly accounted for.
- [x] T024 L Delete or retain the temp blocklist per Q3 and record the choice (`W/blocklist-handling.txt`). Verify: no blocklist file exists under `R` and the temp path matches Q3.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Triage and sanitized report

- [x] T030 L Triage every finding group or row as private, harmless or operator review per `spec.md` section 5 (`W/triage.tsv`). Verify: every hit has one class; borderline rows name Q5.
- [x] T031 L Write the sanitized report with counts, commit ids, categories and role placeholders only (`W/sanitized-report.md`). Verify: the report follows the `specs/system/privacy-scan.md` shape sections 1 to 6 plus history columns.
- [x] T032 L Run the leak check over the sanitized report and packet files (`W/leak-check.txt`). Verify: searching for every blocklist term, email pattern, secret pattern and local home path returns zero matches.
- [x] T033 L Record the operator's answers to Q5 borderline rows and Q9 rotation (`spec.md` section 11). Verify: each has a dated answer or accepted default.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Operator decision

- [x] T040 [D] L Put Q6, Q7 and Q8 to the operator with the recommendation option (c) (`W/decision-brief.md`). Verify: the brief names options (a), (b) and (c), the recommendation reasons, force-push and clone impact, GitHub support request and the AI Systems mirror note.
- [x] T041 [D] L Record the dated operator choice and any go-ahead for backup, support request, force push, visibility change or fresh repository (`spec.md` section 6 and 11). Verify: no rewrite, archive, delete or repository change ran before the go-ahead.
- [x] T042 L Prepare the chosen option's checklist (`W/option-checklist.md`). Verify: for (b), backup mirror, restore test, ref list and GitHub support request are named; for (c), new repository name from 078 Q5, clean tree and old-repository handling are named; for (a), report and rotation note are named.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Verification and handoff

- [x] T050 L Re-run the before-state checks and compare (`W/after-state.txt`). Verify: `git status --porcelain`, HEAD, branches, tags and remotes match `W/baseline.txt` for the read-only scan.
- [x] T051 L Delete temporary scan output or record its local-only location per Q3 and Q4 (`W/temp-cleanup.txt`). Verify: no temp blocklist or raw hit file exists under `R`.
- [x] T052 L If option (b) or (c) was chosen and executed, run the post-change scan and backup restore proof (`W/post-change-scan.txt`). Verify: zero private hits in the new history and the backup restores on a scratch clone. The AI Systems mirror is unchanged without its own decision. Evidence 2026-12-16: not applicable at closure, because option (b) was chosen but has not run; this proof runs with the rewrite after its go-ahead. Closed as moot 2026-12-18: the rewrite is not needed after the repository restart gave the public repo fresh history (ADR-004) and the fresh-tree scan in `fresh-tree-scan.md` records the tracked proof (ADR-006).
- [x] T053 L Hand the report and decision to `078` for Q5 and repository naming and to `079` for release ordering (`W/handoff.txt`). Verify: the handoff names both packets and the chosen option with its date.
- [x] T054 L Validate this packet and close the criteria (`acceptance-criteria.md`). Verify: `validate.sh --strict` prints `RESULT: PASSED` and every row is `Met`, `Waived` or `Superseded`.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every task above is `[x]`, and every row of `acceptance-criteria.md` is `Met`, `Waived` or `Superseded`.
- No scan, install, rewrite, archive, delete, visibility change or fresh repository ran before the operator's go-ahead.

Closure note, 2026-12-18 (recD lane): the packet closes on the fresh public history by operator decision Q004 in `decision-record.md`. The 2026-12-16 tasks above stay checked as the record of that run, while their `W/` work products in the git-ignored `scratch/` folder are not part of the fresh history (ADR-006). The option (b) rewrite and its post-change proof (T052) are closed as moot because the repository restart gave the public repo fresh history (ADR-004). At closure the fresh-tree scan of the 4041 tracked files at `4e1192f5` is recorded in `fresh-tree-scan.md`, including the seven colleague first names from `aa87809` (four match 0 files, three match 40 files in triage classes), the done-check is adapted to the fresh history (ADR-005) and `validate.sh --strict` prints `RESULT: PASSED`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Checklist: `checklist.md`. Closure gate: `acceptance-criteria.md`.
- Related packets: `078-fork-rebrand-and-sponsor-removal`, `079-public-release-and-licensing`.
- Prior scan: `specs/system/privacy-scan.md`.
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in `spec.md`
- [x] CHK-002 [P0] Technical approach defined in `plan.md`
- [x] CHK-003 [P1] Dependencies identified and the open questions recorded
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Scan is read-only and before and after git state match
- [x] CHK-011 [P0] The blocklist is built at run time outside the repository and never written to a tracked file
- [x] CHK-012 [P1] No raw person name, meeting title, email, secret value or local path enters a tracked file
- [x] CHK-013 [P1] No em dash, no packet id and no task id in a code comment
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Secret, email, person, meeting, path and asset scans each have counts and commit ids in the report
- [x] CHK-021 [P0] Every finding has one triage class and borderline rows name Q5
- [x] CHK-022 [P1] The sanitized report carries only counts, commit ids, categories and role placeholders
- [x] CHK-023 [P1] If option (b) or (c) executed, post-change scan shows zero private hits and backup restore passes (not triggered: option (b) closed as moot after the repository restart, ADR-004. The fresh-tree scan in `fresh-tree-scan.md` records the tracked proof at closure)
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, email address or real person is added to the packet; fixtures only
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`
- [x] CHK-032 [P1] Any live secret is rotated first through its provider and its value never enters a tracked file
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the acceptance criteria agree on the options, counts and order
- [x] CHK-041 [P1] The decision brief and dated answer name the operator's option and the AI Systems mirror note
- [x] CHK-042 [P2] What does not match the reference yet is listed in the summary
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files and raw scan output stay outside the repository in `W`
- [x] CHK-051 [P1] The main tree is untouched apart from this ignored packet folder
- [x] CHK-052 [P1] No temporary blocklist or raw hit file is left inside the repository
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [x] CHK-092 [P1] After this work lands, run `/local-skilled-alignment` report-only from the repository root on the landed commits, once 075's CHK-093 has taught the command and the comment checker Swift. Fix or record every P0 and P1 finding, and keep the report path in implementation-summary.md. Operator decision 2026-12-14. Evidence 2026-12-16: battery-only run with 0 findings, copied to `scratch/alignment-report.md`.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 10 | 10/10 |
| P1 Items | 11 | 11/11 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-16, closed 2026-12-18 with the fresh-tree scan recorded and `validate.sh --strict` passing
<!-- /ANCHOR:summary -->
