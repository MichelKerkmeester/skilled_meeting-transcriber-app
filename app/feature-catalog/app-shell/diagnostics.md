---
title: "Diagnostic incident reports"
description: "A failure report sheet shows an anonymized diagnostic summary and can open a prefilled GitHub issue for review."
trigger_phrases:
  - "diagnostic incident reports"
  - "diagnostic report"
  - "report a problem"
  - "github issue report"
version: 1.0.0.0
---

# Diagnostic incident reports

## 1. OVERVIEW

A failure report sheet shows an anonymized diagnostic summary and can open a prefilled GitHub issue for review.

The sheet can appear after a diagnostic incident. The "Report a problem" row's "Open report" button on the "About" screen opens it directly.

---

## 2. HOW IT WORKS

`DiagnosticIncidentReporter` creates a `DiagnosticIncident` in `record`, sends its telemetry and sets `pendingDiagnosticIncident` when automatic prompts are enabled and the incident kind was not prompted that day. The dashboard presents `DiagnosticIncidentReportView` as a sheet for that value.

The sheet shows "Diagnostic failure detected" for an automatic incident and "Report a problem" for a manual one. For an automatic incident it lists "Failure", "Stage", "Model", "Error" and "Meaning" rows. The issue body follows in a scroll view. The privacy note says only allowlisted categories and a random incident ID are included.

The buttons are "Not now" and "Open GitHub issue". "Open GitHub issue" calls `openDiagnosticIncidentIssue`, which opens `githubIssueURL` or the fallback URL. The "About" screen also has a "Report a problem" action and an "Automatic issue reporting prompts" toggle.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/diagnostic-incident-report-view.swift` | Handler | line 8: DiagnosticIncidentReportView renders the report sheet |
| `native/sources/native-app/diagnostic-incident-reporter.swift` | Shared | line 8: DiagnosticIncidentReporter records incidents and queues prompts |
| `native/sources/native-app/diagnostic-incident.swift` | Shared | line 129: DiagnosticIncident builds the issue body and URL |
| `native/sources/native-app/dashboard-root-view.swift` | Handler | Presents the report view as a sheet |
| `native/sources/native-app/app-state.swift` | Shared | line 427: pendingDiagnosticIncident holds the incident shown in the sheet |
| `native/sources/native-app/controller.swift` | Handler | line 11852: openDiagnosticIncidentIssue opens the prefilled issue |
| `native/sources/native-app/about-view.swift` | Handler | Offers the manual report action and the automatic prompt toggle |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/diagnostic-incident-tests.swift` | Automated test | Covers incident fingerprints, issue body redaction and reporter throttling |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/diagnostics.md`
- Origin: upstream

Related references:
- [about-screen.md](about-screen.md) - Starts a manual report
