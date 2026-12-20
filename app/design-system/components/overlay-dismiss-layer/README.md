#### Overlay dismiss layer

The invisible layer behind a popover, menu panel or overlay that closes it on an outside click or Escape. Tier 1, a single component. Follows Radix's DismissableLayer.

**Anatomy.** One layer filling the host window behind the floating content. `MuesliOverlayDismissGeometry` decides whether a pointer location belongs to the floating content or an anchor that must keep its own click.

**Variants and sizes.** One axis, `trigger`, with `outsideClick` and `escape`. A host passes the pointer hit test and the Escape action. No own size.

**States.** Active while the overlay is open and removed when it closes. It draws nothing and takes no resting state.

**Keyboard and accessibility.** Hidden from assistive technology and the pointer hit test over the floating content. Escape triggers the named action when the overlay owns the key. A text field in composition keeps its keys.

**Usage.**

- Use it behind every floating Menu panel, date panel, chat popover and sidebar overlay.
- Use `MuesliOverlayDismissLayer` rather than a local clear rectangle.

Swift: `MuesliOverlayDismissLayer(trigger:...)` and `MuesliOverlayDismissGeometry` in `muesli-overlay-dismiss-layer.swift`.

---

## Gallery

![Overlay dismiss layer gallery](../../../assets/screenshots/components/dark/overlay-dismiss-layer.png)

## Source

- [`muesli-overlay-dismiss-layer.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-overlay-dismiss-layer.swift)
