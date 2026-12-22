---
title: "Implementation Plan: Phase 12: dictionary-ui-sort-filter-tags"
description: "Give a dictionary entry an optional added date and tags, and give the Dictionary screen a sort menu, a search box, three filters, tag editing, a word count and a bulk delete, with all logic in testable fork files."
trigger_phrases:
  - "dictionary ui sort filter tags plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 12: dictionary-ui-sort-filter-tags

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 toolchain on macOS, SwiftPM package `transcriber-app/native/TranscriberNative`, bash for `scripts/fork.sh` |
| **Framework** | `Codable` in `TranscriberCore`, SwiftUI in `TranscriberApp`, `Date.ISO8601FormatStyle` for the date string |
| **Storage** | `custom_words` in the Skilled Transcriber `config.json`. Each entry may gain `added_at` and `tags`. No new key at the top of the config, no `UserDefaults` key and no new file |
| **Testing** | Swift Testing suites in `TranscriberTests`, run with `swift test --filter 'CustomWordMetadataTests\|DictionaryBrowserTests\|CustomWordDictionaryTests\|CustomWordMatcherTests\|DictionaryFileOperationsTests'` |

### Overview
The entry type gains two optional fields that decode leniently and are left out of the encoding when empty, so an entry without them is written exactly as before. One new file in `TranscriberCore` holds tag normalization, the date format and the stamp. One new file in the app holds sorting, search, filters, labels, selection and the tag and delete edits as pure functions, and a second one holds the session state object, three controller functions and five views. `DictionaryView.swift` places those views and keeps a word's date and tags when a row is saved. The codec carries both fields through export and import. One line in `TranscriberController.swift` stamps an accepted suggestion.

### Patch
- **File**: `transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch`
- **Size estimate**: L by the parent's scale, about 700 source lines and 350 test lines in 4 changed source files, 3 new source files and 2 new test files. The final review's scratch build counted 706 added source lines and 353 test lines. 575 of the source lines are in the three new files
- **Applies after**: every patch with a lower number. It is saved in the authoring clone on top of them.
- **Earlier patches**: `CustomWordMatcher.swift`, `CustomWordDictionary.swift` and `DictionaryView.swift` are shared with patch 0004. `TranscriberController.swift` is shared with patches 0001, 0003, 0007 and 0013, and this phase changes one line there, more than 390 lines from the nearest hunk of any of them. No file is shared with patch 0013 besides the controller.

### Unknowns
- Resolved by the final review of 2026-12-05: the view file, the six hunks in `DictionaryView.swift`, the controller line and both test files compile. A scratch copy of the tree with this contract applied built with no warning in a changed or new file, and all 24 new tests passed. The contract below holds the code that was built.
- Resolved by the final review: `updateConfig` writes the config file before it returns. Test `bulkEditsPersistThroughTheConfigStore` reads the file right after its edits and passed in the scratch build.
- The test counts of the suites outside this phase. The baseline task measures them. The 41 tests of the three dictionary filters are the count phase 002 recorded from the tree, and the final review measured them again: 41 tests in 4 suites. The 11 of `MeetingVocabularyTests` are the count phase 011 plans.
- How the row looks in a narrow window. At the smallest content width of 520 points (`DashboardRootView.swift:7`) the fixed cells leave about 21 points for each of the two text fields, where the tree leaves about 119 today. The operator's check after install covers it, and `DictionaryBrowserMetrics.tagsWidth` is the one value to lower.
- How fluid typing in the search box is with a few hundred words. Each keystroke renders the list again and the list is not lazy. Sorting and filtering take under 2 milliseconds, and the render time was not measured. The operator's check after install covers it.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `ls transcriber-app/fork/patches | wc -l` prints 13, so every earlier patch is saved
- [ ] `grep -c 'thresholdRange' transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift` prints 1 or more, so patch 0004 of phase 002 is in the tree
- [ ] `ls transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingVocabulary.swift` prints the path, so patch 0013 of phase 011 is in the tree
- [ ] The anchor checks in `tasks.md` Phase 1 print the lines this plan quotes
- [ ] `git status --short -- transcriber-app scripts/fork.sh` prints nothing, because every earlier phase is committed

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `gate 'CustomWordMetadataTests|DictionaryBrowserTests|CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests'` exits 0 and its result line names 65 tests and says `passed`
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Optional fields on the stored entry, pure functions for every decision and thin views that call them

### Key Components
- **`CustomWord.addedAt` and `CustomWord.tags`**: Without them there is no date to sort by and no way to group words.
- **`CustomWordMetadata.swift`**: Without it the tag rules and the date format would sit inside the upstream file and grow its hunk.
- **`DictionaryBrowser`**: Without it sorting and filtering would live in view code, where no test reaches them.
- **`DictionaryEdits`**: Without it a bulk delete and a tag change would be written twice, once for one word and once for many.
- **`DictionaryBrowserState`**: Without it the sort and the filters reset each time the operator leaves the screen.
- **The five views in `DictionaryBrowserViews.swift`**: Without a file of their own they would be new code inside `DictionaryView.swift`, which upstream `main` has rewritten.

### Data Flow
The config holds the word list. The screen reads it, asks `DictionaryBrowser.visible` for the shown words under the session's query and renders one row per shown word. A change goes the other way through the controller: a row save, a tag change or a bulk delete calls a controller function, which rewrites the list with a `DictionaryEdits` function inside `updateConfig`. A new word is stamped where it enters: in the add row, at the accepted suggestion and in the merge of an import. The matcher reads `word`, `replacement` and `matchingThreshold` and nothing else, as before.

### Design Contract

Written with the plan on 2026-12-05 by the rules of `review/final-review.md`, so the implementation needs no guesswork. The names, the wording and the code blocks below are binding.

**What was run.** A scratch folder outside the repository held the tree's `CustomWordMatcher.swift` and `CustomWordDictionary.swift` with the changes below, the new `CustomWordMetadata.swift` and the new `DictionaryBrowser.swift`, each as the code blocks below give them. `swiftc` 6.3.3 compiled them and a scratch program checked 70 values, which are the values of tests 1 to 12 of the first suite and tests 1 to 10 of the second. All 70 held. A second scratch build of the two unchanged tree files gave the before values for the byte comparison. `scripts/vocabulary.py export` ran on a fixture config in the scratch folder. Nothing here read the Skilled Transcriber support folder, `meeting-notes/` or `local-settings.json`, and `transcriber-cli` was not run.

**What the final review ran.** On 2026-12-05 the review applied this whole contract to a scratch copy of the tree with patches 0001 to 0006, outside the repository and outside the shared cache, and built the test bundle with `swift build --build-tests` on Swift 6.3.3. Each test file failed to compile before its sources, as tasks T010 and T016 expect. With the sources in place `CustomWordMetadataTests` and `DictionaryBrowserTests` passed with 12 tests each and the phase filter passed with 65 tests in 6 suites. No changed or new file gave a warning and `TranscriberController.swift` kept its 9. With the controller line taken out again, `acceptedSuggestionGetsAnAddedDate` failed and the 11 other tests of its suite passed. Every `grep` and `numstat` value in `tasks.md` and `acceptance-criteria.md` was read from that scratch tree. The views were compiled and not looked at, because no screen was opened.

