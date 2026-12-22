---
title: "Skilled Transcriber Components"
description: "The shared component tiers, rows, action panel, list components and native UI rules of the Skilled Transcriber app."
trigger_phrases:
  - "skilled transcriber components"
  - "TranscriberActionPanel dropdown rule"
  - "settings row and list rows"
  - "component library tiers"
importance_tier: important
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Components

Open this when building or changing a view, row, menu or shared component. The visual reference stays in `app/design-system/README.md` and packet `061-component-library`.

---

## 1. OVERVIEW

### Purpose

Summarise the app component tiers and the native UI rules: the shared rows and controls, the one action panel, the inline tables and the recording interactions.

### When to Use

- Adding a new shared component or a row, menu, badge, callout or table.
- Replacing a native menu or picker with the design-system menu.
- Reviewing a view for focus, hit testing, dictation, IME and undo.

### Source

Distilled from `app/AGENTS.md` lines 145-227 before the app contract became a pointer, `app/design-system/README.md` component sections, `specs/system/010-app-fork-improvements/061-component-library/spec.md` and `app/design-system/styles/mapping.md` section 8.

---

## 2. COMPONENT TIERS

- The component library has token, atom, molecule and organism tiers. Reuse `PageHeader`, `TranscriberActionBar`, `TranscriberListSectionHeader`, `TranscriberBadge`, `TranscriberEmptyState`, `TranscriberCallout`, `TranscriberTagGroup`, `TranscriberSidePanel`, `TranscriberSwitchStyle` and the shared inline-table components before adding a new view.
- Read the design-system README entry for a component before using it. The manifest and entries in `app/design-system/README.md` lines 693-1073 describe anatomy, variants, sizes, states and usage rules.
- Each component keeps its local sizes in a `Tokens` or `Metrics` enum. A screen reads `TranscriberTheme` roles and component enums, never raw values.
- Settings rows use `SettingsRow`, `SettingsSectionHeading` and `SettingsNote`. Align control columns and stack them at narrow widths.
- Editable tables use the shared inline-table component. Every editable cell is a native field so dictation, paste, input methods and undo work.
- Menus and panels use the component family: `TranscriberMenuPanelLayout`, `TranscriberListMetrics`, `TranscriberMenuTriggerLayout`, `TranscriberPopUpButton` and `TranscriberPullDownButton`. Read the numbers from the component tier, never a raw hex.

---

## 3. ONE ACTION PANEL, NO NATIVE DROPDOWN MENUS

- Never add a native SwiftUI `Menu`, menu-style `Picker`, `NSPopUpButton`, `NSMenu` or `.contextMenu` for a dropdown. Use the design system's custom menu (`TranscriberActionPanel`).
- Every item with item actions opens the shared action panel: right click, Control-click, Shift-F10 or the context-menu key shows only that item's actions below it, flipped above near the bottom edge and clamped inside the window.
- Command-K opens a panel that filters by typing and never takes a key a menu item owns. Label the item group with the item's title and the global group with the page name.
- A menu trigger shows the shared key-cap and indicator look. Do not add a second menu path beside the action panel.

---

## 4. NATIVE UI, INPUT AND RECORDING LIFECYCLE

- Reuse the design system in `app/native/sources/native-app/design-system/` for chat presentation and icons. Keep provider, settings and persistence policy in Skilled Transcriber. Preserve upstream credits and licences and update the component documentation when adding adapted components.
- Show actual tool operations and provider-designated reasoning summaries only. Never label generic progress as model reasoning or expose encrypted or raw reasoning. Use one active thinking indicator with Reduce Motion support.
- Native text inputs must accept dictation, paste, IME composition, selection and undo. Test pointer clicks as well as accessibility actions. Decorative borders and overlays must not intercept controls, and clipped content must not cover adjacent headers.
- Verify composer focus after mounting, collapse and reopen, New chat and index navigation. Copy copies the answer with visible confirmation. Full provenance and model metadata belong in export, not the ordinary clipboard.
- Keep notch and floating indicators consistent with the same recording or request state. Dismissing UI or pressing Escape must not stop an established meeting. Meeting stop actions remain explicit.
- Quill's instruction transcription preview is best-effort display. It must not block edit generation or paste, and it must not delete audio still used by another task. Suppress late preview updates after cancellation.
- For affected behaviour, run the relevant navigation, presentation, storage, transport or recording lifecycle regressions and maintain CI shard registration. Use manual native checks for focus, hit testing, dictation and undo. Unit tests alone do not establish those interactions.
- Documentation-only changes do not require an app rebuild. Report validation against the actual tested commit and app lane, and distinguish pending or skipped review checks from approvals.
