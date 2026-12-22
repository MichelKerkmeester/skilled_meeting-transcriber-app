---
title: "Goal: Public history privacy scan"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
  - "goal binding"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/080-public-history-privacy-scan"
    last_updated_at: "2026-12-18T21:00:00Z"
    last_updated_by: "recd-lane"
    recent_action: "Closed on the fresh history, fresh-tree scan recorded"
    next_safe_action: "None in this packet"
    blockers: []
    key_files:
      - "fresh-tree-scan.md"
      - "scripts/done-check.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "recd-lane-2026-12-18"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Q004 decided 2026-12-18: close on the fresh history, the rewrite not needed"
---
# Goal: Public history privacy scan

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Run the read-only whole-history privacy scan of the already public repository, triage every finding as private, harmless or operator review, publish a sanitized report, and record the operator's choice among accepting the history, rewriting it or starting a fresh public repository under Skilled Transcriber.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | This packet runs inside the single `/deep:loop` graph loop owned by the 010 parent. Open questions Q1 to Q5 and Q7 to Q9 take the packet's recommended defaults in `spec.md` section 11; Q6 is the operator's decision. The upstream project is never repinned again; this packet carries no repin decision. |
| D2 | One-way decisions this packet holds: a history rewrite (option b) and a new public repository (option c, including making the old repository private or deleting it after the new one passes verification). The loop stops for the operator before either. This packet holds no bundle ID change, repo or folder rename, or deletion of user data. |
| D3 | The scan is read-only: before and after `git status --porcelain`, `git rev-parse HEAD`, `git branch -a`, `git tag -l` and remote refs match, and no ref, index, worktree or config changes. Every raw hit, tool output and the run-time blocklist from `/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli speakers people` and `transcriber-cli meetings list` lives in temporary files outside the repository and is deleted or retained per Q3. No tracked file holds a raw name, meeting title, email address, secret value, local path or blocklist entry. No command reads `meeting-notes/`, `local-settings.json`, `config.json` or the app support folder. The AI Systems mirror stays untouched without its own decision. |
| D4 | Options (a) accept, (b) rewrite with `git filter-repo` or BFG and (c) archive this repository and start a fresh public repository under Skilled Transcriber are recorded with impact, force push, clone and fork effect, GitHub cached-view support request, rollback and verification; (c) is recommended with reasons, and 078 Q5 and 079 release ordering are informed. Any rewrite, archive, delete, visibility change or new repository waits for the operator's explicit go-ahead. DeepSeek owns the scan, blocklist handling, triage and report; the operator decides Q6 and rotates any live secret through its provider before a rewrite, archive or fresh repository. |
| D5 | Done means `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/080-public-history-privacy-scan --strict` prints `RESULT: PASSED`, every `acceptance-criteria.md` row is `Met`, `Waived` or `Superseded`, and the closing `/local-skilled-alignment` report-only run is recorded with its report path in `implementation-summary.md`. This packet changes no app code, so `scripts/fork.sh build`, the two `059-ui-ux-improvement-loop/scripts/gate.sh` runs and a hidden install do not apply. Landing is commit, push to the public repo, AI Systems mirror and push, and a hidden install after the no-recording check where the app changed. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `spec.md` records the repository as already PUBLIC since 2026-12-02 with earlier private content redacted and known leads named by commit id and role only, `W/sanitized-report.md` holds counts, commit ids, categories and role placeholders only for secret, email, person, meeting, path and asset hits in the shape of `specs/system/privacy-scan.md` sections 1 to 6 plus history columns, and `W/leak-check.txt` records zero matches for blocklist terms, email patterns, secret patterns and local home paths across the report and packet files. At closure the tracked sanitized record is `fresh-tree-scan.md` and the 2026-12-16 `W/` work files are not in the fresh history (ADR-006)
- [x] `W/baseline.txt` and `W/after-state.txt` record matching values for `git status --porcelain`, `git rev-parse HEAD`, `git branch -a`, `git tag -l` and remote refs, and all raw scan output and the run-time blocklist in `W/blocklist/` live outside the repository with no blocklist or raw hit file under it. At closure the read-only fresh-tree scan in `fresh-tree-scan.md` and the done-check prove the same boundary on the fresh history (ADR-005 and ADR-006)
- [x] `W/tool-check.txt` shows the chosen read-only gitleaks or trufflehog command finding a synthetic fake secret in a temporary clone, `W/secrets-summary.txt` records its exit status, rule ids, counts and commit ids with no secret value, and `W/rotation.txt` marks any live secret rotated through its provider first with no value copied. At closure the fresh-tree scan records gitleaks 8.30.1 with `GITLEAKS_TOTAL 0` and no live secret
- [x] `W/email-summary.txt`, `W/name-summary.txt` and `W/path-summary.txt` record counts and commit ids from a blocklist built at run time from the installed CLI `speakers people` and `meetings list` into temp files outside the repository, and account for known leads `aa87809`, `fad49d6` and the older `references/history-and-open-items.md` meeting titles with no raw names or titles. At closure `fresh-tree-scan.md` records the 29-term blocklist counts, 19 address matches in 5 files, 17 home-path matches in 11 files and the unreachable pre-restart commits
- [x] `W/triage.tsv` gives every finding one class of private, harmless or operator review, classes public GitHub handles and `example.com` fixtures harmless and personal email addresses outside GitHub noreply private, and borderline rows name the dated Q5 answer. At closure the triage classes are recorded in `fresh-tree-scan.md` with operator items in `implementation-summary.md`
- [x] `W/decision-brief.md` names options (a) accept, (b) rewrite with `git filter-repo` or BFG and (c) archive and start a fresh public repository under Skilled Transcriber with impact, force push, clone and fork effect, GitHub cached-view support request, rollback and verification, recommends (c) with reasons, names DeepSeek for scanning and the operator for the decision, notes the AI Systems mirror as a separate decision, and `spec.md` section 11 records Q1 to Q9 with dated Q5 and Q6 answers. No rewrite, archive, delete, visibility change or new repository runs before the operator's go-ahead. At closure Q004 closed the option (b) rewrite as moot after the repository restart gave the public repo fresh history (ADR-004)
- [x] `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/080-public-history-privacy-scan --strict` prints `RESULT: PASSED`, every `acceptance-criteria.md` row is `Met`, `Waived` or `Superseded`, `W/handoff.txt` names 078 Q5, 079 release ordering and the chosen option with its date, and the closing `/local-skilled-alignment` report-only run is recorded with its report path in `implementation-summary.md`. At closure the strict validation passes, the acceptance rows are closed and the 2026-12-16 alignment path stays recorded as historical

