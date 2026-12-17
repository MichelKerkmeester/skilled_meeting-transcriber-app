---
title: "Acceptance Criteria: chat settings and the model selector"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "chat settings and model selector acceptance criteria"
  - "chat model picker acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: chat settings and the model selector

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A deferred or waived row names its reason.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `091-chat-settings-and-model-selector`
**Level:** 2
**Status:** Built locally on branch `q091`, not pushed or installed, manual and VoiceOver checks deferred to the operator
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a chat with its own model, When it sends, Then the request uses that model and a summary request carries no chat setting | `ChatModelSettingsTests.overlayPrecedence`, `requestCarriesChatSettings` | Met | - |
| AC-002 | REQ-002 | Given a chat saved before this packet, When it loads, Then it decodes with no settings and no table changed | `oldSessionsDecode`, done-check leg 1 | Met | - |
| AC-003 | REQ-003 | Given the config, When the chat default is set or cleared, Then `chat_default` stores it and Settings shows it | `configCoding`, done-check leg 3 | Met | - |
| AC-004 | REQ-004 | Given the header, When a chat shows, Then the chip reads the provider glyph, display name and thinking level | `displayNames`, renders `19b` and `01c-meetings-chat-panel-expanded` | Met | - |
| AC-005 | REQ-005 | Given the chip, When it opens, Then the picker groups connected providers with badges and keeps its keys | `groupsAndBadges`, `sectionsAndRows`, `panelKeys`, render `19e` | Met | - |
| AC-006 | REQ-006 | Given a chat, When the panel opens, Then it holds every setting, docks or overlays by width, and Escape closes it after find | `inspectorPlacementAndEscape`, renders `19f` and `19g` | Met | - |
| AC-007 | REQ-007 | Given a provider, When creativity or instructions are set, Then only a provider that takes a temperature gets one and titles carry neither | `creativitySupport`, `creativityOffRow`, `requestCarriesChatSettings` | Met | - |
| AC-008 | REQ-008 | Given the composer, When it draws one line, Then the plus, placeholder, caret and Send share one centre line and the docked edge is filled | `oneCentreLine`, `dockedComposerFill`, renders `19b` and `01c` | Met | - |
| AC-009 | REQ-009 | Given the new surfaces, When read, Then none uses a native dropdown | `customMenusOnly`, done-check leg 3 | Met | - |
| AC-010 | REQ-010 | Given the main menu, When the new keys are checked, Then neither collides and both are listed | `keyCollisions` | Met | - |
| AC-011 | REQ-011 | Given the design system, When read, Then the new parts are documented with tokens only and the reference named | done-check leg 5 | Met | - |
| AC-012 | REQ-012 | Given the final app tree, When built and gated twice, Then the build prints `ok` and both runs pass at or above 2928 tests | done-check legs 8 and 9 | Met | - |
| AC-013 | REQ-013 | Given the docs and renders, When the checkers run, Then they keep their baselines and `check_set.py` passes | done-check legs 6, 7 and 10 | Met | - |
| AC-014 | REQ-005, REQ-006, REQ-008 | Given the installed app, When the operator checks the composer, picker, per-chat model, panel and VoiceOver | `scratch/manual.md` five rows | Deferred to the operator | Needs the installed app, which waits until nothing is recording |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes for the agent rows. AC-001 to AC-013 are Met. AC-014 is deferred to the operator, who runs the five rows in the installed app.
<!-- /ANCHOR:closure -->