- **Comments.** The patch adds no code comment. Several checks count words in the patch, and a comment would move those counts.
- **Entry type.** In `$S/TranscriberCore/CustomWordMatcher.swift` the struct `CustomWord` changes at five places and nowhere else. The lines of patch 0004, `thresholdRange` and `clampedThreshold`, stay as they are.
  1. After `public var matchingThreshold: Double = 0.85` at line 9, two stored properties: `public var addedAt: Date?` and `public var tags: [String] = []`.
  2. In `CodingKeys`, after the `matchingThreshold` case at line 15: `case addedAt = "added_at"` and `case tags`.
  3. The initializer at line 18 gains two parameters with defaults at the end: `addedAt: Date? = nil, tags: [String] = []`. Its body gains two lines after the threshold line: `self.addedAt = addedAt.map(Self.wholeSecond)` and `self.tags = Self.normalizedTags(tags)`.
  4. The decoder at line 25 gains two lines after the threshold line. Both use `try?`, so neither can throw:

  ```swift
          addedAt = (try? c.decode(String.self, forKey: .addedAt)).flatMap(Self.date(fromAddedAt:))
          tags = Self.normalizedTags((try? c.decode([String].self, forKey: .tags)) ?? [])
  ```
  5. Directly below the decoder, a new `encode(to:)`. It writes the four old keys the way the synthesized encoder did and leaves out a missing date and an empty tag list:

  ```swift
      public func encode(to encoder: Encoder) throws {
          var c = encoder.container(keyedBy: CodingKeys.self)
          try c.encode(id, forKey: .id)
          try c.encode(word, forKey: .word)
          try c.encodeIfPresent(replacement, forKey: .replacement)
          try c.encode(matchingThreshold, forKey: .matchingThreshold)
          try c.encodeIfPresent(addedAt.map(Self.addedAtString(from:)), forKey: .addedAt)
          if !tags.isEmpty { try c.encode(tags, forKey: .tags) }
      }
  ```
- **New core file.** `$S/TranscriberCore/CustomWordMetadata.swift` holds exactly this:

  ```swift
  import Foundation

  public extension CustomWord {
      static func normalizedTags(_ tags: [String]) -> [String] {
          var seen = Set<String>()
          var result: [String] = []
          for tag in tags {
              let cleaned = tag.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
              guard !cleaned.isEmpty, seen.insert(cleaned.lowercased()).inserted else { continue }
              result.append(cleaned)
          }
          return result
      }

      static func wholeSecond(_ date: Date) -> Date {
          Date(timeIntervalSince1970: date.timeIntervalSince1970.rounded(.down))
      }

      static func addedAtString(from date: Date) -> String {
          wholeSecond(date).formatted(.iso8601)
      }

      static func date(fromAddedAt string: String) -> Date? {
          try? Date(string, strategy: .iso8601)
      }

      func stamped(at now: Date) -> CustomWord {
          guard addedAt == nil else { return self }
          var copy = self
          copy.addedAt = Self.wholeSecond(now)
          return copy
      }
  }
  ```
  A date is always a whole second, so an entry is equal to itself after a save and a load. Tag identity ignores case and keeps the first spelling. `formatted(.iso8601)` gives `2027-01-15T08:00:00Z` for 1,800,000,000 seconds since 1970.
- **Codec.** In `$S/TranscriberCore/CustomWordDictionary.swift`:
  1. Line 121 becomes `public static func merge(_ imported: [CustomWord], into existing: [CustomWord], now: Date = Date()) -> MergeResult {`. Every call site keeps compiling, because the parameter has a default.
  2. The `normalizedWord` at lines 142-147 gains `addedAt: importedWord.addedAt` and `tags: importedWord.tags` after its `matchingThreshold` argument.
  3. The `updated` word at lines 152-157 gains `addedAt: existingWord.addedAt ?? normalizedWord.addedAt` and `tags: existingWord.tags + normalizedWord.tags`. The initializer removes the doubles, so the existing tags come first.
  4. The new word at lines 170-174 gains `addedAt: normalizedWord.addedAt ?? now` and `tags: normalizedWord.tags`.
  5. `PortableCustomWord` at lines 196-212 gains `let addedAt: String?` and `let tags: [String]?`, the coding keys `case addedAt = "added_at"` and `case tags`, and in its initializer `self.addedAt = word.addedAt.map(CustomWord.addedAtString(from:))` and `self.tags = word.tags.isEmpty ? nil : word.tags`. Its synthesized encoder leaves out a `nil`, so an entry without date and tags exports the same three keys as before.
  6. `decodeReportingAdjustments`, the error cases and the doc comments get no change. A wrong type in a new field is not an import error: the field reads as absent.
- **New logic file.** `$S/TranscriberApp/DictionaryBrowser.swift` holds exactly this. The planner's scratch build compiled it in one module with the core files, so it ran without the `import TranscriberCore` line. The final review built it with that line, inside the app module:

  ```swift
  import Foundation
  import TranscriberCore

  enum DictionarySort: String, CaseIterable, Identifiable, Sendable {
      case newest, oldest, alphabetical, reverseAlphabetical

      var id: String { rawValue }

      var title: String {
          switch self {
          case .newest: return "Recently added"
          case .oldest: return "Oldest first"
          case .alphabetical: return "A to Z"
          case .reverseAlphabetical: return "Z to A"
          }
      }
  }

  enum DictionaryReplacementFilter: String, CaseIterable, Identifiable, Sendable {
      case all, withReplacement, plain

      var id: String { rawValue }

      var title: String {
          switch self {
          case .all: return "All words"
          case .withReplacement: return "With replacement"
          case .plain: return "Plain words"
          }
      }
  }

  enum DictionaryThresholdFilter: String, CaseIterable, Identifiable, Sendable {
      case all, strict, standard, loose

      var id: String { rawValue }

      var title: String {
          switch self {
          case .all: return "Any threshold"
          case .strict: return "Strict, above 85%"
          case .standard: return "Default, 85%"
          case .loose: return "Loose, below 85%"
          }
      }
  }

  enum DictionaryTagFilter: Hashable, Sendable {
      case all
      case untagged
      case tag(String)
  }

  struct DictionaryTagCount: Equatable, Sendable {
      let tag: String
      let count: Int
  }

  struct DictionaryQuery: Equatable, Sendable {
      var search = ""
      var sort: DictionarySort = .newest
      var replacement: DictionaryReplacementFilter = .all
      var threshold: DictionaryThresholdFilter = .all
      var tag: DictionaryTagFilter = .all

      var isFiltering: Bool {
          !search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
              || replacement != .all || threshold != .all || tag != .all
      }

      mutating func clearFilters() {
          search = ""
          replacement = .all
          threshold = .all
          tag = .all
      }

      func resolved(against words: [CustomWord]) -> DictionaryQuery {
          guard case let .tag(name) = tag else { return self }
          let key = name.lowercased()
          guard !words.contains(where: { $0.tags.contains { $0.lowercased() == key } }) else { return self }
          var copy = self
          copy.tag = .all
          return copy
      }
  }

  enum DictionaryBrowser {
      static let defaultThresholdPercent = 85

      static func foldedKey(_ text: String) -> String {
          text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
      }

      static func matches(_ word: CustomWord, query: DictionaryQuery) -> Bool {
          let needle = foldedKey(query.search.trimmingCharacters(in: .whitespacesAndNewlines))
          if !needle.isEmpty,
             !foldedKey(word.word).contains(needle),
             !foldedKey(word.replacement ?? "").contains(needle) {
              return false
          }
          let hasReplacement = !(word.replacement ?? "").isEmpty
          switch query.replacement {
          case .all: break
          case .withReplacement: if !hasReplacement { return false }
          case .plain: if hasReplacement { return false }
          }
          let percent = Int((word.matchingThreshold * 100).rounded())
          switch query.threshold {
          case .all: break
          case .strict: if percent <= defaultThresholdPercent { return false }
          case .standard: if percent != defaultThresholdPercent { return false }
          case .loose: if percent >= defaultThresholdPercent { return false }
          }
          switch query.tag {
          case .all: break
          case .untagged: if !word.tags.isEmpty { return false }
          case let .tag(name):
              let key = name.lowercased()
              if !word.tags.contains(where: { $0.lowercased() == key }) { return false }
          }
          return true
      }

      static func sorted(_ words: [CustomWord], by sort: DictionarySort) -> [CustomWord] {
          let indexed = Array(words.enumerated())
          switch sort {
          case .oldest, .newest:
              let oldest = indexed.sorted { a, b in
                  switch (a.element.addedAt, b.element.addedAt) {
                  case (nil, nil): return a.offset < b.offset
                  case (nil, _): return true
                  case (_, nil): return false
                  case let (x?, y?): return x == y ? a.offset < b.offset : x < y
                  }
              }.map(\.element)
              return sort == .oldest ? oldest : Array(oldest.reversed())
          case .alphabetical, .reverseAlphabetical:
              let ascending = sort == .alphabetical
              let keyed = indexed.map { (offset: $0.offset, element: $0.element, key: foldedKey($0.element.word)) }
              return keyed.sorted { a, b in
                  if a.key == b.key { return a.offset < b.offset }
                  return ascending ? a.key < b.key : a.key > b.key
              }.map(\.element)
          }
      }

      static func visible(_ words: [CustomWord], query: DictionaryQuery) -> [CustomWord] {
          let resolved = query.resolved(against: words)
          return sorted(words.filter { matches($0, query: resolved) }, by: resolved.sort)
      }

      static func tagCounts(in words: [CustomWord]) -> [DictionaryTagCount] {
          var spelling: [String: String] = [:]
          var counts: [String: Int] = [:]
          for word in words {
              for tag in word.tags {
                  let key = tag.lowercased()
                  if spelling[key] == nil { spelling[key] = tag }
                  counts[key, default: 0] += 1
              }
          }
          return counts.keys
              .sorted { foldedKey($0) < foldedKey($1) }
              .map { DictionaryTagCount(tag: spelling[$0] ?? $0, count: counts[$0] ?? 0) }
      }

      static func displayedTagFilter(_ filter: DictionaryTagFilter, tagCounts: [DictionaryTagCount]) -> DictionaryTagFilter {
          guard case let .tag(name) = filter else { return filter }
          let key = name.lowercased()
          guard let match = tagCounts.first(where: { $0.tag.lowercased() == key }) else { return .all }
          return .tag(match.tag)
      }

      static func canonicalTag(_ raw: String, existing: [String]) -> String? {
          guard let cleaned = CustomWord.normalizedTags([raw]).first else { return nil }
          let key = cleaned.lowercased()
          return existing.first { $0.lowercased() == key } ?? cleaned
      }

      static func countLabel(visible: Int, total: Int) -> String {
          let noun = total == 1 ? "word" : "words"
          return visible == total ? "\(total) \(noun)" : "\(visible) of \(total) \(noun)"
      }

      static func effectiveSelection(_ selection: Set<UUID>, visible: [CustomWord]) -> Set<UUID> {
          selection.intersection(visible.map(\.id))
      }

      static func deleteTitle(count: Int) -> String {
          count == 1 ? "Delete 1 word?" : "Delete \(count) words?"
      }
  }

  enum DictionaryEdits {
      static func adding(tag: String, to ids: Set<UUID>, in words: [CustomWord]) -> [CustomWord] {
          let existing = DictionaryBrowser.tagCounts(in: words).map(\.tag)
          guard let canonical = DictionaryBrowser.canonicalTag(tag, existing: existing) else { return words }
          return words.map { word in
              guard ids.contains(word.id) else { return word }
              var copy = word
              copy.tags = CustomWord.normalizedTags(word.tags + [canonical])
              return copy
          }
      }

      static func removing(tag: String, from ids: Set<UUID>, in words: [CustomWord]) -> [CustomWord] {
          let key = tag.lowercased()
          return words.map { word in
              guard ids.contains(word.id) else { return word }
              var copy = word
              copy.tags = word.tags.filter { $0.lowercased() != key }
              return copy
          }
      }

      static func removing(ids: Set<UUID>, from words: [CustomWord]) -> [CustomWord] {
          words.filter { !ids.contains($0.id) }
      }
  }
  ```
