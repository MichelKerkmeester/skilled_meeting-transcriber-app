---
title: "Decision Record: Phase 12: dictionary-ui-sort-filter-tags"
description: "The five design decisions of the dictionary screen phase and the operator decisions of 2026-12-05 that opened it and amended parent decision D2."
trigger_phrases:
  - "dictionary ui sort filter tags decision record"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags"
    last_updated_at: "2026-12-05T16:30:00Z"
    last_updated_by: "plan-author"
    recent_action: "Recorded the design decisions of the phase"
    next_safe_action: "Implement the phase against the plan"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "plan-012-dictionary-ui-sort-filter-tags"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Decision Record: Phase 12: dictionary-ui-sort-filter-tags

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

Paths are relative to `transcriber-app/native/TranscriberNative/Sources` unless a row says otherwise. Line numbers were read in the tree of 2026-12-05, which holds patches 0001 to 0005.

---

<!-- ANCHOR:adr-001 -->
## ADR-001: Two optional fields on the entry, decoded leniently and left out when empty

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-05 |
| **Deciders** | The operator for the fields, the planning session for their shape |

---

<!-- ANCHOR:adr-001-context -->
### Context

An entry stores `id`, `word`, `replacement` and `matching_threshold` (`TranscriberCore/CustomWordMatcher.swift:5-16`). Sorting by date needs a date and grouping needs a label. The dictionary lives in the operator's `config.json`, which the parent's decision D2 protected until the operator amended it on 2026-12-05. The config decoder reads the word list with `try?` and falls back to the default list when one entry throws (`TranscriberApp/Models.swift:2866`), and the next save writes that default.

### Constraints

- An entry without the fields must be written exactly as before
- A bad value in a new field must never throw
- Older readers must keep working: the upstream project, a build without the patch, `transcriber-cli transcribe --dictionary` and `scripts/vocabulary.py`
- The hunk in the upstream file stays small
<!-- /ANCHOR:adr-001-context -->

---

<!-- ANCHOR:adr-001-decision -->
### Decision

**We chose**: `added_at`, an ISO 8601 UTC string with whole seconds, and `tags`, a list of strings, as optional keys of each entry in `custom_words`.

**How it works**: `CustomWord` gains `addedAt: Date?` and `tags: [String]`. The decoder reads both with `try?`, so a missing, null or wrongly typed value reads as absent. An own `encode(to:)` writes the four old keys as the synthesized encoder did and leaves out a missing date and an empty list. The date is a string, so it does not depend on the encoder's date strategy and a person can read it in the file. A date is cut to the whole second when it is set, so an entry equals itself after a save and a load. The shape follows what upstream `main` did for its new `aliases` field: `(try? c.decode([String].self, forKey: .aliases)) ?? []` on decode and `if !aliases.isEmpty` on encode.
<!-- /ANCHOR:adr-001-decision -->

---

<!-- ANCHOR:adr-001-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Two optional keys on the entry** | One file to back up. Export and import carry them. The operator approved it | Upstream and older builds drop both keys at their next save | 8/10 |
| A side file of the fork, keyed by entry id | Upstream never touches it, so nothing is dropped | A second file to back up and to export. An import gives a new word a new id, so the link breaks. Not what the operator approved | 5/10 |
| A new top-level config key that maps ids to dates and tags | The entry type stays as upstream ships it | Dropped by upstream just the same, and it needs a hunk in `Models.swift`, which upstream's speaker stack rewrites | 3/10 |
| The date as a number of seconds | No formatter | Unreadable in the file and easy to confuse with the reference date of `JSONEncoder` | 4/10 |

**Why this one**: It is what the operator approved, it travels with export and import and a scratch build showed that every older reader ignores it safely.
<!-- /ANCHOR:adr-001-alternatives -->

---

<!-- ANCHOR:adr-001-consequences -->
### Consequences

**What improves**:
- A word can be sorted by the day it was added and grouped by tags
- A dictionary file exported on one Mac brings its dates and tags to another

