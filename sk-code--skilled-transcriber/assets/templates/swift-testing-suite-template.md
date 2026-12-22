---
title: "Swift Testing Suite Template"
description: "Starting shape for a Skilled Transcriber swift-testing suite that uses fixtures and no network."
trigger_phrases:
  - "swift testing suite template"
  - "Skilled Transcriber test scaffold"
  - "swift-testing fixture template"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# Swift Testing Suite Template

Copy this shape for a new suite under `app/native/tests/transcriber-tests/`. Add the suite type name to `TEST_FILTERS` in the same commit.

---

## 1. OVERVIEW

### Purpose

Provide a swift-testing skeleton with `@Suite`, `@Test`, `#expect` and `#require`, and the fixture-only rule beside it.

### Usage

Copy the Swift block into a kebab-case `*-tests.swift` file, rename the suite and type, then add the type name to `GATE_TEST_FILTERS` in `scripts/gate-config.sh`.

---

## 2. TEMPLATE

```swift
// ───────────────────────────────────────────────────────────────
// MODULE: <Feature> Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberCore
@testable import TranscriberNativeApp

@Suite("<Display name>")
struct <FeatureName>Tests {
    @Test("<behaviour sentence>")
    func <behaviourName>() throws {
        let fixture = try Fixture.make()
        let value = try #require(fixture.<entry>)
        #expect(value == "<expected>")
    }
}
```

Write invented fixture data only. Never call a network provider from the suite. A file with more than one `@Suite` needs one `TEST_FILTERS` line per suite type name.