- **New view file.** `$S/TranscriberApp/DictionaryBrowserViews.swift` holds exactly the block below, 322 lines. The final review wrote it from the planned interface and built it, so copy it as it stands. Each view is internal, not private, because `DictionaryView.swift` uses it. The state object follows `CotypistSetup.shared` at `ModelsView.swift:117`. It lives for the app session and writes nothing.

  ```swift
  import SwiftUI
  import TranscriberCore

  enum DictionaryBrowserMetrics {
      static let selectionWidth: CGFloat = 22
      static let tagsWidth: CGFloat = 150
      static let visibleChipLimit = 2
  }

  @MainActor
  final class DictionaryBrowserState: ObservableObject {
      static let shared = DictionaryBrowserState()
      @Published var query = DictionaryQuery()
  }

  @MainActor
  extension TranscriberController {
      func removeCustomWords(ids: Set<UUID>) {
          guard !ids.isEmpty else { return }
          updateConfig { $0.customWords = DictionaryEdits.removing(ids: ids, from: $0.customWords) }
      }

      func addTag(_ tag: String, toCustomWords ids: Set<UUID>) {
          guard !ids.isEmpty else { return }
          updateConfig { $0.customWords = DictionaryEdits.adding(tag: tag, to: ids, in: $0.customWords) }
      }

      func removeTag(_ tag: String, fromCustomWords ids: Set<UUID>) {
          guard !ids.isEmpty else { return }
          updateConfig { $0.customWords = DictionaryEdits.removing(tag: tag, from: ids, in: $0.customWords) }
      }
  }

  struct DictionaryBrowserBar: View {
      @Binding var query: DictionaryQuery
      let tagCounts: [DictionaryTagCount]
      let visibleCount: Int
      let totalCount: Int
      let selectedCount: Int
      let onAddTagToSelection: (String) -> Void
      let onDeleteSelection: () -> Void
      let onClearSelection: () -> Void

      @State private var isAddingTag = false

      private var tagSelection: Binding<DictionaryTagFilter> {
          Binding(
              get: { DictionaryBrowser.displayedTagFilter(query.tag, tagCounts: tagCounts) },
              set: { query.tag = $0 }
          )
      }

      private func barButton(_ title: String, tint: Color = TranscriberTheme.textPrimary, action: @escaping () -> Void) -> some View {
          Button(action: action) {
              Text(title)
                  .font(TranscriberTheme.caption())
                  .foregroundStyle(tint)
                  .padding(.horizontal, TranscriberTheme.spacing8)
                  .padding(.vertical, TranscriberTheme.spacing4)
          }
          .buttonStyle(.Skilled Transcriber(.secondary))
      }

      var body: some View {
          VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
              HStack(spacing: TranscriberTheme.spacing8) {
                  Image(systemName: "magnifyingglass")
                      .font(.system(size: 12, weight: .medium))
                      .foregroundStyle(TranscriberTheme.textTertiary)
                      .accessibilityHidden(true)
                  TextField("Search words and replacements", text: $query.search)
                      .textFieldStyle(.roundedBorder)
                      .frame(maxWidth: .infinity)
                  Picker("Sort", selection: $query.sort) {
                      ForEach(DictionarySort.allCases) { sort in
                          Text(sort.title).tag(sort)
                      }
                  }
                  .fixedSize()
              }
              HStack(spacing: TranscriberTheme.spacing8) {
                  Picker("Replacement", selection: $query.replacement) {
                      ForEach(DictionaryReplacementFilter.allCases) { filter in
                          Text(filter.title).tag(filter)
                      }
                  }
                  .labelsHidden()
                  .fixedSize()
                  Picker("Threshold", selection: $query.threshold) {
                      ForEach(DictionaryThresholdFilter.allCases) { filter in
                          Text(filter.title).tag(filter)
                      }
                  }
                  .labelsHidden()
                  .fixedSize()
                  Picker("Tag", selection: tagSelection) {
                      Text("All tags").tag(DictionaryTagFilter.all)
                      Text("Untagged").tag(DictionaryTagFilter.untagged)
                      ForEach(tagCounts, id: \.tag) { entry in
                          Text("\(entry.tag) (\(entry.count))").tag(DictionaryTagFilter.tag(entry.tag))
                      }
                  }
                  .labelsHidden()
                  .fixedSize()
                  if query.isFiltering {
                      barButton("Clear filters") { query.clearFilters() }
                  }
                  Spacer(minLength: TranscriberTheme.spacing8)
                  Text(DictionaryBrowser.countLabel(visible: visibleCount, total: totalCount))
                      .font(TranscriberTheme.caption())
                      .foregroundStyle(TranscriberTheme.textSecondary)
                      .lineLimit(1)
              }
              if selectedCount > 0 {
                  HStack(spacing: TranscriberTheme.spacing8) {
                      Text("\(selectedCount) selected")
                          .font(TranscriberTheme.captionMedium())
                          .foregroundStyle(TranscriberTheme.textPrimary)
                      barButton("Add tag") { isAddingTag = true }
                          .popover(isPresented: $isAddingTag, arrowEdge: .bottom) {
                              DictionaryTagEditor(
                                  tags: [],
                                  allTags: tagCounts.map(\.tag),
                                  onAdd: { tag in
                                      onAddTagToSelection(tag)
                                      isAddingTag = false
                                  },
                                  onRemove: { _ in }
                              )
                          }
                      barButton("Delete", tint: TranscriberTheme.recording, action: onDeleteSelection)
                      barButton("Clear selection", action: onClearSelection)
                      Spacer(minLength: 0)
                  }
              }
          }
          .padding(.horizontal, TranscriberTheme.spacing16)
          .padding(.vertical, TranscriberTheme.spacing12)
      }
  }

  struct DictionarySelectionToggle: View {
      let isOn: Bool
      let label: String
      let action: () -> Void

      var body: some View {
          Button(action: action) {
              Image(systemName: isOn ? "checkmark.square.fill" : "square")
                  .font(.system(size: 14))
                  .foregroundStyle(isOn ? TranscriberTheme.accent : TranscriberTheme.textTertiary)
                  .frame(width: DictionaryBrowserMetrics.selectionWidth, height: DictionaryBrowserMetrics.selectionWidth)
                  .contentShape(Rectangle())
          }
          .buttonStyle(.plain)
          .help(label)
          .accessibilityLabel(label)
          .accessibilityValue(isOn ? "Selected" : "Not selected")
      }
  }

  struct DictionaryTagsCell: View {
      let tags: [String]
      let allTags: [String]
      let onAdd: (String) -> Void
      let onRemove: (String) -> Void

      @State private var isPresented = false

      var body: some View {
          Button {
              isPresented = true
          } label: {
              HStack(spacing: TranscriberTheme.spacing4) {
                  if tags.isEmpty {
                      Image(systemName: "tag")
                          .font(.system(size: 11))
                          .foregroundStyle(TranscriberTheme.textTertiary)
                  } else {
                      ForEach(Array(tags.prefix(DictionaryBrowserMetrics.visibleChipLimit)), id: \.self) { tag in
                          Text(tag)
                              .font(TranscriberTheme.metadata())
                              .foregroundStyle(TranscriberTheme.textSecondary)
                              .lineLimit(1)
                              .truncationMode(.tail)
                              .padding(.horizontal, 6)
                              .padding(.vertical, 3)
                              .background(TranscriberTheme.surfacePrimary)
                              .clipShape(Capsule())
                      }
                      if tags.count > DictionaryBrowserMetrics.visibleChipLimit {
                          Text("+\(tags.count - DictionaryBrowserMetrics.visibleChipLimit)")
                              .font(TranscriberTheme.metadata())
                              .foregroundStyle(TranscriberTheme.textTertiary)
                              .fixedSize()
                      }
                  }
                  Spacer(minLength: 0)
              }
              .frame(width: DictionaryBrowserMetrics.tagsWidth, alignment: .leading)
              .frame(minHeight: 28)
              .contentShape(Rectangle())
          }
          .buttonStyle(.plain)
          .popover(isPresented: $isPresented, arrowEdge: .bottom) {
              DictionaryTagEditor(tags: tags, allTags: allTags, onAdd: onAdd, onRemove: onRemove)
          }
          .help("Edit tags")
          .accessibilityLabel("Edit tags")
          .accessibilityValue(tags.isEmpty ? "No tags" : tags.joined(separator: ", "))
      }
  }

  struct DictionaryTagEditor: View {
      let tags: [String]
      let allTags: [String]
      let onAdd: (String) -> Void
      let onRemove: (String) -> Void

      @State private var draft = ""

      private var unusedTags: [String] {
          let carried = Set(tags.map { $0.lowercased() })
          return allTags.filter { !carried.contains($0.lowercased()) }
      }

      private func submitDraft() {
          let cleaned = draft.trimmingCharacters(in: .whitespacesAndNewlines)
          draft = ""
          guard !cleaned.isEmpty else { return }
          onAdd(cleaned)
      }

      var body: some View {
          VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
              if !tags.isEmpty {
                  VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                      ForEach(tags, id: \.self) { tag in
                          HStack(spacing: TranscriberTheme.spacing4) {
                              Text(tag)
                                  .font(TranscriberTheme.caption())
                                  .foregroundStyle(TranscriberTheme.textPrimary)
                                  .lineLimit(1)
                              Button {
                                  onRemove(tag)
                              } label: {
                                  Image(systemName: "xmark")
                                      .font(.system(size: 9, weight: .bold))
                                      .foregroundStyle(TranscriberTheme.textTertiary)
                              }
                              .buttonStyle(.plain)
                              .help("Remove tag \(tag)")
                              .accessibilityLabel("Remove tag \(tag)")
                          }
                          .padding(.horizontal, 8)
                          .padding(.vertical, 4)
                          .background(TranscriberTheme.surfacePrimary)
                          .clipShape(Capsule())
                      }
                  }
              }
              TextField("New tag", text: $draft)
                  .textFieldStyle(.roundedBorder)
                  .onSubmit(submitDraft)
              if !unusedTags.isEmpty {
                  Text("Existing tags")
                      .font(TranscriberTheme.caption())
                      .foregroundStyle(TranscriberTheme.textTertiary)
                  ScrollView {
                      VStack(alignment: .leading, spacing: 2) {
                          ForEach(unusedTags, id: \.self) { tag in
                              Button {
                                  onAdd(tag)
                              } label: {
                                  Text(tag)
                                      .font(TranscriberTheme.caption())
                                      .foregroundStyle(TranscriberTheme.textPrimary)
                                      .lineLimit(1)
                                      .frame(maxWidth: .infinity, alignment: .leading)
                                      .padding(.vertical, 3)
                                      .contentShape(Rectangle())
                              }
                              .buttonStyle(.plain)
                              .accessibilityLabel("Add tag \(tag)")
                          }
                      }
                  }
                  .frame(height: min(CGFloat(unusedTags.count) * 24, 168))
              }
          }
          .padding(TranscriberTheme.spacing16)
          .frame(width: 240)
      }
  }

  struct DictionaryFilterEmptyState: View {
      let onClear: () -> Void

      var body: some View {
          VStack(spacing: TranscriberTheme.spacing8) {
              Image(systemName: "line.3.horizontal.decrease.circle")
                  .font(.system(size: 28))
                  .foregroundStyle(TranscriberTheme.textTertiary)
              Text("No words match")
                  .font(TranscriberTheme.body())
                  .foregroundStyle(TranscriberTheme.textSecondary)
              Text("Change the search or clear the filters.")
                  .font(TranscriberTheme.caption())
                  .foregroundStyle(TranscriberTheme.textTertiary)
              Button(action: onClear) {
                  Text("Clear filters")
                      .font(TranscriberTheme.caption())
                      .foregroundStyle(TranscriberTheme.textPrimary)
                      .padding(.horizontal, TranscriberTheme.spacing8)
                      .padding(.vertical, TranscriberTheme.spacing4)
              }
              .buttonStyle(.Skilled Transcriber(.secondary))
          }
          .frame(maxWidth: .infinity)
          .padding(TranscriberTheme.spacing32)
      }
  }
  ```
  What the five views show and do:

  | View | Shows and does |
  |------|----------------|
  | `DictionaryBrowserBar` | Row 1: a magnifier icon, the search field with the prompt `Search words and replacements` and the `Sort` menu. Row 2: the `Replacement`, `Threshold` and `Tag` menus with hidden labels, a `Clear filters` button while a filter is active and the count. The `Tag` menu lists `All tags`, `Untagged` and one entry per tag written `Client (2)`. It binds through `DictionaryBrowser.displayedTagFilter`, so its selection is always one of its entries. Row 3 shows while words are selected: `3 selected` with the real count, `Add tag`, `Delete` in the color `TranscriberTheme.recording` and `Clear selection`. `Add tag` opens the tag editor, and one pick or one typed tag tags the selection and closes the popover |
  | `DictionarySelectionToggle` | A plain button `selectionWidth` wide with the symbol `checkmark.square.fill` when on and `square` when off. Its label is its help text and its accessibility label, and its accessibility value is `Selected` or `Not selected` |
  | `DictionaryTagsCell` | A cell `tagsWidth` wide. The first `visibleChipLimit` tags as chips on one line, each cut with an ellipsis when too long, then `+N` for the rest. With no tag it shows a `tag` symbol. The whole cell is a button with the help text and accessibility label `Edit tags` that opens the tag editor, and its accessibility value names the tags |
  | `DictionaryTagEditor` | A popover body 240 points wide. The word's tags, each with an `xmark` button whose accessibility label is `Remove tag` followed by the tag. A `New tag` field that adds on Return and ignores a blank entry. Under the caption `Existing tags` one button per tag in use that the word does not carry, compared without regard to case, in a list that scrolls past seven entries. The caption and the list are left out when no such tag exists |
  | `DictionaryFilterEmptyState` | The symbol `line.3.horizontal.decrease.circle`, the text `No words match`, the caption `Change the search or clear the filters.` and a button `Clear filters`, laid out like `emptyState` at `DictionaryView.swift:301-315` |
