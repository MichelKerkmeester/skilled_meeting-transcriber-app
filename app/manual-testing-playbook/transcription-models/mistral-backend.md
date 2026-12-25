---
title: "MUE-267 -- Mistral transcription"
description: "This scenario checks Mistral transcription for MUE-267: a real key connects, one file comes back with speakers and times, one dictation is saved and one meeting keeps its recording when the connection drops."
version: 1.0.0.0
---

# MUE-267 -- Mistral transcription

---

## 1. OVERVIEW

This scenario is the live test of the hosted Mistral models with a real key. Every automated test uses a stand-in for the service, so this run is the first proof that the real one accepts what the app sends. It sends the fixture audio to Mistral and costs a small amount on the account.

---

## 2. SCENARIO CONTRACT

Needs: recording, network-backend, api-key, model-download, permission

Preconditions:
- Skilled Transcriber is open, the Mac is online and Privacy mode is off.
- A Mistral key of an account with API usage is held. Never copy the key into the report or the chat.
- The fixture audio file is saved as `lantern-orchard.m4a` on the Desktop, with part A and part B read by two different people.
- **Parakeet Live** and one meeting transcription model are downloaded in **Models**, to act as the fallback.
- Microphone access and system audio access are granted.
- Note the values of the rows **Provider**, **Live transcript model**, **Final transcript** and **Save meeting recording** first.
- Note the existing **Languages you speak** value before step 3.

- Feature ID: MUE-267
- Feature Name: Mistral transcription
- Scenario Objective: With a real key the connection test succeeds, the file and realtime models return the fixture speech, and a dropped connection costs no audio.
- Exact Prompt: `I want to connect my Mistral key and check that both Mistral models work on my own voice.`

### Exact Command Sequence

1. Open **Settings**, go to the dictation settings and find the **Mistral** section. Paste the key in **API key** and click **Connect**.
2. Wait for **Connected** in the same section.
3. Type `nl, en` in **Languages you speak**, or the languages of your recording, and press Return.
4. In Terminal, run `transcriber-cli mistral-check ~/Desktop/lantern-orchard.m4a --realtime`.
5. Set **Provider** to **Mistral** and answer the question with **Send audio to Mistral**. Dictate the first line of the fixture script into a new TextEdit document. Then turn Wi-Fi off, ask Quill a short question and turn Wi-Fi on again.
6. Start a meeting. In the date line under the meeting title, open the model control, choose **Live text** and then **Voxtral Realtime 3.1**. Read three lines of the fixture script aloud.
7. Turn Wi-Fi off, read two more lines aloud and turn Wi-Fi on again.
8. In the same control, choose **Final transcript** and then **Voxtral Small 3.1**. Click **Stop** and open the meeting.

### Expected Signals

- Step 2: the row reads **Connected**.
- Step 4: exit status 0. The first block names `voxtral-small-transcribe-3-1`, a time and two speakers, and each line has a start and an end. The second block names `voxtral-mini-transcribe-realtime-3-1` and the time until its first text. The key is nowhere in the output.
- Step 5: the question shows once. The dictated line is typed into TextEdit. The Quill question shows as text, because a model on this Mac wrote it. An answer that needs the network can still fail.
- Step 6: live text shows while you speak and the line says that audio goes to Mistral while the meeting runs.
- Step 7: one quiet line says that Voxtral Realtime 3.1 dropped out and that the recording continues. New text keeps showing, and the timer never stops.
- Step 8: the strip shows the share of the audio that was sent and ends with **Re-transcription complete**. The transcript holds the lines read while Wi-Fi was off, and the header names **Voxtral Small 3.1**.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the connection test reads **Connected**, the check prints times, two speakers and the fixture speech for both models, the dictation is typed, and the meeting keeps every line that was read while the network was off.
- FAIL when the key is refused although the Mistral console accepts it, a request is rejected with a message about a field, the speakers are missing, the recording stops when the network drops, or the key shows anywhere.

### Failure Triage

1. Read the message under **Connection**. **Mistral needs payment** and **Free mode** are account limits, not app faults. Add credit in the Mistral console.
2. When a request is rejected, copy the sentence after "Mistral says", without audio or text, into the report. It names the field the service did not accept.
3. When only the realtime block fails, run step 4 again without `--realtime` to tell the two models apart.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no Mistral key with API usage is held.
- Undo: set **Languages you speak** back to the exact value you noted before step 3 and set **Provider**, **Live transcript model**, **Final transcript** and **Save meeting recording** back to the values you noted. If you click **Remove** in the **Mistral** section to withdraw a key this run added, restore the noted language value afterwards because **Remove** does not restore the earlier language array. Delete the fixture meeting and the dictation.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`transcription-models/mistral-backend.md`](../../feature-catalog/transcription-models/mistral-backend.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Transcription models
- Playbook ID: MUE-267
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `transcription-models/mistral-backend.md`
