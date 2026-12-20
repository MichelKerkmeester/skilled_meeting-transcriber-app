---
title: "ai-elements-swift Sources: AI Chat Components"
description: "SwiftUI views, icons and theme tokens that render AI chat surfaces for a host app."
trigger_phrases:
  - "ai elements swift"
  - "swiftui chat components"
  - "ai elements theme"
  - "ai tool and reasoning views"
version: 1.0.0.0
---

# ai-elements-swift Sources: AI Chat Components

---

## 1. OVERVIEW

`ai-elements-swift/` holds the SwiftUI source of the AI elements component library. Each file exports one view or one small set of value types. Views take text, selections, state values and callbacks as parameters, and they read visual tokens from the environment.

The package manifest names one target for this folder, copies `resources` as a bundle resource and adds a separate test target outside this folder. Every view file imports `SwiftUI`. `ai-markdown-block.swift` imports `Foundation` and holds the markdown parser.

---

## 2. DIRECTORY TREE

```text
ai-elements-swift/
+-- ai-elements-theme.swift      # Tokens and the theme environment
+-- ai-icon.swift                # Icon names and Phosphor vectors
+-- ai-icon-image.swift          # Cached template NSImage glyphs for AppKit
+-- ai-message.swift             # Message layout by role
+-- ai-disclosure.swift          # Disclosure view and style
+-- ai-tool.swift                # Tool card and state indicator
+-- ai-activity-row.swift        # Activity row by state
+-- ai-reasoning.swift           # Reasoning summary disclosure
+-- ai-shimmer.swift             # Status label with a highlight sweep
+-- ai-response.swift            # Markdown response rendering
+-- ai-markdown-block.swift      # Block parser
+-- ai-markdown-layout.swift     # Code, table and quote layout
+-- ai-source-passage.swift      # Citation passage row
+-- ai-attachment.swift          # Removable attachment chip
+-- ai-attachment-preview.swift  # Attachment preview card
+-- ai-prompt-input.swift        # Prompt composition surface
+-- ai-model-selector.swift      # Model choice list
+-- ai-thinking-slider.swift     # Thinking level slider
+-- ai-elements-showcase.swift   # Debug previews
+-- resources/                   # NOTICE and license texts
`-- README.md
```

---

## 3. KEY FILES

| File | Responsibility |
|---|---|
| `ai-elements-theme.swift` | Holds the `AIElementsTheme` tokens, among them a heading font and ink per level, the Markdown heading top spacing by level, block spacing and blank height the host supplies from its tokens, and a monospaced code font that follow the host zoom, the `aiElementsTheme` environment value and the `aiElementsTheme` view modifier. |
| `ai-icon.swift` | Generated from the pinned Phosphor subset. Defines `AIIconName`, `AIIconWeight`, `AIIconBadge`, the `AIIcon` view and `AIIconShape`, which draws a filled path for each name and weight. |
| `ai-icon-image.swift` | Defines `AIIconImage`, the cached template `NSImage` copies of Phosphor glyphs for AppKit surfaces. |
| `ai-message.swift` | Defines `AIMessageRole` and `AIMessage`, which aligns host content by role. |
| `ai-disclosure.swift` | Defines `AIDisclosure` and `AIElementsDisclosureStyle`, the shared expand control. |
| `ai-tool.swift` | Defines `AIToolState`, `AIExecutionIndicator` and the `AITool` card with input, output and error sections. |
| `ai-activity-row.swift` | Defines `AIActivityState` and `AIActivityRow`, a title with an optional detail and a state indicator. |
| `ai-reasoning.swift` | Defines `AIReasoningState` and `AIReasoning`, which shows a supplied summary behind a disclosure. |
| `ai-shimmer.swift` | Defines `AIShimmer`, a status label with a highlight sweep. The sweep is left out when Reduce Motion is on. |
| `ai-response.swift` | Defines `AIResponse`, which renders headings, nested and task lists, quotes that hold any block, rules, code blocks and tables, and reads its heading spacing, block spacing and blank height from the host theme. |
| `ai-markdown-block.swift` | Defines `AIMarkdownBlock`, `AIMarkdownListItem`, `AIMarkdownTable` and `AIMarkdownLocatedBlock`, and the one-pass block parser: headings of six levels and setext headings, rules, nested bullet, ordered and task lists, quotes, fenced code and tables with aligned columns. `parseLocated` names the source lines of each block, how many quotes hold it and, for a block indented under a list item, the depth of that item. Muesli's meeting notes use the same parser. |
| `ai-markdown-layout.swift` | Defines `AIMarkdownBox`, a code block or table on a raised surface that scrolls sideways with a trailing fade only when its content is too wide, `AIMarkdownTableLayout`, which narrows table columns to the width offered, the one long column first and then each in proportion to how far it can narrow, never past a column's widest drawn word, before a table scrolls at its narrowest, and keeps its measurements in the layout cache, `AIMarkdownQuoteBars`, the bar beside each quoted block, `AIMarkdownBulletMark`, the dot and ring that alternate with list depth, `AIMarkdownListLayout`, which finds the blank lines inside a loose item, the loose items the next item follows straight after and the widest number of each list, `AIMarkdownNumberMark` and `AIMarkdownNumberIndent`, which keep a list's numbers and the blocks its items hold in one column, and `AIMarkdownLayout.cachedDocument`, which keeps the parse and list layout of the last few answers. Muesli's meeting notes use the same pieces. |
| `ai-source-passage.swift` | Defines `AISourcePassage`, a row with a number, metadata, a preview and an action. |
| `ai-attachment.swift` | Defines `AIAttachment`, a chip with an icon, a title and a remove button. |
| `ai-attachment-preview.swift` | Defines `AIAttachmentPreview`, a card with an optional `Image` preview and a remove button. |
| `ai-prompt-input.swift` | Defines `AIPromptInput`, which stacks a header, an editor and a footer in one surface, with optional host corner radius and focus ring values that default to the original look. |
| `ai-model-selector.swift` | Defines `AIModelChoice` and `AIModelSelector`, a row list driven by host choices. |
| `ai-thinking-slider.swift` | Defines `AIThinkingChoice`, `AIThinkingSlider`, `AIThinkingDragState` and `AIThinkingScale`. |
| `ai-elements-showcase.swift` | Holds `#Preview` blocks under `#if DEBUG` and declares no types. |
| `resources/` | Holds `NOTICE` and the `licenses` folder with the bundled license texts. |