- **View hunk 1, state.** In `$S/TranscriberApp/DictionaryView.swift`, after `@State private var suggestionPage = 0` at line 23:

  ```swift
      @ObservedObject private var browser = DictionaryBrowserState.shared
      @State private var selection: Set<UUID> = []
      @State private var isConfirmingBulkDelete = false
  ```
- **View hunk 2, confirmation.** After the closing brace of the `message:` block of the `Dictionary` alert at line 62 and before the closing brace of `body` at line 63:

  ```swift
          .confirmationDialog(
              DictionaryBrowser.deleteTitle(count: shownSelection.count),
              isPresented: $isConfirmingBulkDelete
          ) {
              Button("Delete", role: .destructive) {
                  controller.removeCustomWords(ids: shownSelection)
                  selection = []
              }
              Button("Cancel", role: .cancel) {}
          } message: {
              Text("This removes the selected words from the dictionary. Export the dictionary first to keep a copy.")
          }
  ```
  Directly below the closing brace of `body`, two computed properties and one function:

  ```swift
      private var shownWords: [CustomWord] {
          DictionaryBrowser.visible(appState.config.customWords, query: browser.query)
      }

      private var shownSelection: Set<UUID> {
          guard !selection.isEmpty else { return [] }
          return DictionaryBrowser.effectiveSelection(selection, visible: shownWords)
      }

      private func toggleSelection(_ id: UUID) {
          if selection.contains(id) {
              selection.remove(id)
          } else {
              selection.insert(id)
          }
      }
  ```
