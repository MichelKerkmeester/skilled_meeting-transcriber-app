---
title: "Decision: chat settings and model selector"
description: "The design options for a chat model picker, per-chat model settings and a chat settings panel, with Option A approved: header chip, searchable picker grouped by provider, model settings page and a docked side panel."
trigger_phrases:
  - "chat settings and model selector decision"
  - "chat model picker option"
importance_tier: "normal"
contextType: "decision"
---
# Decision: chat settings, model selector and model settings

> Design and research only. Nothing here changes app source. Mockups: `mockups/index.html`, with PNG renders in `mockups/png/`. Findings and sources: `research/research.md`.

---

## 1. The problem in one paragraph

The chat window shows its model as the raw id "sonnet" in 11 point gray, the model is global and shared with meeting summaries, so changing it in chat silently changes the next summary, and the two icons top right are unlabeled, with the sliders one leaving the chat to open the main Settings page. There is no place for chat settings: no per-chat model, no instructions, no creativity, and the tools are invisible. The composer's plus, placeholder and Send sit on three different vertical anchors.

---

## 2. Options

### A. Header picker and a chat settings inspector (Raycast parity)

`mockups/option-a-header-picker-inspector.html`

The model stays on the title line, as 070 placed it, as a chip with a provider glyph, the display name and the thinking level. It opens a searchable popover grouped by provider with capability badges, keyboard driven (⌥⌘M, type to filter, ↵ for this chat, ⌘↵ to make it the default, → for model settings). The sliders button opens a docked inspector (⌥⌘I) for this chat: model and thinking, creativity, instructions, meeting context, skills and tools, Reset, and Save as chat default.

- **For:** closest to Raycast and to the operator's 070 reference. Keeps the 44 point composer. Every setting is visible and live, with no modal. Per-chat values over a chat default match Raycast, BoltAI and TypingMind.
- **Against:** the inspector takes 300 points, so at the 520 point minimum width it must overlay the conversation instead of docking. A new chat-default setting has to be explained once ("Meeting summaries keep their own model").

### B. Composer controls

`mockups/option-b-composer-controls.html`

The model and thinking move into the composer as chips beside Send, as in Claude desktop, Gemini and Perplexity. A short menu opens upward with four recent models, More models, and Thinking and Creativity submenus. The rest sits in a modal sheet with four tabs. The composer becomes two rows.

- **For:** the model is next to the question it answers. The two-row composer fixes the alignment by construction.
- **Against:** reverses 070's scored decision ("Model in the composer" is a gap in `070/spec.md` §3.4) and departs from the Raycast reference the operator asked for. About 36 points taller at rest, which hurts the 260 point docked panel. A modal sheet hides the conversation while settings change. No filter in the menu.

### C. Presets first

`mockups/option-c-presets.html`

A preset bundles model or Inherit, instructions, creativity, thinking, skills and a starting scope. The title line names the preset and its model. The picker has Presets and Models tabs. The inspector edits the preset, and a chat can detach to keep one-off changes.

- **For:** the most capable, and the full Raycast feature. Reusable setups such as "Recap writer" or "Private, on this Mac" fit how the library is used.
- **Against:** the largest build: preset storage, an editor, starters, import or export, and lock and detach rules. Overlaps with meeting templates, which are already skills. Two concepts (preset and chat settings) to learn on day one.

---

## 3. Recommendation

**Option A, built so that C's presets can follow on the same record.**

A answers all three parts of the request (chat settings, a clear model selector, model settings) inside the layout the operator already approved in 070, and it keeps Raycast's placement. The per-chat settings record it introduces has the same shape a preset needs, so presets become a later step that adds storage and an editor, not a second pipeline. B fixes the composer by changing its shape, but A fixes the same defect in the 44 point row, and B costs the Raycast likeness and a settled 070 decision.

Two decisions come with A and need the operator's yes:

1. **Chat gets its own default model.** New chats start from a chat default that is first set to the current summary model. Changing the model in a chat changes that chat only. ⌘↵ in the picker, or Save as chat default, changes the chat default. Meeting summaries keep their own setting in Settings.
2. **No web search.** Raycast offers it. Here it would send meeting content to a search service, which the `AGENTS.md` boundary rules out. The panel shows only the library and document tools.

---

## 4. Build plan for A

Rough, for sizing. Paths under `app/muesli-native/sources/`.

