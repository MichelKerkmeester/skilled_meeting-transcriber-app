---
title: "Browser call detection"
description: "Skilled Transcriber reads the page URL of a browser window or tab and reports a call that runs there."
trigger_phrases:
  - "browser call detection"
  - "detect a call in a browser"
  - "browser meeting url"
  - "meeting in a browser tab"
version: 1.0.0.0
---

# Browser call detection

## 1. OVERVIEW

Skilled Transcriber reads the page URL of a browser window or tab and reports a call that runs there.

A person who joins a call in Safari, Chrome, Brave, Arc, Edge or Aside meets it as a detected meeting in Skilled Transcriber.

---

## 2. HOW IT WORKS

`BrowserMeetingActivityCollector` keeps only the running apps whose bundle ID is in `browserApps`. For each one it probes the document URL of the focused window through the accessibility attribute `kAXDocumentAttribute`. A meeting page comes back at once. A focused page that is not a meeting is remembered. The collector then asks the browser for its active tab through ScriptingBridge. That fallback runs only for the bundle IDs in `scriptingBridgeActiveTabBrowserBundleIDs` and stops at `activeTabFallbackDeadline`. A timed-out fallback marks the result inconclusive and keeps the cached meeting. When the focused page was read and is not a meeting, the timeout counts as no meeting instead. A switch to a browser or meeting app probes at once, while a switch to another app waits out a 15 second pause (3 seconds while suspicious), and timer or calendar refreshes keep the mode's pause (3 seconds while suspicious, 120 seconds idle). The active-tab fallback is asked at most every 15 seconds, and every accessibility read has a 0.5 second reply limit.

`MeetingURLNormalizer.normalize` decides what counts as a meeting. It accepts `meet.google.com`, `zoom.us`, `teams.microsoft.com`, `teams.live.com`, `webex.com`, `facetime.apple.com` and Slack huddle links. It returns an id, a URL and a platform. The collector keeps each result in `cachedMeetings` for `cachedMeetingTTL`, so a pass that runs without a refresh returns the cache. `MeetingSignalCollector` calls `collect` and hands the `BrowserMeetingContext` values to the evaluation pass.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/browser-meeting-activity-collector.swift` | Shared | line 62: BrowserMeetingActivityCollector probes browser windows and tabs |
| `native/sources/native-app/meeting-candidate-resolver.swift` | Shared | line 190: MeetingURLNormalizer decides which URLs are meetings |
| `native/sources/native-app/meeting-monitor.swift` | Shared | line 1605: MeetingSignalCollector calls collect on each pass |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/browser-meeting-activity-collector-tests.swift` | Automated test | Covers the probe results and the browser allowlist |

---

## 4. SOURCE METADATA

- Group: Meeting detection
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-detection/browser-meeting-activity.md`
- Origin: upstream

Related references:
- [meeting-detection-signals.md](meeting-detection-signals.md) - Combines the signals into one meeting
- [audio-attribution.md](audio-attribution.md) - Finds the process that holds the microphone