---

## 4. BOUNDARIES AND FLOW

| Boundary | Rule |
|---|---|
| Imports | Each view file imports `SwiftUI`. `ai-markdown-block.swift` imports `Foundation` only. |
| Public surface | Types marked `public` form the surface. `AIIconShape`, `AIElementsDisclosureStyle`, `AIExecutionIndicator`, `AIThinkingDragState` and `AIThinkingScale` stay internal. |
| State | Hosts pass text, selections, execution state and callbacks. The views keep local expansion and drag state only. |

`AIResponse` parses its markdown string into `AIMarkdownBlock` values. Muesli's `MeetingNotesView` draws the same blocks from `parseLocated`. `AIReasoning` reuses `AIResponse` for the summary text and `AIShimmer` while the state is not completed. `AITool` and `AIActivityRow` share `AIExecutionIndicator`. `AIDisclosure`, `AITool` and `AIReasoning` share `AIElementsDisclosureStyle`.

```text
AIMarkdownBlock.parse      ◀── AIResponse
AIMarkdownBox              ◀── AIResponse
AIMarkdownTableLayout      ◀── AIResponse
AIMarkdownQuoteBars        ◀── AIResponse
AIMarkdownListLayout       ◀── AIResponse
AIMarkdownNumberMark       ◀── AIResponse, AIMarkdownNumberIndent
AIResponse                 ◀── AIReasoning
AIShimmer                  ◀── AIReasoning
AIExecutionIndicator       ◀── AITool, AIActivityRow
AIElementsDisclosureStyle  ◀── AIDisclosure, AITool, AIReasoning
```

A host view applies the `aiElementsTheme` modifier. Each component view reads the tokens with `@Environment(\.aiElementsTheme)`.

---

## 5. VALIDATION

Run from the repository root:

```bash
bash scripts/fork.sh build
```

The last output line starts with `ok`. Section 3 of the [fork README](../../../fork/README.md) holds the test gate command.

---

## 6. RELATED

- [ai-elements-swift package README](../../README.md)
- [ARCHITECTURE.md](../../../ARCHITECTURE.md)
- [fork README](../../../fork/README.md)
