---
title: "Responsive sidebar overlay"
description: "Below the compact breakpoint the dashboard sidebar starts as the icon rail, opens the full sidebar as a dismissable overlay above the detail, and remembers the regular collapse choice across the round trip."
trigger_phrases:
  - "responsive sidebar"
  - "compact sidebar"
  - "sidebar overlay"
  - "sidebar rail"
version: 1.0.0.0
---

# Responsive sidebar overlay

## 1. OVERVIEW

Below the compact breakpoint the dashboard sidebar starts as the 68 point icon rail. Opening it shows the full 196 point sidebar as an overlay above the detail, on a raised surface with a shadow and a scrim. The overlay closes on an outside click or tap, the close button, Escape, Control-Command-S, choosing a destination and the window growing past the breakpoint. Control-Command-S also opens it from the rail, and in a regular window it switches the inline column between expanded and the rail.

A person meets it on every dashboard screen in a narrow window. In a regular window the sidebar keeps the inline column and its remembered collapse choice.

---

## 2. HOW IT WORKS

`DashboardSidebarPresentation` in `dashboard-sidebar-presentation.swift` owns the state: the mode (`regular` or `compact`), the remembered regular collapse choice (`isWideCollapsed`) and the compact overlay open flag (`isOverlayOpen`). Its `style` is `inline` (regular expanded), `rail` (regular collapsed or compact closed) or `overlay` (compact open). Entering compact starts as the rail whatever the regular choice is. Leaving compact closes the overlay and restores the regular choice. `toggle()` flips the regular choice in regular mode and opens or closes the overlay in compact mode. `outsideInteraction()`, `escapePressed()` and `destinationChosen()` close the overlay and leave the regular choice untouched.

`DashboardWindowLayout` holds the numbers. `sidebarOverlayBreakpoint` is 760 points at actual size, compared in unzoomed points through `rem(760)` like `usesCompactQuickNotes`. An inline full sidebar leaves 760 - 196 - 1 = 563 points of detail, just over the 560 point target. `collapsedSidebarWidth` is 68 and `sidebarWidth` is 196. `detailWidth(windowWidth:style:hairline:)` subtracts the rail and hairline for both `rail` and `overlay`, so opening the overlay never changes the detail width.

`DashboardContentLayout` in `dashboard-root-view.swift` reads the model. In regular mode it lays out the inline column at 196 points or the rail at 68 points beside the detail. In compact mode it keeps the rail beside the detail and draws `DashboardSidebarOverlay` above both in a higher z order. The overlay is 196 points wide at the leading edge, covers the rail and the first 128 points of the detail, pads its content below the titlebar, and uses `backgroundRaised` with a 1 point `listBorder` trailing edge and the shared overlay elevation. The scrim is black at `TranscriberTheme.opacityStrong` (0.60). The motion is `TranscriberMotion.navigation` (0.15 s ease-in-out) slide and fade, removed under Reduce Motion.

`TranscriberOverlayDismissLayer` in `overlay-dismiss-layer.swift` is the reusable dismissal layer. It sits behind the overlay, returns nil from hit testing while inactive, consumes clicks outside the protected leading panel and reports the `.outsideClick` trigger, and installs a local Escape monitor for the host window when its `.escape` trigger is active. Clicks inside the panel pass through to the sidebar content. A sheet attached to the window or Escape in another window is left alone. A text input that is composing marked text, or a text field being edited inside the panel such as a folder rename, takes Escape first, so the first Escape cancels the rename and the next one closes the overlay.

Focus moves into the overlay when it opens. `SidebarOverlayFocus` picks the open folder, else the row of the page behind it, else the close button, and `DashboardSidebarOverlay` moves VoiceOver focus to its contained region labelled Sidebar with the modal trait and identifier `dashboard.sidebar.overlay`. The scrim is hidden from accessibility and hit testing. The rail and the detail are disabled and hidden from accessibility and hit testing while the overlay covers them, and the detail's key monitors are suspended. Tab therefore stays in the panel and the arrows never move the covered list. On close, keyboard focus returns to the rail toggle, except after a chosen destination, which takes the reader to its page (`returnsFocusToToggle`).

