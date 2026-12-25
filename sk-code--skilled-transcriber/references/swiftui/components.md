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

Open this when building or changing a view, row, menu or shared component, and read the canonical style reference `app/design-system/DESIGN.md` first as `app/DESIGN.md` requires before changing a shared component. The visual reference stays in `app/design-system/README.md` and packet `061-component-library`.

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

- The component library files shared components as atoms, molecules and organisms under `app/native/sources/native-app/design-system/`, with shared non-component helpers outside those folders. The manifest in `app/design-system/components.json` classifies each component as tier 1 or tier 2. Tier 1 is a single configurable component whose enums are its variants. Tier 2 is a collection or overlay: a tested behaviour model plus a data-driven Root with named slots. The theme's own three tiers are separate: `TranscriberPalette` primitives, `TranscriberTheme` roles and each component's `Tokens` or `Metrics` enum. Reuse `TranscriberPaneHeader`, `TranscriberPathBar`, `TranscriberActionBar`, `TranscriberListSectionHeader`, `TranscriberBadge`, `TranscriberEmptyState`, `TranscriberCallout`, `TranscriberTagGroup`, `TranscriberSidePanel`, `TranscriberSwitchStyle` and the shared inline-table components before adding a new view. The list names examples, not every shared type the app already uses. The manifest in `app/design-system/components.json` is the canonical set to check first.
- Read the design-system README entry for a component before using it. The manifest in `app/design-system/components.json` and the README section 'Component manifest and entries' describe anatomy, variants, sizes, states and usage rules.
- Each component keeps its local sizes in a `Tokens` or `Metrics` enum. A screen reads `TranscriberTheme` roles and component enums, never raw values.
- A date in a list row comes from `TranscriberDateFormatting.listDate`, such as `25.12.2026`, or `listDateTime` where date and clock share one value. A trailing date uses the `.date` column. In a compact earlier Meetings browser column, put the `.date` column text in `subtitleLine` below the title instead of in the trailing accessories. That text is `Today`, `Yesterday` or the `TranscriberDateFormatting.listDate` value supplied by `FolderBrowserLogic.shortDate`. Never format a list date in the view.
- Settings rows use `SettingsRow`, `SettingsSectionHeading` and `SettingsNote`. Align control columns and stack them at narrow widths.
- Editable tables use the shared inline-table component. Every editable cell is a native field so dictation, paste, input methods and undo work.
- Menus and panels use the component family: `TranscriberMenuPanelLayout`, `TranscriberListMetrics`, `TranscriberMenuTriggerLayout`, `TranscriberPopUpButton`, `TranscriberMenuButton` and `TranscriberMenuTrigger`. Read the numbers from the component tier, never a raw hex.

---

## 3. ONE ACTION PANEL, NO NATIVE DROPDOWN MENUS

- Never add a native `Menu`, menu-style `Picker`, `NSPopUpButton`, `NSMenu`, `.contextMenu` or `.popover` for a dropdown or choice list. Use `TranscriberActionPanel` for a menu. Native popovers remain for cards and editors, such as the meeting-chat citation, not for choice lists.
- Every item with item actions opens the shared action panel: right click, Control-click, Shift-F10 or the context-menu key shows only that item's actions in the floating Menu panel window. A pointer-opened context request uses the press x and the item's top in screen coordinates. Keyboard opening uses the focused item's leading-top anchor. The panel can cross window edges and flips and clamps to the visible screen frame. Command-K remains an in-window overlay.
- Command-K opens a panel that filters by typing and never takes a key a menu item owns. Label the item group with the item's title and the global group with the page name.
- A menu trigger shows the shared menu label and optional caretDown indicator. Do not add a second menu path beside the action panel.

---

## 4. PAGE-LOCAL EDITABLE CARDS

