---
title: "Feature Specification: Phase 12: dictionary-ui-sort-filter-tags"
description: "The Dictionary screen shows every word in one unsorted list with no search, so a dictionary of a few hundred words is hard to read and to tidy."
trigger_phrases:
  - "dictionary ui sort filter tags"
  - "phase 12 dictionary screen"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 12: dictionary-ui-sort-filter-tags

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the recA lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-05 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 12 of 12 |
| **Predecessor** | 011-meeting-custom-words |
| **Successor** | None |
| **Handoff Criteria** | `transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch` is saved and applied to the tree, the gate filter `CustomWordMetadataTests\|DictionaryBrowserTests\|CustomWordDictionaryTests\|CustomWordMatcherTests\|DictionaryFileOperationsTests` passes and `bash scripts/fork.sh build` ends with its `ok` line |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 12** of the Skilled Transcriber app fork improvements specification. The operator added it on 2026-12-05 with the request to upgrade the Dictionary screen: sort the words, search and filter them, group them in categories and make the list easier to manage by hand. It ships as one fork patch.

**Scope Boundary**: The entry type `CustomWord` gains two optional fields. Three new fork files hold the logic and the new views. `DictionaryView.swift` gets the hunks that place them, the dictionary codec carries the fields through export and import and `TranscriberController.swift` gets one changed line. The matching code, `Models.swift`, `AppState.swift`, `DictionaryFileOperations.swift`, the CLI and `scripts/vocabulary.py` get no change.

**Dependencies**:
- Phase 002, patch 0004. This phase edits three files that 0004 changed: `CustomWordMatcher.swift`, `CustomWordDictionary.swift` and `DictionaryView.swift`. It leaves `CustomWord.thresholdRange` and the 0004 import messages as they are, and no line it adds reads that range. Test 8 of `CustomWordMetadataTests` calls `decodeReportingAdjustments`, which 0004 adds. The hunks of the two patches do not overlap: in the final review's scratch tree patch 0004 reversed cleanly with this phase applied
- Phase 011, patch 0013. It reads `CustomWord` and `CustomWord.thresholdRange` and applies the dictionary to meetings. This phase changes neither. `MeetingVocabularyTests` runs in the baseline and in the clone gate as a guard
- Phases 003 to 010 only for patch order

**Deliverables**:
- Patch file `transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch`, saved with `git diff --full-index` on top of every earlier patch
- Test filters `CustomWordMetadataTests` and `DictionaryBrowserTests` added to the gate in `scripts/fork.sh`
- Patch row in `transcriber-app/fork/README.md` section 2
- A decision record with the five design decisions and the operator's amendment of parent decision D2

**Patch decision for files shared with earlier patches**: `CustomWordMatcher.swift`, `CustomWordDictionary.swift` and `DictionaryView.swift` are shared with patch 0004 only. Patch 0004 changed the threshold range line, the decoder walk, the error cases and the slider bounds. This phase changes the entry type above that range line, the merge function and the export shape below that walk and the list part of the view. `TranscriberController.swift` is shared with patches 0001, 0003, 0007 and 0013. This phase changes one line there, near line 5289 as read in the tree of 2026-12-05. The nearest hunks of the other patches are near lines 4897 and 7149. The tests go into two new files, so no test file is shared.

**Upstream overlap**: No open issue or pull request adds sorting, search, tags or dates to the dictionary. Read with `gh` on 2026-12-05: seven searches of the open issues and pull requests and a list of the open pull requests by changed file, none of which touches a dictionary file. Upstream `main` is a different matter. It stands 207 commits past `v0.8.6` with no newer release, and it has reworked the dictionary: `CustomWord` gained `kind` and `aliases`, the list is split into Words and Shortcuts and a word is edited in a sheet. The compare view counts 364 changed lines in `CustomWordMatcher.swift`, 130 in `CustomWordDictionary.swift` and 521 in `DictionaryView.swift`. Upstream `main` also applies vocabulary to meetings.

