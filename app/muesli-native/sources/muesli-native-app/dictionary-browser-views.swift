// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary Browser Views
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import MuesliCore

// MARK: - 2. DICTIONARY BROWSER METRICS
enum DictionaryBrowserMetrics {
    static var selectionWidth: CGFloat { rem(22) }
}

// MARK: - 3. DICTIONARY BROWSER STATE
@MainActor
final class DictionaryBrowserState: ObservableObject {
    static let shared = DictionaryBrowserState()
    @Published var query = DictionaryQuery()
    /// Read as the Dictionary appears; the app leaves it at none.
    @Published var openState: DictionaryOpenState = .none
}

// MARK: - 4. MUESLI CONTROLLER
@MainActor
extension MuesliController {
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

    func setThreshold(_ threshold: Double, forCustomWords ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        updateConfig { $0.customWords = DictionaryEdits.setting(threshold: threshold, for: ids, in: $0.customWords) }
    }

    /// Copies one word right after itself and returns the copy's id.
    func duplicateCustomWord(id: UUID) -> UUID? {
        guard let result = DictionaryEdits.duplicating(id: id, in: config.customWords, now: Date()) else { return nil }
        updateConfig { $0.customWords = result.words }
        return result.copyID
    }
}

// MARK: - 5. DICTIONARY SELECTION TOGGLE
struct DictionarySelectionToggle: View {
    let isOn: Bool
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isOn ? "checkmark.square.fill" : "square")
                .font(.system(size: rem(14)))
                .foregroundStyle(isOn ? MuesliTheme.accentText : MuesliTheme.textTertiary)
                .frame(width: DictionaryBrowserMetrics.selectionWidth, height: DictionaryBrowserMetrics.selectionWidth)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? "Selected" : "Not selected")
    }
}

// MARK: - 6. DICTIONARY TAG EDITOR
struct DictionaryTagEditor: View {
    let tags: [String]
    let allTags: [String]
    let onAdd: (String) -> Void
    let onRemove: (String) -> Void

    @State private var draft = ""
    @FocusState private var draftFocused: Bool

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
        VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
            if !tags.isEmpty {
                VStack(alignment: .leading, spacing: MuesliTheme.spacing4) {
                    ForEach(tags, id: \.self) { tag in
                        HStack(spacing: MuesliTheme.spacing4) {
                            Text(tag)
                                .font(MuesliTheme.caption())
                                .foregroundStyle(MuesliTheme.textPrimary)
                                .lineLimit(1)
                            Button {
                                onRemove(tag)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: rem(9), weight: .bold))
                                    .foregroundStyle(MuesliTheme.textTertiary)
                            }
                            .buttonStyle(.plain)
                            .help("Remove tag \(tag)")
                            .accessibilityLabel("Remove tag \(tag)")
                        }
                        .padding(.horizontal, rem(8))
                        .padding(.vertical, rem(4))
                        .background(MuesliTheme.surfacePrimary)
                        .clipShape(Capsule())
                    }
                }
            }
            TextField("", text: $draft)
                .textFieldStyle(.plain)
                .focused($draftFocused)
                .muesliField("New tag", value: draft, isFocused: draftFocused, chrome: .bare)
                .dictionaryFieldWell()
                .onSubmit(submitDraft)
            if !unusedTags.isEmpty {
                Text("Existing tags")
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textTertiary)
                ScrollView {
                    VStack(alignment: .leading, spacing: rem(2)) {
                        ForEach(unusedTags, id: \.self) { tag in
                            Button {
                                onAdd(tag)
                            } label: {
                                Text(tag)
                                    .font(MuesliTheme.caption())
                                    .foregroundStyle(MuesliTheme.textPrimary)
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, rem(4))
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Add tag \(tag)")
                        }
                    }
                }
                .frame(height: min(CGFloat(unusedTags.count) * rem(24), rem(168)))
            }
        }
        .padding(MuesliTheme.spacing16)
        .frame(width: rem(240))
        // The field takes the keyboard on open, so Command-T, a tag name and Return add a tag.
        .onAppear { DispatchQueue.main.async { draftFocused = true } }
    }
}

// MARK: - 7. DICTIONARY FILTER EMPTY STATE
struct DictionaryFilterEmptyState: View {
    let onClear: () -> Void

    var body: some View {
        VStack(spacing: MuesliTheme.spacing16) {
            Image(systemName: "line.3.horizontal.decrease")
                .font(.system(size: rem(18), weight: .medium))
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(width: rem(40), height: rem(40))
                .background(MuesliTheme.surfacePrimary)
                .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
                .accessibilityHidden(true)
            VStack(spacing: MuesliTheme.spacing4) {
                Text("No words match")
                    .font(MuesliTheme.headline())
                    .foregroundStyle(MuesliTheme.textPrimary)
                Text("Change the search or clear the filters.")
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
            }
            Button(action: onClear) {
                Text("Clear filters")
                    .font(MuesliTheme.font(size: 12, weight: .medium))
                    .padding(.horizontal, MuesliTheme.spacing12)
                    .frame(height: rem(28))
            }
            .buttonStyle(.muesli(.secondary))
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, MuesliTheme.spacing32)
        .padding(.vertical, MuesliTheme.spacing32 + MuesliTheme.spacing16)
    }
}
