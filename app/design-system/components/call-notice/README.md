#### Call notice

The floating call notice card for the call-end countdown, the post-stop Undo notice, the advisory signal-lost notice and the meeting prompt. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Alerts and React Aria's Dialog, and Radix's Alert Dialog for the advisory close and its consequence.

**Anatomy.** One low row on a raised card with a 16 point corner and a hairline edge. At the left stand two short lines: a 14 point medium title and a 13 point quieter line that opens with a coloured state word. At the right, centred on the same line, stand the actions at 36 points with the 6 point button corner. The split button is one face with one hairline between its halves, which are square where they meet. The close control lies over the top right corner and takes no room. Only the countdown has the 3 point timed strip. The card draws no icon of its own.

**Variants and sizes.** One axis, `kind`, with `countdown`, `undo`, `advisory` and `prompt`, all 512 points wide and one height for the same number of lines. The meeting prompt shows the meeting's name over its state and time, such as "now · 1:40 PM to 2:00 PM", with the state "now", "in 2 min" or "started 3 min ago". Its button is the neutral split button with the platform's own icon: "Join Google Meet" for a plain join, or the armed action such as "Join & transcribe", and a chevron for the other ways and Record as. The countdown shows "Recording stops in 10 seconds" over "Call ended · still recording" with Stop now and Keep recording. The advisory shows "Meeting signal lost" over "Recording continues even if this notice closes." with Stop recording. The inactivity form asks "Is the meeting still happening?" over "Recording · no speech for a while" with Stop recording and Keep recording. The undo notice shows "Meeting stopped" over "Undo resumes this meeting." with the remaining time and Undo. Keep recording is drawn last at the right in every notice that has it and is the countdown's filled, safe default.

**States.** The state word takes `recording` while a meeting or recording is on or starts, `textSecondary` before the start and `warningText` for an ended call. The final three countdown seconds turn the title and the strip to `warningText` and read "1 second" singular. The close control shows while the pointer is over the card or the keyboard is in it. While the pointer holds the Undo notice open, its remaining time stands still. Words that do not fit wrap, and the actions stand under them only when the row has no room. A long meeting name in the prompt is cut at its end and kept in the help.

**Keyboard and accessibility.** No widget pattern. The title is a header, each action is a native button and the close control reads Close notice. It is always there for VoiceOver and the keyboard, also while out of sight. The countdown has none, announces each second and never takes focus. The card stays at actual size when the main window zooms.

**Usage.**

- Use `TranscriberCallNotice` for every floating call notice: countdown, Undo, signal loss or transcript inactivity and the meeting prompt.
- Use `TranscriberNotice` for in-window notices and the action-bar toast.
- Do not draw another AppKit notice card by hand.

Swift: `TranscriberCallNotice(model:onPrimary:onSecondary:onDismiss:image:tintsImage:splitSections:splitSymbol:splitMenuTitle:splitHelp:onBody:pointerIsOver:)` in `design-system/organisms/call-notice.swift`. Models: `TranscriberCallNoticeLogic`, `TranscriberCallNoticeMetrics` and `TranscriberCallNoticeModel` in `design-system/organisms/call-notice.swift`.

---

## Gallery

![Call notice gallery](../../../assets/screenshots/components/dark/call-notice.png)

## Source

- [`call-notice.swift`](../../../native/sources/native-app/design-system/organisms/call-notice.swift)
