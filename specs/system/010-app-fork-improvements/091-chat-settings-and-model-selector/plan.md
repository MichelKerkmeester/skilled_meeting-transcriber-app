---
title: "Implementation Plan: Phase 91: chat-settings-and-model-selector"
description: "How the chat gets its own model, a model picker and a settings panel as Option A: a settings record on the session, a request overlay with tests, the picker and panel on extended Menu panel parts, the composer fixed at its cause, renders, docs and the build and gate runs."
trigger_phrases:
  - "chat settings and model selector plan"
  - "chat model picker plan"
  - "phase 91 plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 91: chat-settings-and-model-selector

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI on macOS 14.2 and later, Swift Testing |
| **Files** | The chat view, chrome, metrics, coordinator and request clients, new catalog, picker, panel and stepped slider files, the Menu panel parts, Settings, Shortcuts, tests, renders, design system, catalog, playbook, changelog and architecture |
| **Storage** | No table change. A chat's settings ride in the session's JSON `body`, and `chat_default` is one optional config key |
| **Testing** | New `ChatModelSettingsTests`, `ChatModelPickerTests` and `ChatComposerRowTests` in `scripts/fork.sh` `TEST_FILTERS`, the chat popover suites, `ScreenshotReferenceRenderTests` fixture renders |
| **Workers** | None. The session wrote and reviewed everything itself |

### Overview

The rules live in pure types: `ChatRequestOverlay` builds a request's config from the chat's settings over the chat default over the summary settings, `ChatModelCatalog` names and badges the models, `ChatCreativityPolicy` decides where a temperature goes, and `ChatModelPickerSections` turns them into Menu panel rows. The views draw those on the shared Menu panel, which gains row badges, a Command-Return command, a Right-arrow page, a key footer and a wider picker width. The composer takes its placeholder offsets and button inset from the editor's own metrics.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] 090 passed its gates, per `~/transcriber-recovery/builds/q090-summary.md`: 2967 tests in 254 suites twice
- [x] Option A of `decision.md` approved by the operator with the design system instruction
- [x] Defaults named in the brief: a chat default model stored per chat in the JSON column, no web search
- [x] The operator's dropdown and component-reference rules read, and the c107 reference read for 091

### Definition of Done
- [x] `bash scripts/fork.sh build` prints its `ok` line on the final app tree
- [x] Two gate runs pass with zero failures at or above 2928 tests, the new suites running
- [x] Checkers keep their baselines and `check_set.py` passes on the full screenshot set
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

| Layer | Owner | Change |
|-------|-------|--------|
| Data | `MeetingChatSettings`, `MeetingChatStore.setSettings` | One optional record per session, merged field by field with `over(_:)` |
| Config | `AppConfig.chatDefault` and three request-only fields | `chat_default` stored, instructions, creativity and the library switch never stored |
| Overlay | `ChatRequestOverlay` | The request config, the model choice that keeps other settings, the instructions block |
| Catalog | `ChatModelCatalog`, `ChatCreativityPolicy` | Groups, display names, badges, temperature support |
| Picker | `ChatModelPickerSections` | Rows, the Command-Return default, the model settings page |
| Menu panel | `TranscriberAction`, `TranscriberActionPanel`, `TranscriberContextMenuCoordinator`, `TranscriberMenuTrigger` | Badges, alternate, detail page, identifier, placeholder, footer, width, kept titles, side-arrow keys |
| Panel | `ChatSettingsInspector`, `TranscriberSteppedSlider` | The side panel and the shared stepped slider |
| Chat view | `MeetingChatView`, `ChatHeaderBar`, `ChatComposerBar` | Chip, picker, panel placement, keys, composer row and plus |
| Requests | `MeetingTextGenerationRequest.init`, `makeRequest`, the native transport | Instructions once per request, temperature where allowed |
| Design system | `README.md`, `design-system.html`, `styles/mapping.md` | The Model Picker and Side Panel entry, composer rules |
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Read 090's summary, clone and branch from its head, copy the packet, read the c107 reference.
2. Data and config: the settings record, the store setter, the chat default and the request-only fields.
3. Catalog, overlay and creativity policy, wired into the request builders.
4. Menu panel extensions and `TranscriberMenuTrigger`, then the picker sections.
5. Header chip, chat settings panel, stepped slider, keys and Escape order.
6. Composer fix: centred row, 24 point plus on the Menu panel, shared insets, docked fill.
7. Suites, focused runs, preview renders, then a full render at the code commit.
8. Docs: catalog and anchors, playbook, changelog, architecture, design system.
9. Build, two gate runs, done-check and local commits. No push and no install.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Concern | Test |
|---------|------|
| Old chats decode, settings round-trip | `ChatModelSettingsTests.oldSessionsDecode` |
| Chat over default over summary | `ChatModelSettingsTests.overlayPrecedence`, `choosingKeepsSettings` |
| Stored and request-only config fields | `ChatModelSettingsTests.configCoding` |
| "sonnet" reads Claude Sonnet | `ChatModelSettingsTests.displayNames` |
| Creativity per provider | `ChatModelSettingsTests.creativitySupport` |
| Instructions and temperature on chat requests only | `ChatModelSettingsTests.requestCarriesChatSettings` |
| Groups, badges, filter | `ChatModelPickerTests.groupsAndBadges` |
| Rows, default, settings page | `ChatModelPickerTests.sectionsAndRows`, `creativityOffRow` |
| Command-Return, Right and Left in the Menu panel | `ChatModelPickerTests.panelKeys` |
| Stepped slider keys and drag | `ChatModelPickerTests.steppedSliderLogic` |
| One centre line at every zoom | `ChatComposerRowTests.oneCentreLine` |
| Docked composer fill | `ChatComposerRowTests.dockedComposerFill` |
| Key collisions and Shortcuts rows | `ChatComposerRowTests.keyCollisions` |
| Panel placement and Escape order | `ChatComposerRowTests.inspectorPlacementAndEscape` |
| No native menu on the new surfaces | `ChatComposerRowTests.customMenusOnly` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

This packet builds on the 090 commit `5d53b507` and its `TranscriberMenuButton` and form parts.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

The work sits in local commits on branch `q091` in its own clone. Nothing is pushed or installed, so rollback is dropping the branch. A chat's settings and `chat_default` are optional, so a build without this packet reads the same database and config and ignores them.
<!-- /ANCHOR:rollback -->
