---
title: "Improving one meeting"
description: "Check a recorded meeting, get a corrected reading of its audio, compare models, name speakers on evidence and review the summary through guarded write paths."
trigger_phrases:
  - "improve a meeting"
  - "label speakers"
  - "review the summary"
version: 1.0.0.0
---

# Improving one meeting

## 1. OVERVIEW

Check a recorded meeting, get a corrected reading of its audio, compare models, name speakers on evidence and review the summary through guarded write paths. Never edit `raw_transcript` directly. Only approved app re-transcription or guarded `transcriber-cli meetings repair-transcript` may replace it.

---

## 2. HOW IT WORKS

`references/improving-meetings.md` holds five workflows. The check reads notes state, speaker labels, doubled lines, vocabulary misses and summary hedges. A reading copy transcribes the saved recording with the exported dictionary into `$TMPDIR`. A model comparison runs candidates on a clip. Microphone bleed repair dry-runs `transcriber-cli meetings repair-transcript`, then applies filter or recording mode on the operator's yes after a sidecar backup and the compare-and-swap guard. Recording mode needs a saved two-channel recording and handles a resumed meeting one session at a time. CLI repair leaves the summary and recording untouched. App re-transcription replaces the transcript and regenerates the summary while keeping written notes. Speaker names go into the summary only where the transcript ties a line to a person. The summary review saves the original, writes through `update-notes` and reads it back.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `references/improving-meetings.md` | Shared | The five workflows |
| `sk-cli--skilled-transcriber/scripts/vocabulary.py` | Script | Exports the dictionary the reading copy uses |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `manual-testing-playbook/improvement/label-speakers.md` | Manual playbook | IMP-002 |
| `manual-testing-playbook/improvement/repair-transcript.md` | Manual playbook | IMP-006 |

---

## 4. SOURCE METADATA

- Group: Improvement
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `improvement/meeting-improvement.md`
