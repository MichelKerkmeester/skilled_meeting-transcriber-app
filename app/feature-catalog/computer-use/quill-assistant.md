---
title: "Quill assistant window"
description: "The Quill assistant window shows the answer below the notch with the spoken question, a Copy button and a Follow up button."
trigger_phrases:
  - "quill assistant window"
  - "quill answer"
  - "quill follow up"
  - "quill new conversation"
version: 1.0.0.0
---

# Quill assistant window

## 1. OVERVIEW

The Quill assistant window shows the answer below the notch with the spoken question, a Copy button and a Follow up button.

The user meets it after a Quill turn ends with an answer or a report about the paste. The window stays until the user starts a new conversation or dismisses the answer, or until the notch shows another state.

---

## 2. HOW IT WORKS

The answer panel draws through the shared `QuillAssistantView` in `design-system/organisms/quill-answer-panel.swift` with `QuillAssistantContent`, `QuillAssistantFooter` and `QuillAssistantLayout`. The footer labels the pencil control New conversation beside the bordered Follow up capsule with its microphone glyph, grouped apart from Follow up, with Copy and inline Copied feedback on the left. The panel keeps a 16 point inset and a 10 point question gap. The panel height is bounded between 96 and 420 points. The scrolling content viewport is `max(1, panel height - QuillAssistantLayout.chromeHeight)`, where `chromeHeight` is 70 points. `footerActionGap = 12` points is the horizontal spacing between footer actions and `spacing = 12` points is the vertical spacing before the footer. Long answers scroll while the footer stays reachable.


### The answer panel

`completeQuillAssistant` adds the turn to `QuillAssistantConversation`, writes the history entry and calls `showQuillAnswer` with the response and the question. The notch opens a panel titled "Quill" with the detail "Response" and hosts `QuillAssistantView` beneath the notch.

`QuillAssistantView` scrolls `QuillAssistantContent`. That content shows the question as a caption when it is not empty and renders the answer through `TranscriberMarkdownResponse` with text selection enabled. `QuillAssistantLayout` measures the content in a hosting view. `height` keeps the panel between a minimum height and the maximum that the notch passes in.

### Actions

"Copy" writes the answer to the pasteboard and switches its label to "Copied" until the answer changes. "Follow up" starts another Quill turn through `startToggleMode`. The pen button, labelled "New conversation", hides the panel, resets the conversation, clears the preview and starts a new listening turn.

When a paste does not finish, `finishQuilTask` puts the message above the generated text, so the panel shows both.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/design-system/organisms/quill-answer-panel.swift` | Handler | line 13: QuillAssistantView draws the answer, the question and the footer buttons |
| `native/sources/native-app/notch-indicator-controller.swift` | Handler | `showQuillAnswer` opens the panel and hosts the view beneath the notch |
| `native/sources/native-app/controller.swift` | Handler | `completeQuillAssistant` supplies the answer, the question and the dismiss action |
| `native/sources/native-app/quill-assistant.swift` | Shared | Holds the conversation turns and the reply action |
| `native/sources/native-app/floating-indicator-controller.swift` | Handler | `FloatingIndicatorController` forwards the answer to the notch panel |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/notch-indicator-tests.swift` | Automated test | Builds `QuillAssistantView` and checks the heights from `QuillAssistantLayout` |
| `native/tests/transcriber-tests/quill-assistant-tests.swift` | Automated test | Checks `QuillAssistantConversation` and the Quill request and client |

---

## 4. SOURCE METADATA

- Group: Computer use
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `computer-use/quill-assistant.md`
- Origin: upstream

Related references:
- [quill-rewrite.md](quill-rewrite.md) - Quill rewrites selected text
- [quill-instruction-preview.md](quill-instruction-preview.md) - Quill instruction preview