Closure note, 2026-12-18 (recD lane): the packet closes as Done on the fresh public history by operator decision Q004 in `decision-record.md`. The criteria above were met by the 2026-12-16 scan run and its work products in the git-ignored `scratch/` folder, which are not part of the fresh history. The tracked closure proof is `fresh-tree-scan.md` (ADR-006), including the seven colleague first names from `aa87809` (four match 0 files, three match 40 files in triage classes), the adapted `scripts/done-check.sh` (ADR-005) and the closure of the option (b) rewrite as moot after the repository restart gave the public repo fresh history (ADR-004). Operator items remain listed in `implementation-summary.md`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-16 with operation `child`, from this packet's `spec.md`, `plan.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md` and the operator runbook `../wednesday-queue.md` |
| Closure on the fresh history | Done | Closed 2026-12-18 in the recD lane by operator decision Q004 (`decision-record.md` ADR-004 to ADR-006). The fresh-tree scan is in `fresh-tree-scan.md`, the done-check is adapted to the fresh history and `validate.sh --strict` prints `RESULT: PASSED` |

### Deviations and findings

| Item | Note |
|------|------|
| Planning-only wording | `spec.md` metadata and AC-011 speak of a planning-only scaffold with no scan, while `acceptance-criteria.md` AC-002 to AC-009 and `wednesday-queue.md` item 2 direct the read-only scan, triage, sanitized report and Q6 decision; the goal follows the acceptance criteria and runbook and keeps the read-only, no-raw-value and operator go-ahead bounds |
| Operator runbook | Loop context, open-question defaults, one-way stop decisions and landing rules read from `specs/system/010-app-fork-improvements/wednesday-queue.md` |
<!-- /ANCHOR:log -->
