#### Person card

A hover card for one person: who they are, what they share with the library and three ways on. Tier 2, a behaviour model and a Root with named slots.

**Anatomy.** Slots in drawing order. The `trigger` is the avatar or chip the person hovers. The panel's `header` holds the `avatar` (36 points, initials in 12 point), the `name` in `headline` `textPrimary`, the `meeting count` ("28 meetings together") and `last meeting` lines in `caption` `textSecondary`, and `shared folders` under its label in `metadata` `textTertiary`, up to three folder paths with their counts and a "+2 more" line. A `listHairline` closes the header. The `actions` are three Menu panel rows: Open in People with the Return key cap, Meetings with the person and Rename speaker. The browser panel uses the List variant.

**Variants and sizes.** One axis, `trigger`, from `TranscriberPersonTriggerStyle`: `avatar` is the bare 24 point face in a row's stack, `chip` is a 20 point face with the name in a `backgroundRaised` capsule, two to a line in the preview pane when both whole names fit and one to a line when they do not. Browser person panels use `TranscriberBrowserMetrics.card`, 300 points. The open meeting page uses `MeetingPageMetrics.personCardWidth`, 306 points. `TranscriberPersonCard` takes its width from the presenting panel.

**States.** Closed and open. A hover that rests on a trigger for 500 ms (`TranscriberBrowserMetrics.hoverDelay`) opens the card, unless another panel is already open. The trigger's ring turns `borderStrong` under the pointer and takes the 2 point `accentText` focus ring (`TranscriberTheme.focusRingWidth`) while its card is open. The action rows take the Menu panel's highlighted state. The card never takes a disabled state.

**Keyboard and accessibility.** Maps to the WAI-ARIA menu button with a menu, since every action is a menu row. Control-Command-P opens the card for the selected row's first person, the arrows move between the actions, Return runs one and Escape or a click outside closes the card and returns focus to the source face. VoiceOver reaches the card through the trigger's "Show person card" action, reads the header as one element and then the actions. A plain click on a trigger opens the person on the People page without the card.

**Usage.**

- Use it wherever a meeting's people show: row avatars and preview chips.
- Meetings with the person filters the browser in place and shows a removable chip beside the search field.
- Rename speaker opens the People page's inline rename for that person, the same speaker rename path. Never fork a second rename.
- Use `TranscriberMenuButton` for a menu that does not describe a person.

Swift: `TranscriberPersonTrigger(link:triggerID:style:)` presents `TranscriberPersonCard(name:count:last:folders:)` in `person-card.swift`, from a `TranscriberPersonLink` built over the shared people model.

---

## Gallery

![Person card gallery](../../../assets/screenshots/components/dark/people-parts.png)

## Source

- [`person-card.swift`](../../../native/sources/native-app/design-system/organisms/person-card.swift)