- **View hunk 3, list.** The body of `wordList` at lines 274-299 becomes the block below. The three modifiers after the `VStack`, `.background`, `.clipShape` and `.overlay` at lines 294-298, stay as they are. `wordList` computes the shown words once per render. The dialog title of hunk 2 reads them a second time only while a selection exists.

  ```swift
      private var wordList: some View {
          let words = appState.config.customWords
          let shown = shownWords
          let chosen = DictionaryBrowser.effectiveSelection(selection, visible: shown)
          let tagCounts = DictionaryBrowser.tagCounts(in: words)
          let allTags = tagCounts.map(\.tag)
          return VStack(spacing: 0) {
              if !words.isEmpty {
                  DictionaryBrowserBar(
                      query: $browser.query,
                      tagCounts: tagCounts,
                      visibleCount: shown.count,
                      totalCount: words.count,
                      selectedCount: chosen.count,
                      onAddTagToSelection: { controller.addTag($0, toCustomWords: chosen) },
                      onDeleteSelection: { isConfirmingBulkDelete = true },
                      onClearSelection: { selection = [] }
                  )
                  Divider().background(TranscriberTheme.surfaceBorder)
              }
              columnHeader(shown: shown, chosen: chosen)
              Divider().background(TranscriberTheme.surfaceBorder)

              if isAdding {
                  addWordRow
                  Divider().background(TranscriberTheme.surfaceBorder)
              }

              if words.isEmpty && !isAdding {
                  emptyState
              } else if shown.isEmpty && !isAdding {
                  DictionaryFilterEmptyState { browser.query.clearFilters() }
              } else {
                  ForEach(shown) { word in
                      DictionaryWordEditorRow(
                          word: word,
                          controller: controller,
                          allTags: allTags,
                          isSelected: chosen.contains(word.id),
                          onToggleSelection: { toggleSelection(word.id) }
                      )
                      Divider().background(TranscriberTheme.surfaceBorder)
                  }
              }
          }
  ```
- **View hunk 4, header.** `private var columnHeader: some View` at line 317 becomes `private func columnHeader(shown: [CustomWord], chosen: Set<UUID>) -> some View`. Its `HStack` gains a first child, directly above `Text("Match")`, and one more child directly below the `Threshold` text and its `.frame` line at lines 325-326. The toggle is disabled while no word is shown:

  ```swift
              DictionarySelectionToggle(
                  isOn: !shown.isEmpty && chosen.count == shown.count,
                  label: "Select all shown words"
              ) {
                  selection = chosen.count == shown.count ? [] : Set(shown.map(\.id))
              }
              .disabled(shown.isEmpty)
  ```

  ```swift
              Text("Tags")
                  .frame(width: DictionaryBrowserMetrics.tagsWidth, alignment: .leading)
  ```
- **View hunk 5, add row.** In `addWordRow` at lines 336-384 four places change. The `HStack` gains the first child `Color.clear.frame(width: DictionaryBrowserMetrics.selectionWidth)`, on one line directly above `TextField("Word", text: $newWord)`. Directly below `ThresholdEditor(value: $newThreshold)` at line 348 comes the line `Color.clear.frame(width: DictionaryBrowserMetrics.tagsWidth)`. The `CustomWord(` call at lines 359-363 gains the argument `addedAt: Date()` on its own line after `matchingThreshold: newThreshold`, which gets a comma. Directly below the closing parenthesis of `controller.addCustomWord(` at line 364 and above `isAdding = false` comes the line `browser.query.clearFilters()`. The call then reads:

  ```swift
                  controller.addCustomWord(
                      CustomWord(
                          word: trimmedWord,
                          replacement: replacement.isEmpty ? nil : replacement,
                          matchingThreshold: newThreshold,
                          addedAt: Date()
                      )
                  )
                  browser.query.clearFilters()
  ```
