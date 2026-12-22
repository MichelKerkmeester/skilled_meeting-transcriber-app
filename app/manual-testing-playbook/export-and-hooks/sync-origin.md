---
title: "MUE-168 -- Record origin badge"
description: "This scenario checks Record origin badge for MUE-168: an imported Granola meeting carries its badge in the list and in its header while a meeting recorded here carries no origin badge in the Meetings activity feed."
version: 1.0.0.0
---

# MUE-168 -- Record origin badge

---

## 1. OVERVIEW

This scenario checks the origin badge that marks where a record came from. A meeting cannot arrive from a phone in this build, because the app has no iCloud entitlement, so the check uses the Granola import this app marks and a recording made here, which carries no origin badge. The **Record source** picker stays hidden and the blocker names that.

---

## 2. SCENARIO CONTRACT

Needs: recording

Preconditions:
- Skilled Transcriber is open.
- A meeting imported from the fixture Granola CSV is in the library, as MUE-165 leaves it.
- A fixture recording of the fixture script, made on this Mac, is in the library.

- Feature ID: MUE-168
- Feature Name: Record origin badge
- Scenario Objective: The imported meeting shows **Imported from Granola** in the list and in its header and the local recording shows no origin badge in the Meetings activity feed.
- Exact Prompt: `I want to see where each meeting came from, both the one I imported from Granola and the one I recorded here.`

### Exact Command Sequence

1. Open Skilled Transcriber, click **Meetings** in the sidebar.
2. Find the row for `Lantern Orchard check-in`.
3. Click that row and read the header.
4. Rest the pointer on the badge in the header.
5. Click **Meetings ›** at the top, choose **All activity** in the scope menu beside the search field and find the fixture recording.
6. Rest the pointer on the badge of that row.

### Expected Signals

- Step 2: the row carries a badge reading **Imported from Granola** next to the title.
- Step 3: the header carries the same badge and a **Created** line with no duration.
- Step 4: the badge shows a help text about the Granola import.
- Step 5: the meeting row in the feed carries only its duration and no origin badge.
- Step 6: the row has no badge, so no origin help text shows.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the imported meeting shows **Imported from Granola** in the list and in its header and the local recording shows no origin badge in the Meetings activity feed.
- FAIL when the imported meeting shows no badge, or a meeting shows the badge of another origin.

### Failure Triage

1. Click **Meetings** in the sidebar, because the badge is hidden while the **Granola** folder itself is open.
2. Check that the row is the imported one by its badge and by its missing duration.
3. Open **Settings**, then **General** and read the **iCloud sync** section, because the **Record source** picker needs a linked phone.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting imported from Granola is in the library.
- Undo: Nothing to undo.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`export-and-hooks/sync-origin.md`](../../feature-catalog/export-and-hooks/sync-origin.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Export and hooks
- Playbook ID: MUE-168
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `export-and-hooks/sync-origin.md`
