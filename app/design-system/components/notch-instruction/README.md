#### Notch instruction

The live instruction panel under the notch for working and review states. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Alerts and React Aria's Dialog.

**Anatomy.** A header with the app glyph, the app name and the quiet collapse chevron, the request in 13 point medium, a divider, then either the working row or the review block. The working row holds the textSecondary spinner, the latest safe operation summary and the pinned Cancel action, with up to three tool result rows below. The review block holds the amber warning icon and the Review needed lead line, then Dismiss and Review in app grouped on one baseline with Review in app as the sole primary action and its arrow glyph.

**Variants and sizes.** The review state renders at the approved 420 by 184 surface with a 388 by 152 panel. The working state uses the same header and request with the working row in place of the review block. Tool result rows keep a two-line cap.

**States.** The review state shows the amber warning role on the lead line and never claims the edit was applied. The textSecondary spinner stays legible on black. Collapsing keeps the instruction. A guard on the Dismiss action stops a Space press held from the former Cancel position from dismissing the result.

**Keyboard and accessibility.** The collapse control is a quiet button with a visible focus ring. Collapsing returns focus to its trigger. Working pins keyboard focus on Cancel and the review handoff moves it to Review in app. The header is read first, then the request, then the review lead line and the actions. Every glyph that carries meaning has a text label beside it.

**Usage.**

- Use `NotchLiveInstructionView` for the live instruction panel and the review handoff under the notch.
- Use `MuesliNotice` for in-window notices.
- Do not lead a pending review with Done or a small attention line under the first row.

Swift: `NotchLiveInstructionView(instruction:status:appName:appIcon:accent:requiresReview:outcome:toolResults:onReview:onCollapse:onCancel:)` in `design-system/organisms/notch-instruction.swift`. Model: `NotchInstructionLogic` in `design-system/organisms/notch-instruction.swift`.

---

## Gallery

![Notch instruction gallery](../../../assets/screenshots/components/dark/notch-instruction.png)

## Source

- [`notch-instruction.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/notch-instruction.swift)
