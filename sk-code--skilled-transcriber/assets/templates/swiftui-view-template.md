---
title: "SwiftUI View Template"
description: "Starting shape for a Skilled Transcriber SwiftUI view that reads TranscriberTheme tokens and shared components."
trigger_phrases:
  - "swiftui view template"
  - "Skilled Transcriber view scaffold"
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

Provide a small SwiftUI view skeleton that follows the app conventions: three-line header, numbered dividers at 200 lines or more counting the three header lines, semantic tokens and shared components.

### Usage

Copy the Swift block into a new kebab-case file under `app/native/sources/native-app/` and rename `MODULE:` to match the file. `TranscriberSettingControl` reads the `transcriberSettingDefinitions` environment, whose key `TranscriberSettingDefinitionsKey` defaults to an empty array. Keep the view inside a settings surface that supplies `.environment(\.transcriberSettingDefinitions, definitions)`, as `settings-page.swift` does. Outside one the control draws `Setting unavailable` for a setting that exists. `SettingsRow` does not supply the environment.

---

## 2. TEMPLATE

```swift
// ───────────────────────────────────────────────────────────────
// MODULE: <View Name>
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import TranscriberCore
import SwiftUI

// MARK: - 1. VIEW

struct <ViewName>: View {
    @State private var selection: <Type>?
    let onAction: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16)
        {
            Text("<Title>")
                .font(TranscriberTheme.headline())
                .foregroundStyle(TranscriberTheme.textPrimary)
            Text("<Helper>")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
            SettingsRow(label: "<Label>") {
                TranscriberSettingControl(controller: <controller>, id: <settingID>)
            }
        }
        .padding(TranscriberTheme.spacing16)
        .background(TranscriberTheme.backgroundBase)
    }
}
```

Keep every colour, radius, spacing and font a `TranscriberTheme` role or a component token. Never add a native `Menu`, menu-style `Picker`, `NSPopUpButton`, `NSMenu`, `.contextMenu` or `.popover` for a dropdown or choice list. Use `TranscriberActionPanel` for a menu. Native popovers remain for cards and editors, such as the meeting-chat citation, not for choice lists.
