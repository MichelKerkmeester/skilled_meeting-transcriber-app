#### Path bar

The foot path bar that lists the browsed folder path and closes with an optional trailing view, such as the icon-size slider. Tier 1, a single component. Follows Finder's path bar.

**Anatomy.** Slots: items as `TranscriberPathBarLink`, separators, an optional anchor menu and the trailing view. Every folder part opens the shared Menu panel anchored above it.

**Variants and sizes.** No variant axis. `crumbs` supply the path and selection, `meta` the gray summary, and `showsSizeSlider` adds the trailing slider. One height from the path bar metrics.

**States.** Rest, hover, pressed, focused and open. Hover fills the link, focus draws the ring and the anchored menu uses the Menu panel states.

**Keyboard and accessibility.** Each crumb is a button reading its folder name and current position. Click, Return, Space or Down opens the folder list. VoiceOver reads the path in order and the trailing slider separately.

**Usage.**

- Use it at the bottom of the folder browser and in any Miller column path header.
- Use `TranscriberScopeChipLabel` for a search bar scope chip.

Swift: `TranscriberPathBar(...)`, `TranscriberPathBarLink` and `TranscriberPathBarSeparator` in `transcriber-path-bar.swift`.

---

## Gallery

![Path bar gallery](../../../assets/screenshots/components/dark/path-bar.png)

## Source

- [`meetings-folder-browser.swift`](../../../native/sources/native-app/design-system/organisms/meetings-folder-browser.swift)
