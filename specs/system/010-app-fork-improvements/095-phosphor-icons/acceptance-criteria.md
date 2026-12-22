---
title: "Acceptance Criteria: Phosphor icons"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "phosphor icons acceptance criteria"
  - "phase 95 acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phosphor icons

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/095-phosphor-icons` |
| **Scope** | The eight slices of `decision.md` with the operator decisions |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, the tests named below |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the q087 clone, When the inventory scripts run, Then 256 SF names in 1003 uses and 47 Lucide names with 24 drawn are counted, 19 new SF names are mapped and the 17 weak rows carry composed badge notes | `research/inventory.md`, `mapping.tsv`, done-check leg 3 | Met | - |
| AC-002 | REQ-002 | Given the pinned subset, When it is checked and generated, Then 200 names in three weights match the 600-file manifest and `generate_icons.py` emits 200 cases and fails on an unsupported element or command | `IconGeometryTests`, `PhosphorIconTests.everyPhosphorNameResolves`, done-check leg 2 | Met | - |
| AC-003 | REQ-003 | Given the generated icon source, When a glyph is drawn, Then `AIIconName` has the Phosphor cases, `AIIcon` defaults to Bold with an optional weight and badge, and `AIIconImage` returns a cached template image | `IconGeometryTests`, `PhosphorIconTests.menuBarChoicesTranslate`, done-check leg 2 | Met | - |
| AC-004 | REQ-004 | Given the theme, When a glyph size or weight is read, Then the four glyph tokens and three weight roles exist and the old icon tokens are gone | `PhosphorIconTests.glyphTokens`, `DesignTokenExportTests`, `TranscriberTokenTierTests`, done-check leg 3 | Met | - |
| AC-005 | REQ-005 | Given the licence notices, When About and the notice files are read, Then the verbatim MIT text, the About Phosphor entry, the `THIRD-PARTY-NOTICES` row and both `NOTICE` files name Phosphor Icons with Copyright (c) 2023 Phosphor Icons | `AboutAcknowledgementsTests`, done-check leg 2 | Met | - |
| AC-006 | REQ-006 | Given a stored SF Symbol name in a template, chat skill or `menu_bar_icon`, When it renders, Then it draws its Phosphor glyph and an unknown name falls back to the system symbol without a write, and menu bar choices stay 18 point templates | `PhosphorIconTests.translationTableCoversMapping`, `menuBarChoicesTranslate`, done-check leg 3 | Met | - |
| AC-007 | REQ-007 | Given the shared renderers, When they draw a symbol string, Then `TranscriberActionRow`, `TranscriberEmptyState`, `menuLabelSymbol` and the sidebar helpers draw through the translator | done-check leg 4 | Met | - |
| AC-008 | REQ-008 | Given the repository, When Lucide is searched, Then the artwork, coverage JSON, audit script, licences and notices are gone and chat views draw Phosphor glyphs | done-check leg 4 | Met | - |
| AC-009 | REQ-009 | Given every changeable glyph in the app sources, When the convention guard runs, Then no `Image(systemName:)` or `NSImage(systemSymbolName:)` remains outside the allowlist and the custom marks and system-owned art are unchanged | `UIPolishConventionTests.glyphsUsePhosphorIcons`, done-check legs 4 and 6 | Met | - |
| AC-010 | REQ-010 | Given the 17 weak rows, When their glyph draws, Then it is the nearest Phosphor glyph plus a composed badge and exactly 17 table rows carry a badge | `PhosphorIconTests.weakMatchesComposeBadges`, done-check leg 3 | Met | - |
| AC-011 | REQ-011 | Given the convention test, When a new system symbol call is added outside the allowlist, Then the gate fails | `UIPolishConventionTests.glyphsUsePhosphorIcons`, done-check leg 6 | Met | - |
| AC-012 | REQ-012 | Given the design system, When it is read, Then Icon and Stored icon are registered with tier and axes, the README entries use the five headings and name the reference, the HTML Icons section is generated from `mapping.tsv`, and mapping and token export carry the glyph roles | done-check leg 5 | Met | - |
| AC-013 | REQ-013 | Given the docs, When the checkers run, Then the catalog entry and anchors, playbook MUE-279, changelog, README and ARCHITECTURE describe the icons and the checkers keep their baselines | done-check legs 7 and 8 | Met | - |
| AC-014 | REQ-014 | Given the final app tree, When built, gated twice and checked, Then the build prints `ok`, both runs pass at or above 2928 tests, the renders are current and `check_set.py` passes | done-check legs 9 to 12 | Met | See `implementation-summary.md` |
| AC-015 | REQ-009, REQ-010, REQ-012 | Given the installed app, When the operator runs the manual pass and VoiceOver checks | `scratch/manual.md` rows | Deferred to the operator | Needs the installed app when nothing is recording |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Rows AC-001 to AC-014 are met with the evidence named. AC-015 is the operator's after an install, when nothing is recording.
<!-- /ANCHOR:closure -->
