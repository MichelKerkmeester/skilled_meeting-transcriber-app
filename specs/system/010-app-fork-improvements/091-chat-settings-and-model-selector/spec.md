---
title: "Feature Specification: Phase 91: chat-settings-and-model-selector"
description: "Chat settings and a clear model selector as Option A of the approved decision: a header model chip that opens a searchable picker grouped by provider with capability badges and a model settings page, a docked chat settings panel, a chat default model kept apart from meeting summaries, and the composer fixed to one centred row."
trigger_phrases:
  - "chat settings and model selector"
  - "chat model picker"
  - "chat settings panel"
  - "chat default model"
  - "phase 91"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 91: chat-settings-and-model-selector

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator request, design approved as Option A |
| **Status** | Done: closed on 2026-12-18, landed on the integration branch from its refined head, manual and VoiceOver checks in the running app deferred to the operator |
| **Created** | 2026-12-17 |
| **Branch** | `o091`, started from the r091 head `1f94a0df` |
| **Parent** | `specs/system/010-app-fork-improvements` |
| **Design** | `decision.md`, `research/research.md`, `mockups/option-a-header-picker-inspector.html` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator asked for chat settings, a clear model selector and model settings, with Raycast as the reference, and approved Option A of `decision.md`: "is approved do make sure we properly update and use design system".

### Problem Statement

Chat needs a searchable model picker, per-chat settings and a composer that fits narrow windows. The chat showed its model as the raw id "sonnet" in 11 point gray. The model was global and shared with meeting summaries, so a change in chat silently moved the next summary. The two header icons were unlabeled, and the sliders one left the chat for the Settings page. There was no per-chat model, no instructions, no creativity and no visible tool. The composer's plus, placeholder and Send sat on three different vertical anchors, the plus drew only its small glyph through a native borderless menu, and list rows scrolled under the docked composer.

### Purpose

