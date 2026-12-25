#### Quill answer panel

The black Quill answer surface under the notch with a scrolling answer and a fixed footer. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Buttons and shadcn/ui's Button, with React Aria's Dialog for the dismissal contract.

**Anatomy.** A hardware black surface with 16 point bottom corners and a 16 point inset. The content holds the 12 point regular question and the 14 point regular answer on a 21 point line height, with a 10 point question to answer gap. The question and the footer are `textSecondary`. The footer holds Copy on the left with inline Copied feedback, New conversation with its pencil glyph and the bordered Follow up capsule with its microphone glyph and 10 points of side padding, 12 points apart in the right group. Copy and New conversation are compact quiet capsules with 8 points of side padding. Copy alone hangs outside the leading inset, so its glyph stands on the 16 point line of the answer. The New conversation focus ring stands clear of Follow up. A 12 point gap separates the content from the footer.

**Variants and sizes.** The whole panel height stays within 96 and 420 points. `chromeHeight` is 70 points (32 points of vertical padding, a 26-point footer and 12 points of spacing). The notch caller passes `height - chromeHeight` as `contentHeight`, so the scroll viewport is smaller than the panel limits. A short or two-line answer fits its content with the board gaps and no empty height. Long answers scroll while the footer stays reachable, and the lower 24 points of the viewport fade while more of the answer follows. Its sides and round bottom carry the accent edge every panel under the camera shares. The footer is 26 points high. The panel stays at actual size when the main window zooms.

**States.** Copy and New conversation show a plate on hover and press. New conversation ends the shown answer and starts listening for the next question. The close button only ends it. Copy shows Copied after a copy and resets when the answer changes. The follow-up field keeps Return reserved for typing. Reduce Motion removes no state.

**Keyboard and accessibility.** Copy, New conversation and Follow up are native buttons with visible labels and accessibility labels. New conversation also carries a help text. VoiceOver reads the question, the answer as selectable text and the three actions in order. New conversation keeps its help and accessibility name.

**Usage.**

- Use `QuillAssistantView` for the answer panel shown under the notch.
- Use `TranscriberNotice` for non-answer status panels.
- Do not hide New conversation behind an unlabelled glyph.

Swift: `QuillAssistantView(answer:question:contentHeight:accent:onFollowUp:onDismiss:)`, where `onDismiss` runs New conversation, in `design-system/organisms/quill-answer-panel.swift`. Models: `QuillAssistantLayout`, `QuillAssistantContent` and `QuillAssistantFooter` in `design-system/organisms/quill-answer-panel.swift`.

---

## Gallery

![Quill answer panel gallery](../../../assets/screenshots/components/dark/quill-answer-panel.png)

## Source

- [`quill-answer-panel.swift`](../../../native/sources/native-app/design-system/organisms/quill-answer-panel.swift)
