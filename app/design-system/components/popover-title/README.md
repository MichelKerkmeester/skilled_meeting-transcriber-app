#### Popover title

The title line of a popover or panel header with an optional detail. Tier 1, a single component. Follows Untitled UI's popover header.

**Anatomy.** Two slots: title in the semibold label role and optional detail in secondary ink. One line each.

**Variants and sizes.** No variant axis. One size from the headline and caption roles.

**States.** Rest only. The popover or sheet owns presentation and focus.

**Keyboard and accessibility.** No widget pattern. The title is read first and the detail after. The title carries the header trait when it names the popover.

**Usage.**

- Use it at the top of a popover or small sheet.
- Use `TranscriberPaneHeader` for a detail pane and `PageHeader` for a page.

Swift: `TranscriberPopoverTitle(title:detail:)` in `form-parts.swift`.

---

## Gallery

![Popover title gallery](../../../assets/screenshots/components/dark/popover-title.png)

## Source

- [`form-parts.swift`](../../../native/sources/native-app/design-system/molecules/form-parts.swift)
