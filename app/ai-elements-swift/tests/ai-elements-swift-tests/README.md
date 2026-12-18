---
title: "AI Elements Swift Tests: XCTest Target for AIElementsSwift"
description: "XCTest target for the AIElementsSwift library, covering thinking scale selection, icon geometry, markdown block parsing and reasoning summaries."
trigger_phrases:
  - "ai elements swift tests"
  - "ai thinking scale tests"
  - "markdown block tests"
  - "reasoning duration tests"
version: 1.0.0.0
---

# AI Elements Swift Tests: XCTest Target for AIElementsSwift

---

## 1. OVERVIEW

`ai-elements-swift-tests/` holds the `AIElementsSwiftTests` target. The package manifest points this target at the folder and makes it depend on the `AIElementsSwift` target.

Each file imports `XCTest` and uses `@testable import AIElementsSwift`. `icon-geometry-tests.swift` also imports `SwiftUI`. Each file covers one area of the library: thinking scale selection, icon geometry, markdown block parsing or reasoning summaries.

---

## 2. KEY FILES

| File | Responsibility |
|---|---|
| `ai-thinking-scale-tests.swift` | Tests `AIThinkingScale.available` and `AIThinkingScale.choice` for unsupported choices, rounding, clamping, invalid numbers and empty input. Tests the `AIThinkingDragState` drag lifecycle through `begin`, `update`, `cancel` and `finish`. |
| `icon-geometry-tests.swift` | Builds an `AIIconShape` for every `AIIconName.allCases` value in each weight and checks that each path stays inside the 256 unit view box and scales. Other tests check that composed badges stay in the glyph frame, that the pinned Phosphor subset matches its SHA-256 manifest, and that every checked-in Phosphor name resolves to an `AIIconName` case. |
| `markdown-block-tests.swift` | Tests `AIMarkdownBlock.parse` for tables and their alignment, escaped pipes, code spans, fenced code blocks, partial tables, inert HTML, rules, setext headings, nested lists, quotes that hold other blocks, a table under a list item, a loose item's paragraph and code under a nested item, a backslash ending an item, an empty item, a table row with no pipe, the blank lines a loose item drops and the number column of a list, and how table columns narrow, the long column first and then in proportion. |
| `reasoning-duration-tests.swift` | Tests `AIReasoning.summaryInlineContent` for emphasis and stripped links. Tests `AIReasoning.durationLabel` for missing, invalid, elapsed and very large durations. |

---

## 3. RELATED

- [`ai-elements-swift` README](../../README.md): package overview and component list.
- [`ARCHITECTURE.md`](../../../ARCHITECTURE.md): architecture document for the app.
- [`fork README`](../../../fork/README.md): build command. The test gate command is in section 3. The `run_tests` function in `scripts/fork.sh` runs this package after the app's filtered suites, with its own scratch path under the fork cache. A run that tests only the app package skips it, so run `swift test --package-path ai-elements-swift` by hand after a change here.