**What it costs**:
- The upstream project and a build without patch 0014 write an entry back without the two keys. Mitigation: the install's dated config backup and an export made before the switch
- The entry type gets an own encoder that a repin must merge with upstream's own. Mitigation: upstream `main` already has an own `encode(to:)`, and the two new lines follow its `aliases` lines

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A hand edit puts a wrong type into a new key | H if it threw, because the whole list falls back to the default | Both keys decode with `try?`. Test `badMetadataNeverFailsDecoding` covers a number, a string, a null and a list of numbers |
| The own encoder writes an old entry differently | M | Test `legacyEntryEncodesAsBefore` holds the exact string, which a scratch build of the unchanged file also gave |
<!-- /ANCHOR:adr-001-consequences -->

---

<!-- ANCHOR:adr-001-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | No date and no label exist today, and the operator asked for both |
| 2 | **Beyond Local Maxima?** | PASS | Four options compared, a side file among them |
| 3 | **Sufficient?** | PASS | 19 added lines in the upstream file and one new file of 33 lines |
| 4 | **Fits Goal?** | PASS | The parent's amended decision D2 allows exactly these two fields |
| 5 | **Open Horizons?** | PASS | The shape matches upstream's `aliases`, so a repin adds two fields to upstream's type |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-001-five-checks -->

---

<!-- ANCHOR:adr-001-impl -->
### Implementation

**What changes**:
- `TranscriberCore/CustomWordMatcher.swift:5-31`: two fields, two keys, two initializer parameters, two decode lines and the encoder
- `TranscriberCore/CustomWordMetadata.swift`: tag normalization, the date format and the stamp
- `TranscriberCore/CustomWordDictionary.swift:121-212`: the merge and the export shape carry both fields

**How to roll back**: Reverse patch 0014. The build without it reads every entry and drops the two keys at its next save.
<!-- /ANCHOR:adr-001-impl -->
<!-- /ANCHOR:adr-001 -->

---

<!-- ANCHOR:adr-002 -->
## ADR-002: An undated word is older than every dated word and keeps its list order

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-05 |
| **Deciders** | The operator for the rule, the planning session for the default sort |

---

<!-- ANCHOR:adr-002-context -->
### Context

The operator answered `Store a date from now on`. The words of today have no date. A new word is appended to the stored list (`TranscriberApp/TranscriberController.swift:5200`), so the list order roughly follows the order of adding.

### Constraints

- No date may be invented for an existing word
- The two date sorts must be exact mirrors, so the operator can predict one from the other
- A sort must give the same order on every run
<!-- /ANCHOR:adr-002-context -->

---

<!-- ANCHOR:adr-002-decision -->
### Decision

**We chose**: Oldest first puts the undated words first in their list order, then the dated words by date, with the list order as the tie-break. Recently added is that order reversed. The screen opens with Recently added.

**How it works**: `DictionaryBrowser.sorted` sorts a list of index and word. It never changes the stored list. The two letter sorts fold case and diacritics once per word and break a tie by the list order in both directions. Words are stamped where they enter: the add row, the accepted suggestion and the import merge, which keeps a date the file brings and stamps the rest.
<!-- /ANCHOR:adr-002-decision -->

---

<!-- ANCHOR:adr-002-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Undated words are the oldest, in list order** | True to what is known. No invented value | With no dated word yet, Recently added shows today's list in reverse | 8/10 |
| Stamp every existing word with the install time | Every word has a date | An invented date, against the operator's answer, and all words tie | 2/10 |
| Undated words at the end of both date sorts | Dated words always lead | The two sorts are no longer mirrors, and old words would look newest in Oldest first | 4/10 |
| Open with A to Z | The familiar order of a word list | A new word lands somewhere in the middle, so the operator does not see it arrive | 6/10 |

**Why this one**: It needs no invented data and a new word shows at the top the moment it is added.
<!-- /ANCHOR:adr-002-alternatives -->

---

<!-- ANCHOR:adr-002-consequences -->
### Consequences