- **View hunk 6, word row.** `DictionaryWordEditorRow` at lines 440-510 changes at four places. Its stored properties and its initializer become the block below. The closure parameter is `@escaping`. Without that word the file does not compile, which a control compile of the review showed.

  ```swift
      let word: CustomWord
      let controller: TranscriberController
      let allTags: [String]
      let isSelected: Bool
      let onToggleSelection: () -> Void

      @State private var draftWord: String
      @State private var draftReplacement: String
      @State private var draftThreshold: Double

      init(word: CustomWord, controller: TranscriberController, allTags: [String], isSelected: Bool, onToggleSelection: @escaping () -> Void) {
          self.word = word
          self.controller = controller
          self.allTags = allTags
          self.isSelected = isSelected
          self.onToggleSelection = onToggleSelection
          _draftWord = State(initialValue: word.word)
          _draftReplacement = State(initialValue: word.replacement ?? "")
          _draftThreshold = State(initialValue: word.matchingThreshold)
      }
  ```
  Its `HStack` gains the first child `DictionarySelectionToggle(isOn: isSelected, label: "Select \(word.word)", action: onToggleSelection)`, on one line directly above `TextField("Word", text: $draftWord)`. Directly below `ThresholdEditor(value: $draftThreshold)` at line 482 comes the child below. The `CustomWord(` call at lines 490-495 gains `addedAt: word.addedAt` and `tags: word.tags`, each on its own line after `matchingThreshold: draftThreshold`, which gets a comma, so a saved row keeps its date and its tags.

  ```swift
              DictionaryTagsCell(
                  tags: word.tags,
                  allTags: allTags,
                  onAdd: { controller.addTag($0, toCustomWords: [word.id]) },
                  onRemove: { controller.removeTag($0, fromCustomWords: [word.id]) }
              )
  ```
  With the six hunks in place `git diff --numstat` reads 95 added and 9 removed lines for `DictionaryView.swift`, the count of the review's scratch build.
- **Controller line.** In `$S/TranscriberApp/TranscriberController.swift` the line `config.customWords.append(suggestion.customWord)`, near line 5289, becomes `config.customWords.append(suggestion.customWord.stamped(at: Date()))`. Both ways to accept a suggestion pass this line: the screen through `acceptDictionarySuggestion(id:)` and the prompt at line 5320. No other line of the controller changes. `addCustomWord`, `updateCustomWord` and `removeCustomWord` stay as they are.
- **Not built.** No stored preference, no hunk in `Models.swift` or `AppState.swift`, no change to `DictionaryFileOperations.swift`, no tag rename and no change to the single delete button of a row.
- **Tests, first file.** `$T/CustomWordMetadataTests.swift` with `import Foundation`, `import Testing` and `@testable import TranscriberCore`. One suite, `@Suite("Custom word metadata") struct CustomWordMetadataTests`. It holds no comment. `t0` is `Date(timeIntervalSince1970: 1_800_000_000)`, whose string is `2027-01-15T08:00:00Z`. `one` is `UUID(uuidString: "00000000-0000-0000-0000-000000000001")!`. `sorted` is a `JSONEncoder` with `outputFormatting = [.sortedKeys]` and `decoder` a plain `JSONDecoder`. Both are built inside the tests that use them. `rich` is `CustomWord(id: one, word: "a", replacement: "b", addedAt: Date(timeIntervalSince1970: 1_800_000_000.75), tags: ["Client"])`. `x` in tests 9 and 10 is a `UUID()` made inside the test. The JSON texts are written as raw strings, `#"..."#`, and decoded with `JSONDecoder().decode(CustomWord.self, from: Data(text.utf8))`.
  1. `legacyEntryDecodesWithoutMetadata`: `{"word":"a"}` decodes to an entry with `addedAt == nil` and `tags == []`.
  2. `metadataDecodesAndNormalizes`: `{"word":"a","added_at":"2027-01-15T08:00:00Z","tags":[" Client ","client","Food  Drink",""]}` decodes to `addedAt == t0` and `tags == ["Client", "Food Drink"]`.
  3. `badMetadataNeverFailsDecoding`: each of `{"word":"a","added_at":12,"tags":"client"}`, `{"word":"a","added_at":"yesterday","tags":[1,2]}` and `{"word":"a","added_at":null,"tags":null}` decodes with `addedAt == nil` and `tags == []`. The list `[{"word":"a","tags":7},{"word":"b","added_at":false}]` decodes as `[CustomWord]` with the words `["a", "b"]`.
  4. `legacyEntryEncodesAsBefore`: `sorted` on `CustomWord(id: one, word: "a", replacement: nil)` gives the string `{"id":"00000000-0000-0000-0000-000000000001","matching_threshold":0.85,"word":"a"}`. The scratch build of the unchanged tree file gave the same string.
  5. `metadataEncodesAsStringAndList`: `rich.addedAt == t0`. `sorted` on `rich` gives `{"added_at":"2027-01-15T08:00:00Z","id":"00000000-0000-0000-0000-000000000001","matching_threshold":0.85,"replacement":"b","tags":["Client"],"word":"a"}`. Decoding that string gives a value equal to `rich`.
  6. `readerWithFixedKeysDropsMetadata`: the test declares `struct PinShaped: Codable` with `var id: UUID`, `var word: String`, `var replacement: String?` and `var matching_threshold: Double`. It decodes the string of test 5 without an error, and `sorted` on the result gives `{"id":"00000000-0000-0000-0000-000000000001","matching_threshold":0.85,"replacement":"b","word":"a"}`. This is what a build without the patch and the upstream project do: they read the entry and write it back without date and tags.
  7. `portableExportCarriesMetadataOnlyWhenPresent`: `CustomWordDictionaryCodec.encode` on `[CustomWord(word: "museli", replacement: "Skilled Transcriber", matchingThreshold: 0.9)]` gives exactly the seven lines `[`, `  {`, `    "matching_threshold" : 0.9,`, `    "replacement" : "Skilled Transcriber",`, `    "word" : "museli"`, `  }` and `]`, followed by one line break. `encode` on `[rich]` gives a text that holds `"added_at" : "2027-01-15T08:00:00Z"` and `"tags"` and does not hold `"id"`.
  8. `portableAndConfigShapesCarryMetadata`: `decode` on the export of `[rich]` gives one entry with `addedAt == t0`, `tags == ["Client"]`, the word `a` and the replacement `b`. `decode` on `{"custom_words":[{"word":"a","tags":["t"],"added_at":"2027-01-15T08:00:00Z"}],"other":true}` gives `tags == ["t"]` and `addedAt == t0`. `decodeReportingAdjustments` on `[{"word":"a","tags":"x","added_at":5,"matching_threshold":0.99}]` gives an adjusted count of 1 and `tags == []`.
  9. `mergeStampsNewEntriesAndKeepsExistingMetadata`: `existing` is `[CustomWord(id: x, word: "Skilled Transcriber", replacement: "Skilled Transcriber", tags: ["Brand"])]`. `imported` is `CustomWord(word: " Skilled Transcriber ", replacement: "Skilled Transcriber", addedAt: t0, tags: ["brand", "Food"])`, `CustomWord(word: "kubernete", replacement: "Kubernetes")` and `CustomWord(word: "dated", replacement: nil, addedAt: t0.addingTimeInterval(-50), tags: ["Old"])`. `merge(imported, into: existing, now: t0.addingTimeInterval(500.9))` gives the counts added 2, updated 1 and skipped 0. Word 0 keeps the id `x`, has `addedAt == t0` and `tags == ["Brand", "Food"]`. Word 1 has `addedAt == t0.addingTimeInterval(500)` and no tag. Word 2 has `addedAt == t0.addingTimeInterval(-50)` and `tags == ["Old"]`.
  10. `legacyReimportKeepsMetadata`: `kept` is `[CustomWord(id: x, word: "a", replacement: nil, addedAt: t0, tags: ["x"])]`. Merging `[CustomWord(word: "a", replacement: nil)]` into it gives skipped 1, updated 0 and `words == kept`. Merging `[CustomWord(word: "a", replacement: nil, addedAt: t0.addingTimeInterval(900))]` gives skipped 1 and `addedAt == t0`.
  11. `matcherIgnoresMetadata`: `plain` is `[CustomWord(word: "Caivex", replacement: "Caivex"), CustomWord(word: "Skilled Transcriber native", replacement: "Skilled Transcriber Native", matchingThreshold: 0.9)]`. `tagged` holds the same four values per entry plus `addedAt: t0` and `tags: ["Caivex", "Skilled Transcriber"]`. `CustomWordMatcher.apply` on `"we talked to caivex, Kvex and museli native today."` gives `"we talked to Caivex, Kvex and Skilled Transcriber Native today."` with `plain` and the same string with `tagged`.
  12. `stampSetsOnlyAMissingDate`: `CustomWord(word: "a", replacement: nil).stamped(at: t0.addingTimeInterval(500.9)).addedAt == t0.addingTimeInterval(500)`. A word with `addedAt: t0` keeps `t0` after `stamped(at:)`. `CustomWord.normalizedTags(["  a  b ", "A B", "", "c"]) == ["a b", "c"]`.
