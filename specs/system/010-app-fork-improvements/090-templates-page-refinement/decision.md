---
title: "Decision: Templates page refinement"
description: "The two design options for making custom templates first and the Templates editor clearer, and the operator's approval of Option A, the guided stack."
trigger_phrases:
  - "templates page refinement decision"
  - "templates guided stack option"
importance_tier: "normal"
contextType: "decision"
---
# Templates page refinement: decision

Operator approval of Option A: "is approved do make sure we properly update and use design system". The build took the defaults the brief named for section 5, recorded in `spec.md` section 8.

The operator likes the Templates page as a first version and asked for two changes:

> "custom should be listed at the top"

> "the whole edit ux and the explaining of features should be more clear"

This is a refinement of the page that 083 built, not a redesign. The list column, the detail pane, the action bar and the Command-K panel stay. Research and sources are in `research/research.md`. The mockups are in `mockups/`, with `mockups/index.html` comparing them.

---

## 1. What both options share

These answer the two requests directly and are in both mockups.

1. **Custom first.** The Custom section sits above Starters. Under the Starters heading one line reads "Read-only. Duplicate one to change it." Keyboard Up and Down follow the new order.
2. **No dead band.** The page stops centring inside the 1240 pt wide-page cap, so the list sits against the sidebar like Meetings, Dictations and People. The editor's text column is capped at 760 pt instead.
3. **Names that say what a block does.** Prompt becomes **Instructions** ("What the model should write and how"). Output skeleton becomes **Output layout**, marked Optional.
4. **The rule, stated once.** "When a layout is set the model must follow it, and your instructions guide the content. Leave it empty and your instructions decide the layout." This is exactly what `MeetingTemplateSkeleton.instructionBlock` does.
5. **Placeholders as chips.** The six-row table becomes two chip groups, "Filled by the app" and "Written by the model", which insert at the caret, with the note "Placeholders only work in the layout". Inside the layout editor a placeholder reads as a token.
6. **The heading helper tells the truth.** "Create layout from headings" reads `##` and `###` headings (today it reads `##` only, so the live Meeting prompt would yield one section out of seven). Its callout says how many sections would get no generated content, because only Summary, Action Items and Decisions have a model placeholder.
7. **Default spelled out.** The switch reads "Use for new meetings", with "New meetings are summarised with this template. You can still switch one meeting's template from its Template menu. Off falls back to Auto."
8. **Auto and starters explained.** Auto shows a Fallback tag and the sentence "Auto is the general fallback. It is used when a meeting has no template and no default is set, and when the default template is deleted. It does not choose a template for you." Every starter says it is read-only, what Duplicate gives you, and that the copy will not pick up later changes to the starter.
9. **Icon beside the name.** The tiny "Icon" disclosure becomes an icon button left of the name field that opens the existing grid in a popover.
10. **Status line.** Under the name: "Custom template · Default for new meetings · Edited, not saved".
11. **An honest preview for instruction-only templates.** With no layout, the preview lists the sections the instructions ask for, instead of echoing the prompt text, and says the exact output depends on the meeting.

---

## 2. The options

### Option A: guided stack

The editor stays one column in today's order, now: default switch, Instructions, Output layout, Preview. Each section has one line of help. Callouts carry the Auto, starter and heading-helper explanations. The preview stays at the bottom with the fixture switch, and marks app-filled values and sample model text.

| For | Against |
| --- | --- |
| Smallest change to the page the operator already likes | The preview is below the fold while editing the layout |
| Editor keeps about 740 pt on a 1280 pt window | Explanations sit in several places rather than one |
| Works unchanged in the 900 pt narrow mode | |
| Mostly copy, ordering and one helper, so low risk | |

### Option B: editor with live result

The detail pane splits. The left side is option A's editor with Instructions and Output layout as two tabs in one slot. The right side is a 340 pt Result panel that re-renders on every keystroke, holds the fixture switch and the "What is sent" disclosure, and ends with one "How this template is used" note in three steps.

