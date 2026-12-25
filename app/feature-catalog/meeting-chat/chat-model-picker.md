---
title: "Chat model choice"
description: "The model chip opens a searchable picker grouped by provider, and the chat settings panel sets this chat's model, thinking, creativity, instructions and whether this chat may search saved meetings."
trigger_phrases:
  - "chat model choice"
  - "meeting chat model"
  - "choose the chat provider"
  - "chat settings panel"
  - "chat default model"
version: 1.1.0.0
---

# Chat model choice

## 1. OVERVIEW

The model chip opens a searchable picker grouped by provider, and the chat settings panel sets this chat's model, thinking, creativity, instructions and whether this chat may search saved meetings.

A user opens the picker from the model chip on the second line of the chat header, next to the chat title, or with Option-Command-M. The sliders button in the header, or Option-Command-I, opens the chat settings panel. A chat keeps its own model, so a change in one chat never moves the next meeting summary.

---

## 2. HOW IT WORKS

The chip shows the provider glyph, the model's display name from `ChatModelCatalog.displayName` and the thinking level after a middle dot. "sonnet" reads "Claude Sonnet". The chip is a `TranscriberMenuTrigger` that opens the app's Menu panel with a search field, built by `ChatModelPickerSections.make`. Search matches the provider, display name, model ID and the maker when shown. Each connected provider is a group, and each model row carries up to two neutral badges: Default, Thinking, Tools, Vision, On this Mac or the context window. The row for this chat's model carries a check. Each row also names the model's maker from `ModelMaker` on its second line when the maker can be named.

Return chooses the highlighted model for this chat. Command-Return makes it the default for new chats. With the search field empty, Right opens the model's settings page with its thinking levels, its creativity steps or the reason creativity is off, and "Make default for new chats". Left or Escape restores the previous highlight. Choosing creativity also selects that model in the same update. The footer line names those keys. "Chat settings…" opens the panel and "Connect a provider…" opens the Meetings pane of Settings.

A chat's settings are a `MeetingChatSettings` record in the session's JSON body, so older chats decode with none and no table changed. `ChatRequestOverlay.config` builds each request from the chat's settings over the chat default over the meeting summary settings. The chat default is `chat_default` in the config. While it is unset, chats follow the summary model. The Meetings pane shows it as "Chat default model", with "Use summary model" to clear it.

The chat settings panel docks at the trailing edge of the chat window when the window is at least 988 points wide (268 history + 420 conversation minimum + 300 inspector), and overlays the conversation in the floating panel or a narrower window. It holds the model, the thinking level, a creativity slider, standing instructions, the meeting context, the "Search saved meetings" switch, Reset and "Use for new chats". The editor shows inherited instructions. Clearing them keeps this chat free of instructions until Reset. It shows "Files are read when attached. Meeting content goes only to the selected model. Web search is off." Escape closes the panel after find and before the window.

Creativity sets the request temperature only where `ChatCreativityPolicy` allows it: Anthropic, Ollama, LM Studio, a custom endpoint and OpenAI models without reasoning. Claude Code, ChatGPT and Gemma on this Mac show the slider off with the reason. Instructions follow the fixed source rules in the system prompt and never reach a title or a summary request.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/chat-model-catalog.swift` | Shared | line 113: ChatModelCatalog lists the models, names and badges, and ChatRequestOverlay builds a chat request |
| `native/sources/native-app/chat-model-picker.swift` | Handler | line 39: ChatModelPickerSections builds the picker rows, keys and the model settings page |
| `native/sources/native-app/chat-settings-inspector.swift` | Handler | line 17: ChatSettingsInspector holds the chat settings panel |
| `native/sources/native-app/meeting-chat-view.swift` | Handler | Shows the model chip, opens the picker and the panel and sends with the chat's settings |
| `native/sources/native-app/meeting-chat-coordinator.swift` | Handler | Stores a chat's settings, and a new chat's on its first send |
| `native/sources/transcriber-core/meeting-chat-models.swift` | Shared | `MeetingChatSettings` holds one chat's settings |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/chat-settings-and-model-selector-tests.swift` | Automated test | Precedence, old chats, display names, creativity support, picker rows and keys, composer alignment and key collisions |

---

## 4. SOURCE METADATA

- Group: Meeting chat
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-chat/chat-model-picker.md`
- Origin: fork-changed (chat-settings-and-model-selector)

Related references:
- [meeting-chat.md](meeting-chat.md) - Asks and answers questions about saved meetings
- [chat-sessions.md](chat-sessions.md) - Keeps each conversation and its answers
