---
title: "SwiftUI View Template"
description: "Starting shape for a Skilled Transcriber SwiftUI view that reads MuesliTheme tokens and shared components."
trigger_phrases:
  - "swiftui view template"
  - "muesli view scaffold"
  - "design system view template"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# SwiftUI View Template

Copy this shape for a new view in the Skilled Transcriber app. Replace every angle-bracket placeholder and keep the header, tokens and shared components.

---

## 1. OVERVIEW

### Purpose

Provide a small SwiftUI view skeleton that follows the app conventions: three-line header, numbered dividers above 200 lines, semantic tokens and shared components.

### Usage

Copy the Swift block into a new kebab-case file under `app/muesli-native/sources/muesli-native-app/` and rename `MODULE:` to match the file.

---

## 2. TEMPLATE

```swift
// ───────────────────────────────────────────────────────────────
// MODULE: <View Name>
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import MuesliCore
import SwiftUI

// MARK: - 1. VIEW

struct <ViewName>: View {
    @State private var selection: <Type>?
    let onAction: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing)
        {
            Text("<Title>")
                .font(MuesliTheme.headline)
                .foregroundStyle(MuesliTheme.textPrimary)
            Text("<Helper>")
                .font(MuesliTheme.caption)
                .foregroundStyle(MuesliTheme.textSecondary)
            SettingsRow("<Label>") {
                MuesliSettingControl(controller: <controller>, id: <settingID>)
            }
        }
        .padding(rem(16))
        .background(MuesliTheme.backgroundBase)
    }
}
```

Keep every colour, radius, spacing and font a `MuesliTheme` role or a component token. Never add a native `Menu`, menu-style `Picker`, `NSPopUpButton`, `NSMenu` or `.contextMenu`. Use `MuesliActionPanel` for a menu.
