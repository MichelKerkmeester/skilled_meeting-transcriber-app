---
title: "Word analytics"
description: "Local word counts keep the dictated word total and its Insights breakdown on this Mac. Skilled Transcriber sends no network analytics."
trigger_phrases:
  - "word analytics"
  - "dictation word count"
  - "local word count"
version: 1.0.0.0
---

# Word analytics

## 1. OVERVIEW

Local word counts keep the dictated word total and its Insights breakdown on this Mac. Skilled Transcriber sends no network analytics.

The count appears in the Dictations list, the Meetings figures line and the Insights page.

---

## 2. HOW IT WORKS

`DictationStore` saves every local dictation and `insightsSnapshot` reads the totals for the Insights page. The period Words dictated figure and the lifetime words dictated figure come from that local database view, and the period session count counts one saved non-deleted dictation record as one session, excluding Quill and computer use, so the overview, app breakdown and lifetime session counts agree.

`DictationWordAnalytics` still persists its baseline and daily count state for tests and future local use, but its default token and sink send nothing. `MuesliTelemetry` is local-only: it holds no network transport and no analytics vendor identifiers.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/dictation-word-analytics.swift` | Shared | line 50: DictationWordAnalytics declares the worker and its persisted local state |
| `muesli-native/sources/muesli-native-app/telemetry-privacy.swift` | Shared | line 16: MuesliTelemetry is a local-only no-op |
| `muesli-native/sources/muesli-core/dictation-store.swift` | Shared | line 3481: insightsSnapshot reads the local totals, meeting type usage and first dictation for Insights |
| `muesli-native/sources/muesli-core/dictation-store.swift` | Shared | line 3481: insightsSnapshot reads the local totals for Insights |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/dictation-word-analytics-tests.swift` | Automated test | Checks baseline, daily deltas, consent changes and a corrupt checkpoint |
| `muesli-native/tests/muesli-tests/insights-tests.swift` | Automated test | Checks the local Insights totals and word analysis |

---

## 4. SOURCE METADATA

- Group: Search and insights
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `search-and-insights/word-analytics.md`
- Origin: upstream

Related references:
- [insights.md](insights.md) - Shows on-device activity totals
- [insights-word-analysis.md](insights-word-analysis.md) - Counts the frequent words in transcripts
