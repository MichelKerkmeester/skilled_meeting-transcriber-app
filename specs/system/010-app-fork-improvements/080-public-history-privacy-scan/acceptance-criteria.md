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
**Status:** Closed, scan done and option (b) recorded
**Date:** 2026-12-14
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the packet, When a reader checks the urgency section, Then it records the repository as already PUBLIC since 2026-12-02 and earlier commits with private content later redacted, naming commit ids and roles only and no real names or titles | `gh repo view` evidence in spec section 2 and a read of the packet for forbidden raw values | Met | - |
| AC-002 | REQ-002 | Given the scan plan, When it is executed, Then all branches, tags, remote refs and current tree are scanned read-only, and before and after git state match | `W/baseline.txt`, `W/after-state.txt` and the four state commands | Met | - |
| AC-003 | REQ-003 | Given the secret scanner choice, When it runs, Then it is gitleaks or trufflehog read-only, installed only after Q1, with output outside the repository and no raw secret in the report | `W/tool-check.txt`, `W/secrets-summary.txt`, tool exit status and count | Met | - |
| AC-004 | REQ-004 | Given the name and title scan, When the blocklist is built, Then it comes at run time from `/Applications/Muesli.app/Contents/MacOS/muesli-cli` into temp files outside the repository and no blocklist entry appears in a tracked file | `W/blocklist/`, `W/name-summary.txt`, `git status --porcelain` and the leak check | Met | - |
| AC-005 | REQ-005 | Given the triage, When every finding is read, Then each has one class (private, harmless, operator review), public GitHub handles and `example.com` fixtures are harmless, and borderline rows name Q5 | `W/triage.tsv` and the report tables | Met | - |
| AC-006 | REQ-006 | Given the options, When a reader compares them, Then (a) accept, (b) rewrite with `git filter-repo` or BFG and (c) archive and start a fresh public repository under Skilled Transcriber each name impact, force push, clone and fork effect, GitHub cached-view support request, rollback and verification | Spec sections 6 and 7 and the decision brief | Met | - |
| AC-007 | REQ-007 | Given the AI Systems mirror, When the plan is read, Then its separate history and policy are noted and no AI Systems rewrite is planned without its own decision | Spec sections 6, 7, 10 and Q8 | Met | - |
| AC-008 | REQ-008 | Given the recommendation, When it is read, Then it names one option with reasons, owner DeepSeek for scanning, the operator for the decision, and the order relative to 078 and 079 | Spec sections 6, 7 and 1 metadata | Met | - |
| AC-009 | REQ-009 | Given the sanitized report, When it is checked, Then it holds counts, commit ids, categories and role placeholders only, and any live secret is marked rotated first with no value copied | `W/sanitized-report.md`, `W/leak-check.txt` and `W/rotation.txt` | Met | - |
| AC-010 | REQ-010 | Given the open questions, When they are read, Then Q1 to Q9 cover tool install, scan scope, blocklist sources and retention, report location, triage borderline cases, the decision option, timing, the AI Systems mirror and secret rotation | Spec section 11 | Met | - |
| AC-011 | REQ-011 | Given the final tree, When `git status --porcelain` is read, Then only the seven files in `080-public-history-privacy-scan/` were added and no scan, install, rewrite, archive or repository change ran | `git status --porcelain`, `git diff --stat` and the packet validator output | Superseded | ADR-001 |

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

AC-001 to AC-010 are met by the scan of 2026-12-16 and the work files in the ignored `scratch/` folder. AC-011 is superseded by ADR-001 because the packet adds its decision record and summary. The operator chose option (b) on 2026-12-16. The rewrite, backup, force push and GitHub support request wait for the operator's explicit go-ahead and are not part of this closure.
<!-- /ANCHOR:closure -->
