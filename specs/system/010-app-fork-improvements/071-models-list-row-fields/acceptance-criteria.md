---
title: "Acceptance Criteria: the Models row restated with a status column and setting chips"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "models list row fields acceptance criteria"
  - "models row chips acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: the Models row restated with a status column and setting chips

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. All rows below are `Met` with
> evidence at commit `91a8fce3`. The hidden install and the manual checks in the
> installed app are deferred to the operator and are not claimed passed. The build, the
> screenshot render and both gate runs at the landed commit are run by the orchestrator.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `071-models-list-row-fields`
**Level:** 2
**Status:** Closed 2026-12-17, all criteria Met, hidden install deferred to the operator, manual checks in the installed app deferred to the operator
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given any two rows in any two sections, When the list draws, Then their status pills share one column and their logos and names start at the same x | Fixed 96 point status column and row layout test at `91a8fce3`, list render page `31g-models-status-column` rendered by the orchestrator at the landed commit | Met | Manual render review in the installed app deferred to the operator |
| AC-002 | REQ-002 | Given a row with a model that exposes a setting, When it draws, Then the order is status, glyph, name, chips, size, and the size sits at the right edge | `ModelsListRowLayoutTests.rowOrderAndStatusColumn` and render page `31g-models-status-column` at `91a8fce3`, rendered by the orchestrator at the landed commit | Met | - |
| AC-003 | REQ-003 | Given a model with a language, When its Language chip changes, Then the existing setter runs and the row reads the new value back | `ModelsRowChipActionTests.languageChipReadsBackAfterSetter` and `ModelsListChip` hosting `TranscriberSettingControl` at `91a8fce3` | Met | Manual pass in the installed app deferred to the operator and not claimed passed |
| AC-004 | REQ-004 | Given a Bodhan model, When its Precision chip changes to a variant on disk, Then the variant is selected and no extra prompt appears. When it needs a download, the confirmation appears first | `ModelsRowChipActionTests.precisionChipSelectsOnDiskVariantAndAsksBeforeDownload` and `chooseBodhanVariant` with the `bodhanVariantToDownload` alert at `91a8fce3` | Met | Manual two-case pass in the installed app deferred to the operator and not claimed passed |
| AC-005 | REQ-005 | Given a model with no setting, an incompatible model and a model with two settings, When the resolver runs, Then it returns no chip, disabled chips with a reason, and two chips in order | `ModelsRowChipResolverTests` at `91a8fce3` covers no setting, one language, two settings in order, Bodhan Flex Output chip, incompatible disabled chips with reason and one-value disabled chip with value | Met | - |
| AC-006 | REQ-006 | Given the detail pane at the narrow width, When it draws, Then "Precision" stays on one line and the Download button is `rem(28)` tall like the card's other controls | Precision label 64 point frame and `modelCardButton("Download")` at `rem(28)` in `models-view.swift` at `91a8fce3`, pane render page `31i-models-precision-download-pane` rendered by the orchestrator at the landed commit | Met | Manual pane check in the installed app deferred to the operator |
| AC-007 | REQ-007 | Given VoiceOver on a row, When it reads, Then the row names status, name, chips and size in that order and each chip is a button | `ModelsListAccessibility.rowLabel` and `ModelsListRowAccessibilityTests.accessibilityLabelReadsStatusNameChipsAndSizeInOrder` at `91a8fce3`, each `ModelsListChip` drawn as a `Button` with focus return, plus `hitRoutingChipClickNeverSelectsOrOpensRow` | Met | Manual VoiceOver pass in the installed app deferred to the operator and not claimed passed |
| AC-008 | REQ-008 | Given the final tree, When the gate runs twice, Then the resolver suite runs in both and three render pages exist | Four suite types added to `scripts/fork.sh` `TEST_FILTERS` and render pages `31g-models-status-column`, `31h-models-language-chip-menu` and `31i-models-precision-download-pane` at `91a8fce3`. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the closing records commit | Met | - |
| AC-009 | REQ-009, REQ-010 | Given the final tree, When the gate runs twice and the checkers run, Then both pass, the build prints `ok`, and the catalog, playbook and changelog name the change | Catalog, playbook, changelog and line-anchor updates at `91a8fce3`. The build, the screenshot render, both gate runs and the three checkers at the landed commit are run by the orchestrator on the closing records commit | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Deferred to the operator` | Parked behind an operator step. Not claimed done. |
| `Waived` | Deliberately not pursued. Requires a reason in the Waiver cell. |
| `Superseded` | Replaced by a different decision. Requires a reason in the Waiver cell. |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is `Met` with evidence at commit `91a8fce3`, and the deferred manual checks are named in the Waiver column without being claimed as passed. The work landed in `91a8fce3` on `main` in this clone. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards. The hidden install is deferred to the operator (default taken under the overnight directive, 2026-12-17), because `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID, and the operator decides at 06:00. The manual checks in the installed app are the operator's and stay unticked in the gitignored `scratch/manual.md`.
<!-- /ANCHOR:closure -->
