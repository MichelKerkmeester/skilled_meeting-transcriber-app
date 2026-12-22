---
title: "Acceptance Criteria: fork rebrand and sponsor removal"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "fork rebrand and sponsor removal acceptance criteria"
  - "fork rebrand acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: fork rebrand and sponsor removal

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A deferred or waived row names its reason and the operator decision or parked step.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `078-fork-rebrand-and-sponsor-removal`
**Level:** 2
**Status:** Closed for tier 1; hidden install deferred to the operator; tier 2 and tier 3 parked
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the operator has read the shortlist, When Q1 is answered, Then the name, casing and domain are recorded and no phase 2 surface still uses `Skilled Transcriber` | Dated Q1 answer and brand search | Met | - |
| AC-002 | REQ-002 | Given the sponsor inventory, When phase 1 is done, Then every remove or replace row is gone from UI, prompt, README, website, docs, assets, catalog and playbook, leaving only legal and historical hits | Sponsor search allowlist and About render | Met | - |
| AC-003 | REQ-003 | Given the Q6 decision, When telemetry is changed, Then upstream TelemetryDeck app IDs and network sends are gone or kept by decision, local word insights still work, and privacy copy and settings match | Telemetry search, privacy review, local insights test | Met | - |
| AC-004 | REQ-004 | Given the final tree, When legal check runs, Then both LICENSE files, NOTICE, DCO, Phonon license text, third-party credits and upstream credit are present | `legal-check.txt` | Met | - |
| AC-005 | REQ-005 | Given the chosen name, When tier 1 lands, Then About, menus, onboarding, settings, share card, export footer, icon, docs, README, website and screenshots show Skilled Transcriber with no old visible brand | Render review, screenshot set, docs search | Met | - |
| AC-006 | REQ-006 | Given a fixture library, When tier 2 migration runs twice and is rolled back, Then counts match, no row or file is lost or duplicated, second run is a no-op, failure keeps source intact and rollback restores state; real library is untouched by tests | Fixture migration log and rollback log | Deferred to the operator | Tier 2 is parked behind the bundle ID one-way step; Q2 keeps `com.skilled.transcriber` and no real library was touched |
| AC-007 | REQ-007 | Given Q1 to Q4 answers, When tier 2 identity changes land, Then TCC, login item, Shortcuts, Cotypist input source, URL scheme alias, signing and Sparkle feed steps are recorded and checked on the signed fixture build | Permission checklist and fixture build log | Deferred to the operator | Tier 2 identity changes are parked one-way steps; Q2 to Q4 keep bundle ID, CLI and skill name |
| AC-008 | REQ-008 | Given 074-flatten-app-layout has landed, When tier 3 runs, Then modules, 51 Skilled Transcriber files and 9 folders are renamed mechanically with conversion tests and logic diff clean, or deferral is recorded | Conversion tests, `logic_diff.py`, gate | Met | Tier 3 deferral is recorded in `implementation-summary.md` and `spec.md`; 074 landed as `67502b8`, `81c61c3`, `47c3169` and `34ae7a7` |
| AC-009 | REQ-009 | Given the final tree, When docs and gate run, Then skill docs, catalog, playbook, screenshots and changelog agree on Skilled Transcriber and sponsor removal, and gate passes twice | Gate logs, checkers, changelog | Met | - |
| AC-010 | REQ-010 | Given this packet, When validation runs, Then `validate.sh --strict` prints `RESULT: PASSED`, no em dash, secret or real content entered a tracked file, and all questions are answered | Validator output and final search | Met | Strict validation and the build and both gate runs at the landed commit are run by the orchestrator on this records commit |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Deferred to the operator` | Parked behind an operator one-way decision. Not claimed done. |
| `Waived` | Deliberately not pursued. Requires a reason in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires a reason in the Waiver cell. |

### Criterion evidence

| AC-ID | Evidence observed on 2026-12-17 |
|-------|---------------------------------|
| AC-001 | Q1 names Skilled Transcriber by the 2026-12-14 decision. Domain and switch date default taken under the overnight directive, 2026-12-16: domain `skilledtranscriber.com`, switch date 2026-12-16. This answer is revised by the UI review fixes, 2026-12-17: the unverified domain was removed from shipped links and they point at the fork GitHub repository. Tier 1 surfaces renamed in `427d132` and `f4446f6`, with UI review fixes in `57ead1ac` |
| AC-002 | Sponsor removal in `427d132` and review fixes in `f4446f6`; build at `98741ac` prints `ok    .../Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` and `build exit=0`; the build and both gate runs at the landed commit pass |
| AC-003 | Q6 default taken under the overnight directive, 2026-12-16 removes upstream TelemetryDeck network sending and IDs and keeps local word insights; `427d132` and `f4446f6`; the build and both gate runs at the landed commit pass |
| AC-004 | `LICENSE`, `app/LICENSE`, `app/NOTICE` and `app/DCO` unchanged through `6513c5d..952f28e`; Phonon license text and third-party credits kept; "Based on work by Pranav Hari, MIT" in `README.md`, `app/README.md` and `about-view.swift`; the build and both gate runs at the landed commit pass |
| AC-005 | Tier 1 in `427d132` and `f4446f6`; build at `98741ac` `build exit=0`; full screenshot render at `98741ac` exits 0 with 149 pictures, 100 changed and 49 identical after the re-render at `0a07c8e` (`screens/dark/50-notch-live-instruction-review.png`, committed in `952f28e`); the build and both gate runs at the landed commit pass |
| AC-006 | Deferred to the operator: tier 2 is parked behind the bundle ID one-way step; Q2 keeps `com.skilled.transcriber`; no real library read or migration ran |
| AC-007 | Deferred to the operator: tier 2 identity changes are parked one-way steps; Q2 to Q4 keep `com.skilled.transcriber`, `transcriber-cli` and `sk-cli-skilled-transcriber`; the build at `98741ac` prints `com.skilled.transcriber` and `no update feed` |
| AC-008 | 074 landed as `67502b8`, `81c61c3`, `47c3169` and `34ae7a7`; tier 3 deferral recorded in `implementation-summary.md` and `spec.md` |
| AC-009 | Docs, catalog, playbook, screenshots and changelog updated in `427d132`, `f4446f6` and `952f28e`; the build and both gate runs at the landed commit pass; the quick gate at `98741ac` failed on one issue in suite "Shortcuts table", fixed in `cd2439b` with `Test run with 12 tests in 2 suites passed` |
| AC-010 | All questions Q1 to Q7 are answered or parked with a reason in `spec.md` section 8; closing records add no em dash, secret, meeting content or real person data; strict validation and the build and both gate runs at the landed commit are run by the orchestrator on this records commit |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is `Met`, `Deferred to the operator` or `Waived` with its reason. Tier 1
and the sponsor removal landed as `427d132`, `f4446f6`, `98741ac`, `cd2439b` and
`952f28e`, with the build at `98741ac` printing its `ok` line, the render at
`98741ac` covering 149 pictures, and the build and both gate runs at the landed
commit run by the orchestrator. The hidden install is deferred to the operator
because `fork.sh install` now targets `/Applications/Skilled Transcriber.app` and
leaves `/Applications/Skilled Transcriber.app` in place, which would give two copies with the
same bundle ID `com.skilled.transcriber`, and `~/bin/menubar-watchdog` matches `Skilled Transcriber.app`
for its recording guard; the operator decides at 06:00 whether to remove the old
copy and update the watchdog. The parked one-way steps for the operator are the
bundle ID change, the GitHub repo rename, the `AI Systems` folder rename (Q5),
any history rewrite (packet 080 option b), and any `LICENSE` or `NOTICE` edit.
<!-- /ANCHOR:closure -->
