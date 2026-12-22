# Chat window proposals

These static boards use the separate window sizes in the render index. The keyboard paths below are proposed behavior. All menu triggers open TranscriberActionPanel.

## 1. Draft · 720 × 313

- C1, C2 and A1. Clear the selection on New chat. On resume, use the same saved ID for the row, title and messages.
- Keep dates on group headings and move counts and times below titles. The draft teaches @ and / while history remains visible.
- Reuse TranscriberSearchField, TranscriberListRow, TranscriberSelectionPlate, TranscriberEmptyState and TranscriberActionBar.
- **Build cost · small.**

## 2. Docked settings · 1040 × 760

- F1 and B1. Put search permission under the meeting picker. “Can search all meetings” describes access beside the attachment without implying that any other meeting contributed to the answer.
- F2 and F3. Apply changes to this chat immediately. Verify which settings “Use for new chats” saves before shipping. Show the creativity slider only under Custom.
- Reuse TranscriberPaneHeader, TranscriberSwitchStyle, TranscriberRemovableTag, TranscriberSegmentedControl, TranscriberSteppedSlider and TranscriberNotice.
- **Build cost · medium.**

## 3. Settings overlay · 720 × 760

- G1 and G2. Temporarily hide history and reflow the conversation into 420 pt. Dim the whole reading area so the 300 pt inspector has a clear boundary.
- Keep Tab inside the overlay. Escape or an outside click restores history, reading position and focus on Settings. Keep both panes keyboard accessible when docked.
- Reuse the docked fields, TranscriberPaneHeader and TranscriberKeyCap.
- **Build cost · medium.**

## 4. Slash search · 720 × 620

- J1. Disable Send while choosing. Return inserts the selection for review. Escape retains the literal draft.
- J2. Rank word prefixes above description matches and embedded letters. Underline the match, keep source labels and scroll whole rows between fixed controls.
- Reuse TranscriberActionPanel, TranscriberActionRow, TranscriberBadge and TranscriberKeyCap.
- **Build cost · medium.**

## 5. Manage skills · 760 × 600

- K1 and K2. Select Hiring to explain its appearance in the previous board. One labeled checkbox controls inclusion in the unfiltered lists. Explicit searches still find hidden skills.
- K3. Give instructions a taller scroll area. Keep Duplicate beside the editing rule. Give reorder, visibility and selection separate keyboard targets.
- Reuse TranscriberReorderableRow, TranscriberSelectionPlate, TranscriberBadge and TranscriberNotice. The Hiring text and tag are illustrative.
- **Build cost · small.**

## 6. Terminal · 720 × 760

- L1. Name the entire library beside Prepare folder. Separate the file changes from Start shell so the user can see what each click does.
- L2. Keep the provider warning visible and state the uncertainty around inherited permissions and the limits of the notice.
- Reuse TranscriberNotice, TranscriberCard, TranscriberListRow and TranscriberButtonStyle.
- **Build cost · small.**

## Top three findings without boards

1. **E1 · Model picker.** Distinguishing focus, current model and default matters most after filtering. Review those states together in a keyboard prototype.
2. **D1 · Answer in progress.** Stop placement is already clear. Test Escape priority, partial text retention and focus recovery during live generation.
3. **M1 · Private mode.** The current view already removes launch actions. Strengthen the disabled heading in place and verify the settings path before adding directions.