- **Tests, second file.** `$T/DictionaryBrowserTests.swift` with `import Foundation`, `import Testing`, `import TranscriberCore` and `@testable import TranscriberApp`. One suite, `@MainActor @Suite("Dictionary browser") struct DictionaryBrowserTests`. It holds no comment. The suite declares these members, and tests 1 to 10 use `words` and `shown`:

  ```swift
      private let t0 = Date(timeIntervalSince1970: 1_800_000_000)

      private func id(_ n: Int) -> UUID {
          UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", n))!
      }

      private var words: [CustomWord] {
          [
              CustomWord(id: id(1), word: "zebra", replacement: nil),
              CustomWord(id: id(2), word: "Caivex", replacement: "Caivex", matchingThreshold: 0.92, tags: ["Client"]),
              CustomWord(id: id(3), word: "éclair", replacement: "Eclair", matchingThreshold: 0.70, addedAt: t0.addingTimeInterval(100), tags: ["Food"]),
              CustomWord(id: id(4), word: "beacon deal", replacement: "Beacon", addedAt: t0, tags: ["client"]),
              CustomWord(id: id(5), word: "Beacon", replacement: "", addedAt: t0.addingTimeInterval(100)),
          ]
      }

      private func shown(_ change: (inout DictionaryQuery) -> Void) -> [String] {
          var query = DictionaryQuery()
          query.sort = .oldest
          change(&query)
          return DictionaryBrowser.visible(words, query: query).map(\.word)
      }

      private func fixture() throws -> (TranscriberController, ConfigStore, URL) {
          let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
          try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
          let database = DictationStore(databaseURL: root.appendingPathComponent("test.db"))
          try database.migrateIfNeeded()
          let store = makeTestConfigStore(supportDirectory: root)
          store.save(AppConfig())
          return (TranscriberController(runtime: .init(repoRoot: root, menuIcon: nil, appIcon: nil, bundlePath: nil),
                                  dictationStore: database, configStore: store), store, root)
      }
  ```
  `fixture` follows the one in `DictionaryFileOperationsTests.swift:10-19`. Its config store and its database live in a temp folder, so no test reads the Skilled Transcriber support folder.
  1. `sortByDateTreatsUndatedWordsAsOldest`: the words of `DictionaryBrowser.sorted(words, by: .oldest)` are `["zebra", "Caivex", "beacon deal", "éclair", "Beacon"]` and by `.newest` `["Beacon", "éclair", "beacon deal", "Caivex", "zebra"]`. `DictionaryQuery().sort == .newest`. The titles of `DictionarySort.allCases` are `["Recently added", "Oldest first", "A to Z", "Z to A"]`.
  2. `sortByLetterIgnoresCaseAndDiacritics`: by `.alphabetical` the words are `["Beacon", "beacon deal", "Caivex", "éclair", "zebra"]` and by `.reverseAlphabetical` `["zebra", "éclair", "Caivex", "beacon deal", "Beacon"]`. The two words `Echo` and `echo` in that list order come back as `["Echo", "echo"]` in both letter sorts.
  3. `searchMatchesWordAndReplacement`: `shown { $0.search = "BEAC" }` is `["beacon deal", "Beacon"]`. With `" eclair "` it is `["éclair"]`. With `"Beacon"` it is `["beacon deal", "Beacon"]`. With three spaces it holds 5 words. With `"nomatch"` it is empty.
  4. `replacementFilterSplitsPlainWords`: `.withReplacement` gives `["Caivex", "beacon deal", "éclair"]` and `.plain` gives `["zebra", "Beacon"]`. An empty replacement counts as plain.
  5. `thresholdFilterComparesWithTheDefault`: `.strict` gives `["Caivex"]`, `.standard` gives `["zebra", "beacon deal", "Beacon"]` and `.loose` gives `["éclair"]`. `Int((CustomWord(word: "x", replacement: nil).matchingThreshold * 100).rounded()) == DictionaryBrowser.defaultThresholdPercent`.
  6. `tagFilterIgnoresCaseAndDropsAStaleTag`: `.tag("CLIENT")` gives `["Caivex", "beacon deal"]`, `.untagged` gives `["zebra", "Beacon"]` and `.tag("gone")` gives 5 words. `DictionaryBrowser.tagCounts(in: words)` equals `[DictionaryTagCount(tag: "Client", count: 2), DictionaryTagCount(tag: "Food", count: 1)]`. With those counts `displayedTagFilter` turns `.tag("CLIENT")` into `.tag("Client")`, `.tag("gone")` into `.all` and leaves `.untagged`.
  7. `filtersCombineAndClearKeepsTheSort`: the search `bar` with `.withReplacement`, `.standard` and `.tag("client")` gives `["beacon deal"]`. A fresh query is not filtering. A query with only `sort = .alphabetical` is not filtering. With `search = " x "` and `tag = .untagged` it is filtering. After `clearFilters()` it is not filtering and its sort is still `.alphabetical`.
  8. `countAndDeleteLabels`: `countLabel(visible: 5, total: 5)` is `5 words`, `(1, 1)` is `1 word`, `(2, 5)` is `2 of 5 words` and `(0, 0)` is `0 words`. `deleteTitle(count: 1)` is `Delete 1 word?` and `deleteTitle(count: 3)` is `Delete 3 words?`.
  9. `selectionCoversOnlyShownWords`: with the shown words of the query `tag = .tag("client")`, `effectiveSelection([id(1), id(2), id(99)], visible:)` is `[id(2)]`. `DictionaryEdits.removing(ids: [id(1), id(5)], from: words)` keeps the ids `[id(2), id(3), id(4)]` in that order. An empty id set returns `words` unchanged.
  10. `tagEditsReuseTheExistingSpelling`: `adding(tag: " client ", to: [id(1), id(3)], in: words)` gives word 0 the tags `["Client"]` and word 2 the tags `["Food", "Client"]`, leaves words 1 and 3 equal to their originals and keeps the id and the missing date of word 0 and the date of word 2. A tag of two spaces returns `words`. Adding `Client` to `id(2)` returns `words`. `removing(tag: "CLIENT", from: [id(2)], in: words)` empties the tags of word 1 and leaves word 3 with `["client"]`. `canonicalTag("  food   drink ", existing: ["Food Drink"])` is `Food Drink`, `canonicalTag("new", existing: [])` is `new` and `canonicalTag(" ", existing: ["a"])` is `nil`.
  11. `bulkEditsPersistThroughTheConfigStore`, the block below.
  12. `acceptedSuggestionGetsAnAddedDate`, the block below.

  ```swift
      @Test("bulk edits persist through the config store")
      func bulkEditsPersistThroughTheConfigStore() throws {
          let (controller, store, root) = try fixture()
          defer { try? FileManager.default.removeItem(at: root) }
          let kept = CustomWord(word: "kept", replacement: "Kept", addedAt: t0, tags: ["Food"])
          let plain = CustomWord(word: "plain", replacement: nil)
          let doomed = CustomWord(word: "doomed", replacement: nil)
          controller.addCustomWord(kept)
          controller.addCustomWord(plain)
          controller.addCustomWord(doomed)
          controller.addTag(" client ", toCustomWords: [kept.id, plain.id])
          controller.removeTag("FOOD", fromCustomWords: [kept.id])
          controller.removeCustomWords(ids: [doomed.id])
          let saved = store.load().customWords
          #expect(saved.first { $0.id == kept.id }?.tags == ["client"])
          #expect(saved.first { $0.id == kept.id }?.addedAt == t0)
          #expect(saved.first { $0.id == plain.id }?.tags == ["client"])
          #expect(saved.first { $0.id == plain.id }?.addedAt == nil)
          #expect(!saved.contains { $0.id == doomed.id })
          #expect(controller.appState.config.customWords == controller.config.customWords)
      }

      @Test("an accepted suggestion gets an added date")
      func acceptedSuggestionGetsAnAddedDate() throws {
          let (controller, _, root) = try fixture()
          defer { try? FileManager.default.removeItem(at: root) }
          let suggestion = DictionarySuggestion(observed: "kvex", replacement: "Caivex")
          controller.updateConfig { $0.dictionarySuggestions = [suggestion] }
          let before = Date()
          controller.acceptDictionarySuggestion(id: suggestion.id)
          let added = try #require(controller.config.customWords.first { $0.word == "kvex" })
          let stamp = try #require(added.addedAt)
          #expect(stamp.timeIntervalSince(before) > -1)
          #expect(stamp.timeIntervalSince(before) < 60)
          #expect(controller.config.dictionarySuggestions.isEmpty)
      }
  ```