**Repin conflict risk**: High at the next repin, whatever this phase does, because patch 0004 already changes the same three files. This phase lowers what it adds to that risk in two ways. All logic and every new view live in three new fork files that upstream cannot conflict with. The two fields follow the shape upstream gave `aliases`: a lenient decode with an empty default and an encode that leaves an empty list out. A resolver then adds two fields to upstream's type and places four views in upstream's list.

**User-visible check after install**: Open Dictionary. The list shows a search box, a sort menu, three filter menus and a count such as `240 words`. Add a word: it appears at the top under Recently added. Type part of a word in the search box: the list narrows and the count reads `3 of 240 words`. Give two words the tag `Client`, pick that tag in the tag menu and see those two words. Select two words, choose Delete and confirm: both are gone. Export the dictionary, open the file and see `added_at` and `tags` on the new word.

**Worth patching**: Yes. The operator asked for it. The risk it adds sits in files that patch 0004 already puts in the repin queue.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The Dictionary screen lists every word in the order of the stored array (`DictionaryView.swift:287`). It has no search, no sort, no filter and no count. A word is deleted one at a time with no way to select several. An entry stores `id`, `word`, `replacement` and `matching_threshold` and nothing else (`CustomWordMatcher.swift:5-16`), so there is no date to sort by and no way to group words. With a few hundred words the operator scrolls to find one entry and cannot see which words were tuned, which have a replacement or which belong together.

### Purpose
The operator finds, groups and tidies dictionary words in the Dictionary screen without reading the whole list, while every word matches exactly as it did before.