**What improves**:
- A word added today leads the list
- The order of old words stays the order the operator knows, read from the bottom up

**What it costs**:
- The first open after install shows the old list reversed. Mitigation: the sort menu, whose choice holds for the app session. The open question in `spec.md` lets the operator pick another default

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| An import brings a date older than a word that has none | L | The undated word still sorts as older. The rule is stated in the fork README row |
<!-- /ANCHOR:adr-002-consequences -->

---

<!-- ANCHOR:adr-002-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Without a rule for undated words no date sort is defined today |
| 2 | **Beyond Local Maxima?** | PASS | Four options compared |
| 3 | **Sufficient?** | PASS | One comparison function, tested with ties |
| 4 | **Fits Goal?** | PASS | The operator's own answer, taken literally |
| 5 | **Open Horizons?** | PASS | The default sort is one value in `DictionaryQuery` |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-002-five-checks -->

---

<!-- ANCHOR:adr-002-impl -->
### Implementation

**What changes**:
- `TranscriberApp/DictionaryBrowser.swift`: `DictionarySort` and `DictionaryBrowser.sorted`
- `TranscriberApp/DictionaryView.swift:359-363`, `TranscriberApp/TranscriberController.swift:5289` and `TranscriberCore/CustomWordDictionary.swift:170-174`: the three stamps

**How to roll back**: Reverse patch 0014. The stored list order was never changed.
<!-- /ANCHOR:adr-002-impl -->
<!-- /ANCHOR:adr-002 -->

---

<!-- ANCHOR:adr-003 -->
## ADR-003: Sort and filter choices live in memory for the app session

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-05 |
| **Deciders** | The planning session, for the operator's review |

---

<!-- ANCHOR:adr-003-context -->
### Context

The Dictionary screen is built anew each time the operator opens it (`TranscriberApp/DashboardRootView.swift:292`), so a choice in the view's own state resets on every visit. `AppState` outlives the screen, but `AppState.swift` is in the file list of upstream PR #648. The parent's decision D2, as amended, allows two fields on a dictionary entry and no other change to the operator's settings.

### Constraints

- No new setting, so no config key and no `UserDefaults` key
- No hunk in `AppState.swift` or `Models.swift`
- A filter must not vanish when the operator looks at a meeting and comes back
<!-- /ANCHOR:adr-003-context -->

---

<!-- ANCHOR:adr-003-decision -->
### Decision

**We chose**: One object of the fork, `DictionaryBrowserState.shared`, holds the query for as long as the app runs. Nothing is written. The selection for bulk actions is view state and ends with the visit.

**How it works**: The view observes the object, as `ModelsView.swift:117` observes `CotypistSetup.shared`. A restart of the app returns to Recently added with no filter. The selection is cut to the shown words before every bulk action, so a filter change can never widen a delete.
<!-- /ANCHOR:adr-003-decision -->

---

<!-- ANCHOR:adr-003-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **A session object of the fork** | Survives a visit to another screen. No setting, no contested file | Resets at a restart | 8/10 |
| View state only | Least code | Resets on every visit to the screen | 5/10 |
| A stored preference | Survives a restart | A new setting, which the parent rules out without another amendment | 4/10 |
| A property on `AppState` | The app's usual place | A hunk in a file that upstream PR #648 changes | 3/10 |

**Why this one**: It keeps the choice where the operator expects it during a working session and adds nothing to the settings.
<!-- /ANCHOR:adr-003-alternatives -->

---

<!-- ANCHOR:adr-003-consequences -->
### Consequences

**What improves**:
- A filter and a sort hold while the operator moves between screens

**What it costs**:
- The sort returns to Recently added after a restart. Mitigation: an open question in `spec.md` offers a stored preference after a week of use

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A filter from earlier in the session hides a word the operator looks for | L | The count reads `N of M words` and the bar shows `Clear filters` while a filter is active. Adding a word clears the filters |
<!-- /ANCHOR:adr-003-consequences -->

---

