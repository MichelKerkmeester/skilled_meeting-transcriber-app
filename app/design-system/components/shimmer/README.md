#### Shimmer

A readable status label with a subtle highlight sweep. Tier 1, a single atom. It owns no timer and communicates no progress beyond the host's supplied text.

**Anatomy.** One slot: the `label`, drawn as verbatim text in the enclosing ink. A masked gradient sweep crosses the text, 65 percent of its width, every 1.4 seconds, the `shimmerSweep` of `TranscriberChartMotion`.

**Variants and sizes.** One size, set by the enclosing font. The only input is the text.

**States.** Sweeping, and still under Reduce Motion, which removes the animated layer and leaves the baseline text readable. Both forms read the shared `TranscriberMotion.setting`, so a render host that forces it stills them, and `transcriberReducedMotion` answers for one part of a picture.

**Keyboard and accessibility.** VoiceOver reads the baseline text once. The sweep is hidden from accessibility and takes no hits.

**Usage.**

- Use `TranscriberShimmer` for a waiting label such as the Thinking… trigger of `TranscriberReasoning`.
- Use `TranscriberShimmerBlock` for a skeleton that holds the place of a card, a row or a button. It takes a corner radius, fills the frame it is given and passes a slow diagonal light, 45 percent of its width, every 1.4 seconds. Reduce Motion keeps the plain shape. The block is hidden from accessibility, so the host announces the loading once.
- Do not use it as a progress indicator. Supply real state through `TranscriberActivityRow` or `TranscriberTool`.

Swift: `TranscriberShimmer(_:)` in `design-system/atoms/shimmer.swift`.

---

## Gallery

![Shimmer gallery](../../../assets/screenshots/components/dark/shimmer.png)

## Source

- [`shimmer.swift`](../../../native/sources/native-app/design-system/atoms/shimmer.swift)
