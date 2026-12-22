---
title: "Audit: Phase 48: raycast-layout-people"
description: "Every number of the People mockup the screen matches, with its source, the measured positions of the list and the pane against the mockup, and every remaining numeric difference with its reason."
trigger_phrases:
  - "raycast layout people audit"
  - "people mockup numbers"
importance_tier: "normal"
contextType: "implementation"
---
# Audit: Phase 48: raycast-layout-people

The mockup is `~/transcriber-recovery/048-work/mock/people.html` (980 by 640 points, drawn at 2x in `people.png`). The after picture is the harness render `after/screens/dark/12-people.png` (1225 by 800 points at 1x), the before picture `before/screens/dark/12-people.png` from `31e36ad`. Values follow the values discipline of `sk-design`: a number is matched from the mockup CSS or a Raycast Style Reference token, or it is listed below as a difference with its reason. No number is rounded to fit.

Comparison images: `~/transcriber-recovery/048-work/sbs/people-list.png` (mockup, before, after), `~/transcriber-recovery/048-work/sbs/people-detail.png` (mockup pane and after pane at the same 2x point scale) and `~/transcriber-recovery/048-work/sbs/people-detail-before.png` (the before has no pane: a person opened as a page of its own).

---

## 1. NUMBERS MATCHED

| Piece | Number | Source |
|---|---|---|
| Search bar | 48 pt high, 16 pt side padding, 14 pt query, hairline under it | `.srch`; shared `transcriberListSearchBar` |
| Scope chip | "Everyone", 12 pt, 6 pt radius, Slate edge, raised fill | `.drop`; shared `transcriberScopeChip` |
| List column | 4 pt top, 6 pt side padding | `.list` |
| Row | 36 pt high, 10 pt side padding, 10 pt gap, 7 pt radius | `.row`; shared `TranscriberListRow` |
| Row title | 13 pt, weight 500 | `.t`; `TranscriberListMetrics.titleSize` |
| Avatar | 22 pt circle, Iron `#454647`, 9 pt type, weight 400, white ink | `.av`; Raycast `--color-iron`; new `listIron` |
| Unnamed voice row | "?" avatar, label, meeting title in gray, day, Return cap, "name" | `row({av:'?', st, acc})` |
| Person accessories | "4 meetings", "1 sample" in that order | `acc` of the person rows |
| Sections | "Voices", then "Unnamed voices" in the same list | `sec('Voices')`, `sec('Unnamed voices')` |
| Pane | 330 pt wide, hairline on its left, 16 pt top and bottom, 18 pt sides | `.pane`; `MeetingsListLogic.detailPaneWidth` |
| Pane header | 36 pt circle with 12 pt type, 10 pt gap, name 15 pt weight 600 with 4 pt below, 12 pt line under it | inline `.av` style, `.pane h4` |
| Line boxes | every pane line 1.55 times its font size (15 to 23.25, 12 to 18.6, 13 to 20.15, 11.5 to 17.8) | `body{line-height:1.55}` |
| Facts | 80 pt label column, 10 pt column gap, 6 pt row gap, 12 pt type, 12 pt padding inside 1 pt hairlines, 12 pt outside | `.pane .k` |
| Play line | 8 pt gap, 12 pt below; bars 18 pt high, 2 pt wide every 5 pt, 3 pt radius, Iron; length 13 pt | inline styles of the play row |
| Play button | 11.5 pt label, 3 by 9 pt padding inside a 1 pt Slate edge, 6 pt radius, Graphite fill, inset top highlight | `.btn` |
| Meetings heading | 13 pt, weight 500, white, 4 pt below | inline style |
| Pane meeting rows | 36 pt rows with a 15 pt Iron square of 4 pt radius, the title in the pane's soft `#b4b4b5`, day accessory | `.row`, `.ic`, `.pane` color; new `TranscriberListIcon.swatch` and the row's `titleInk` |
| Pane fact labels and sample length | Ash `#9c9c9d` | `.pane .k span:nth-child(odd)`, `.small`; new `listAsh` on the existing `toggleAccentHex` |
| Action bar | 38 pt, count on the left, Rename ⌘R, Play sample ↵, Ask ⌘J, Actions ⌘K | `abar('<b>3 people</b>','Play sample', Rename ⌘R)`; shared `TranscriberActionBar` |
| Count | "3 people" counts every row, named or not | `abar` label beside two named rows and one unnamed |
| Action panel | 330 pt, filter on top, Forget voice in coral | `.panel`, `.danger`; shared `TranscriberActionPanel` |

