---
title: "Microphone bleed filter"
description: "The playbook-label entry of the microphone bleed filter: the same filter, line cap and guarded repair described in the microphone bleed filter catalog entry."
trigger_phrases:
  - "bleed filter"
  - "microphone bleed repair"
version: 1.0.0.0
---

# Microphone bleed filter

## 1. OVERVIEW

This entry names the microphone bleed filter for the playbook label `meeting-recording/bleed-filter.md`. It covers the same filter, line cap and guarded transcript repair, and points at the implementation and tests below.

---

## 2. HOW IT WORKS

`MicrophoneBleedFilter.filter` drops a microphone sentence when its word trigrams match the system route in a padded window at or above the overlap threshold, with a four-word floor. `TranscriptFormatter` caps every line at 600 characters and 90 seconds. `MeetingTranscriptRepair` and `muesli-cli meetings repair-transcript` repair a stored transcript after a backup with a dry run, refusal guards and a compare-and-swap write.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/microphone-bleed-filter.swift` | Shared | line 8: BleedFilterConfiguration holds the switch, threshold, padding and word floor |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/microphone-bleed-filter-tests.swift` | Automated test | Checks the filter fixture, boundary, word floor and time window |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/bleed-filter.md`
- Origin: fork-added (mic-bleed-transcript)

Related references:
- [microphone-bleed-filter.md](microphone-bleed-filter.md) - Microphone bleed filter
