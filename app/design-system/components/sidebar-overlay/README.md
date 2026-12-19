#### Sidebar overlay

The narrow-window presentation of the sidebar as a scrim and a sliding panel. Tier 1, a single component. Follows the overlay drawer pattern.

**Anatomy.** Slots: scrim, panel, content, edge and shadow. The panel hosts the sidebar content over the page with an edge hairline and shadow.

**Variants and sizes.** One axis, `state`, with `closed` and `open`. `DashboardSidebarPresentation` drives the state. One panel width from the sidebar metrics.

**States.** Closed, opening, open and closing. The scrim fades with the panel and the page beneath remains visible.

**Keyboard and accessibility.** The overlay dismiss layer handles Escape and outside clicks. Focus stays inside the open panel and returns to the toggle on close. VoiceOver reads the panel as a group after the page.

**Usage.**

- Use it only for the narrow window sidebar.
- Use the inline `SidebarView` presentation on a wide window.

Swift: `DashboardSidebarOverlay(...)` in `dashboard-sidebar-overlay.swift`.

---

## Gallery

![Sidebar overlay gallery](../../../assets/screenshots/components/dark/sidebar-overlay.png)

## Source

- [`dashboard-sidebar-overlay.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/dashboard-sidebar-overlay.swift)