Give each chat its own model over a chat default that meeting summaries do not share, make the model a readable chip that opens a searchable picker, put the rest of a chat's settings in a panel beside the conversation, and fix the composer at its cause, with the shared parts added to the design system so later pages reuse them.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ git show 5d53b507:app/muesli-native/sources/muesli-native-app/chat-popover-chrome.swift | grep -n 'HStack(alignment: .bottom\|padding(.top, metrics.placeholderTop)'
$ git show 5d53b507:app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift | grep -n 'private var requestConfig: AppConfig { appState.config }\|\.menuStyle(.borderlessButton)'
```

At the base the request config is the global config, so every chat answers with the summary model, the composer row is bottom aligned with a fixed 6 point placeholder offset against the editor's 8 point inset, and the plus and the header Skills button are native borderless menus. REQ-001, REQ-008 and REQ-009 are met when the code commit builds the request from the chat's settings, derives the placeholder from the editor's inset and opens the plus through the Menu panel.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- `MeetingChatSettings` on `MeetingChatSession`, in the session's JSON body, so older chats decode with none and no table changes.
- A `chat_default` config value. Nil means chats follow the summary model. A "Chat default model" row in Settings, Meetings, with "Use summary model".
- `ChatRequestOverlay`: each chat request is built from the chat's settings over the chat default over the summary settings, and never saved.
- `ChatModelCatalog`: providers and models with display names, capability badges and the connected filter, fixing "sonnet".
- The header model chip with the provider glyph, the display name and the thinking level, opening the picker on the Menu panel with a field, grouped by provider, with badges. Return chooses for this chat, Command-Return makes the default, Right opens the model settings page.
- The chat settings panel: model, thinking, creativity, instructions, meeting context and the library search switch, Reset and Save as chat default. Docked beside the conversation in a wide chat window, overlaid in the floating panel and a narrow window.
- Creativity mapped to temperature only where the provider and model accept one, shown off with its reason elsewhere.
- Instructions appended after the fixed source rules, kept out of title and rolling summary requests.
- Option-Command-M and Option-Command-I, proven free of the main menu and listed in the Shortcuts table.
- The composer fix of `decision.md` section 5: one centred row, a real 24 point plus that opens the Menu panel, the placeholder on the editor's own inset, and the docked composer filled with the page colour.
- Shared parts in the design system: `MuesliMenuTrigger`, Menu panel row badges, a second command and a detail page, a field prompt and a key footer, `MuesliSteppedSlider` and the side panel.
- Swift Testing coverage registered in the gate filters, docs, and the chat reference renders.

### Out of Scope

- Presets (Option C). The settings record has the shape a preset needs, so they can follow.
- Web search. It would send meeting content to a search service, which `AGENTS.md` rules out.
- The header Skills button, still a native borderless menu. Its rebuild belongs to 092 and the app-wide 094 Step B pass.
- A per-chat thinking level or creativity for meeting summaries. Summaries keep their Settings.
- Pushing, installing or driving the app.

### Files Changed

| File | Change |
|------|--------|
| `app/muesli-native/sources/muesli-core/meeting-chat-models.swift` | `MeetingChatSettings` and `MeetingChatSession.settings` |
| `app/muesli-native/sources/muesli-core/meeting-chat-store.swift` | `setSettings(sessionID:settings:)` |
| `app/muesli-native/sources/muesli-native-app/models.swift` | `chatDefault` stored, `chatInstructions`, `chatCreativity` and `chatSearchesLibrary` request-only |
| `app/muesli-native/sources/muesli-native-app/chat-model-catalog.swift` | New: creativity policy, catalog, request overlay, Settings row copy |
| `app/muesli-native/sources/muesli-native-app/chat-model-picker.swift` | New: the picker's sections, replacing `meeting-chat-model-picker.swift` |
| `app/muesli-native/sources/muesli-native-app/chat-settings-inspector.swift` | New: the chat settings panel |
| `app/muesli-native/sources/muesli-native-app/muesli-stepped-slider.swift` | New: `MuesliSteppedSlider` |
| `app/muesli-native/sources/muesli-native-app/muesli-list-components.swift`, `muesli-item-context-menu.swift` | Row badges, second command, detail page, identifier, field prompt, key footer, kept group titles, `MuesliMenuTrigger` |
| `app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift`, `chat-popover-chrome.swift`, `chat-popover-metrics.swift` | Model chip, picker, panel placement, keys, composer row and plus |
| `app/muesli-native/sources/muesli-native-app/meeting-chat-coordinator.swift` | A chat's settings, a new chat's until its first send, the library switch |
| `app/muesli-native/sources/muesli-native-app/meeting-text-generation-client.swift`, `meeting-native-tool-transport.swift`, `meeting-chat-client.swift`, `meeting-chat-context-budget.swift` | Instructions and temperature on chat requests only |
| `app/muesli-native/sources/muesli-native-app/chat-window-controller.swift` | Escape closes the panel after find |
| `app/muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | The docked composer's page fill |
| `app/muesli-native/sources/muesli-native-app/settings-view.swift`, `shortcuts-table-layout.swift` | The Chat default model row and the two shortcut rows |
| `app/muesli-native/tests/muesli-tests/chat-settings-and-model-selector-tests.swift` | New suites `ChatModelSettingsTests`, `ChatModelPickerTests`, `ChatComposerRowTests` |
| `app/muesli-native/tests/muesli-tests/chat-popover-layout-tests.swift`, `screenshot-reference-render-tests.swift` | The plus check, three new chat renders |
| `scripts/fork.sh` | The three suites in `TEST_FILTERS` |
| `app/design-system/README.md`, `muesli-design-system.html`, `styles/mapping.md` | The Model Picker and Side Panel entry and the composer rules |
| `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`, `app/fork/features.tsv` | Docs aligned with the chat |
| `app/assets/screenshots/` | Chat renders and the three new ones |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement |
|----|-------------|
| REQ-001 | A chat's model answers that chat only. Requests are built from the chat's settings over the chat default over the summary settings, and a summary request never carries a chat setting |
| REQ-002 | Older chats decode with no settings, and no table changes |
| REQ-003 | The chat default is stored as `chat_default`, is nil until set, and is shown and cleared in Settings |
| REQ-004 | The header shows a chip with the provider glyph, the display name and the thinking level, never a raw id such as "sonnet" |
| REQ-005 | The chip opens a searchable picker on the Menu panel, grouped by connected provider with capability badges. Return chooses, Command-Return sets the default, Right opens the model settings page and Left returns |
| REQ-006 | The sliders button and Option-Command-I open the chat settings panel with model, thinking, creativity, instructions, meeting context, the library switch, Reset and Save as chat default. It docks in a wide chat column and overlays elsewhere, and Escape closes it after find |
| REQ-007 | Creativity reaches only providers and models that accept a temperature, and the control says why it is off elsewhere. Instructions follow the fixed rules and stay out of title and compression requests |
| REQ-008 | The composer row is centred on one line, the plus is a real 24 point button, the placeholder shares the editor's insets, and the docked composer is filled |
| REQ-009 | No new native dropdown: the picker, the plus and the panel's menus use the Menu panel |
| REQ-010 | Option-Command-M and Option-Command-I are free of the main menu, distinct from the chat's other keys, and listed in the Shortcuts table |
| REQ-011 | New parts use theme roles and `rem` only, add no colour role, and are documented in the design-system README, HTML and mapping with the reference named |
| REQ-012 | The new suites run in the gate, the build prints its `ok` line, and both gate runs pass with zero failures at or above 2928 tests |
| REQ-013 | Catalog, playbook, changelog and architecture follow the chat, the checkers keep their baselines, and the chat renders are re-taken with `check_set.py` passing |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The chip reads a display name and opens the grouped picker, in renders `19b` and `19e`.
- **SC-002**: The chat settings panel docks and overlays, in renders `19f` and `19g`.
- **SC-003**: Precedence, old chats, display names, creativity support, picker keys, composer alignment and key collisions are proven by the three new suites.
- **SC-004**: The build prints its `ok` line and two gate runs pass at or above 2928 tests.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A provider rejects `temperature` for a model the policy allows | The chat answer fails with an HTTP error | Creativity is unset by default, so no temperature is sent until a person sets one, and Reset clears it. The policy rules out reasoning models and the CLI and local Gemma paths |
| Risk | Instructions that try to change the evidence rules | An answer could stray from the sources | The block follows the fixed rules and says it cannot override them. The validators still check citations |
| Risk | The composer centre line is computed, not measured | A font's line height could shift the caret a fraction | The geometry test bounds the offset at every zoom. The manual row checks it in the installed app |
| Risk | The panel is cramped in the floating panel | Settings scroll inside a short panel | It overlays and scrolls. The chat window is the roomy place for it |
| Dependency | The 090 head | The branch starts after 090's gates passed | `5d53b507`, both 090 gates at 2967 tests |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The layout follows `mockups/option-a-header-picker-inspector.html`. Component anatomy follows the c107 reference: Untitled UI's select with a combobox, dropdown search, slider and slideout menu, React Aria's ComboBox, MenuTrigger, SubmenuTrigger and Slider for the keys, and Base UI's part names. Values come from the design system only:

| Part | Values |
|------|--------|
| Model chip | `MuesliMenuTrigger` with `MuesliMenuChipLabel`: 11 medium `textSecondary`, 9 point provider glyph, 8 point chevron, 16 point high at `cornerSmall`, `backgroundHover` under the pointer |
| Picker | Menu panel 420 wide (`pickerPanelWidth`), groups titled by provider, rows with at most two `MuesliBadge` neutral tags, the chosen check, a 26 point footer in the metadata ink |
| Panel | `MuesliSidePanel` up to 300 wide, 44 point header and footer, `MuesliFormSectionHeader` blocks at 20 point gaps and 16 point insets, `backgroundBase` docked, `backgroundRaised` with the panel shadow over the conversation |
| Creativity | `MuesliSteppedSlider`: 4 point `surfacePrimary` track, `textSecondary` fill and marks, 14 point `textPrimary` thumb |
| Composer | `composerTextInset` 8 and line padding 5 shared by the editor and placeholder, `composerButtonBottomInset` 5 for the 24 point plus and Send |

Keyboard: Option-Command-M opens the picker, the field keeps focus while Up and Down move, Return chooses, Command-Return sets the default, Right and Left open and close a model's page. Option-Command-I toggles the panel, Escape closes it after find.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

| ID | Question | Default taken |
|----|----------|---------------|
| Q1 | Does chat get its own default model? | Yes. Stored per chat in the existing JSON column, with a chat default that first follows the summary model. Default, pending operator |
| Q2 | Web search? | No. Default, pending operator |
| Q3 | Does Escape close a docked panel too, or only an overlay? | Both, after find and before stopping an answer or closing the window. Default, pending operator |
| Q4 | What does Save as chat default store? | The model, thinking, creativity, instructions and library switch in force for this chat. Command-Return in the picker stores the model only. Default, pending operator |
| Q5 | Creativity temperatures | None to Maximum map to 0, 0.25, 0.5, 0.75 and 1 on Anthropic's scale and 0, 0.3, 0.7, 1.0 and 1.3 elsewhere. Default, pending operator |
<!-- /ANCHOR:questions -->