- **What the tests do not prove.** That the views look right, that a click reaches the right function, that typing in the search box stays fluid and that the row fits a narrow window. The view code compiled in the review's scratch build and no screen was opened. The view hunks are checked by `grep` in the tasks and by the operator's check after install.

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `CustomWordMatcher.swift:5-31` | The stored entry type | update, two optional fields | Tests 1 to 6 of `CustomWordMetadataTests` |
| `CustomWordMatcher.swift:52` and below | The matcher | unchanged | Test `matcherIgnoresMetadata` and the suites of `CustomWordMatcherTests.swift` |
| `Models.swift:2866` | Consumer that decodes the whole list with `try?` | unchanged | Test `badMetadataNeverFailsDecoding` and `AppConfigTests` |
| `ConfigStore.swift:10-19` | Producer of `config.json`, sorted keys | unchanged | Test `bulkEditsPersistThroughTheConfigStore` |
| `CustomWordDictionary.swift:121-186` | Import merge | update, stamps and keeps metadata | Tests 9 and 10 of `CustomWordMetadataTests` and `CustomWordDictionaryTests` unchanged |
| `CustomWordDictionary.swift:196-212` | Producer of the export file | update, two optional keys | Tests 7 and 8 of `CustomWordMetadataTests` |
| `CustomWordDictionary.swift:59-107` | Import decoder with the diagnostics of patch 0004 | unchanged | `CustomWordDictionaryTests` unchanged |
| `DictionaryFileOperations.swift:11-66` | Import and export through the controller | unchanged, the merge default supplies the time | `DictionaryFileOperationsTests` unchanged |
| `DictionaryView.swift:287` | The list of rows | update, shown words | `grep` in the task and the operator's check |
| `DictionaryView.swift:358-365` | Producer of a new word | update, stamped | `grep` in the task |
| `DictionaryView.swift:489-496` | Producer of a saved word, which rebuilt the entry from four values | update, keeps date and tags | `grep` in the task |
| `TranscriberController.swift:5289` | Producer of a word from a suggestion | update, stamped | Test `acceptedSuggestionGetsAnAddedDate` |
| `TranscriberController.swift:5199-5211,5403-5412` | Add, update and remove of one word | unchanged | `DictionaryFileOperationsTests` |
| `TranscriberController.swift:15462` and `TranscriptionRuntime.swift:348,1996-2004` | Consumers that copy word, replacement and threshold for dictation | unchanged | They read three named values |
| `MeetingVocabulary.swift` of patch 0013 | Consumer of the entry type for meetings | unchanged | `MeetingVocabularyTests` in the baseline and the clone gate |
| `TranscriberCLI/TranscribeCommand.swift:436-451` | Consumer of a dictionary file | unchanged | It decodes through the codec, and `TranscriberCLITests` runs in the guard gate |
| `scripts/vocabulary.py:44,62-63` | Consumer of `config.json` that copies three named fields | unchanged | Run on a fixture config in the scratch run, and again in a task |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup rebuilds the authoring clone, confirms patches 0004 and 0013, reads each anchor, checks upstream and records the baseline. Implementation runs in two rounds, each with its test file first: the entry type and the codec with `CustomWordMetadataTests`, then the logic file, the view file and the hunks with `DictionaryBrowserTests`. It saves patch 0014. Verification runs the phase suites and the guard suites from the tree, proves the file formats on a fixture and runs `bash scripts/fork.sh build`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The one command is `gate 'CustomWordMetadataTests|DictionaryBrowserTests|CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests'`. It must exit 0 and end with a `passed` line that names 65 tests in 6 suites: 12 and 12 new ones and the 41 in 4 suites that phase 002 recorded. `gate` is defined in the `tasks.md` notation block and runs the same sync and `swift test` call as `run_tests` in `scripts/fork.sh`.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | The 24 tests of the Design Contract in two new suites | Swift Testing with plain values, fixed ids and a fixed date |
| Fail first | Each test file is added before its source, so the clone gate ends in a compile error that names the test file | `gate` on the clone |
| Regression | The three dictionary suites of phase 002 and `MeetingVocabularyTests` with no test changed. `AppConfigTests`, `TranscriberCLITests` and the two suggestion suites as a guard outside the phase filter | Swift Testing |
| Format | `scripts/vocabulary.py export` on a fixture config with both fields, in a temp folder | `python3 -I` and `grep` |
| Manual | The operator's check in the Dictionary screen after install point D | Skilled Transcriber |

**How the tests account for phases 002 and 011.** No existing test file changes, so the 41 tests of phase 002 and the 11 of phase 011 run as their phases left them. The clone gate runs them after the last source edit and must print the baseline count. Test 5 of the second suite builds entries at 0.70 and 0.92, which the clamp of patch 0004 leaves as they are.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Swift toolchain and `swift test` | External | Green | No test can run and the phase stops |
| Network access to `github.com/the upstream project` for the authoring clone | External | Green | The patch cannot be saved with upstream blob ids |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |
| Skilled Transcriber closed for `fork.sh install` | Internal | Operator step | The install refuses with exit 2 and the user-visible check waits |
| Patch 0004 of phase 002 | Internal | Committed | Three hunks land on other lines and the threshold filter loses its range |
| Patch 0013 of phase 011 | Internal | Planned | Patch order only. The guard suite `MeetingVocabularyTests` does not exist without it |
| The operator's amendment of parent decision D2 | Internal | Given on 2026-12-05 | Without it no field may be added to a dictionary entry |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: The dictionary loads with fewer words than before. A word matches differently than before the patch. The screen does not open or a row cannot be saved. A bulk delete removes a word that was not shown.
- **Procedure**: Run `git apply --directory=transcriber-app --reverse transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch`, delete that patch file, remove this phase's two entries from the test filter list in `scripts/fork.sh` and its row in `transcriber-app/fork/README.md`. Then run `bash scripts/fork.sh build`. If the patch was already installed, the operator quits Skilled Transcriber and runs the undo line that `fork.sh install` printed at install point D, which restores the dated app backup from `~/Library/Application Support/transcriber-fork/backups/` and the dated config backup. Install point D holds patches 0013 and 0014, so that undo returns to the state of install point C and takes the meeting vocabulary of phase 011 with it. To drop this patch alone, reverse it as above, build and let the operator install again. No later patch depends on this one. A build without the patch reads every entry and ignores `added_at` and `tags`. It writes the entries back without them at its next save, so dates and tags are lost from then on, and no word, replacement or threshold is. An export made before the rollback keeps both fields.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 002 for patch 0004, phase 011 for patch 0013 and its guard suite | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | None. This is the last phase |
<!-- /ANCHOR:phase-deps -->

---