<!-- ANCHOR:adr-003-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The screen is rebuilt on every visit |
| 2 | **Beyond Local Maxima?** | PASS | Four options compared |
| 3 | **Sufficient?** | PASS | A class of four lines |
| 4 | **Fits Goal?** | PASS | Parent decision D2 allows no further setting |
| 5 | **Open Horizons?** | PASS | A stored preference can replace the object's start value later |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-003-five-checks -->

---

<!-- ANCHOR:adr-003-impl -->
### Implementation

**What changes**:
- `TranscriberApp/DictionaryBrowserViews.swift`: `DictionaryBrowserState`
- `TranscriberApp/DictionaryView.swift:23`: the observed object and the selection state

**How to roll back**: Reverse patch 0014. No stored data is involved.
<!-- /ANCHOR:adr-003-impl -->
<!-- /ANCHOR:adr-003 -->

---

<!-- ANCHOR:adr-004 -->
## ADR-004: Tags are flat labels, and bulk actions touch shown words only

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-05 |
| **Deciders** | The operator for tags and the four helpers, the planning session for their rules |

---

<!-- ANCHOR:adr-004-context -->
### Context

The operator answered `Tags, several per word` for categories and asked for a search box, a replacement filter, a threshold filter and a word count with a bulk delete. The dictionary is expected to hold a few hundred words. The threshold runs from 0.70 to 0.95 with a default of 0.85 (`TranscriberCore/CustomWordMatcher.swift:9,45`).

### Constraints

- The operator must not end up with `Client` and `client` as two tags
- A bulk delete has no undo in the app
- Every rule must be testable without a view
<!-- /ANCHOR:adr-004-context -->

---

<!-- ANCHOR:adr-004-decision -->
### Decision

**We chose**: A tag is a plain label. Two labels that differ in case alone are one tag and the first spelling in the dictionary is kept. The tag filter takes one tag, or Untagged. The threshold filter compares with the default: Strict is above 85 percent, Default is 85 and Loose is below. A bulk delete and a bulk tag act on the selected words that are shown.

**How it works**: `CustomWord.normalizedTags` trims a tag, joins inner spaces and drops doubles. `DictionaryBrowser.canonicalTag` gives a typed tag the spelling the dictionary already has. An import joins the tags of the file with the tags of the word. A tag filter whose tag no word carries falls back to All tags. The search reads the word and the replacement, not the tags, because the tag menu is the way to a tag. A bulk delete asks first, names the count and says to export first. A bulk tag closes its popover after one tag, so the rows behind it show the result. The single delete button of a row stays as it is.
<!-- /ANCHOR:adr-004-decision -->

---

<!-- ANCHOR:adr-004-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Flat labels with one tag filter** | Small. One menu. Covers grouping words by client, product or topic | Two tags at once cannot be asked for | 8/10 |
| One category per word | Simplest to show | The operator asked for several per word | 2/10 |
| A tag filter with several tags | Narrower slices | Needs an all-or-any rule and a wider control. Not asked for | 5/10 |
| Fixed threshold bands, such as 90 percent and up | Named bands | An arbitrary line. The default is the line the operator already knows | 5/10 |
| A bulk delete of the whole selection, hidden words too | Fewer rules | Deletes a word the operator cannot see | 1/10 |

**Why this one**: Each rule answers a question the operator would ask of a few hundred words and each fits in one pure function.
<!-- /ANCHOR:adr-004-alternatives -->

---

<!-- ANCHOR:adr-004-consequences -->
### Consequences

**What improves**:
- Words can be grouped, found by tag and tagged in bulk, which matters for the words that exist today and have no tag
- The entries the operator tuned show up with one filter

**What it costs**:
- A tag cannot be renamed in every word at once. Mitigation: bulk add of the new tag to the filtered words, then removal of the old one per word. A rename is a candidate for later

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A bulk delete removes words the operator wanted | M | A confirmation with the count. Only shown words count. The install's config backup and any export hold the list |
| The row is too tight in a narrow window | L to M | Fixed widths for the two new cells and flexible text fields. At the smallest content width of 520 points each text field keeps about 21 points. The operator's check covers it, and `DictionaryBrowserMetrics.tagsWidth` is the one value to lower |
<!-- /ANCHOR:adr-004-consequences -->