`DashboardSidebarCommand` in `dashboard-sidebar-presentation.swift` is the one toggle command. Its `shortcut` is Control-Command-S, the macOS key for a sidebar, and every place that shows the toggle reads it: the View menu item **Show Sidebar** or **Hide Sidebar** with its key equivalent, the toggle button tooltip **Show sidebar ⌃⌘S** or **Hide sidebar ⌃⌘S** on the rail and on the overlay's close button, the last row of each dashboard page's Command-K panel with its key cap, and the Shortcuts table row **Show or hide sidebar**, which keeps that one name whatever the menu item last read. The menu item owns the key, so the panel row draws the cap and leaves the key press to the menu. The dashboard window owns the model, so the menu command and the window's own buttons change one state. The menu item acts only while the dashboard is the key window with no sheet attached. While compact quick notes hides the whole sidebar the model's `canToggle` is false, the menu item is disabled, the panel row is absent and an open overlay closes. The regular column animates with `TranscriberMotion.navigation` and none under Reduce Motion.

`scripts/gate-config.sh` registers `ResponsiveSidebarTests`, `OverlayDismissLayerTests` and `SidebarToggleShortcutTests` in `GATE_TEST_FILTERS`. `SidebarView` gains `onDestinationChosen`, called by its navigation rows, folder rows, Search, Settings and the Chat and Terminal window items. It gains a `surface` colour, defaulting to `backgroundBase` and set to `backgroundRaised` for the overlay slot. `usesCompactQuickNotes`, the top edge rule, folder drag and drop, reordering, hover shortcuts, the recording dot and the update badge keep their existing behaviour.

---

The compact overlay keeps its raised 196 point surface, shadow, scrim and unchanged detail geometry. The header draws the esc key cap and a close mark in place of the collapse toggle. It keeps a 26 point target and reveals Hide sidebar with Control-Command-S on keyboard focus. Escape and an outside click dismiss without activating the dimmed meeting, Tab stays inside the overlay, focus returns to the rail toggle and the remembered wide preference restores at 760 points.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/dashboard-sidebar-presentation.swift` | Shared | line 42: DashboardSidebarPresentation owns the mode, wide collapse memory and overlay state |
| `native/sources/native-app/design-system/organisms/dashboard-sidebar-overlay.swift` | Shared | line 23: DashboardSidebarOverlay draws the compact scrim, raised panel, shadow, motion and accessibility region |
| `native/sources/native-app/design-system/molecules/overlay-dismiss-layer.swift` | Shared | line 38: TranscriberOverlayDismissLayer consumes outside clicks and Escape for an in-window overlay |
| `native/sources/native-app/dashboard-root-view.swift` | Handler | line 131: DashboardContentLayout lays out the inline column or the rail plus overlay |
| `native/sources/native-app/design-system/organisms/sidebar-view.swift` | Handler | line 106: SidebarView draws the sidebar surface, toggle focus binding and destination callback |
| `native/sources/native-app/dashboard-sidebar-presentation.swift` | Shared | line 235: DashboardSidebarCommand holds the Control-Command-S shortcut, the Show and Hide words, the toggle and the Command-K row |
| `native/sources/native-app/app-delegate.swift` | Handler | line 514: addSidebarItem adds the View menu Show Sidebar or Hide Sidebar item with Control-Command-S |
| `native/sources/native-app/recent-history-window-controller.swift` | Handler | line 117: RecentHistoryWindowController owns the window's sidebar model |
| `design-system/components.json` | Shared | Registers Sidebar, Sidebar overlay and Overlay dismiss layer |
| `design-system/README.md` | Shared | Sidebar, Sidebar overlay and Overlay dismiss layer entries and the Responsive sidebar subsection |
| `design-system/design-system.html` | Shared | `#sidebar`, `#sidebar-overlay` and `#overlay-dismiss-layer` specimens |
| `design-system/styles/mapping.md` | Shared | Compact overlay ledger row |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/responsive-sidebar-tests.swift` | Automated test | Breakpoint at two zoom factors, compact start state, overlay open and each close path, wide memory across a compact round trip, detail width unchanged, dismiss geometry, Escape for text input, the keyboard contained in an open overlay and returned on close, the Control-Command-S constant and View menu item, the toggle in both modes, the hidden sidebar and the Command-K row |
| `native/tests/transcriber-tests/window-appearance-tests.swift` | Automated test | Sidebar leading edge, top edge and toggle coverage updated to the presentation-driven layout |
| `native/tests/transcriber-tests/screenshot-reference-render-tests.swift` | Automated test | Reference renders at 600 points for the compact rail and the open overlay and the changed narrow and zoomed shots |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/sidebar-overlay.md`
- Origin: fork-added (responsive-sidebar-overlay)

Related references:
- [sidebar.md](sidebar.md) - The sidebar rows, folders, shortcuts and wide collapse
- [dashboard-window.md](dashboard-window.md) - The window that contains the sidebar
- [zoom.md](zoom.md) - The zoom ladder the unzoomed breakpoint compares against
