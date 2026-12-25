#### Notch instruction

The live instruction panel under the notch for working and review states. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Alerts and React Aria's Dialog.

**Anatomy.** A header with the app glyph, the app name and the quiet collapse chevron, the request in 13 point medium, a divider, then the working row, the finished outcome row or the review block. The working row holds the textSecondary spinner, the status and the pinned Cancel action, with up to three tool result rows below. The review block holds the amber warning icon and the Review needed lead line, the reason in `caption` `textSecondary` below it, then Dismiss and Review in app grouped on one baseline with Review in app as the sole primary action and its arrow glyph.

**Variants and sizes.** The panel is as high as its text in every state, so no line is cut and no empty band is left. A request scrolls beyond 64 points and its last line fades. A reason keeps two lines and carries its full text in its help. The working state uses the same header and request with the working row in place of the review block. Tool result rows keep a two-line cap. Cancel is a compact secondary button, Dismiss and the collapse chevron are compact quiet ones and the chevron has a 22 point target. The panel is hardware black like the camera housing, with its accent edge on the sides and the bottom only, the same edge every panel under the camera takes from `notchPanel(radius:accent:)`, and the bar above it drops its round corners while the panel is open. It stays at actual size when the main window zooms. Tool results are set in 12 points.

**States.** A finished outcome without review draws the outcome glyph, status and Dismiss, with no working spinner, Cancel or Review in app action. The review state shows the amber warning role on the lead line and never claims the edit was applied. The reason stays out when it repeats the lead line or the request. The working row reads Working while finished operations are listed, so no operation shows twice. The textSecondary spinner stays legible on black. Collapsing keeps the instruction. A guard on the Dismiss action stops a Space press held from the former Cancel position from dismissing the result.

**Keyboard and accessibility.** The live panel never takes the keyboard from the app in front, so no key press reaches it there. Inside a window that has the keyboard, such as the preview, the buttons show the shared focus ring after keyboard navigation. Working starts on Cancel. A finished outcome without review starts on Dismiss. The review handoff moves to Review in app. VoiceOver reads the header first, then the request, the review lead line, the reason and the actions. Every glyph that carries meaning has a text label beside it.

**Usage.**

- Use `NotchLiveInstructionView` for the live instruction panel and the review handoff under the notch.
- Use `TranscriberNotice` for in-window notices.
- Hand the outcome's own message to `status`, so the person reads why a review is needed.
- Do not lead a pending review with Done or a small attention line under the first row.

Swift: `NotchLiveInstructionView(instruction:status:appName:appIcon:accent:requiresReview:outcome:toolResults:onReview:onCollapse:onCancel:)` in `design-system/organisms/notch-instruction.swift`. Model: `NotchInstructionLogic` in `design-system/organisms/notch-instruction.swift`.

---

## Gallery

![Notch instruction gallery](../../../assets/screenshots/components/dark/notch-instruction.png)

## Source

- [`notch-instruction.swift`](../../../native/sources/native-app/design-system/organisms/notch-instruction.swift)
