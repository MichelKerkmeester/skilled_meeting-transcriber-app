---
title: "MUE-154 -- Cursor overlay"
description: "This scenario checks Cursor overlay for MUE-154: the spoken words appear before the actions. Concrete action statuses such as Typing can then replace them. Cursor feedback cannot replace the indicator or its ✕ while the run is stoppable."
version: 1.0.0.0
---

# MUE-154 -- Cursor overlay

---

## 1. OVERVIEW

The cursor marker is the shared pointer cue for a computer use action. The spoken words appear before the actions. Concrete action statuses such as Typing can then replace them. Cursor feedback cannot replace the indicator or its ✕ while the run is stoppable. The standalone marker panel appears only when no indicator is attached, a state a user cannot create from the app, so only the suppression can be checked here.

---

## 2. SCENARIO CONTRACT

Needs: network-backend, permission

Preconditions:
- Skilled Transcriber is installed and open.
- Microphone, Accessibility, Input Monitoring and Screen Recording are granted to Skilled Transcriber.
- Dictation works on this Mac, so the spoken command can be transcribed.
- On **Shortcuts**, the switch on the **Hold for a computer use command** row is on and its key is not your dictation key.
- On **Settings**, then **Experimental**, **Computer Use** shows **Enable planner** on, **Planner provider** set to **ChatGPT** and **Signed in** on its **Account** row.
- On **Settings**, then **Appearance**, the **Recording indicator** section shows **Classic** and **Keep visible when idle** is on.
- A new TextEdit document is open with the line `Lantern Orchard` on it.

- Feature ID: MUE-154
- Feature Name: Cursor overlay
- Scenario Objective: The spoken words appear before the actions. Concrete action statuses such as Typing can then replace them. Cursor feedback cannot replace the indicator or its ✕ while the run is stoppable.
- Exact Prompt: `I want to see where Skilled Transcriber is working, without losing the words I said or the button that stops it.`

### Exact Command Sequence

1. Click in the TextEdit document after the word `Orchard`.
2. Hold the key on the **Hold for a computer use command** row, say `In TextEdit, click after Orchard and type Velmoor` and release.
3. Watch the floating indicator from the moment the **✕** appears.
4. Watch the mouse pointer on the screen.
5. Watch the floating indicator and the screen around the pointer until the run ends.

### Expected Signals

- Step 2: the floating indicator shows **Parsing command** and then your spoken words.
- Step 3: the **✕** stays in the indicator for the whole run. It first shows your words, and from the first action on a short status such as **Typing** takes their place.
- Step 4: the pointer jumps by itself when the run clicks or moves it while no round bubble appears at the pointer.
- Step 5: the indicator ends on **Done** and no marker is left on the screen.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the floating indicator stays with its **✕** through every action, no marker bubble replaces it and the run ends on **Done**
- FAIL when the **✕** disappears during an action or a round marker bubble replaces the floating indicator while the run can still be stopped

### Failure Triage

1. If no action happens, click in the TextEdit body again and check that Accessibility is granted to Skilled Transcriber.
2. If the run ends at once, check that the **Account** row in **Computer Use** shows **Signed in** and repeat.
3. If a marker bubble appears only after the run ended, note the moment in the evidence and repeat the command once.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no ChatGPT account is signed in.
- Undo: Close the TextEdit document without saving, then on **Dictations** select the row the run added, press Control-X and click **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`computer-use/computer-use-cursor.md`](../../feature-catalog/computer-use/computer-use-cursor.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Computer use
- Playbook ID: MUE-154
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `computer-use/computer-use-cursor.md`