---

<!-- ANCHOR:adr-004-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Each feature is in the operator's answers of 2026-12-05 |
| 2 | **Beyond Local Maxima?** | PASS | Five options compared |
| 3 | **Sufficient?** | PASS | 13 static functions in one file of 220 lines, compiled and run |
| 4 | **Fits Goal?** | PASS | Viewing and managing only. The matcher reads none of it |
| 5 | **Open Horizons?** | PASS | A tag filter with several tags or a rename can be added to the same types |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-004-five-checks -->

---

<!-- ANCHOR:adr-004-impl -->
### Implementation

**What changes**:
- `TranscriberApp/DictionaryBrowser.swift`: the filters, `tagCounts`, `canonicalTag`, `effectiveSelection` and `DictionaryEdits`
- `TranscriberApp/DictionaryBrowserViews.swift`: the bar, the tag cell, the tag editor and the three controller functions

**How to roll back**: Reverse patch 0014. Deleted words do not come back with it. They come back from the config backup of the install or from an export.
<!-- /ANCHOR:adr-004-impl -->
<!-- /ANCHOR:adr-004 -->

---

<!-- ANCHOR:adr-005 -->
## ADR-005: New fork files hold the logic and the views, and upstream files get small hunks

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-05 |
| **Deciders** | The planning session, for the operator's review |

---

<!-- ANCHOR:adr-005-context -->
### Context

Read with `gh` on 2026-12-05: no open issue or pull request adds sorting, search, tags or dates to the dictionary, and no open pull request touches a dictionary file. Upstream `main` stands 207 commits past `v0.8.6` with no newer release. It gave `CustomWord` the fields `kind` and `aliases` with an own `encode(to:)`, split the list into Words and Shortcuts and moved editing into a sheet, `DictionaryEntryEditor`. The compare view counts 364 changed lines in `CustomWordMatcher.swift`, 130 in `CustomWordDictionary.swift` and 521 in `DictionaryView.swift`. Patch 0004 of phase 002 already changes those three files, so the next repin conflicts there with or without this phase.

### Constraints

- The pin stays at `v0.8.6`, so nothing of upstream `main` can be used as code today
- A SwiftUI view is hard to test
- `TranscriberController.swift` is shared with four patches of the fork
<!-- /ANCHOR:adr-005-context -->

---

<!-- ANCHOR:adr-005-decision -->
### Decision

**We chose**: Three new fork files carry 575 of about 700 source lines. The upstream files get 19 added lines in the entry type, 16 in the codec, six hunks with 95 added lines in the view and one changed line in the controller. Nothing is ported from upstream `main`. Its shape for an optional list field is followed.

**How it works**: The new views are separate structs that the view hunks place, so a resolver at the next repin re-applies four placements in upstream's new list: the bar above it, the shown words in its `ForEach`, the selection box and the tag cell in its row. The stamp of a new word and the kept date and tags of a saved word move into upstream's `DictionaryEntryEditor`. The tests sit in two new files, so no upstream test file is touched. The controller functions for bulk actions are an extension in the fork file, as `DictionaryFileOperations.swift` does for import and export. The one controller line is the only place both ways of accepting a suggestion pass.
<!-- /ANCHOR:adr-005-decision -->

---

<!-- ANCHOR:adr-005-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Fork files plus small hunks** | The logic survives any repin untouched. Tests need no view | The view hunks still conflict at the next repin | 8/10 |
| Write everything into `DictionaryView.swift` | One file | About 500 more lines in a file upstream rewrote, and no test reaches them | 2/10 |
| Wait for a repin onto upstream's new dictionary | Builds on upstream's new screen | No release exists past `v0.8.6`, and the parent keeps the pin | 4/10 |
| Stamp a suggestion from the view only, with no controller line | No fifth patch in the controller | A suggestion accepted from the prompt would get no date | 5/10 |
| A new screen of the fork beside upstream's | No hunk in `DictionaryView.swift` | Two dictionary screens, and hunks in the sidebar and the root view | 3/10 |

