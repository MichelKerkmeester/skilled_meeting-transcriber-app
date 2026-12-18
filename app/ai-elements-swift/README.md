# AI Elements Swift

Native SwiftUI components for AI chat interfaces, maintained by [Muesli-HQ](https://github.com/Muesli-HQ). Build conversations with Markdown answers, reasoning summaries, tool activity, model selection, attachments, and source previews.

The library adapts component patterns from [Vercel AI Elements](https://github.com/vercel/ai-elements) and renders [Phosphor](https://phosphoricons.com) artwork as SwiftUI vectors. It is an independent community project, with no affiliation with Vercel.

- **Native UI:** SwiftUI views with no web view or JavaScript runtime.
- **No package dependencies:** bring your own model provider, networking, and persistence.
- **200 Phosphor icons in three weights:** generated SwiftUI vectors from a pinned `@phosphor-icons/core` 2.1.1 subset.
- **macOS 14.2+ and iOS 17+:** macOS is tested; iOS support is declared but has not been device-tested.

## Install

Add the repository in Xcode under **File → Add Package Dependencies**, or use Swift Package Manager:

```swift
.package(
    url: "https://github.com/Muesli-HQ/ai-elements-swift.git",
    from: "0.3.0"
)
```

Add the product to your target:

```swift
.product(name: "AIElementsSwift", package: "ai-elements-swift")
```

The examples below use the public API available in 0.3.0. This README describes the current `main` branch, which also includes the compact reasoning-header and tool-icon refinements made after that tag.

## Build an answer

```swift
import SwiftUI
import AIElementsSwift

struct AssistantAnswer: View {
    let markdown: String
    let reasoningSummary: String

    var body: some View {
        AIMessage(role: .assistant) {
            VStack(alignment: .leading, spacing: 16) {
                if !reasoningSummary.isEmpty {
                    AIReasoning(
                        summary: reasoningSummary,
                        state: .completed
                    )
                }

                AIResponse(markdown)

                AISourcePassage(
                    number: 1,
                    metadata: "Transcript · 10:42",
                    preview: "We agreed to review the proposal next week."
                ) {
                    // Navigate to the source in your app.
                }
            }
        }
    }
}
```

Your app supplies the content and state. Components do not call a model, retrieve documents, validate citations, or store conversations.

## Components

| Area | Components | What they provide |
| --- | --- | --- |
| Messages | `AIMessage` | Role-aware layout and user-message bubbles |
| Responses | `AIResponse`, `AIMarkdownBlock`, `AIMarkdownBox`, `AIMarkdownTableLayout` | Native Markdown layout: six heading levels, nested and task lists, quotes that hold any block, rules, code fences, and tables with aligned columns that narrow to fit before they scroll |
| Composer | `AIPromptInput`, `AIAttachment` | Input surface with header/editor/footer slots and removable context chips |
| Model controls | `AIModelSelector`, `AIThinkingSlider` | Model choices and discrete supported thinking levels |
| Reasoning | `AIReasoning`, `AIShimmer` | Expandable provider summaries and animated status text |
| Tools | `AITool`, `AIActivityRow` | Input/output/error disclosures and explicit execution states |
| Sources | `AISourcePassage`, `AIDisclosure` | Passage previews and expandable content |
| Styling | `AIElementsTheme`, `AIIcon` | Environment-based colors and native Phosphor vectors |

`AIPromptInput` accepts your own editor; keyboard shortcuts, sending, uploads, and mention autocomplete remain under your control. It also accepts a host `cornerRadius` and `showsFocusRing` option, defaulting to the original 24 point corner and focused ring, so a host can draw a square field with only its caret as the focus mark. Model controls use host-supplied choices and callbacks so your app can enforce provider capabilities and save preferences.

`AIReasoning` displays only the provider-visible summary you supply. It does not generate or extract reasoning. Pass actual request state and, optionally, a measured duration; no duration is invented. Tool cards similarly display real execution events supplied by the host. Shimmer becomes static when Reduce Motion is enabled.

Markdown support is intentionally bounded: no full CommonMark parity, syntax highlighting, or math layout. Reasoning summaries render Markdown without active links. See [PORTING.md](PORTING.md) for component coverage and remaining work.

## Icons

`AIIconName` holds **200 Phosphor icons** generated from a pinned subset of
[`@phosphor-icons/core`](https://github.com/phosphor-icons/core) 2.1.1. Every icon is
drawn in three weights: `bold` (the default line weight), `fill` (state glyphs) and
`regular` (display sizes of 24 points and up). `AIIconBadge` composes a small second
glyph at the lower trailing corner for meanings Phosphor has no single glyph for.
The artwork lives in `upstream/phosphor/{bold,fill,regular}`, with the SHA-256 of every
file in `upstream/phosphor/manifest.json`.

### Use an icon

```swift
Button {
    // Start a search.
} label: {
    AIIcon(.magnifyingGlass, size: 18)
        .foregroundStyle(.secondary)
}
.accessibilityLabel("Search")
```

Icons are filled SwiftUI shapes on a 256 unit grid, scaled to the frame you give them,
so they stay sharp at every zoom step. They are decorative to accessibility (pass
`isDecorative: false` when the glyph carries meaning on its own); label the enclosing
control. `AIIconImage.image(_:weight:size:badge:)` returns a cached template `NSImage`
for AppKit surfaces.

To regenerate, edit the SVGs in `upstream/phosphor/`, update `manifest.json`, and run:

```sh
python3 scripts/generate_icons.py
swift test
```

The generator fails on unsupported SVG elements, view boxes or commands. Keep the
Phosphor notice intact and do not edit generated paths by hand.

## Develop and contribute

Open the package in Xcode to explore `AIElementsShowcase` previews, or run:

```sh
swift build
swift test
```

Tests check icon geometry in every weight, the composed badges, the pinned Phosphor manifest and SHA-256 hashes, Markdown behavior, thinking-level selection, and reasoning-summary formatting.

Contributions should keep provider and application policy outside the UI package. For new components, document supported upstream behavior and any intentional differences, and check keyboard access and Reduce Motion behavior where applicable.

## Credits and licenses

Swift adaptations are licensed under [Apache-2.0](LICENSE). See [NOTICE](NOTICE) for attribution.

- **Vercel AI Elements** supplies the original component patterns and interaction reference. Copyright 2023 Vercel, Inc.; [Apache-2.0 license](licenses/AI-Elements-LICENSE).
- **Phosphor Icons** (`@phosphor-icons/core` 2.1.1) supply the icon artwork under MIT, copyright (c) 2023 Phosphor Icons. See the [Phosphor notice](licenses/Phosphor-Icons-MIT.txt).

Notices are also bundled in the package resources. This project is a SwiftUI adaptation with partial upstream behavior coverage, not an official Vercel release or an API-compatible replacement for the TypeScript library.

`AIAttachmentPreview` presents a supplied thumbnail above a file name/detail, with optional removal. Hosts own asynchronous loading and bounded memory caching; this view never reads files.