### Facts Checked Against the Source
- The entry type has four stored fields and fixed coding keys (`CustomWordMatcher.swift:5-16`). Its decoder reads keyed values and ignores a key it does not know, so an older build reads an entry with new fields. Run in a scratch build on 2026-12-05, see Measured Behavior.
- The same older build writes the entry back without the new fields. Upstream at `v0.8.6` and upstream `main` both have fixed coding keys, so the upstream project drops `added_at` and `tags` the next time it saves the config. Recorded as a risk below.
- One entry that fails to decode costs the whole dictionary. The config decoder reads the list with `try?` and falls back to the default list (`Models.swift:2866`), and the next save writes that default. The two new fields therefore never throw.
- A saved row is rebuilt from its drafts with the four-field initializer (`DictionaryView.swift:489-496`). Without a change there, saving a word would erase its date and tags.
- A word enters the dictionary at three places: the add row (`DictionaryView.swift:358-365`), an accepted suggestion (`TranscriberController.swift:5289`, reached from the screen and from the suggestion prompt at line 5320) and an import (`CustomWordDictionary.swift:169-175`).
- The app export writes three fields through a private shape (`CustomWordDictionary.swift:196-212`), and the import merges by normalized word (`CustomWordDictionary.swift:121-186`).
- `scripts/vocabulary.py` copies three named fields and no other (`scripts/vocabulary.py:44,62-63`). `transcriber-cli transcribe --dictionary` reads its file through the same codec (`TranscribeCommand.swift:451`). Neither needs a change.
- The screen is rebuilt when the operator leaves it and returns (`DashboardRootView.swift:292`), so a choice kept in view state would reset on every visit.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ grep -c 'addedAt\|added_at\|tags' transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift
0
$ grep -c 'searchText\|\.searchable\|sorted(' transcriber-app/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift
0
$ grep -n 'ForEach(appState.config.customWords)' transcriber-app/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift
287:                ForEach(appState.config.customWords) { word in
$ sed -n 2866p transcriber-app/native/TranscriberNative/Sources/TranscriberApp/Models.swift
        customWords = (try? c.decode([CustomWord].self, forKey: .customWords)) ?? defaults.customWords
$ grep -n 'config.customWords.append(suggestion.customWord)' transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift
5289:                config.customWords.append(suggestion.customWord)

Scratch run of 2026-12-05, outside the repository. Two builds with swiftc 6.3.3.
Build 1: CustomWordMatcher.swift and CustomWordDictionary.swift as the tree holds them, with patch 0004.
Build 2: the same two files with the changes of the Design Contract, plus the two new logic files.

entry without date and tags, JSONEncoder with sorted keys
build 1  {"id":"00000000-0000-0000-0000-000000000001","matching_threshold":0.85,"word":"a"}
build 2  {"id":"00000000-0000-0000-0000-000000000001","matching_threshold":0.85,"word":"a"}

entry with date and tags, build 2
{"added_at":"2027-01-15T08:00:00Z","id":"00000000-0000-0000-0000-000000000001","matching_threshold":0.85,"replacement":"b","tags":["Client"],"word":"a"}

build 1 reads that entry and writes it back
{"id":"00000000-0000-0000-0000-000000000001","matching_threshold":0.85,"replacement":"b","word":"a"}

app export of one entry without date and tags: 7 lines, the same bytes in both builds
build 2, 69 checks of the Design Contract's test values: all passed

sort and filter of 500 words with two tags each, best of 50 runs, optimized build
Recently added 0.65 ms   Oldest first 0.64 ms   A to Z 0.92 ms   Z to A 0.92 ms
search with two filters 0.49 ms   tag counts 0.06 ms
A first draft that folded each word inside the comparison took 13.0 ms for A to Z. The contract folds each word once.

$ python3 -I scripts/vocabulary.py export --config <scratch fixture with added_at and tags> --output <scratch file>
wrote 2 entries to <scratch file>
$ grep -c 'added_at\|tags\|api_key' <scratch file>
0

Upstream, read with gh on 2026-12-05
compare v0.8.6...main   ahead_by=207
modified 364  native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift
modified 130  native/TranscriberNative/Sources/TranscriberCore/CustomWordDictionary.swift
modified 521  native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift
latest release          v0.8.6
```

The final review built the whole Design Contract on 2026-12-05 in a scratch copy of the tree with patches 0001 to 0006, outside the repository and outside the shared cache, with Swift 6.3.3:

```text
baseline, before any change
  CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests   41 tests in 4 suites passed
  CustomWordDictionaryTests 11 in 1   CustomWordMatcherTests 26 in 2   DictionaryFileOperationsTests 4 in 1
each test file before its sources
  CustomWordMetadataTests.swift   error: value of type 'CustomWord' has no member 'tags'   gate exit=1
  DictionaryBrowserTests.swift    error: cannot find 'DictionaryQuery' in scope           gate exit=1
whole contract applied
  CustomWordMetadataTests   12 tests in 1 suite passed
  DictionaryBrowserTests    12 tests in 1 suite passed
  phase filter              65 tests in 6 suites passed
  with ten tests of a MeetingVocabulary prototype of phase 011   75 tests in 7 suites passed
  warnings   TranscriberController.swift 9, every other changed or new file 0
  numstat    CustomWordMatcher.swift 19 1   CustomWordDictionary.swift 16 4   DictionaryView.swift 95 9   TranscriberController.swift 1 1
  new files  CustomWordMetadata.swift 33 lines   DictionaryBrowser.swift 220   DictionaryBrowserViews.swift 322
  tests      CustomWordMetadataTests.swift 162 lines   DictionaryBrowserTests.swift 191
controller line taken out again
  "an accepted suggestion gets an added date" failed, the 11 other tests of the suite passed
a whole config with a wrong type in a new field of three entries   all three words kept, the fields read as absent
config store, save and load of a dated and tagged word          equal
the app's own export imported into the same dictionary          added 0, updated 0, skipped 2
date strings that are read       2027-01-15T08:00:00Z, the same with .500 and the same hour written with +01:00
date strings that read as absent 2027-01-15, a space in place of the T, lowercase t and z
sort and filter of 500 words in the debug build   1.8 ms and 1.0 ms
patch 0004 reversed cleanly from the scratch tree with this phase applied
the controller hunk applied with and without simulated hunks at lines 4876, 4897, 7149, 7193, 9001 and 9073
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Two optional fields on a dictionary entry: `added_at`, the time the word was added, and `tags`, a list of labels
- An added date on every word that enters the dictionary from this patch on: the add row, an accepted suggestion and an import
- A sort menu with Recently added, Oldest first, A to Z and Z to A
- A search box that filters by word and replacement as the operator types
- Three filter menus: replacement, threshold and tag
- Tags per word: add, remove and pick from the tags in use, shown as chips in the row
- A count of shown and total words, a selection of shown words, a bulk delete with a confirmation and a bulk add of one tag
- An empty state for a filter with no result, with a button that clears the filters
- The two fields in the app's export file and through its import

### Out of Scope
- Any change to matching - tags and dates are for viewing. The matcher never reads them
- A stored sort or filter preference - the choices live in memory for the app session, so no setting is added. See `decision-record.md` ADR-003
- Dates for the words that exist today - the operator chose to store a date from now on. An undated word sorts by its place in the list
- Renaming a tag in every word at once, tag colors and a tag filter with several tags - none was asked for
- Tags in the add row - a word is tagged after it is added, in its row
- Upstream's `kind` and `aliases` - they arrive with a repin, not with this patch
- A lazy list for very long dictionaries - the list renders every row today and nothing was measured as slow
- `scripts/vocabulary.py`, `assets/config-snapshot/` and the CLI - the script and the CLI ignore the new fields, and the snapshot is a session's own copy

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`. Line ranges are those of the tree on 2026-12-05, which held patches 0001 to 0005. The final review confirmed every anchor with patch 0006 in the tree. Patches 0006 to 0013 change none of the four source files below except `TranscriberController.swift`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `$S/TranscriberCore/CustomWordMatcher.swift` | Modify | Lines 5-31, two stored fields, two coding keys, two initializer parameters, two decode lines and an `encode(to:)`. The matcher below line 52 gets no hunk |
| `$S/TranscriberCore/CustomWordMetadata.swift` | Create | Tag normalization, the date format and the stamp, as a public extension of `CustomWord` |
| `$S/TranscriberCore/CustomWordDictionary.swift` | Modify | Line 121 a `now` parameter, lines 142-175 the merge carries date and tags, lines 196-212 the export shape carries them |
| `$S/TranscriberApp/DictionaryBrowser.swift` | Create | Sort, search, filters, tag counts, labels, selection and the tag and delete edits, as pure functions |
| `$S/TranscriberApp/DictionaryBrowserViews.swift` | Create | The session state object, three controller functions and the five new views |
| `$S/TranscriberApp/DictionaryView.swift` | Modify | Lines 18-23 state, 53-63 confirmation, 274-299 list, 317-335 header, 336-384 add row, 440-510 word row |
| `$S/TranscriberApp/TranscriberController.swift` | Modify | Line 5289, an accepted suggestion gets its added date. One changed line |
| `$T/CustomWordMetadataTests.swift` | Create | Twelve tests for decode, encode, export, import, the matcher guard and the stamp |
| `$T/DictionaryBrowserTests.swift` | Create | Twelve tests for sort, search, filters, labels, selection, tag edits and the controller functions |
| `scripts/fork.sh` | Modify | Two suites added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | Patch row and patch count |
| `references/cli-capabilities.md` | Modify | Section 4, one sentence on the two optional fields in a dictionary file |
| `references/templates-and-vocabulary.md` | Modify | Section 4, one sentence that an entry written by hand may carry `added_at` and `tags` |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | A dictionary entry can carry `added_at`, an ISO 8601 UTC string with whole seconds, and `tags`, a list of strings. Both are optional on decode. An entry without them decodes as before and encodes to the same bytes as before the patch. |
| REQ-002 | A missing, null, wrongly typed or unreadable `added_at` or `tags` never fails the decoding of an entry, of the list or of the config. The field reads as absent. |
| REQ-003 | A word added in the add row, accepted from a suggestion or added by an import gets the current time as its added date. A word that has a date keeps it through an edit, a tag change and an import. |
| REQ-004 | Matching is unchanged. The matcher returns the same text for a dictionary with and without dates and tags, the patch has no hunk in the matching code and the suites of `CustomWordMatcherTests.swift` pass with no test changed. |
| REQ-005 | The list sorts by Recently added, Oldest first, A to Z and Z to A. An undated word counts as older than every dated word, and undated words keep their list order among themselves. Letters sort without regard to case and diacritics, and two words with the same letters keep their list order. |
| REQ-006 | The search box narrows the list to words whose word or replacement holds the typed text, without regard to case and diacritics. The replacement filter, the threshold filter and the tag filter combine with the search and with each other. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-007 | A word carries any number of tags. The row shows them as chips and offers add, remove and a pick from the tags in use. Two tags that differ in case alone are one tag, and the first spelling in the dictionary is kept. |
| REQ-008 | The screen shows `N words`, or `N of M words` while a filter is active. Shown words can be selected one by one or all at once. A bulk delete asks for confirmation and names the count. A bulk action never touches a word the current filter hides. |
| REQ-009 | A filter that matches no word shows an empty state with a button that clears the filters. Adding a word clears the filters, so the new word is in view. |
| REQ-010 | The app's export file carries both fields when an entry has them and the same three keys as before when it has none. An import keeps the date of a word that exists, joins its tags with the imported ones and changes nothing when a file without the fields holds a word that exists. |
| REQ-011 | Sort and filter choices last for the app session and are written nowhere. The patch adds no config key, no `UserDefaults` key and no file. |
| REQ-012 | The patch names nine files: four changed source files, three new source files and two new test files. `Models.swift`, `AppState.swift`, `DictionaryFileOperations.swift`, `TranscribeCommand.swift` and the three existing dictionary test files have no hunk. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `gate 'CustomWordMetadataTests|DictionaryBrowserTests|CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests'` exits 0 and ends with a `passed` line that names 65 tests in 6 suites.
- **SC-002**: After install point D the operator sorts, searches, filters, tags and bulk deletes in the Dictionary screen, and an export of the dictionary shows `added_at` and `tags` on a word added that day.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Patch 0004 of phase 002 in three shared files | A hunk of this phase lands on other lines than planned | Setup confirms each anchor by its text. `CustomWord.thresholdRange` and the 0004 import messages are checked by the suites of phase 002, which run in every gate of this phase |
| Dependency | Patch 0013 of phase 011 reads `CustomWord` | A changed initializer would break it | Both new initializer parameters have defaults. `MeetingVocabularyTests` runs in the baseline and in the clone gate |
| Risk | The upstream project drops `added_at` and `tags`. Its coding keys are fixed at `v0.8.6` and on `main`, so the signed upstream app writes each entry back without them | Med. Dates and tags are lost when the operator returns to the upstream app or when a build without patch 0014 saves the config. No word, replacement or threshold is lost | The install writes a dated config backup. An export made before the switch keeps both fields, and an import brings them back. The fork README row says it |
| Risk | The undo line of install point D restores a build without patch 0014 | Low. The restored build ignores both fields and drops them at its next save | The same undo restores the dated config backup of that install, which is the state from before the patch |
| Risk | A hand-edited entry holds a wrong type in a new field | High if it threw: the whole dictionary would fall back to the default list at `Models.swift:2866` | Both fields decode with `try?` and never throw. Test `badMetadataNeverFailsDecoding` |
| Risk | A bulk delete removes many words at once | Med. There is no undo in the app | A confirmation names the count and says to export first. Only shown words can be selected. The install's config backup holds the list of that day |
| Risk | The row gets too tight in a narrow window | Low to Med. At the smallest content width of 520 points the fixed cells leave about 21 points for each text field, where the tree leaves about 119 today | The two text fields stay flexible, the selection box takes 22 points and the tag cell 150. The operator's check after install covers a narrow window, and `DictionaryBrowserMetrics.tagsWidth` is the one value to lower |
| Risk | The next repin conflicts in the three dictionary files | High, and already true for patch 0004 | New fork files hold the logic and the views. The fields follow the shape of upstream's `aliases`. `decision-record.md` ADR-005 lists what a resolver re-applies |
| Risk | The new views were built and never seen on a screen | Low to Med. A layout may look off, and typing in the search box may lag with a few hundred rows, because each keystroke renders a list that is not lazy | The final review built the view file and the six hunks with no warning, and the contract holds that code. The operator's check after install covers the looks and the typing. A lazy list stays out of scope until that check asks for it |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: Sorting and filtering 500 words takes under 2 milliseconds in an optimized build. The scratch run of 2026-12-05 took at most 0.92 milliseconds. The sort folds each word once, not once per comparison, and `wordList` computes the shown words once per render. The time to render the rows was not measured.

### Security
- **NFR-S01**: No dictionary word, replacement or tag reaches a log. The patch adds no `fputs`, `print` or logger call.
- **NFR-S02**: No test reads the Skilled Transcriber support folder. The controller tests build their config store in a temp folder, as `DictionaryFileOperationsTests` does.

### Reliability
- **NFR-R01**: A new field can never cost the operator the dictionary: decoding throws on nothing the patch adds, and an entry without the fields is written exactly as before.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: An empty dictionary shows the existing empty state and no browser bar. A blank search matches every word. A blank tag is ignored.
- Maximum input: Two words with the same added second keep their list order. A word with many tags shows two chips and a `+N` count. A tag longer than the cell is cut with an ellipsis.
- Failure path: A tag filter whose tag no word carries any more falls back to All tags. A selected word that a filter hides is not deleted and not tagged. A draft typed into a row is lost when a filter hides the row, as it is today when the operator leaves the screen.
- Compatibility: An entry with `"added_at": 12` or `"tags": "x"` loads with no date and no tags. A `tags` list that holds one item that is not a string reads as no tags. A date with a fraction of a second or a time zone offset is read and written back as a whole UTC second. A file exported by this build imports into a build without the patch, which reads the three fields it knows.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 17/25 | 4 changed source files, 3 new source files and 2 new test files, about 700 source lines and 350 test lines |
| Risk | 12/25 | Adds two fields to stored settings by the operator's decision and edits three files that upstream `main` has reworked |
| Research | 8/20 | Anchors read, the codec and the logic compiled and run in a scratch build, upstream read with `gh`. The final review built the whole contract and ran its 24 tests |
| **Total** | **37/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

None blocks the build. Each line holds the planned answer, the recommendation and the answer of the final review of 2026-12-05.

- Which sort should the screen open with? Planned: Recently added, so a new word appears at the top. With no dated word yet that shows today's list in reverse. Recommended: keep Recently added. A to Z is one click away and holds for the app session. Final review: agreed. The stored list grows at its end, so the reversed list of undated words is close to newest first.
- Should the sort choice survive a restart of the app? Planned: no, because that needs a stored preference and the parent allows no new setting. Recommended: decide after a week of use. It would be one `UserDefaults` key and an amendment of parent decision D2. Final review: agreed.
- Should a tag filter take several tags at once? Planned: one tag or Untagged. Recommended: keep one until the tag list grows past what one menu shows well. Final review: agreed.
- Should an import with a wrong type in `tags` or `added_at` report it, as patch 0004 does for a threshold? Planned: no, the field reads as absent. Recommended: keep it silent, because a strict check on an optional field could reject a file that a hand edit damaged slightly. Final review: agreed. One thing to know: a `tags` list with one wrong item reads as no tags, and the next save writes the entry without them.
- Is the one changed line in `TranscriberController.swift` wanted, in a file four other patches share? Planned: yes, because it is the only line both ways of accepting a suggestion pass. Final review: agreed. The test for it fails without the line, and the hunk applied with and without simulated hunks of patches 0007 and 0013.
- Does the session's own snapshot in `assets/config-snapshot/custom-words.json` keep its four keys? Planned: yes, this phase does not touch it. The session that next refreshes the snapshot decides. Final review: agreed.
- Three lines of phase 011 said it was the last phase. The final review corrected them: `spec.md` lines 27 and 29 and `plan.md` line 266 of that folder.
<!-- /ANCHOR:questions -->

---