**Why this one**: It keeps what is new and testable out of upstream's way and leaves a short list of placements for the repin.
<!-- /ANCHOR:adr-005-alternatives -->

---

<!-- ANCHOR:adr-005-consequences -->
### Consequences

**What improves**:
- Sorting, filtering and the tag rules are unit tested and were run before the build
- The repin work of this patch is a list of placements, not a rewrite

**What it costs**:
- `TranscriberController.swift` is now shared by five patches. Mitigation: one line, more than 390 lines from the nearest hunk of another patch
- The views were built and never seen on a screen. Mitigation: the final review built the view file and the six hunks with no warning, the plan holds that code and the operator's check after install covers the looks, typing in the search box and a narrow window

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| Upstream ships its reworked dictionary in the next release | H at that repin, for patches 0004 and 0014 together | The parent's repin order names both. This record lists what to re-apply |
| Upstream's `kind` splits the list in two and the bar then filters within one kind | L | The bar takes the shown words as input, so it works on either list |
<!-- /ANCHOR:adr-005-consequences -->

---

<!-- ANCHOR:adr-005-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Upstream `main` changed 521 lines of the view since the pin |
| 2 | **Beyond Local Maxima?** | PASS | Five options compared, waiting for a repin among them |
| 3 | **Sufficient?** | PASS | The logic file compiled and ran as planned |
| 4 | **Fits Goal?** | PASS | Parent decision D1 asks for one patch per phase on the pinned tree |
| 5 | **Open Horizons?** | PASS | The fork files do not depend on the layout of upstream's list |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-005-five-checks -->

---

<!-- ANCHOR:adr-005-impl -->
### Implementation

**What changes**:
- New: `TranscriberCore/CustomWordMetadata.swift`, `TranscriberApp/DictionaryBrowser.swift` and `TranscriberApp/DictionaryBrowserViews.swift`
- Hunks: `TranscriberCore/CustomWordMatcher.swift:5-31`, `TranscriberCore/CustomWordDictionary.swift:121-212`, `TranscriberApp/DictionaryView.swift` at six places and `TranscriberApp/TranscriberController.swift:5289`

**How to roll back**: Reverse patch 0014 and delete the three fork files with it. No other patch depends on them.
<!-- /ANCHOR:adr-005-impl -->
<!-- /ANCHOR:adr-005 -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Add phase 012 to packet 010: an upgrade of the Dictionary screen with sorting, search, filters, tags, a word count and a bulk delete, as patch 0014. Built after phase 011 and installed at install point D | The operator asked on 2026-12-05 for a Dictionary screen that is easier to view and manage by hand | None | REQ-005 to REQ-009 and ADR-002 to ADR-005 |
| Q002 | Store an added date from now on. Existing words get none and sort by their list order | The operator's answer of 2026-12-05 to the question how Recently added and Oldest first should work | None | REQ-003, REQ-005 and ADR-002 |
| Q003 | Dictionary entries may gain optional fields for the added date and the tags. Nothing else in the operator's settings changes | The operator approved it on 2026-12-05, because a date and tags need a place in the stored entry | Parent goal decision D2 in its wording of before 2026-12-05, which ruled out any change to operator settings | REQ-001, REQ-002, REQ-011, ADR-001 and the amended parent decision D2 |
| Q004 | Categories are tags, several per word | The operator's answer of 2026-12-05 | None | REQ-007 and ADR-004 |
| Q005 | All four helpers are built: a search box, a replacement filter, a threshold filter and a word count with a multi-select bulk delete | The operator's answer of 2026-12-05 | None | REQ-006, REQ-008 and ADR-004 |
<!-- /ANCHOR:operator-decisions -->