Insights composes its existing `TranscriberCard` content with the page-local `InsightsEditableCard`. Use `TranscriberGripDots` for the grip and `TranscriberRevealedButtonStyle(base:isVisible:)` for the grip and Hide. The grip uses base `.transcriber(.quiet, compresses: false)` and Hide uses base `.transcriber(.secondary)`, both with `isVisible: showsControls`, where `showsControls == hovering || restingHover || focused || hideFocused || dragging`. Use `TranscriberMenuTrigger` for Cards and `.transcriberItemContextMenu` for Move earlier, Move later and Hide. The control stack applies `.allowsHitTesting(showsControls)` to pointer hit testing. Never add a native menu or a second card chrome for this pattern.

`insights-layout.swift` owns the card names, pure packing, preference store and undo session. `insights-card-editing.swift` owns the direct-child flow layout and drag state. Layout, keyboard focus and the drag target join `InsightsCardsInputs`. Drag offset and pointer hover stay outside it, so continuous movement does not describe the cards again. Fields, charts and open panels keep their own Escape, arrow and Command-Z behavior. A new shared view still needs the `Transcriber` prefix, a manifest entry and its component page, while these page-local Insights types stay out of the shared component tiers.

### Drag hand cursor

`TranscriberDragHandCursorModifier` and `DragHandCursorOwner` in `design-system/atoms/drag-hand-cursor.swift` own the open hand, closed hand and arrow for dedicated drag grips and headings. Apply `.dragHandCursor(isDragging:)` only where dragging is the direct action. Click-first rows, the notes plus and the Curiosities disclosure keep the arrow. Hover stays inside the modifier and its hit-test-transparent AppKit tracking view, so it does not redraw the page or change focus, help or VoiceOver.

Notes blocks and Insights cards own their drag gestures. Their tracking view reasserts the closed hand after mouse events and releases it on release, Escape, disappearance, hiding and key-window loss. Folder grips and sidebar section headings use system drags. `FolderDragSession` and `SidebarDragSession` request the closed hand only at their existing boundaries and clear it with the provider, because macOS owns the pointer during those drags. `DragHandCursorTests` covers the owner with an injected setter and reads the integration sources. It uses no preference domain, library or notification bus. A person still needs to see the actual pointer, especially during a system drag.

### Whole names of cut sidebar rows

`SidebarNameProbe`, `SidebarNameTipKey` and `SidebarNameTipOverlay` in `design-system/organisms/sidebar-view.swift` show a cut folder name or running meeting title whole. The probe stands only behind the name under the pointer, because measuring every row would cost each step of a window resize. The window draws the name from an anchor preference, so the narrow column never clips it. Leave the system `.help` empty while the name is cut, or two tooltips show.

## 5. NATIVE UI, INPUT AND RECORDING LIFECYCLE

- Reuse the design system in `app/native/sources/native-app/design-system/` for chat presentation and icons. Keep provider, settings and persistence policy in Skilled Transcriber. Preserve upstream credits and licences and update the component documentation when adding adapted components.
- Use `TranscriberRevealedButtonStyle(base:isVisible:)` when a shared button hides its drawing at rest. Hidden drawing leaves these buttons keyboard- and VoiceOver-reachable.
- Show actual tool operations and provider-designated reasoning summaries only. Never label generic progress as model reasoning or expose encrypted or raw reasoning. Use one active thinking indicator with Reduce Motion support.
- Native text inputs must accept dictation, paste, IME composition, selection and undo. Test pointer clicks as well as accessibility actions. Decorative borders and overlays must not intercept controls, and clipped content must not cover adjacent headers.
- Verify composer focus after mounting, collapse and reopen, New chat and index navigation. Copy copies the answer with visible confirmation. Full provenance and model metadata belong in export, not the ordinary clipboard.
- Keep notch and floating indicators consistent with the same recording or request state. Dismissing UI or pressing Escape must not stop an established meeting. Meeting stop actions remain explicit.
- Quill's instruction transcription preview is best-effort display. It must not block edit generation or paste, and it must not delete audio still used by another task. Suppress late preview updates after cancellation.
- For affected behaviour, run the relevant navigation, presentation, storage, transport or recording lifecycle regressions and maintain CI shard registration. Use manual native checks for focus, hit testing, dictation and undo. Unit tests alone do not establish those interactions.
- Documentation-only changes do not require an app rebuild. Report validation against the actual tested commit and app lane, and distinguish pending or skipped review checks from approvals.
