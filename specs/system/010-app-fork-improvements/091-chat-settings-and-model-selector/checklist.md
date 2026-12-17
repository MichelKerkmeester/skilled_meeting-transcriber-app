---
title: "Checklist: chat-settings-and-model-selector"
description: "The working checklist for chat settings and the model selector: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "chat settings and model selector checklist"
  - "chat model picker checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: chat-settings-and-model-selector

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code and the screenshots landed locally on branch `q091` with the Spec trailer. Nothing is pushed or installed. The manual and VoiceOver lines are the operator's.

## Chat

- [x] CHK-001 A chat's model answers that chat only, built over the chat default over the summary settings. Met: `ChatRequestOverlay.config`, proven by `ChatModelSettingsTests.overlayPrecedence` and `choosingKeepsSettings`.
- [x] CHK-002 Older chats decode with no settings and no table changes. Met: `oldSessionsDecode`, done-check leg 1 compares the chat SQL file with the base.
- [x] CHK-003 `chat_default` is stored, request-only fields are not, and Settings shows and clears it. Met: `configCoding`, the "Chat default model" row.
- [x] CHK-004 The chip reads a display name and thinking level, never "sonnet". Met: `displayNames`, renders `19b` and `01c-meetings-chat-panel-expanded`.
- [x] CHK-005 The picker groups connected providers with badges and keeps Return, Command-Return, Right and Left. Met: `groupsAndBadges`, `sectionsAndRows`, `panelKeys`, render `19e`.
- [x] CHK-006 The panel holds model, thinking, creativity, instructions, context, the library switch, Reset and Save as chat default, docks and overlays, and Escape closes it after find. Met: `inspectorPlacementAndEscape`, renders `19f` and `19g`.
- [x] CHK-007 Creativity reaches only providers that take a temperature, and instructions stay out of title and compression requests. Met: `creativitySupport`, `creativityOffRow`, `requestCarriesChatSettings`.
- [x] CHK-008 The composer is one centred row with a 24 point plus, shared insets and a filled docked edge. Met: `oneCentreLine`, `dockedComposerFill`.
- [x] CHK-009 No new native dropdown. Met: `customMenusOnly` and done-check leg 3. The header Skills button stays native, out of scope.
- [x] CHK-010 Option-Command-M and Option-Command-I are free of the main menu and in the Shortcuts table. Met: `keyCollisions`.

## Build and docs

- [x] CHK-011 Shared parts documented in the design-system README, HTML and mapping with tokens only and the reference named. Met: done-check leg 5.
- [x] CHK-012 Build prints its `ok` line and both gate runs pass at or above 2928 tests. Met: done-check legs 8 and 9.
- [x] CHK-013 Catalog, playbook, changelog, architecture and features list aligned, checkers at baseline. Met: done-check legs 6 and 7.
- [x] CHK-014 Renders re-taken and `check_set.py` passes. Met: done-check leg 10.
- [ ] CHK-015 Manual and VoiceOver rows, deferred to the operator in `scratch/manual.md`.

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-101 [P0] Requirements documented in `spec.md`
- [x] CHK-102 [P0] Approach defined in `plan.md`, Option A approved in `decision.md`
- [x] CHK-103 [P1] 090 gate results read and the checker baseline captured at `5d53b507`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Convention checker reports 0 violations
- [x] CHK-111 [P1] Theme roles and `rem` only in the new files, no raw color
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `ChatModelSettingsTests`, `ChatModelPickerTests` and `ChatComposerRowTests` in `TEST_FILTERS`
- [x] CHK-121 [P0] Both gate runs pass at or above 2928 tests
- [ ] CHK-122 [P1] Manual and VoiceOver checks, deferred to the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secrets, no real names, meeting titles or email addresses in tracked files. The render fixture uses invented names and invented provider keys in a temporary config
- [x] CHK-131 [P0] Third-party reference images removed from `research/references/`, links kept in `research.md`
- [x] CHK-132 [P0] No web search and no new outside service. Meeting content goes only to the chosen provider
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P1] Catalog, playbook, changelog, architecture and design system updated
- [x] CHK-141 [P1] Catalog anchors moved and the anchor checker at baseline
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Logs kept in `scratch/`, which git ignores
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 7 | 6/7 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