| Step | Files | Change |
| --- | --- | --- |
| 1. Data | `muesli-core/meeting-chat-models.swift` | Add an optional `MeetingChatSettings` to `MeetingChatSession`: backend, model, reasoning effort, creativity, instructions, tool switches. Sessions are a JSON `body` column (`muesli-core/meeting-chat-sql.swift:66`), so old rows decode with nil and no table changes |
| 2. Chat default | `muesli-native-app/models.swift` (`AppConfig`), `muesli-native-app/muesli-settings-definitions.swift`, `muesli-native-app/settings-view.swift` | New optional `chatDefault` config value. Nil means "same as summaries", so existing configs keep today's behavior. One Settings row, "Chat default model", under the meeting AI section |
| 3. Request overlay | `muesli-native-app/meeting-chat-coordinator.swift` (`send` at `:706`, `:796`, `:859`), `muesli-native-app/meeting-chat-client.swift` | Build the request `AppConfig` from global config plus chat default plus the session's settings. Append the instructions after the fixed library rules in `makePrompt`. Turns already record provider and model |
| 4. Creativity | `muesli-native-app/meeting-text-generation-client.swift` and the per-provider clients | Map None to Maximum onto temperature only where the provider accepts one. Report "not supported" for Claude Code and reasoning models, which the panel shows as disabled with its reason |
| 5. Model catalog | new `muesli-native-app/chat-model-catalog.swift` | One list of providers and models with display names, connection state, download state and capabilities (thinking from `ReasoningEffortPolicy`, tools from `supportsNativeTools`, context from `SummaryModelPreset`). Fixes "sonnet" by reading `SummaryModelPreset.label` |
| 6. Picker | replace `muesli-native-app/meeting-chat-model-picker.swift`, extend `ai-elements-swift/sources/ai-elements-swift/ai-model-selector.swift` additively | Searchable grouped list, badges, keyboard, a model settings page inside the popover |
| 7. Header chip | `muesli-native-app/chat-popover-chrome.swift` (`ChatHeaderBar`), `chat-popover-metrics.swift` (`modelLine`) | The subtitle model button becomes a chip with glyph, display name and level. The sliders button opens the inspector instead of the Settings page |
| 8. Inspector | new `muesli-native-app/chat-settings-inspector.swift`, `muesli-native-app/chat-window-controller.swift`, `muesli-native-app/meeting-chat-view.swift` | Docked at the trailing edge of the window, overlay in the floating panel and below 720 points of width |
| 9. Keys | `chat-popover-metrics.swift` (`ChatPopoverKeys`), `shortcuts-table-layout.swift` | ⌥⌘M and ⌥⌘I, proven free by the main-menu collision test, listed in the Shortcuts table |
| 10. Composer fix | `chat-popover-chrome.swift` (`ChatComposerBar`), `meeting-chat-view.swift` (`composerPlusMenu`), `chat-popover-metrics.swift`, `muesli-native-app/dashboard-root-view.swift` | See section 5. Can ship first, alone |
| 11. Tests and docs | `tests/muesli-tests/chat-popover-layout-tests.swift` and a new settings suite, `scripts/fork.sh` `TEST_FILTERS`, feature catalog, testing playbook, changelog, `app/design-system/` note | Overlay precedence, old sessions decoding, display names, creativity support per provider, composer geometry, key collisions |

Order: 10, then 1 to 3, then 5 to 8, then 4 and 9, then 11. Presets (option C) would add a store, an editor and the Presets tab on top of steps 1 and 6.

---

## 5. Composer misalignment: root cause

From the code on `main` (`e4669b1`):

1. **Bottom alignment.** `ChatComposerBar` lays its row out with `HStack(alignment: .bottom)` (`chat-popover-chrome.swift:287`). The plus and Send pin to the bottom of the row instead of its centre.
2. **Placeholder on its own offset.** The placeholder sits in a `ZStack(alignment: .topLeading)` with a fixed 6 point top padding (`:289-295`), while the `NSTextView` draws its first line from an 8 point `textContainerInset` (`meeting-chat-view.swift:1068`, `:1174`). The placeholder and the caret do not share a baseline, and neither is centred.
3. **The plus is not a 24 point box.** It is a SwiftUI `Menu` with `.menuStyle(.borderlessButton)` (`meeting-chat-view.swift:514-547`). On macOS that style draws the label through a pull-down button and drops the label's `frame` and `contentShape`, so only the small glyph draws, bottom aligned and lower than Send. Inferred from the style's known behavior and the screenshot, not yet proven with a debug border.
4. **Something showing under the corner.** The docked bottom edge sits in `.safeAreaInset(edge: .bottom)` (`dashboard-root-view.swift:294`) with its fill at zero opacity unless it floats (`:498`). List rows scroll under it and show in the 12 point gap below the composer, cut by the action bar. Inferred from the code and the second screenshot.

**Fix:** centre the row (`alignment: .center`) while the draft is one line and pin the plus and Send 10 points from the bottom once it grows. Make the plus a real 24 point `Button` that opens the menu, as Send already is. Derive the placeholder's offsets from the editor's own inset and its 5 point line fragment padding instead of fixed numbers. Give the docked bottom edge the page fill (`backgroundBase`). Add a geometry test to `ChatPopoverLayoutTests` that checks the plus, placeholder and Send share one centre line.

**Build note.** The installed app shows the placeholder "Ask about your meetings, @ a meeting, / for skills…", which no commit holds, so the screenshots came from a build of uncommitted work. The layout code above is the same, so the cause stands.

---

## 6. Open points

- Packet 070's "finding 11" was not found in any file (`research/research.md` §1.5). Its location is needed to check it against this design.
- The creativity rules per provider, mainly Anthropic with extended thinking and the ChatGPT reasoning models, need a check against each API's current docs at build time.
- ⌥⌘M and ⌥⌘I are proposals until the collision test passes.
