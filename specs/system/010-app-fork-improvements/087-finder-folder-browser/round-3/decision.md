# Decision, round three: folders that preview what is inside

The operator reviewed round two and wrote: "i like it but the folders can be more custom styled with some sort of preview". Round two's direction A stays as it is. This round changes only how a folder is drawn. Open `mockups/index.html` for the comparison, or a style's own `index.html` for its five screens. Every screen is also a PNG beside its HTML. The research with every link is `research/round-3.md`. All titles, folders and initials are placeholders.

## 1. What stays from round two

The toolbar view switch, the sort button, the location row, the folded Today line, the foot path bar with its segment menus, the preview pane with the folder summary, the column view, the sidebar click that navigates the browser, and the keys. The meeting thumbnails inside a folder are round two's page thumbnails, unchanged.

## 2. What every style shares

- **The preview is the newest three meetings.** Title, date and length, read from the same `FolderSummary` the round-two plan already builds. A folder whose meetings all sit in subfolders, such as Dailies, previews the newest from its subfolders, as round one's Q3 default says.
- **Semantic zoom in three tiers.** What a folder shows depends on its drawn width, not on a scale factor, so text never shrinks below 11 points. Small is under 64 points, medium 64 to 119, large 120 and up. The mockups draw 48, 96 and 144. The icon size slider sits at the right of the path bar, as Finder puts it in the status bar. It gets no key: Command-Plus and Command-Minus already zoom the whole window, and Command-J is Ask on this page.
- **Empty and one-meeting folders have their own look.** An empty folder says "Empty" in its item info and on its face from medium up. A folder with one meeting shows one page or card, never a stack of one.
- **Unfiled keeps its tray shape** and its last place.
- **List and column rows keep round two's 18 point plain folder.** A preview cannot read at 18 points, so list view gains a Latest column with the newest meeting title and date, and the column view's preview column shows the folder drawn large. Each style's `5-specimen.png` shows the row.
- **No hue by default.** Every style uses the Graphite greys. A colour tag per folder is allowed by the colour ledger as a category tag, and it is open question Q2.

## 3. The styles

### A. Pages peek out (`mockups/a-peek/`)

Round two's Graphite folder, with the newest three meetings rising out of it as paper pages, the newest in front. Small: blank pages with summary bars, so a full folder and an empty one still differ. Medium, the default: the front page is a date leaf, the month over the day number, so the grid reads as "when was this folder last used" at a glance. The pages behind it carry bars. Large: the front page carries the newest title and date, and the front flap a waveform strip of the recent meeting lengths.

- For: the folder the operator already liked, now with a preview. It reads as a Mac folder at every size, borrows Dropbox's fanned pages and the Dock stack, and its medium face carries the one fact a grid of folders is scanned for. It is legible at 48 points because the small tier draws no text at all.
- Against: the title shows only from the large size. At medium the preview is the date, and the titles stay in the preview pane and the info line.

### B. A label on the face (`mockups/b-label/`)

The folder's front becomes a dark index label: the count large, the newest date, and the newest titles as lines. Small: the count alone. Medium: count, date and the newest title. Large: count, date and the newest three titles.

- For: the most information per folder, all of it real text at 11 points or more. The count on the face replaces a line of item info.
- Against: at medium a title is cut to about eight characters ("Roadmap re…"), which reads as noise. The count on the label repeats the info line under the name. The dark label on a light folder is the heaviest shape on the page, and eight of them make the grid read as a dashboard again, which is what round one was rejected for.

### C. A stack of meetings (`mockups/c-stack/`)

No folder silhouette. The folder is a stack of its own meetings, the newest card on top with its date and title, and a tab on the back card so it still reads as a folder. Large adds the length with a waveform and the next two titles. One meeting is a single card, and an empty folder a dashed outline.

- For: the most distinctive. The title is readable at medium, which A and B cannot do.
- Against: at the small size every folder is the same card with a waveform, so the preview vanishes exactly where the operator zooms out. It drops the Finder folder, against the operator's "mimic a finder" request in round two. Its cards look like the meeting thumbnails beside them, so inside a folder subfolders and meetings are harder to tell apart.

## 4. Recommendation

Build A, pages peek out.

The operator said "I like it", so the folder they liked stays, and the change is the preview they asked for. A is the only style that stays a recognisable Finder folder at all three sizes and still previews something useful at each: the shape of a full folder at small, the date of the last meeting at medium, the newest title and a waveform of recent lengths at large. B carries more words, but at the default size those words are truncated, and the label cards bring back the dashboard look of round one. C reads the title at medium, but it loses the folder shape and turns blank at small.

Two things carry over into A from the others:

1. From B: the count stays in the item info line under the name, not on the face.
2. From C: the empty state, a folder with no pages and "Empty" on its flap, and a single page for a folder with one meeting.

Optional detail for the build, not mocked: on hover the front page rises two points, with Reduce Motion turning it off.

## 5. Open questions for the operator

| # | Question | Default if not answered |
| --- | --- | --- |
| Q1 | At medium, should the front page show the date leaf (as mocked) or a truncated title? | The date leaf. Titles start at large |
| Q2 | Allow a colour tag per folder, drawn as the folder tint like Finder's tag colours? It is a category tag, which the colour ledger allows | No tags in the first build. The Graphite tint for all |
| Q3 | Default icon size: medium (96) as mocked, or small (48) for libraries with many folders? | Medium, remembered per folder with the view (round two Q2) |
| Q4 | The round-two questions still stand: view keys, per-folder view memory and page thumbnails for meetings | Their round-two defaults |
