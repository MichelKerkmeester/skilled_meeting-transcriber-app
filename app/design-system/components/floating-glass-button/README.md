#### Floating glass button

The limited native Liquid Glass treatment for a floating navigation control on macOS 26 and later. No screen uses it today, the sidebar collapse button draws `SidebarRowButtonStyle`. Tier 1, a single component. Follows the platform glass affordance rather than a web reference.

**Anatomy.** One slot, `label`, drawn inside a capsule or rounded glass shape. On glass the control uses the system `glassEffect` with an interactive press response and an overlay focus ring. Outside glass it forwards to `TranscriberButtonStyle(kind: .raised)`.

**Variants and sizes.** One axis, `shape`, with `rounded`, `capsule` and `circle`. The default is capsule. There is one size because the control has the dimensions of a sidebar toggle.

**States.** Rest, hover, pressed, focused and disabled. Glass darkens with a `textPrimary` wash while pressed and draws the shared `transcriberFocusRing` after keyboard navigation only, so a mouse click leaves none. Reduce Transparency, Increase Contrast and disabled controls fall back to the solid raised button. The system glass reaction is disabled under Reduce Motion while the pressed wash stays.

**Keyboard and accessibility.** Native `Button` semantics from the glass or fallback branch. The label names the action. The control stands in one place and is never mirrored into every toolbar.

**Usage.**

- Use it only for the small number of floating navigation affordances that the prototype names.
- Use `TranscriberButtonStyle` or `TranscriberIconButtonStyle` everywhere else.
- Never layer the solid bevel or a custom blur behind native glass.

Swift: `TranscriberFloatingGlassButtonStyle(shape:)` in `design-system/atoms/floating-glass-button-style.swift`.

---

## Gallery

![Floating glass button gallery](../../../assets/screenshots/components/dark/floating-glass-button.png)

## Source

- [`floating-glass-button-style.swift`](../../../native/sources/native-app/design-system/atoms/floating-glass-button-style.swift)
