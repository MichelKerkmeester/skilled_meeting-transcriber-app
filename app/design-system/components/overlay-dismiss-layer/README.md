#### Overlay dismiss layer

The invisible layer behind a popover, menu panel or overlay that closes it on an outside click or Escape. Tier 1, a single component. Follows Radix's DismissableLayer.

**Anatomy.** One layer filling the host window behind the floating content. `TranscriberOverlayDismissGeometry` decides whether a pointer location belongs to the floating content or an anchor that must keep its own click.

**Variants and sizes.** One axis, `triggers`, a set of `outsideClick` and `escape` with both on by default. A host passes the pointer hit test and the Escape action. No own size.

**States.** Active while the overlay is open and removed when it closes. It draws nothing and takes no resting state.

**Keyboard and accessibility.** Hidden from assistive technology and the pointer hit test over the floating content. Escape triggers the named action when the overlay owns the key. A text field in composition keeps its keys. `TranscriberOverlayFocusKeeper` beside the layer remembers what held the keyboard, and gives it back with the caret in place when the overlay goes, unless something else took it.

**Usage.**

- Use it behind every floating Menu panel, date panel, chat popover and sidebar overlay.
- Use `TranscriberOverlayDismissLayer` rather than a local clear rectangle.

Swift: `TranscriberOverlayDismissLayer(isActive:triggers:protectedFrame:onDismiss:)`, `TranscriberOverlayDismissGeometry` and `TranscriberOverlayFocusKeeper` in `overlay-dismiss-layer.swift`.

---

## Gallery

![Overlay dismiss layer gallery](../../../assets/screenshots/components/dark/overlay-dismiss-layer.png)

## Source

- [`overlay-dismiss-layer.swift`](../../../native/sources/native-app/design-system/molecules/overlay-dismiss-layer.swift)
