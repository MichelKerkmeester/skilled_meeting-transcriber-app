# Meeting detail proposal

- The old date column repeats the browser and cuts off titles. Remove it. MuesliPathBar returns to the same folder and selection. Two related meetings use the merged browser’s 44 pt MuesliListRow with waveform, title, folder-relative date and duration.
- Give the title its own line. Keep date, duration and folder together. MuesliAvatarStack opens the familiar MuesliPersonCard over the people list so the document stays readable. All menus use MuesliActionPanel.
- Keep MuesliPlayerControls in an inset MuesliCard above MuesliUnderlineTabs. The waveform keeps its position across tabs. Copy, Ask and Actions stay in MuesliActionBar.
- Limit prose to 720 pt. Number each decision and attach its source time. Align task owners, due dates and completion so readers can scan for their own work.
- The speaker gutter gives every turn the same starting edge. Alternating bubbles made readers cross the page to find the next time. MuesliSearchField highlights a match independently of the playing row.
- Add MuesliTimeLink using the [Untitled UI button](https://github.com/untitleduico/react) as a reference. A decision or chapter seeks to its source turn. A transcript time seeks in place. Manual scrolling suspends following until the reader resumes it.
- The current split view hides speech. MuesliSegmentedControl selects the layout and MuesliPaneHeader labels each pane. The transcript follows incoming words without moving the notes caret.
- Replace the ambiguous processing badge with a MuesliNotice progress banner. Count audio processed only when the local engine reports it. Otherwise show an indeterminate spinner. Keep the summary queued and handwritten notes editable.
- Below 760 pt, SidebarView shrinks to 68 pt. Hide the context rail and preserve people access, playback and decision links in one pane.

Build cost is medium. The biggest risk is keeping source times accurate when final transcription revises live segments.