---

## 2. MEASURED POSITIONS

Measured by `~/transcriber-recovery/048-work/bin/measure.py` and `measure_x.py`, in points below the 48 point search bar (vertical) or from the column edge (horizontal). The mockup is halved from 2x.

| Mark | Mockup | After | Difference |
|---|---|---|---|
| Pane name ink | 22 to 44 | 21 to 43 | 1 |
| "Last heard" ink | 49 to 57 | 48 to 56 | 1 |
| Facts top hairline | 75 | 74 | 1 |
| "Samples" ink | 92 to 103 | 92 to 102 | 0 to 1 |
| "Contact" ink | 117 to 125 | 116 to 124 | 1 |
| Facts bottom hairline | 143 | 142 | 1 |
| Play line ink | 164 to 174 | 163 to 174 | 0 to 1 |
| "Meetings" ink | 198 to 211 | 198 to 210 | 0 to 1 |
| First pane meeting row ink | 231 to 242 | 230 to 242 | 0 to 1 |
| Row ink from the list edge | 16 | 16 | 0 |
| Row ink to the pane hairline | 17 | 18 | 1 |
| Avatar left in row | 16 | 16 | 0 |
| Avatar width | 22 | 22 | 0 |
| Pane avatar left | 19 | 19 | 0 |
| Bar text left | 13 | 13 | 0 |
| Selected row height | 36 | 36 | 0 |

Before the last two fixes the facts block measured 66 points against the mockup's 68 and the play line sat 3 to 4 points high. The cause was the 1 point hairlines, which SwiftUI draws inside the padded frame while CSS adds `border-block` outside the padding. The padding now adds their point. The button's padding likewise carries the 1 point of its edge.

---

## 3. REMAINING DIFFERENCES

| Difference | Mockup | After | Reason |
|---|---|---|---|
| Section header height | 29.3 pt (10.5 pt type, 1.55 line, 10 and 3 pt padding) | 26 pt (11 pt type, natural line) | The shared `TranscriberListSectionHeader` of the fidelity pass; changing it moves every list screen. Each section shifts the rows under it by 3.3 pt, so the first person row starts at 30 rather than 33 pt and "Unnamed voices" 6.6 pt higher |
| Accessory type | 11.5 pt, weight 400, Ash `#9c9c9d` | 11 pt, weight 500, `textTertiary` `#8c8d8d` | The shared row accessory and the app's tertiary ink, which the role map lifts for 4.5:1 contrast |
| Search lens | 13 pt ring of 2 pt | SF Symbols `magnifyingglass` | The shared search field of the fidelity pass |
| Selected row fill | `#26272a` | the shared selection plate (raised fill, Mist tint, top highlight) | The shared `TranscriberSelectionPlate` |
| Bar right edge | last glyph 19 pt from the edge | 16 pt | The shared action bar's 6 pt trailing padding plus the 4 pt button padding |
| Sidebar | 196 pt | 240 pt | The app's sidebar width, outside this screen |
| Content background | `#000` | `#07080a` | The `backgroundBase` token, listed as out of scope by the fidelity pass |
| Figures in the fixture | 4 and 3 meetings, 0:06, three pane meetings, "11 Dec" | 1 meeting each, 0:12, one pane meeting, "12 Dec" | The fixture holds one meeting with a 12 second sample; the mockup's figures are invented |
| Text line placement | browser text layout | SwiftUI text layout | 1 to 2 pt offsets in the pane come from how each engine places a line in its line box |

---

## 4. AFTER THE DESIGN REVIEW

`review.md` asked for seven fixes before landing; all are in the tree:

1. Pane meeting titles take the pane's soft `#b4b4b5` through a defaulted `titleInk` on `TranscriberListRow`; no other screen changes.
2. The empty state with voice memory off names Settings under Meetings and the Command-K way to it.
3. A taken name says "Someone else already has that name. Choose another name."; the tests now pin each refusal case.
4. Pane fact labels and sample lengths use Ash `#9c9c9d` (`listAsh`, on the existing `toggleAccentHex`).
5. A merge selects the person it kept.
6. "Review…" in the voice settings sheet closes that sheet and presents the review once the dismissal finished (`PeopleSheetFlow`, with a test of the transition).
7. The speaker name switches live in Settings only; the sheet shows a row naming them with "Open Settings", which opens Settings at Meetings.
