# Skilled Transcriber · Meeting notes

- The current document looks finished. An edit mode and hidden commands slow down small corrections. Click any line to type, with local autosave and a persistent formatting toolbar.
- Keep meeting actions beside the tabs. Page Ask uses the meeting. Toolbar Ask uses the block or selection. Transcript and list actions follow the same pattern. Keep ⌘J and ⌘K in the footer and reserve Return for typing.
- Hover or focus a block to reveal + and the grip. Plus and slash open the same inserter. Click the grip for actions, drag to the marked boundary or use Move to from the keyboard.
- Dropping into another owner group updates owner and order in one undo step. Keep the date and source. Each group’s add row inherits its owner. Edit chips in place and click a timestamp to seek.
- Selection skills use Ask’s on-device chat model. Accept replaces only the selected text. Discard preserves the original. Preview regenerated summaries the same way.
- Reuse TranscriberCard, TranscriberPaneHeader, TranscriberListRow, TranscriberAvatarStack and TranscriberPersonCard for playback, sections and people. Use TranscriberSegmentedControl for list views, TranscriberActionBar for hints and TranscriberNotice for review.
- Use TranscriberActionPanel for every menu, including compact overflow. Add NotesToolbar and SelectionBubble using Untitled UI Button Group and Radix Toolbar and Popover. Model BlockHandle on React Aria drag and drop.
- Paragraphs use plain text and blank lines. Headings use `#` through `###`, bullets use `-`, numbers use `1.`, quotes use `>`, callouts use `> [!NOTE]` and dividers use `---`. Use triple backtick fences for code and HTML `<details>` with `<summary>` for toggles.
- Marks use `**bold**`, `*italic*`, `~~strike~~`, single backticks, `<u>` and `[label](url)`. Proposed Markdown extensions use `<span data-color="amber">` for color and `<a id="b7"></a>` for stable local block links.
- Store tasks as `- [ ] Draft release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)`. Checked items use `[x]`. Derive owner groups and progress from tasks. Transcript inserts use a quote and the same seek link.
- Prefer one TextKit 2 block view for continuous selection, input composition and undo. A stack of per-block text views simplifies dragging but requires coordinating selection and undo across editors.

**Build cost** Large. The biggest risk is preserving Markdown, source links and selection through cross-block edits and undo.
