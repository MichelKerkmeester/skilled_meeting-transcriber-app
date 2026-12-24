---
title: "MUE-197 -- Sound effects"
description: "This scenario checks Sound effects for MUE-197: a dictation start cue plays only while sound effects are switched on."
version: 1.0.0.0
---

# MUE-197 -- Sound effects

---

## 1. OVERVIEW

This scenario checks that the short cue at the start of a dictation follows the **Play sound effects** switch in **Settings**. It also checks that turning the switch off silences the cue while the dictation itself still starts.

The fork adds the meeting overlay sound choices beside these cues: synthesized chimes, Mac system sounds, a custom audio file, a Spotify song and the theme's own sound, with an optional music pause and Spotify and Music now-playing. The choice, volume and pause flag live in stored defaults with pause off and no sound playing at launch, and the `OverlaySoundsTests` and `MusicControlTests` suites cover them with fixtures. This scenario keeps to the dictation cue toggles.

---

## 2. SCENARIO CONTRACT

Needs: model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- The dictation shortcut is the default `Right Option` key.
- The Mac plays sound through its built-in speakers, not headphones or a headset, because cues are skipped on headphone-like output.
- The macOS sound settings play interface sound effects.
- The alert volume is up and the Mac is not muted.
- Microphone, Accessibility and Input Monitoring are granted to Skilled Transcriber in System Settings, since the dictation key is watched only with all three.
- A dictation model is downloaded and selected in **Models**.
- No meeting is recording.
- The **Play sound effects** switch in the **Appearance** pane of **Settings** is on.

- Feature ID: MUE-197
- Feature Name: Sound effects
- Scenario Objective: Confirm that the dictation start cue plays only while **Play sound effects** is on.
- Exact Prompt: `I want to switch the dictation sounds off and on and hear the difference when I start dictating.`

### Exact Command Sequence

1. Click **Settings** in the sidebar.
2. Choose the **Appearance** pane.
3. Note the current position of **Play sound effects**, then turn its switch off.
4. Click an empty part of the window so no text field has focus.
5. Hold the `Right Option` key, say `lantern`, then release the key.
6. Turn the **Play sound effects** switch back on.
7. Hold the `Right Option` key again, say `Kestrelite`, then release the key.

### Expected Signals

- Step 3: the switch beside **Play sound effects** moves to the off position.
- Step 5: the recording indicator appears and stays while the key is held and no start cue is heard.
- Step 7: the recording indicator appears again and one short cue is heard as it appears.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when no cue is heard with the switch off and one short cue is heard when a dictation starts with the switch on.
- FAIL when a cue is heard with **Play sound effects** off or a dictation starts with the switch on and no cue is heard on the built-in speakers.

### Failure Triage

1. Check the output device in macOS Control Center and switch back to the built-in speakers if headphones are connected.
2. Raise the alert volume and check that interface sound effects are on in the macOS sound settings, then repeat step 7.
3. Quit and reopen Skilled Transcriber, turn **Play sound effects** off and on again, then repeat step 7.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the Mac plays sound through headphones or the microphone permission is missing.
- Undo: step 6 turns **Play sound effects** back on. Steps 5 and 7 save two dictations, so on **Dictations** select each of those two rows, press Control-X and confirm **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/sound-effects.md`](../../feature-catalog/app-shell/sound-effects.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-197
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/sound-effects.md`
