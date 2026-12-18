---
title: "Acceptance Criteria: the public history privacy scan planned and decided"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "public history privacy scan acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: the public history privacy scan planned and decided

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `080-public-history-privacy-scan`
**Level:** 2
**Status:** Closed on 2026-12-18 in the recD lane on the fresh public history
**Date:** 2026-12-14, closed 2026-12-18
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the packet, When a reader checks the urgency section, Then it records the repository as already PUBLIC since 2026-12-02 and earlier commits with private content later redacted, naming commit ids and roles only and no real names or titles | `spec.md` section 2, the measured behavior block, commit ids `aa87809` and `fad49d6` and a read of the packet for forbidden raw values | Met | - |
| AC-002 | REQ-002 | Given the scan plan, When it is executed, Then all branches, tags, remote refs and current tree are scanned read-only, and before and after git state match | The 2026-12-16 baseline and after-state lived in the git-ignored `scratch/` folder and are not part of the fresh history. The closure proof is the read-only fresh-tree scan from a `git archive` copy at HEAD recorded in `fresh-tree-scan.md` (ADR-006), and `scripts/done-check.sh` proves the working tree agrees with the checked ref | Superseded | ADR-006 |
| AC-003 | REQ-003 | Given the secret scanner choice, When it runs, Then it is gitleaks or trufflehog read-only, installed only after Q1, with output outside the repository and no raw secret in the report | `fresh-tree-scan.md` secret shapes and machine record `GITLEAKS_TOTAL 0` from gitleaks 8.30.1 over the archive copy, plus the Q1 answer in `spec.md` section 11 | Met | - |
| AC-004 | REQ-004 | Given the name and title scan, When the blocklist is built, Then it comes at run time from the installed CLI into temp files outside the repository and no blocklist entry appears in a tracked file | `fresh-tree-scan.md` blocklist terms section and machine record (`TERMS_TOTAL 29`, `TERMS_SINGLE 21`, `TERMS_MULTI 8`, `MULTIWORD_TOTAL 0`), `scripts/done-check.sh` rebuilding the blocklist into temp files, and its check that no blocklist or raw hit file lives in the repository | Met | - |
| AC-005 | REQ-005 | Given the triage, When every finding is read, Then each has one class (private, harmless, operator review), public GitHub handles and `example.com` fixtures are harmless, and borderline rows name Q5 | `fresh-tree-scan.md` findings and triage sections, including the 7 colleague first names (four match 0 files, 40 files in three triaged groups with the two docs marked operator review), and `spec.md` section 11 Q5 answer | Met | - |
| AC-006 | REQ-006 | Given the options, When a reader compares them, Then (a) accept, (b) rewrite with `git filter-repo` or BFG and (c) archive and start a fresh public repository under Skilled Transcriber each name impact, force push, clone and fork effect, GitHub cached-view support request, rollback and verification | `spec.md` sections 6 and 7, `decision-record.md` Q003 and Q004, and ADR-004 closing option (b) as moot on the fresh history | Met | - |
| AC-007 | REQ-007 | Given the AI Systems mirror, When the plan is read, Then its separate history and policy are noted and no AI Systems rewrite is planned without its own decision | `spec.md` sections 6, 7, 10 and Q8 | Met | - |
| AC-008 | REQ-008 | Given the recommendation, When it is read, Then it names one option with reasons, owner DeepSeek for scanning, the operator for the decision, and the order relative to 078 and 079 | `spec.md` sections 6, 7 and 1 metadata | Met | - |
| AC-009 | REQ-009 | Given the sanitized report, When it is checked, Then it holds counts, commit ids, categories and role placeholders only, and any live secret is marked rotated first with no value copied | `fresh-tree-scan.md` holds counts, paths and triage classes only with no raw matched value, and no live secret was found (Q9). `scripts/done-check.sh` recomputes the findings and checks the packet's own files carry none | Met | - |
| AC-010 | REQ-010 | Given the open questions, When they are read, Then Q1 to Q9 cover tool install, scan scope, blocklist sources and retention, report location, triage borderline cases, the decision option, timing, the AI Systems mirror and secret rotation | `spec.md` section 11, including Q6 and Q7 closed as moot by Q004 | Met | - |
| AC-011 | REQ-011 | Given the final tree, When `git status --porcelain` is read, Then only the seven files in `080-public-history-privacy-scan/` were added and no scan, install, rewrite, archive or repository change ran | `git status --porcelain`, `git diff --stat` and the packet validator output. The draft planned seven files, and `spec.md` section 3 and 12 record the goal, decision record, implementation summary, done-check and fresh-tree scan added later (ADR-001) | Superseded | ADR-001 |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Closed on 2026-12-18 in the recD lane by operator decision Q004 in `decision-record.md`. The repository restart gave the public repo fresh history under the new name (`specs/system/010-app-fork-improvements/108-public-repo-scrub-and-apache-license/spec.md:47`), so the option (b) rewrite is moot (ADR-004) and nothing is rewritten, pushed, archived or restored. The fresh-tree scan of the 4041 tracked files at closure head `4e1192f5` is recorded in `fresh-tree-scan.md` with counts, file paths and triage classes only (ADR-006), and `scripts/done-check.sh` recomputes it on the fresh history without any `origin/main` Spec-trailer lookup (ADR-005). AC-002 is superseded by ADR-006 because the 2026-12-16 baseline and after-state lived in the git-ignored `scratch/` folder and are not part of the fresh history. AC-011 is superseded by ADR-001 because the packet adds its goal, decision record, implementation summary, done-check and fresh-tree scan beside the seven planned files. The remaining rows stay Met on the spec, the fresh-tree scan and the decision record. Operator items are listed in `implementation-summary.md` and manual app checks do not apply because this packet changes no app code.
<!-- /ANCHOR:closure -->
