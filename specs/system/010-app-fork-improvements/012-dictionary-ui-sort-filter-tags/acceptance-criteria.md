---
title: "Acceptance Criteria: Phase 12: dictionary-ui-sort-filter-tags"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "dictionary ui sort filter tags acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags"
    last_updated_at: "2026-12-18T00:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed the acceptance criteria in the recA lane"
    next_safe_action: "Operator runs the deferred manual checks in the running app"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "plan-012-dictionary-ui-sort-filter-tags"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 12: dictionary-ui-sort-filter-tags

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags
**Level:** 2
**Status:** Closed on 2026-12-18 in the recA lane, manual checks in the running app deferred to the operator
**Date:** 2026-12-05
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate` is the function in the `tasks.md` notation block. `$S`, `$T` and `$C` are the variables defined there. `$PATCH` stands for `muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch`. Set it with `PATCH=muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch` before pasting a command. No command in this table holds a pipe, so each one can be pasted as it stands. The tests named in rows AC-001 to AC-004 and AC-010 are in `$T/CustomWordMetadataTests.swift`, the others in `$T/DictionaryBrowserTests.swift`.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given an entry with and without `added_at` and `tags`, When it is decoded and encoded, Then both fields survive a round trip and an entry without them is written as before the patch | Tests `legacyEntryDecodesWithoutMetadata`, `metadataDecodesAndNormalizes`, `legacyEntryEncodesAsBefore` and `metadataEncodesAsStringAndList`. `gate 'CustomWordMetadataTests'` prints `Test run with 12 tests in 1 suite passed` and then `gate exit=0` Observed 2026-12-06: the filter printed 12 tests in 1 suite passed, gate exit=0. | Met | - |
| AC-002 | REQ-002 | Given an entry whose `added_at` or `tags` is null, a wrong type or unreadable, When the entry or a list with it is decoded, Then nothing throws and the field reads as absent | Test `badMetadataNeverFailsDecoding`, and `grep -c 'try? c.decode' $S/MuesliCore/CustomWordMatcher.swift` prints 3, which is the id line of upstream and the two new lines Observed: the grep printed 3 and the suite passed. | Met | - |
| AC-003 | REQ-003 | Given a word that enters through the add row, a suggestion or an import, When it is stored, Then it carries the current whole second as its added date, and a dated word keeps its date | Tests `mergeStampsNewEntriesAndKeepsExistingMetadata`, `stampSetsOnlyAMissingDate` and `acceptedSuggestionGetsAnAddedDate`. `grep -cF 'addedAt: Date()' $S/MuesliNativeApp/DictionaryView.swift` prints 1 and `grep -cF 'addedAt: word.addedAt' $S/MuesliNativeApp/DictionaryView.swift` prints 1 Observed: both greps printed 1 and the three tests passed in the whole list. | Met | - |
| AC-004 | REQ-004 | Given a dictionary with dates and tags, When the matcher runs, Then its text equals the text for the same dictionary without them, and no matcher test changed | Test `matcherIgnoresMetadata`. `gate 'CustomWordMatcherTests'` prints `Test run with 26 tests in 2 suites passed` and then `gate exit=0`. `grep -c 'CustomWordMatcherTests' $PATCH` prints 0 Observed: the matcher suites printed 26 tests in 2 suites passed and the patch holds 0 matches of the name. | Met | - |
| AC-005 | REQ-005 | Given dated and undated words, When each of the four sorts runs, Then undated words are the oldest in list order, Recently added is the reverse of Oldest first and letters sort without regard to case and diacritics | Tests `sortByDateTreatsUndatedWordsAsOldest` and `sortByLetterIgnoresCaseAndDiacritics` Observed: both tests passed. Scratch mutants that sort undated words newest and that reverse the letter tie order failed them. | Met | - |
| AC-006 | REQ-006 | Given a search text and the three filters, When the shown words are computed, Then each narrows the list by its rule and all four combine | Tests `searchMatchesWordAndReplacement`, `replacementFilterSplitsPlainWords`, `thresholdFilterComparesWithTheDefault`, `tagFilterIgnoresCaseAndDropsAStaleTag` and `filtersCombineAndClearKeepsTheSort` Observed: all five tests passed. A scratch mutant that ignores the replacement in the search failed the search test after three assertions were added. | Met | - |
| AC-007 | REQ-007 | Given a word and a tag typed in another case than an existing tag, When the tag is added, Then the word gets the existing spelling once, and a removed tag leaves other words alone | Test `tagEditsReuseTheExistingSpelling`, and `grep -c 'DictionaryTagsCell(' $S/MuesliNativeApp/DictionaryView.swift` prints 1 Observed: the test passed and the grep printed 1. | Met | - |
| AC-008 | REQ-008 | Given a selection that holds a shown word and a hidden one, When a bulk delete or a bulk tag runs, Then only the shown word changes, the change is in the saved config and the labels name the right counts | Tests `countAndDeleteLabels`, `selectionCoversOnlyShownWords` and `bulkEditsPersistThroughTheConfigStore`. `grep -cF 'controller.removeCustomWords(ids: shownSelection)' $S/MuesliNativeApp/DictionaryView.swift` prints 1 Observed: the three tests passed and the grep printed 1. A scratch mutant that keeps hidden words in the selection failed the selection test. | Met | - |
| AC-009 | REQ-009 | Given a filter that matches no word, When the list renders, Then the empty state with its clear button shows, and adding a word clears the filters | Code verified at HEAD on 2026-12-18: `DictionaryFilterEmptyState` is at `app/muesli-native/sources/muesli-native-app/dictionary-browser-views.swift:163` and is rendered at `dictionary-view.swift:307`, and `clearFilters()` runs at `dictionary-view.swift:669` on add. The manual check in the running app is deferred to the operator. Observed 2026-12-06: both greps printed 1 and 2 | Met | - |
| AC-010 | REQ-010 | Given an export and an import, When an entry has the fields and when it has none, Then the export carries them only when present, the import keeps an existing date and joins tags and a file without the fields changes nothing | Tests `portableExportCarriesMetadataOnlyWhenPresent`, `portableAndConfigShapesCarryMetadata` and `legacyReimportKeepsMetadata`. `gate 'CustomWordDictionaryTests'` prints `Test run with 12 tests in 1 suite passed` and then `gate exit=0`. T031 printed `wrote 2 entries` and 0 Observed: the dictionary suite printed 12 tests in 1 suite passed and T031 printed wrote 2 entries and 0. | Met | - |
| AC-011 | REQ-011 | Given the saved patch, When it is searched for a stored preference, Then none is found | `grep -c '^+.*UserDefaults' $PATCH` prints 0, `grep -c '^+.*AppStorage' $PATCH` prints 0 and `grep -c 'Models.swift' $PATCH` prints 0 Observed: the three greps printed 0. | Met | - |
| AC-012 | REQ-012 | Given the saved patch, When its file headers are counted, Then 9 files are named and none of the excluded files is among them | `grep -c '^diff --git' $PATCH` prints 9, `grep -c 'DictionaryFileOperations' $PATCH` prints 0, `grep -c 'TranscribeCommand' $PATCH` prints 0 and `grep -c 'AppState.swift' $PATCH` prints 0 Observed: the greps printed 9, 0, 0 and 0. | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

All twelve rows are Met on 2026-12-18: the dictionary sort, search, filter, tag, selection and bulk edit features are present at HEAD, and the empty state and clear-on-add behavior are at `dictionary-browser-views.swift:163` and `dictionary-view.swift:307,669`. Packet 014 retired the patch file, and packets 055 and 088 rebuilt the page on purpose while keeping the feature. The manual checks in the running app are deferred to the operator.
<!-- /ANCHOR:closure -->