| For | Against |
| --- | --- |
| The output is always in view while typing a layout | The editor drops to about 380 pt on a 1280 pt window |
| One place explains the whole template lifecycle | For an instruction-only template, the operator's real case, the panel can only show a section outline |
| Matches Juicebox, Attio and Customer.io editors | Needs a split layout, tab state and a second narrow-mode rule |
| | Tabs hide one text while editing the other, which hurts when the two must agree |

---

## 3. Recommendation

**Option A.** It answers both requests inside the page the operator already likes, and the reason B's extra column exists, a live view of the output, only pays off for templates that have an Output layout. The operator's Meeting template is instruction-only, and section 1.6 of the research shows why it should stay that way until custom placeholders exist: a seven-section layout today would leave four sections with no generated content. B would spend a third of the pane on an outline most of the time.

Take one piece of B into A if the operator wants it: the three-step "How this template is used" note, as a disclosure under the status line.

What would change this: if custom placeholders land (the 083 open item), every section can carry model content, layouts become the normal case, and B's live Result panel becomes the better editor. Revisit then.

---

## 4. Rough build plan for option A

Base the change on whichever version of `meeting-templates-view.swift` is on `main` when the work starts. The installed build comes from the landing tree at `~/transcriber-recovery/land/fixR/src`, whose version adds the action bar, the dirty-only Save and Cancel and `defaultSwitchRow` (research section 1.1). Paths below are relative to `app/native/`.

| Step | File | Change |
| --- | --- | --- |
| 1 | `sources/native-app/meeting-templates-view.swift` | `listColumn()`: render Custom, then Starters with the one-line note. `orderedIDs` becomes custom then starters, so Up and Down follow the screen. Auto row gets a `Fallback` tag |
| 2 | same | Replace `.transcriberPage(wide: true)` on this page with a leading-aligned frame and the 32 pt inset, and cap the editor column at 760 pt. Keep the shared `transcriberPage` untouched, since other pages rely on it |
| 3 | same | `editorPane()`: icon button with popover beside the name, status line, default row copy, sections reordered to Instructions then Output layout then Preview, section labels and help lines |
| 4 | same | `skeletonEditor`: chip groups that insert at the caret through the existing `insertPlaceholder`, placeholder tokens styled in the editor if `TextEditor` allows it (otherwise keep plain text and rely on the chips), remove the legend card |
| 5 | same | Heading-helper callout with the section count and the two buttons. `starterDetail`: the Auto and starter callouts |
| 6 | same, `MeetingTemplatesPageLogic` | `skeletonFromPromptHeadings` reads `##` and `###`. New `promptHeadingOutline(_:)` for the instruction-only preview. New `sectionsWithoutModelPlaceholder(_:)` for the callout count |
| 7 | `tests/transcriber-tests/meeting-templates-page-tests.swift` | Custom-first order and keyboard order, `###` headings, the outline helper, the count helper, selection reconciliation with the new order |
| 8 | `../assets/screenshots/screens/dark/57*.png` | Re-render 57 to 57e and update the index and contact sheet |
| 9 | `../feature-catalog/summaries-and-templates/meeting-templates.md`, `templates-manager.md`, `../manual-testing-playbook/summaries-and-templates/meeting-templates.md`, `templates-manager.md`, `../changelog/` pending version file, `../../references/templates-and-vocabulary.md` | New labels (Instructions, Output layout), Custom-first order, the Auto sentence and the heading helper behaviour |

Checks: `scripts/fork.sh build` with its ok line, both gate runs, the render set check, and a manual pass in the installed app at a normal and a narrow window for focus, caret insertion, undo in both editors and VoiceOver labels on the chips.

Not in this plan: custom placeholders or per-section instructions (the 083 open item, a model and engine change), smart template suggestion by meeting type, and any change to the live Meeting or Daily templates.

---

## 5. Open questions for the operator

1. Rename Prompt and Output skeleton to Instructions and Output layout everywhere, including the feature catalog and the skill reference? The recommendation assumes yes.
2. Show the "Fallback" tag on Auto in the list, or only in its detail?
3. Should the next packet be the custom placeholder editor, since it decides whether option B becomes worth building?
