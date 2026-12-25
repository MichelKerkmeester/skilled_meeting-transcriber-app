---
title: "Share insights"
description: "Save image renders the current insights snapshot as a fixed-size local aggregate PNG of totals, streaks and aggregate breakdowns, with anonymous meeting type ranks and no transcript, person name, template name, meeting title or email address."
trigger_phrases:
  - "share insights"
  - "save insights image"
  - "save image"
  - "save png"
  - "insights share card"
  - "insights aggregate image"
version: 1.0.0.0
---

# Share insights

## 1. OVERVIEW

Save image renders the current insights snapshot as a fixed-size local aggregate PNG of totals, streaks and aggregate breakdowns, with anonymous meeting type ranks and no transcript, person name, template name, meeting title or email address.

A person opens it with the Save image primary button in the Insights header. The saved image is written through a local save panel, and no sheet opens. Copy image in the Overview row, in the action panel and on Shift-Command-C puts the same picture on the clipboard.

---

## 2. HOW IT WORKS

`InsightsShareRenderer` draws the card with `ImageRenderer` at 1200 by 630 points, the value of its `size` constant, in fixed points independent of the window zoom. `InsightsShareContent.make` builds the card text from the snapshot's range label, period totals, streaks and aggregate app names, and ranks meeting types as numbered anonymous rows because template names are user-edited free text that may hold a person's name. The card shows the range label, the four period totals, the current and all-time streaks, the top aggregate apps and anonymous meeting type ranks, with the app name in a pill at the top right of the card header and the "Private by design. Made on this Mac." footer with the repository link.

Save image renders the PNG, opens `NSSavePanel` for a PNG file and writes it with `InsightsShareFileWriter`. A saved file shows a Saved image toast in the action bar, and a failed write shows "The image couldn’t be saved". Copy image renders the same PNG card and writes it to the pasteboard. The toast reads Copied image, or "The image couldn’t be copied". Both stay disabled until the period has something to draw. The Share sheet and `NSSharingServicePicker` are gone from Insights. No cloud, account, sharing or sync flow is added.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/insights-share-view.swift` | Handler | line 89: InsightsShareRenderer draws the aggregate PNG, with InsightsShareContent and the PNG file writer |
| `native/sources/native-app/insights-view.swift` | Handler | line 2375: InsightsShareRenderer renders and saves the aggregate PNG through the Save image button |
| `native/sources/transcriber-core/storage-models.swift` | Shared | line 1127: InsightsSnapshot supplies the aggregate numbers |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/insights-bklit-chart-tests.swift` | Automated test | `saveImageExcludesPrivateContent` proves the PNG excludes transcript, person name, meeting title and email address and that the share picker is gone |
| `native/tests/transcriber-tests/insights-tests.swift` | Automated test | Checks the card renders at a fixed size and a write failure returns a message |

---

## 4. SOURCE METADATA

- Group: Search and insights
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `search-and-insights/insights-share.md`
- Origin: upstream

Related references:
- [insights.md](insights.md) - Shows the figures on the save image card
- [contribution-milestone.md](contribution-milestone.md) - Offers social sharing for a word milestone
