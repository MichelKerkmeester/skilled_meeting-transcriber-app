---
title: "Tasks: Phase 91: chat-settings-and-model-selector"
description: "The task list for chat settings and the model selector, each done line naming its evidence."
trigger_phrases:
  - "chat settings and model selector tasks"
  - "phase 91 tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 91: chat-settings-and-model-selector

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[x]` | Done, with the evidence named on the line |
| `[ ]` | Open |
| `[O]` | The operator's, in the installed app |
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Baseline

- [x] T001 090 passed its gates: 2967 tests in 254 suites twice, per `~/transcriber-recovery/builds/q090-summary.md`. The clone starts from its head `5d53b507`
- [x] T002 Checker baseline at `5d53b507`: catalog 276 entries with the one known agent-terminal finding, playbook 276 and 0, convention 0, README images PASS
- [x] T003 The c107 reference read: the picker is the Menu panel combobox, the chip a menu-button trigger, the slider shared, the panel titled with Escape
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Data and request

- [x] T004 `MeetingChatSettings` with `over(_:)` and `isEmpty`, `MeetingChatSession.settings`, `MeetingChatStore.setSettings`
- [x] T005 `AppConfig.chatDefault` stored as `chat_default`, and `chatInstructions`, `chatCreativity`, `chatSearchesLibrary` request-only
- [x] T006 `ChatRequestOverlay`, `ChatModelCatalog`, `ChatCreativityPolicy` in `chat-model-catalog.swift`
- [x] T007 Instructions through `MeetingTextGenerationRequest.init`, temperature in `makeRequest` and the native transport, both kept out of title and compression requests
- [x] T008 Coordinator: a chat's settings, a new chat's until its first send, the library switch
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Shared parts and design system

- [x] T009 Menu panel: row badges, `alternate`, `detail`, `identifier`, field prompt, key footer, width, kept group titles, Right and Left while the field is empty
- [x] T010 `TranscriberMenuTrigger` and `TranscriberSteppedSlider`
- [x] T011 Design system README section, the HTML Model Picker and Side Panel entry, four mapping rows, the composer rules rewritten
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Chat

- [x] T012 `ChatModelPickerSections` replacing `meeting-chat-model-picker.swift` and its native provider menu
- [x] T013 The header model chip, the picker from Option-Command-M, the panel from the sliders button and Option-Command-I
- [x] T014 `ChatSettingsInspector`, docked in a wide chat column and overlaid elsewhere, Escape after find in the window and first in the panel
- [x] T015 Composer: centred row, `ChatComposerPlusLabel` on `TranscriberMenuTrigger`, shared insets, the docked page fill
- [x] T016 Settings row "Chat default model" with "Use summary model", and two Shortcuts rows
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Tests, renders and docs

- [x] T017 Three new suites with 17 tests in `TEST_FILTERS`, the plus check in `ChatPopoverLayoutTests` updated
- [x] T018 New renders `19e-chat-model-picker`, `19f-chat-settings-docked` and `19g-chat-settings-overlay`, the chat renders re-taken, `check_set.py` passes
- [x] T019 Catalog entry, root catalog, meeting chat and reasoning entries, anchors moved, playbook MUE-116, changelog section, architecture, `features.tsv`
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Verification

- [x] T020 Build prints its `ok` line on the final app tree
- [x] T021 Two gate runs pass at or above 2928 tests
- [x] T022 `scripts/done-check.sh` fails only on the manual and VoiceOver rows
- [O] T023 Manual and VoiceOver rows in `scratch/manual.md`, after an install when nothing is recording
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- T023 is the operator's.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Design decision**: `decision.md` Option A
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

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
- [x] CHK-111 [P1] Theme roles and `rem` only in the new and changed chat code, no raw color
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-113 [P0] No new SwiftUI `Menu`, menu `Picker`, `NSMenu` or `contextMenu`, checked by `customMenusOnly`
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

- [x] CHK-130 [P0] No secrets, no real names, meeting titles or email addresses in tracked files. The render fixture uses invented names and fake keys in a temporary config
- [x] CHK-131 [P0] Third-party reference images removed from `research/references/`, links kept in `research/research.md`
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P1] Catalog, playbook, changelog, ARCHITECTURE.md and design system updated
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
