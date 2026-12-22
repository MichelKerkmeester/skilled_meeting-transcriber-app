---
title: "MUE-249 -- Inspect and drive the running window"
description: "This scenario checks Inspect and drive the running window for MUE-249: with UI inspection off the lane app refuses, and with it on the lane app draws its main window into a PNG, prints its tree and focus, presses Command-K, clicks and opens a sidebar destination, with no window picker shown"
version: 1.0.0.0
---

# MUE-249 -- Inspect and drive the running window

---

## 1. OVERVIEW

This scenario checks that the ui commands answer only when UI inspection is on, that the lane app then draws its main window with the title bar into a PNG of the size it reports, prints a tree with frames and the selected row, reports focus after Command-K, presses an element by label and opens a sidebar destination, and that macOS shows no window picker and no permission prompt. It matters because an agent checks the real app this way instead of with computer-use tools.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Run this scenario only against a fixed dev lane of this fork that holds fixture data alone, for example `TranscriberDevB` with the bundle id `com.skilled.transcriber.dev.b`, installed with `./scripts/dev-test.sh --lane B` from `app/` and opened once. Every `transcriber-cli ui` step carries `--app com.skilled.transcriber.dev.b`, so your own Skilled Transcriber never answers.
- The lane library holds at least two chats made from fixture prompts, so the Chat list has a row to select.
- `transcriber-cli ui --help` lists `snapshot`, `tree`, `focus`, `key`, `click`, `navigate` and `windows`.
- `O` holds the path of an empty folder outside any repository: run `O=$(mktemp -d)`.

- Feature ID: MUE-249
- Feature Name: Inspect and drive the running window
- Scenario Objective: With inspection off the command exits 10 and the window does not change. With it on, the PNG has the reported size and shows the title bar, the tree lists the selected Chat row with a frame, Command-K opens the actions and `focus` names its filter field without a drawn ring, a press by label works, and no window picker or permission prompt appears.
- Exact Prompt: `I want an agent to check the real Skilled Transcriber window and its focus without screen recording prompts.`

### Exact Command Sequence

1. Quit the lane app. Run `defaults delete com.skilled.transcriber.dev.b TranscriberUIInspection` and ignore a message that the key does not exist. Open the lane app.
2. Run `transcriber-cli ui windows --app com.skilled.transcriber.dev.b`.
3. Quit the lane app. Run `defaults write com.skilled.transcriber.dev.b TranscriberUIInspection -bool true`. Open the lane app.
4. Run `transcriber-cli ui navigate chat --app com.skilled.transcriber.dev.b`.
5. Click the second chat row in the lane app.
6. Run `transcriber-cli ui snapshot --out "$O/chat.png" --app com.skilled.transcriber.dev.b`.
7. Run `transcriber-cli ui snapshot --out "$O/chat.png" --app com.skilled.transcriber.dev.b` again.
8. Run `transcriber-cli ui tree --json --app com.skilled.transcriber.dev.b > "$O/tree.json"` and look for the element with `"selected" : true` in the file.
9. Run `transcriber-cli ui key cmd+k --app com.skilled.transcriber.dev.b`, then `transcriber-cli ui focus --app com.skilled.transcriber.dev.b`.
10. Run `transcriber-cli ui key esc --app com.skilled.transcriber.dev.b`, then `transcriber-cli ui click --label Ask --window main --app com.skilled.transcriber.dev.b`, then `transcriber-cli ui focus --app com.skilled.transcriber.dev.b`.
11. Run `transcriber-cli ui navigate nowhere --app com.skilled.transcriber.dev.b`.

### Expected Signals

- Step 2: exit status 10, `error.code` is `ui_inspection_disabled` after about half a second, and the fix names `defaults write com.skilled.transcriber.dev.b TranscriberUIInspection -bool true`.
- Step 4: exit status 0, the line starts with `ok: navigate chat`, and the lane app shows the Chat page.
- Step 6: exit status 0, standard error holds the warning that the snapshot can show real meeting data, and the output names the PNG, a pixel size that is the point size times the scale, and the window frame. The PNG shows the title bar with the traffic lights and the Chat page. `ls -l "$O/chat.png"` shows `-rw-------`. No window picker and no Screen Recording or Accessibility prompt appears.
- Step 7: exit status 4 with `invalid_input`, and the fix says to pass `--force`.
- Step 8: exit status 0 and one row element of the Chat list carries `"selected" : true`, with a `frame` whose `x` plus `width` reaches the right edge of the list element that holds it.
- Step 9: `focus` prints `responder:` with `(field editor)`, `focusRing: none`, and an element line for the action panel's filter field.
- Step 10: the click line starts with `ok: press (accessibility press, run after this reply)` and names an element with the label `Ask`, and `focus` prints `(field editor)` with an element line for the text field Ask moved the focus to.
- Step 11: exit status 4, `error.code` is `invalid_input`, and the fix lists the screen names.

### Evidence

The verdict and one line of reason. Copy no chat text, meeting title or name, and keep the PNG out of any repository.

### Pass/Fail Criteria

- PASS when step 2 is refused with status 10, steps 4 to 10 give the signals above, step 11 is refused with status 4, and no window picker or permission prompt appears at any step.
- FAIL when step 2 returns data, a snapshot has a size other than the one printed or lacks the title bar, the tree shows no selected row, focus after Command-K names no field editor or reports a drawn ring, the press by label does nothing, or macOS shows a window picker or a permission prompt.

### Failure Triage

1. When a step exits 10 with `ui_inspection_disabled`, the lane app was opened before the default was written: quit it and open it again. When a step exits 9 with `app_unavailable`, the lane app is not running or `--app` names another bundle id.
2. When step 8 shows no selected row, run step 5 again and check that the lane app shows a highlighted row before step 8.
3. When step 10 names no `Ask` element, run `transcriber-cli ui tree --app com.skilled.transcriber.dev.b` and look for the action bar's label in the lines.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the lane is not installed or holds no chats.
- Undo: Quit the lane app, run `defaults delete com.skilled.transcriber.dev.b TranscriberUIInspection` and open it again. Run `rm -r "$O"` to delete the pictures and the tree.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`command-line/ui-inspection.md`](../../feature-catalog/command-line/ui-inspection.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Command line
- Playbook ID: MUE-249
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `command-line/ui-inspection.md`
