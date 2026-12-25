---
title: "MUE-139 -- Global search panel"
description: "This scenario checks Global search panel for MUE-139: a two-word query finds the fixture meeting wherever its words sit, while the same words in quotes find nothing."
version: 1.0.0.0
---

# MUE-139 -- Global search panel

---

## 1. OVERVIEW

This scenario checks that the global search panel finds the fixture meeting from two words that sit far apart in its transcript, and that the same two words inside quote marks find nothing. It also checks that the command line search returns the same meeting for those two words. The panel is the one place that searches dictations, meetings, commands, Quill, Cotypist and chats together.

---

## 2. SCENARIO CONTRACT

Needs: recording

Preconditions:
- Skilled Transcriber is installed and open.
- The fixture recording exists: record the fixture script through the app, or use an earlier fixture recording that is still in the library.
- The fixture meeting shows **Completed** in **Meetings**, so its transcript is stored.
- No other meeting, dictation, command, Quill conversation, Cotypist session or chat holds Kestrelite or south.

- Feature ID: MUE-139
- Feature Name: Global search panel
- Scenario Objective: A two-word query shows the fixture meeting in any word order and the same words in quotes show no match.
- Exact Prompt: `I want to find the meeting where we talked about the Kestrelite frames and the south path.`

### Exact Command Sequence

1. Open Skilled Transcriber and click **Search** in the sidebar.
2. Type `Kestrelite south` into the field whose placeholder reads **Search all history…**.
3. Read the meeting row in the list.
4. Select the query text and replace it with `"Kestrelite south"`, typing both quote marks.
5. Select the query text and replace it with `Kestrelite`.
6. Press Escape once, read the field, then press Escape again.
7. Run `transcriber-cli meetings search "Kestrelite south" --limit 5`.
8. Click **Search** in the sidebar again and type `Kestrelite`.
9. Click the scope chip, choose **Matches** under **Sort by** and read the chip.
10. Press Command-K, read the panel, then press Escape and Return.
11. Read the meeting page.
12. Open System Settings, go to **Accessibility** > **Display** and turn on **Reduce motion**. Go back to Skilled Transcriber and click **Search** in the sidebar.
13. Press Tab, then Shift-Tab, then type `Kestrelite`.
14. Press Escape twice, then turn **Reduce motion** off again in System Settings.
15. Click **Search** in the sidebar, press Command-K, choose **Search filters**, then **Filter by app…** and read the filter field.
16. Press Tab.

### Expected Signals

- Step 1: the panel fades in over the dimmed window, with no slide, and a scope menu that reads **All kinds · By date** right of the search field. The field shows only a blinking caret, with no colored ring or border, a left-aligned line reading **Search everything, or start with** stands above the kind buttons Dictations, Meetings, People, Commands, Quill, Cotypist and Chats, and the bottom bar reads **All history** with **Actions** and its **⌘** **K** key caps.
- Step 2: after a moment one row appears, selected, with the waveform icon on its left.
- Step 3: the row is one line: the fixture meeting title, then one sentence that holds `Kestrelite` without a time stamp or speaker name, and on the right the match count in gray, such as **2 matches**, and the date. The row may show before its count, and the count fills in right after.
- Step 4: the list is replaced by the title **No matches for “"Kestrelite south"”** (the typed query with its quote marks) and the detail line **Try other words.**
- Step 5: the fixture meeting row is back.
- Step 6: the first Escape empties the field and the panel stays. The second Escape fades the panel out.
- Step 7: exit status 0 and the `data` array holds one row with a non-empty `excerpt`.
- Step 8: the excerpt of the meeting row draws each matching word in white on a light gray fill while the rest of the line stays plain, and the fill still shows on the selected row.
- Step 9: the chip reads **All kinds · By matches** and the row with the most matches is first in its section. A query typed with this sort on lists its rows once, already in that order, and no row moves when the counts fill in.
- Step 10: the action panel lists **Open** with the return key cap, **Copy text** and **Search filters**, which opens a child page holding **Search in**, **Date range** and **Filter by app…**. Escape steps back one level at a time and Return closes the panel and opens the meeting page.
- Step 11: the notes line that holds the word is highlighted, or the **Transcript** segment is selected with the find bar filled with `Kestrelite`.
- Step 12: the panel appears at once with no fade, and the field shows only its caret.
- Step 13: the caret stays in the panel's search field after both keys, nothing behind the dimmed window takes the keyboard, and the typed word lists the fixture meeting row.
- Step 14: the first Escape empties the field, and the second removes the panel at once with no fade.
- Step 15: a row opens under the search line with a field that reads **Filter by app…**. It holds a blinking caret with no colored ring or border.
- Step 16: the caret moves back to the panel's search field.
- A section the panel's height cuts counts with a plus, and a query with no match keeps the button of its panel in sight.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the two-word query shows the fixture meeting, the same words inside quote marks show no match, the command reports exit status 0 with a row in `data` with Reduce motion on the panel comes and goes at once and no search field in the panel draws a ring.
- FAIL when the quoted query still lists the meeting, the unquoted two-word query misses a meeting that holds both words, the command prints an empty `data` array, the panel still fades with Reduce motion on, Tab moves the keyboard out of the panel, the app filter draws a colored ring or the selected row loses its match fill.

### Failure Triage

1. Wait two seconds and look again, because the panel waits 200 milliseconds before it searches.
2. Search `Kestrelite` alone and check that the fixture meeting appears, so the index holds the transcript.
3. Open the panel again with **⌘F**, check the scope menu reads **All** and repeat the quoted query in an empty field, so no old filter narrows it.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the fixture meeting is not in the library.
- Undo: Nothing to undo.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`search-and-insights/global-search.md`](../../feature-catalog/search-and-insights/global-search.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Search and insights
- Playbook ID: MUE-139
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `search-and-insights/global-search.md`
