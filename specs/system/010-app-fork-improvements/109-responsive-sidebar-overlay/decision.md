---
title: "Decision: responsive sidebar overlay"
description: "The SwiftUI shape chosen for the responsive sidebar, the reference for each rule, the tests and the defaults pending the operator."
trigger_phrases:
  - "responsive sidebar decision"
  - "sidebar overlay decision"
importance_tier: "normal"
contextType: "implementation"
---
# Decision: responsive sidebar overlay

## 1. Decision in one line

Add one `DashboardSidebarPresentation` model that owns the compact or regular mode, the remembered regular collapse choice and the compact overlay open state. `DashboardContentLayout` lays out the inline column in regular mode, or the 68 point rail beside the detail plus a dismissable, focus-managed overlay holding the full 196 point sidebar in compact mode. Dismissal is the reusable `TranscriberOverlayDismissLayer`. The three shared components are registered in the design system.

The shape follows the 107 tiered hybrid: a pure, testable presentation model owns state and transitions, and thin SwiftUI views read it.

---

## 2. Reference for each rule

| Rule | Decision | Reference |
| --- | --- | --- |
| State model | `DashboardSidebarPresentation` owns `mode` (`regular` or `compact`), `isWideCollapsed` (the user's own regular-mode choice) and `isOverlayOpen` (compact overlay). It exposes a computed `style` (`inline`, `rail`, `overlay`) and methods for every transition | shadcn/ui Sidebar `SidebarProvider` and `useSidebar` (`open`, `openMobile`, `isMobile`, `toggleSidebar`, `state`). React Aria `OverlayTriggerState` keeps trigger state outside the overlay parts |
| Split state from parts | `DashboardContentLayout` reads the model and asks the sidebar builder for one slot (`inline`, `rail` or `overlay`). `SidebarView` draws the same expanded or collapsed content and calls the model's actions. No sidebar row holds open or collapse state of its own | shadcn/ui parts read `useSidebar()`. Untitled UI renders one `content` block in a desktop host and a mobile dialog host |
| Wide mode unchanged | Regular mode keeps today's inline 196 point column or 68 point rail. `toggle()` flips `isWideCollapsed` only in regular mode | The app's existing `DashboardSidebarPresentation.isCollapsed` and `SidebarToggleButton` |
| Regular-mode memory | `isWideCollapsed` is never written by compact transitions. Opening or closing the overlay leaves it alone, and leaving compact restores it | shadcn/ui keeps desktop `open` and mobile `openMobile` as two separate states |
| Breakpoint | `DashboardWindowLayout.sidebarOverlayBreakpoint = 760`. `usesCompactSidebar(width:)` is `width < rem(760)` so it compares in unzoomed points like `usesCompactQuickNotes`. An inline full sidebar leaves 760 - 196 - 1 = 563 points of detail at the boundary, just over the 560 point target | shadcn/ui `useIsMobile()` switches a mode at a fixed width. The app's own media-query rule in `usesCompactQuickNotes` |
| Compact start state | Entering compact sets `mode = .compact` and closes the overlay, so the compact sidebar starts as the rail whatever `isWideCollapsed` was. `update(isCompact:)` on the initial layout guarantees the start state for a window that opens narrow | shadcn/ui mobile starts with `openMobile = false` regardless of desktop `open` |
| Rail width | `DashboardWindowLayout.collapsedSidebarWidth = 68`, the existing rail, named so the layout and the detail width math share one constant | Untitled UI slim sidebar `MAIN_SIDEBAR_WIDTH = 68` and the app's current 68 point rail |
| Overlay surface | The compact overlay draws the full 196 point `sidebarWidth` sidebar at the leading edge, above the rail and detail in a `ZStack` with a higher `zIndex`. Its surface is `TranscriberTheme.backgroundRaised` with a one point `listBorder` trailing edge, the list top highlight and the floating shadow at `TranscriberTheme.opacityHeavy` (0.80), radius 25 and y 18, all through `rem` | shadcn/ui mobile `Sheet` and Untitled UI mobile `AriaModalOverlay` drawer. No library colour or shadow value crosses over |
| Scrim | A full window scrim of `Color.black.opacity(TranscriberTheme.opacityStrong)` sits over the rail and detail below the panel. It is hidden from accessibility and does not hit test, because the dismiss layer consumes the click | shadcn `SheetOverlay` and Untitled UI `AriaModalOverlay` dim the page. The opacity value is the app's own theme token |
| Detail keeps its width | In compact mode the inline sidebar column is always the rail. `DashboardWindowLayout.detailWidth(windowWidth:style:hairline:)` subtracts the rail and hairline for both `rail` and `overlay`, so opening the overlay leaves the detail frame unchanged. The detail is hidden from accessibility and hit testing while the overlay covers it | React Aria `Modal` blocks interaction with the page behind the overlay |
| Open from rail | `toggle()` in compact mode opens the overlay from the rail. `openOverlay()` is a no-op outside compact mode | shadcn `toggleSidebar` routes by mobile mode. Untitled UI header menu button and slim rail open the navigation |
| Close: outside click or tap | `TranscriberOverlayDismissLayer` consumes a left, right or other mouse-down whose point is outside the protected leading panel and calls `presentation.outsideInteraction()`. The click never reaches the detail under the scrim | Radix DismissableLayer `onPointerDownOutside` and `onInteractOutside`. React Aria `isDismissable` and `shouldCloseOnInteractOutside` |
| Close: collapse button | The expanded sidebar's own header toggle already calls `onToggleCollapsed`, wired to `presentation.toggle()`. In compact mode with the overlay open that closes the overlay and leaves `isWideCollapsed` untouched | shadcn `SidebarTrigger` calls `toggleSidebar`. Untitled UI mobile header close button calls `state.close()` |
| Close: Escape | `TranscriberOverlayDismissLayer` installs a local key monitor for the host window when its `escape` trigger is enabled. Escape (key code 53) with no attached sheet calls `presentation.escapePressed()`. The layer consumes the key so the page does not also act on it | Radix DismissableLayer Escape listener on the highest layer with an IME composition guard. React Aria `useModalOverlay` keyboard dismissal |
| Close: destination chosen | Sidebar row actions call `onDestinationChosen`, wired to `presentation.destinationChosen()`. In compact mode with the overlay open, choosing a tab, folder, Settings, Chat, Terminal or Search closes the overlay before the destination opens | Untitled UI renders the same navigation content in the drawer. Closing on a destination is the app's choice, recorded as a default pending operator |
| Close: window grows past the breakpoint | `update(isCompact: false)` sets `mode = .regular` and always closes the overlay. `isWideCollapsed` is preserved and the regular inline presentation returns | shadcn `isMobile` flips back to the desktop sidebar outside the mobile host. React Aria unmounts the modal overlay |
| Dismiss layer is reusable | `TranscriberOverlayDismissLayer` takes `isActive`, a configurable `triggers` set (`outsideClick`, `escape`) and a `protectedFrame` closure over the bounds size. It holds no sidebar state and is used as a `.background` layer. Pure geometry lives in `TranscriberOverlayDismissGeometry` and is tested | Radix DismissableLayer is a standalone layer with `onPointerDownOutside`, `onEscapeKeyDown` and branch protection. React Aria `useInteractOutside` is the shared outside hook |
| Dismiss layer registers no hidden hit area when inactive | With `isActive == false`, the layer's `hitTest` returns nil and no key monitor is installed, so it never intercepts a click or key for a closed overlay | Radix unmounts a closed DismissableLayer |
| Focus into the overlay | `DashboardContentLayout` owns a `@FocusState` value for `.railToggle` and `.overlayToggle`. When `isOverlayOpen` becomes true it focuses `.overlayToggle`, the collapse button at the top of the expanded sidebar. `DashboardSidebarOverlay` also moves VoiceOver focus to its labelled region on open | React Aria `FocusScope autoFocus` and `FocusManager`. Radix FocusScope `onMountAutoFocus` |
| Focus back to the rail button | When the overlay closes from open and the sidebar returns to its rail, the layout focuses `.railToggle`, the rail's expand button. Leaving compact into a regular inline expanded column clears the focus target because no rail button exists there | React Aria `FocusScope restoreFocus` with a named target. Radix `onUnmountAutoFocus` |
| Accessibility region | The overlay panel is one `.accessibilityElement(children: .contain)` labelled "Sidebar" with the `.isModal` trait and an accessibility identifier. VoiceOver focus moves to it on open. The scrim is `.accessibilityHidden(true)`. The detail is hidden from accessibility while the overlay is open | React Aria `Dialog` with `aria-modal` and a title. shadcn `Sheet` screen-reader title "Sidebar". The app's `TranscriberMenuPanelAccessibilityView` for explicit roles |
| Motion | The overlay panel uses `.move(edge: .leading).combined(with: .opacity)` and the scrim `.opacity`, animated with `TranscriberMotion.animation(TranscriberMotion.navigation, reduceMotion:)`. Under Reduce Motion both animations are nil and the overlay appears and leaves at once | React Aria `isEntering` and `isExiting` overlay states. Untitled UI `AnimatePresence` and enter and exit props. The app's `TranscriberMotion` tokens |
| Sidebar surface token | `SidebarView` takes a `surface` colour defaulting to `TranscriberTheme.backgroundBase`. The overlay slot passes `TranscriberTheme.backgroundRaised` so the raised overlay surface is not painted over with the inline base | The app's token tiers: a screen reads semantic roles only |
| Design system | Register Sidebar (tier 2, `presentation`: `inline`, `rail`, `overlay`), Sidebar overlay (tier 2, `state`: `closed`, `open`) and Overlay dismiss layer (tier 1, `trigger`: `outsideClick`, `escape`) in `app/design-system/components.json`, each with a five-heading README entry naming these references and an HTML specimen. Add a ledger row in `styles/mapping.md` | 107 tiered hybrid architecture and `component-entry-template.md` |

---

## 3. SwiftUI shape

### 3.1 Model

`dashboard-sidebar-presentation.swift`:

```swift
enum DashboardSidebarPresentationStyle: String, CaseIterable {
    case inline
    case rail
    case overlay
}

enum DashboardSidebarOverlayState: String, CaseIterable {
    case closed
    case open
}

enum DashboardSidebarMode: Equatable {
    case regular
    case compact
}

@Observable
final class DashboardSidebarPresentation {
    private(set) var mode: DashboardSidebarMode = .regular
    private(set) var isWideCollapsed = false
    private(set) var isOverlayOpen = false

    var style: DashboardSidebarPresentationStyle { ... }
    var overlayState: DashboardSidebarOverlayState { ... }
    var isCollapsed: Bool { style == .rail }

    func update(isCompact: Bool) { ... }
    func toggle() { ... }
    func openOverlay() { ... }
    func closeOverlay() { ... }
    func outsideInteraction() { ... }
    func escapePressed() { ... }
    func destinationChosen() { ... }
}
```

`isCollapsed` stays as the compatibility query for callers such as `DashboardRootView.sidebarView`. Its value is `style == .rail`, so it is true for the regular collapsed column and the compact rail, and false for the regular inline column and the compact overlay.

### 3.2 Layout

`DashboardContentLayout` takes the presentation model, `usesCompactQuickNotes`, a sidebar builder that receives the style slot and the focus binding, and the detail builder. It draws an `HStack` with the inline sidebar at the width of its style plus the hairline, and the detail beside it. When the style is `.overlay` and quick notes is not hiding the sidebar, the same `ZStack` adds `DashboardSidebarOverlay` above the stack and hides the rail and detail from interaction and accessibility. `DashboardTopEdge.detailReachesTop` and the window drag strip keep using the inline sidebar width, which is 196 in regular expanded mode and 68 in rail and overlay modes.

### 3.3 Overlay and dismiss layer

`dashboard-sidebar-overlay.swift` holds `DashboardSidebarOverlay` and its metrics enum. The overlay draws the scrim, the leading panel at `sidebarWidth` with the surface and shadow, the motion transitions, the VoiceOver region wrapper and the dismiss layer. `overlay-dismiss-layer.swift` holds `TranscriberOverlayDismissLayer`, `TranscriberOverlayDismissTrigger`, `TranscriberOverlayDismissGeometry` and the private AppKit view that performs hit testing, mouse dismissal and Escape monitoring.

### 3.4 Details kept

- `usesCompactQuickNotes` stays unchanged. It hides the whole sidebar for an open meeting in a window under 600 points, as it does today.
- The top edge rule stays unchanged, using the inline width for its traffic light clearance check.
- The sidebar folder states, drag and drop, reordering, hover shortcuts, recording dot and update badge keep working in both the expanded overlay and the rail.
- `DashboardRootView.visibleDetailWidth` uses `DashboardWindowLayout.detailWidth(windowWidth:style:hairline:)`, so the floating chat panel measure agrees with the layout and does not change when the overlay opens.

---

## 4. Tests

New Swift Testing suites in `app/native/tests/transcriber-tests/responsive-sidebar-tests.swift` and registered in `TEST_FILTERS`:

- `ResponsiveSidebarTests`: breakpoint maths in unzoomed points at 100 and 200 percent, compact start state whatever the wide choice, opening the overlay, each close path as model transitions (outside interaction, collapse button, Escape, destination chosen, window growing past the breakpoint), wide-mode memory across a compact round trip, and detail width unchanged while the overlay is open.
- `OverlayDismissLayerTests`: the protected frame check and the trigger set default.

The existing `WindowAppearanceTests` that host `DashboardContentLayout` move to the presentation-driven initializer and keep their coverage of the sidebar leading edge, top edge, detail identity and sidebar toggle.

---

## 5. Defaults pending the operator

On 2026-12-18 the operator accepted the breakpoint, the scrim, closing on destination choice, session-only wide memory, the floating panel shadow and edge and the focus targets. They are settled and section 6 does not change them.

1. **Breakpoint 760 points at actual size.** 560 point detail target plus 196 point full sidebar plus the one point hairline is 757, rounded up to 760. Compact when the window content width is under `rem(760)`. Default, pending operator.
2. **Scrim strength `TranscriberTheme.opacityStrong`, 0.60.** Uses the theme opacity token instead of a new colour role. Default, pending operator.
3. **Closing on destination choice.** Choosing a tab, folder, Settings, Chat, Terminal or Search in the compact overlay closes it. Default, pending operator.
4. **Wide collapse memory is session-only.** `isWideCollapsed` lives in the window's presentation object and is not persisted across launches, as today's `isCollapsed` is not. Default, pending operator.
5. **Overlay shadow and edge use the floating panel metrics.** Shadow at `TranscriberTheme.opacityHeavy` (0.80), radius 25, y 18, with a one point `listBorder` trailing edge and no rounded corners because the panel sits flush to the window edge. Default, pending operator.
6. **Keyboard focus lands on the overlay's collapse button.** It is the first control of the expanded sidebar header, so it does not scroll away and it returns focus to the matching rail button on close. VoiceOver focus lands on the labelled Sidebar region. Default, pending operator.

---

## 6. Operator shortcut and refinement (2026-12-18)

The operator added a visible keyboard shortcut. The refinement on branch `r109` builds it and fixes what a design review of the built result found.

| Rule | Decision | Reference |
| --- | --- | --- |
| One shortcut constant | `DashboardSidebarCommand.shortcut` is Control-Command-S, the macOS key for a sidebar. The View menu key equivalent, the tooltip text and the panel key cap all read it. It was free in the app menus, the list keys and the global hotkey defaults | shadcn/ui Sidebar `SIDEBAR_KEYBOARD_SHORTCUT`, one constant routed through `toggleSidebar` |
| One toggle in both modes | `DashboardSidebarCommand.perform` calls the model's `toggle()`: the wide column flips between expanded and the rail, the compact rail opens and closes the overlay. The wide column animates with `TranscriberMotion.perform` (the navigation curve, none under Reduce Motion) in place of a raw 0.22 second curve | shadcn/ui `toggleSidebar` routes by `isMobile`. The app's `TranscriberMotion` tokens |
| Visible in every place | The View menu item reads Hide Sidebar or Show Sidebar with the key equivalent. The rail and overlay toggle tooltips read Hide sidebar ⌃⌘S or Show sidebar ⌃⌘S. Each dashboard page's Command-K panel ends with an untitled section holding the same row and its key cap, marked menu owned so the panel never takes the key | macOS View menu sidebar item. shadcn/ui `SidebarTrigger` with its Toggle Sidebar name |
| One model owner | `RecentHistoryWindowController` owns the window's `DashboardSidebarPresentation` and passes it to `DashboardRootView`, which puts it in the environment for the pages' panels. The menu command reaches it through the controller only while the dashboard is the key window with no sheet attached | shadcn/ui `SidebarProvider` at the top of the tree |
| Toggle words | The toggle's label reads Hide sidebar or Show sidebar, the same words as the menu, in place of Collapse sidebar and Expand sidebar | macOS View menu wording |
| Hidden sidebar | `update(isHidden:)` records that compact quick notes hides the whole sidebar. `canToggle` is then false: the toggle does nothing, the menu item is disabled, the panel row is absent and an open overlay closes | React Aria overlay state never opens content that is not mounted |
| Escape inside the overlay | The dismiss layer lets a text input composing marked text, or a field editor inside the protected frame, take Escape first. A field outside the panel never holds Escape back. The sidebar folder rename cancels on Escape | Radix DismissableLayer answers Escape on the highest layer only and skips composition. React Aria `useOverlay` hides only the topmost overlay |
| Linked references | The Sidebar, Sidebar overlay and Overlay dismiss layer README entries and HTML specimens link their references and say which anatomy, state, keyboard and accessibility rules came from each. `components.json` lists `DashboardSidebarCommand` in the Sidebar model | The operator's reference and architecture check |
| Shortcuts table row | The Shortcuts table and its conflict note name the toggle `DashboardSidebarCommand.tableTitle`, Show or hide sidebar, in place of the menu item's live title. That title flips between Hide Sidebar and Show Sidebar and is refreshed only when the menu validates, so the row's name and id followed whatever the menu last showed. The table's other two-state rows already read this way, such as Play or pause recording | The app's own Shortcuts table wording. shadcn/ui names its trigger Toggle Sidebar, one name for both states |

Defaults this refinement took, pending the operator:

1. The View menu item sits below the destinations behind a separator and above the zoom items. Default, pending operator.
2. The Command-K row sits in an untitled last section of every dashboard page panel (Meetings list and folder browser, meeting page, People, Dictionary, Dictations, Activity, Templates, and Models and Shortcuts when the dashboard shows them). The Chat window and the Settings window have no sidebar, so their panels leave it out. Default, pending operator.
3. The toggle's accessibility label changed from Collapse sidebar and Expand sidebar to Hide sidebar and Show sidebar to match the menu. Default, pending operator.
4. The menu command acts only while the dashboard is the key window, so Control-Command-S in Settings does nothing. Default, pending operator.
