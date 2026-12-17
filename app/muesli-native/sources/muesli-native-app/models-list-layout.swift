// ───────────────────────────────────────────────────────────────
// MODULE: Models List Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The keyboard list of the Models page, as Raycast's AI and Extensions settings draw it: one
// searchable list grouped by what each model powers, a status chip per row, the selected model in
// the pane on the right, Return for its main action and every action in the Command-K panel.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI

// MARK: - 2. SHORTCUTS
enum ModelsShortcuts {
    /// Return runs the selected model's main action: update, set active, download or pause.
    static let primary = MuesliShortcut.returnKey
    static let setActive = MuesliShortcut(key: .returnKey, .command)
    static let delete = MeetingsBottomEdge.deleteShortcut
    static let actions = MeetingsBottomEdge.actionsShortcut

    /// Every key the Models list answers itself. None may belong to a menu item.
    static let listShortcuts: [MuesliShortcut] = [actions, setActive, delete]
}

// MARK: - 3. STATUS
/// What a row's chip says: Active in green, Update in blue, Downloaded in gray, the percent while
/// a download runs. A model not on this Mac reads "Not downloaded" as plain text, a state and not
/// a verb, so the column never looks like a row of buttons.
enum ModelsListStatus: Equatable {
    case active
    case update
    /// The model in use, with an update offered: the Update chip keeps the Active dot.
    case activeUpdate
    case downloading(Double)
    case downloaded
    /// A model macOS provides, ready without a download.
    case available
    case download
    case incompatible
    case unavailable

    var chipLabel: String {
        switch self {
        case .active: return "Active"
        case .update, .activeUpdate: return "Update"
        case .downloading(let fraction): return "\(Int((min(max(fraction, 0), 1) * 100).rounded(.down)))%"
        case .downloaded: return "Downloaded"
        case .available: return "Available"
        case .download: return "Not downloaded"
        case .incompatible: return "Incompatible"
        case .unavailable: return "Unavailable"
        }
    }

    /// The chip's ink. Color marks the two states a reader acts on, and the live download.
    var ink: Color {
        switch self {
        case .active: return MuesliTheme.successText
        case .update, .activeUpdate: return MuesliTheme.info
        case .downloading: return MuesliTheme.textPrimary
        case .downloaded, .available: return MuesliTheme.textSecondary
        case .download, .incompatible, .unavailable: return MuesliTheme.textTertiary
        }
    }

    /// The state as VoiceOver reads it, naming the active fact the chip shows as a dot.
    var spokenLabel: String {
        self == .activeUpdate ? "Active, update available" : chipLabel
    }

    /// Whether the status sits on the gray pill. "Not downloaded" is drawn as plain text.
    var drawsPill: Bool { self != .download }

    var isDownloaded: Bool {
        switch self {
        case .active, .update, .activeUpdate, .downloaded, .available: return true
        default: return false
        }
    }
}

// MARK: - 4. ENTRIES
/// The variant families the pane offers as one model with a variant menu.
enum ModelsFamily: String, Hashable {
    case parakeet, whisper, bodhanCore, bodhanFlex
}

/// One line of the Models list. The same download may show in more than one category, as the
/// Live meetings and Quill models share theirs with Dictation and Cleanup, so the id carries the
/// category.
struct ModelsListEntry: Identifiable, Equatable {
    enum Kind: Hashable {
        /// A dictation model with its own card, chosen by `controller.selectBackend`.
        case backend(String)
        case family(ModelsFamily)
        /// A Live meetings model: Apple Speech or a streaming backend.
        case liveBackend(String)
        case liveCaption
        case gemma(String, forQuill: Bool)
        case postProcessor(String)
        case cotypist(String)
        case comingSoon(String)
        /// A model this Mac can no longer run that still holds files on disk.
        case unavailableDownload(String)
    }

    let category: ModelsCategory
    let kind: Kind
    let title: String
    let size: String
    let logo: String?
    let summary: String
    var status: ModelsListStatus
    var isExperimental = false
    /// The catalog option behind the row, when the row names a model that exposes settings.
    var option: BackendOption? = nil

    var id: String { "\(category.rawValue):\(kind)" }
}

// MARK: - 5. LOGIC
enum ModelsListLogic {
    struct Section: Equatable, Identifiable {
        let id: String
        let title: String
        let entries: [ModelsListEntry]
    }

    /// The chip of a model from what the library knows, most pressing first: an OS that cannot run
    /// it, a running download, an update, then active, downloaded or not.
    static func status(
        isActive: Bool,
        isDownloaded: Bool,
        isDownloading: Bool,
        progress: Double = 0,
        hasUpdate: Bool = false,
        isIncompatible: Bool = false,
        isSystemManaged: Bool = false
    ) -> ModelsListStatus {
        if isIncompatible { return .incompatible }
        if isDownloading { return .downloading(progress) }
        if isDownloaded && hasUpdate { return isActive ? .activeUpdate : .update }
        if isDownloaded && isActive { return .active }
        if isDownloaded { return isSystemManaged ? .available : .downloaded }
        return .download
    }

    /// The groups the list draws, in category order, kept to the scope and to the rows whose
    /// name, summary or category holds every word of the search. Experimental dictation models
    /// follow the others under their own heading.
    static func sections(_ entries: [ModelsListEntry], query: String, scope: ModelsCategory?) -> [Section] {
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
        func matches(_ entry: ModelsListEntry) -> Bool {
            let fields = [entry.title, entry.summary, entry.category.title, entry.size]
            return words.allSatisfy { word in
                fields.contains { $0.range(of: word, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
            }
        }
        var sections: [Section] = []
        for category in ModelsCategory.allCases where scope == nil || scope == category {
            let rows = entries.filter { $0.category == category && matches($0) }
            let regular = rows.filter { !$0.isExperimental && !isUnavailable($0) }
            let experimental = rows.filter(\.isExperimental)
            let unavailable = rows.filter(isUnavailable)
            if !regular.isEmpty {
                sections.append(Section(id: category.rawValue, title: category.title, entries: regular))
            }
            if !experimental.isEmpty {
                sections.append(Section(id: category.rawValue + ".experimental",
                                        title: "\(category.title) · Experimental", entries: experimental))
            }
            if !unavailable.isEmpty {
                sections.append(Section(id: category.rawValue + ".unavailable",
                                        title: "Unavailable on this Mac", entries: unavailable))
            }
        }
        return sections
    }

    private static func isUnavailable(_ entry: ModelsListEntry) -> Bool {
        if case .unavailableDownload = entry.kind { return true }
        return false
    }

    static func order(_ sections: [Section]) -> [String] {
        sections.flatMap { $0.entries.map(\.id) }
    }

    static func entry(_ id: String?, in sections: [Section]) -> ModelsListEntry? {
        guard let id else { return nil }
        return sections.lazy.flatMap(\.entries).first { $0.id == id }
    }

    /// The first row of a category, which a Settings search result or a tour step opens on.
    static func firstEntryID(in category: ModelsCategory, sections: [Section]) -> String? {
        sections.lazy.flatMap(\.entries).first { $0.category == category }?.id
    }

    /// The row a tour step points at, so the pane shows the card the step describes.
    static func entryID(for target: FeatureTourTarget?, entries: [ModelsListEntry]) -> String? {
        switch target {
        case .appleSpeechCard:
            return entries.first { $0.category == .dictation && $0.kind == .backend(BackendOption.appleSpeechAnalyzer.model) }?.id
        case .parakeetFamilyCard:
            return entries.first { $0.kind == .family(.parakeet) }?.id
        case .bodhanFlexCard:
            return entries.first { $0.kind == .family(.bodhanFlex) }?.id
        case .experimentalModels:
            return entries.first(where: \.isExperimental)?.id
        case .streamingModels:
            return entries.first { $0.category == .streaming }?.id
        case .cleanupModels:
            return entries.first { $0.category == .postProcessing }?.id
        case .modelLibrary:
            return entries.first?.id
        default:
            return nil
        }
    }

    /// The left of the action bar: how many models the list shows and how many are on this Mac.
    static func countLabel(_ entries: [ModelsListEntry]) -> String {
        let inFlight = entries.filter { if case .downloading = $0.status { return true } else { return false } }.count
        if inFlight > 0 { return inFlight == 1 ? "Downloading 1 model" : "Downloading \(inFlight) models" }
        let downloads = entries.filter { $0.status.isDownloaded }.count
        let models = entries.count == 1 ? "1 model" : "\(entries.count) models"
        return "\(models) · \(downloads) downloaded"
    }

    /// The line under a model's name in the pane: its category, and whether it runs here.
    static func paneSubtitle(_ entry: ModelsListEntry) -> String {
        let place: String
        switch entry.kind {
        case .liveBackend(let model) where model == BackendOption.appleSpeechAnalyzer.model:
            place = "built into macOS"
        case .backend(let model) where model == BackendOption.appleSpeechAnalyzer.model:
            place = "built into macOS"
        default:
            place = "on device"
        }
        let category = entry.isExperimental ? "\(entry.category.title) · experimental" : entry.category.title
        return "\(category) · \(place)"
    }
}

// MARK: - 6. ROW CHIPS
/// The fixed widths and field order of a Models row: the status column, glyph, name, chips and
/// the trailing size. The column fits the widest status label at metadata size so rows align.
enum ModelsListRowLayout {
    enum Field: Hashable { case status, glyph, name, chips, size }
    static let fields: [Field] = [.status, .glyph, .name, .chips, .size]
    static let statusColumnWidth: CGFloat = 100
    static let rowHeight: CGFloat = MuesliListMetrics.rowHeight
    /// A chip's height and its widest value; a longer value truncates so the name keeps its room.
    static let chipHeight: CGFloat = 18
    static let chipMaxWidth: CGFloat = 110
    /// The one width of a chip's menu as the screenshot reference draws it open.
    static let chipMenuWidth: CGFloat = 180
}

/// A row's VoiceOver label. The chips are read as their own buttons inside the row, so the row
/// label leaves them out rather than read each setting twice.
enum ModelsListAccessibility {
    static func rowLabel(entry: ModelsListEntry) -> String {
        [entry.status.spokenLabel, entry.title, entry.size].joined(separator: ", ")
    }
}

/// Where a click in a Models row lands: a chip consumes its own click, and the rest selects or
/// activates the row.
enum ModelsRowHitRouter {
    enum Region: Equatable { case chip(String), body }

    static func region(atX x: CGFloat, chipFrames: [(id: String, frame: CGRect)]) -> Region {
        if let chip = chipFrames.first(where: { x >= $0.frame.minX && x < $0.frame.maxX }) {
            return .chip(chip.id)
        }
        return .body
    }
}

/// Which setting chips a Models row draws from its model, status and current setting values.
/// Pure over its inputs so the rules can be tested without a view.
enum ModelsRowChipResolver {
    struct Choice: Equatable, Identifiable {
        let id: String
        let label: String
        var isAvailable = true
    }

    struct SettingState: Equatable {
        let current: String
        let choices: [Choice]
        /// Choices the setting refuses right now; the chip's menu shows them disabled.
        var unavailableIDs: Set<String> = []
    }

    struct Variant: Equatable, Identifiable {
        let model: String
        let title: String
        var id: String { model }
    }

    struct Context: Equatable {
        var settings: [String: SettingState] = [:]
        var selectedBodhanModel: String? = nil
        var isDownloading = false
        var incompatibilityReason: String? = nil
    }

    struct Chip: Equatable, Identifiable {
        enum Action: Equatable {
            case setting(controlID: String, allowedChoiceIDs: Set<String>?)
            case bodhanPrecision(variants: [Variant], selectedModel: String)
        }

        let id: String
        let title: String
        let value: String
        let action: Action
        let isEnabled: Bool
        let disabledReason: String?
        /// What the chip's menu lists, and which entry carries the checkmark.
        var choices: [Choice] = []
        var selectedID: String? = nil
    }

    /// What a Precision chip does when another variant is picked: an on-disk variant selects at
    /// once, and a missing one asks before it starts the download.
    enum PrecisionChoice: Equatable {
        case unchanged
        case select(String)
        case confirmDownload(String)
    }

    static func precisionChoice(
        for model: String,
        currentSelection: String,
        downloaded: Set<String>
    ) -> PrecisionChoice {
        if model == currentSelection { return .unchanged }
        return downloaded.contains(model) ? .select(model) : .confirmDownload(model)
    }

    /// The question before a missing variant downloads: one sentence of fact, then the question
    /// with the size it costs.
    static func variantDownloadMessage(label: String?, size: String?) -> String {
        let name = (label?.isEmpty == false ? label : nil) ?? "This variant"
        let cost = (size?.isEmpty == false ? size : nil).map { " (\($0))" } ?? ""
        return "\(name) isn't on this Mac yet. Download it now\(cost)?"
    }

    /// The setting definitions a row can turn into chips.
    static let settingControlIDs = [
        "parakeet_language", "qwen_language", "cohere_language", "bodhan_language",
        "whisper_language", "nemotron_language", "apple_speech_language", "bodhan_output",
    ]

    static func resolvedOption(for entry: ModelsListEntry) -> BackendOption? {
        switch entry.kind {
        case .backend(let model), .liveBackend(let model), .comingSoon(let model), .unavailableDownload(let model):
            return BackendOption.all.first { $0.model == model }
        case .family(.parakeet):
            return .parakeetUnified
        case .family(.whisper):
            return .whisperSmall
        case .family(.bodhanCore):
            return .bodhanCore
        case .family(.bodhanFlex):
            return .bodhanFlex
        default:
            return nil
        }
    }

    static func chips(
        for entry: ModelsListEntry,
        option explicitOption: BackendOption? = nil,
        bodhanVariants table: [BackendOption] = BackendOption.bodhanFamily,
        context: Context = Context()
    ) -> [Chip] {
        guard let option = explicitOption ?? entry.option ?? resolvedOption(for: entry) else { return [] }
        let blocking = blockingReason(for: entry, context: context)
        var chips: [Chip] = []
        if let language = languageSetting(for: option),
           let chip = settingChip(id: "language", title: "Language",
                                  controlID: language.controlID,
                                  allowedChoiceIDs: language.allowedChoiceIDs,
                                  context: context, blockingReason: blocking) {
            chips.append(chip)
        }
        if option.backend == BackendOption.bodhanFlex.backend {
            if let precision = precisionChip(for: option, table: table, context: context,
                                             blockingReason: blocking) {
                chips.append(precision)
            }
            if BodhanModel(rawValue: option.model)?.isCore == false,
               let chip = settingChip(id: "output", title: "Output", controlID: "bodhan_output",
                                      allowedChoiceIDs: nil, context: context,
                                      blockingReason: blocking) {
                chips.append(chip)
            }
        }
        return chips
    }

    private static func languageSetting(for option: BackendOption) -> (controlID: String, allowedChoiceIDs: Set<String>?)? {
        if option.backend == BackendOption.parakeetMultilingual.backend {
            return (controlID: "parakeet_language", allowedChoiceIDs: nil)
        }
        if option.backend == BackendOption.cohereTranscribe.backend {
            return (controlID: "cohere_language", allowedChoiceIDs: nil)
        }
        if option.backend == BackendOption.bodhanFlex.backend {
            return (controlID: "bodhan_language",
                    allowedChoiceIDs: Set(BodhanLanguage.choices(for: option.model).map(\.rawValue)))
        }
        if option.backend == BackendOption.qwen3Asr.backend {
            return (controlID: "qwen_language", allowedChoiceIDs: nil)
        }
        if option.backend == BackendOption.appleSpeechAnalyzer.backend {
            return (controlID: "apple_speech_language", allowedChoiceIDs: nil)
        }
        if option.supportsWhisperLanguageSelection {
            return (controlID: "whisper_language",
                    allowedChoiceIDs: Set(WhisperKitLanguage.choices(for: option.model).map(\.rawValue)))
        }
        if option.backend == BackendOption.nemotron35Multilingual.backend {
            return (controlID: "nemotron_language", allowedChoiceIDs: nil)
        }
        return nil
    }

    private static func blockingReason(for entry: ModelsListEntry, context: Context) -> String? {
        if let reason = context.incompatibilityReason, !reason.isEmpty { return reason }
        switch entry.status {
        case .incompatible:
            return "Not supported on this Mac."
        case .unavailable:
            return "Not available on this Mac."
        default:
            return nil
        }
    }

    private static func precisionChip(
        for option: BackendOption,
        table: [BackendOption],
        context: Context,
        blockingReason: String?
    ) -> Chip? {
        let isCore = BodhanModel(rawValue: option.model)?.isCore ?? true
        let variants = table
            .filter { (BodhanModel(rawValue: $0.model)?.isCore ?? true) == isCore }
            .map { Variant(model: $0.model, title: BodhanModel(rawValue: $0.model)?.tierName ?? "Pro") }
        guard !variants.isEmpty else { return nil }
        let selectedModel = context.selectedBodhanModel ?? option.model
        let value = variants.first { $0.model == selectedModel }?.title
            ?? BodhanModel(rawValue: selectedModel)?.tierName
            ?? selectedModel
        let reason: String?
        if let blockingReason {
            reason = blockingReason
        } else if context.isDownloading {
            reason = "Wait for the download to finish."
        } else if variants.count <= 1 {
            reason = "Only one value is available."
        } else {
            reason = nil
        }
        return Chip(id: "precision", title: "Precision", value: value,
                    action: .bodhanPrecision(variants: variants, selectedModel: selectedModel),
                    isEnabled: reason == nil, disabledReason: reason,
                    choices: variants.map { Choice(id: $0.model, label: $0.title) },
                    selectedID: selectedModel)
    }

    private static func settingChip(
        id: String,
        title: String,
        controlID: String,
        allowedChoiceIDs: Set<String>?,
        context: Context,
        blockingReason: String?
    ) -> Chip? {
        guard let state = context.settings[controlID] else { return nil }
        let choices = state.choices
            .filter { allowedChoiceIDs?.contains($0.id) ?? true }
            .map { Choice(id: $0.id, label: $0.label, isAvailable: $0.isAvailable && !state.unavailableIDs.contains($0.id)) }
        let value = choices.first { $0.id == state.current }?.label ?? state.current
        let reason: String?
        if let blockingReason {
            reason = blockingReason
        } else if choices.count <= 1 {
            reason = "Only one value is available."
        } else {
            reason = nil
        }
        return Chip(id: id, title: title, value: value,
                    action: .setting(controlID: controlID, allowedChoiceIDs: allowedChoiceIDs),
                    isEnabled: reason == nil, disabledReason: reason,
                    choices: choices,
                    selectedID: choices.first { $0.id == state.current }?.id)
    }
}

/// One setting chip on a Models row: the model's value and a chevron, drawn inline without a
/// border so it does not read as the search bar's filter chip. It is a native menu, as the scope
/// chip is, so one click lists the choices with the current one checked. A disabled chip keeps
/// its value and explains why it cannot open.
struct ModelsListChip: View {
    let chip: ModelsRowChipResolver.Chip
    let controller: MuesliController?
    let onChooseBodhanVariant: (String) -> Void
    /// Whether this row's chip menu is drawn open by the screenshot preview.
    var showsPreview = false
    @Environment(\.modelsListRenderPreview) private var renderPreview

    var body: some View {
        Menu {
            ForEach(chip.choices) { choice in
                Button {
                    choose(choice.id)
                } label: {
                    if choice.id == chip.selectedID {
                        Label(choice.label, systemImage: "checkmark")
                    } else {
                        Text(choice.label)
                    }
                }
                .disabled(!choice.isAvailable)
            }
        } label: {
            Text(chip.value)
                .font(MuesliTheme.font(size: 11, weight: .medium))
                .foregroundStyle(chip.isEnabled ? MuesliTheme.textSecondary : MuesliTheme.textTertiary)
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .modifier(ModelsChipWidthCap(maxWidth: rem(ModelsListRowLayout.chipMaxWidth - 12)))
        .padding(.trailing, rem(12))
        .overlay(alignment: .trailing) {
            Image(systemName: "chevron.down")
                .font(.system(size: rem(8), weight: .semibold))
                .foregroundStyle(MuesliTheme.textTertiary)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .frame(minHeight: rem(ModelsListRowLayout.chipHeight))
        .disabled(!chip.isEnabled)
        .help(chip.disabledReason ?? "\(chip.title): \(chip.value)")
        .accessibilityLabel(chip.title)
        .accessibilityValue(chip.value)
        .accessibilityHint(chip.disabledReason ?? "")
        .overlay(alignment: .topLeading) {
            if showsPreview, renderPreview?.openChipID == chip.id {
                previewMenu
                    .offset(y: rem(ModelsListRowLayout.chipHeight) + MuesliTheme.spacing4)
                    .allowsHitTesting(false)
            }
        }
    }

    /// A choice writes through the existing setter for a setting, or the variant path for
    /// Precision, which asks before it downloads a missing variant.
    private func choose(_ id: String) {
        guard id != chip.selectedID else { return }
        switch chip.action {
        case .setting(let controlID, _):
            controller?.setSettingFromUI(controlID, value: id)
        case .bodhanPrecision:
            onChooseBodhanVariant(id)
        }
    }

    /// The menu as the screenshot reference draws it: the native menu cannot be captured off
    /// screen, so the same choices and checkmark are drawn in its place.
    private var previewChoices: [ModelsRowChipResolver.Choice] {
        let choices = chip.choices
        guard choices.count > 6 else { return choices }
        var visible = Array(choices.prefix(6))
        if let selectedID = chip.selectedID, !visible.contains(where: { $0.id == selectedID }),
           let selected = choices.first(where: { $0.id == selectedID }) {
            visible = [selected] + Array(visible.prefix(5))
        }
        return visible
    }

    private var previewMenu: some View {
        VStack(alignment: .leading, spacing: rem(2)) {
            ForEach(previewChoices) { choice in
                HStack(spacing: rem(6)) {
                    Image(systemName: "checkmark")
                        .font(.system(size: rem(10), weight: .semibold))
                        .frame(width: rem(10))
                        .opacity(choice.id == chip.selectedID ? 1 : 0)
                    Text(choice.label)
                        .font(MuesliTheme.font(size: 13))
                        .foregroundStyle(choice.isAvailable ? MuesliTheme.textPrimary : MuesliTheme.textTertiary)
                        .lineLimit(1)
                }
                .padding(.horizontal, rem(8))
                .frame(minHeight: rem(22))
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.vertical, rem(4))
        .frame(width: rem(ModelsListRowLayout.chipMenuWidth), alignment: .leading)
        .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
        .overlay {
            RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
        }
    }
}

/// Holds a chip at its own width up to a cap. A plain max-width frame would stretch a short value
/// to the cap and a fixed size would let a long one overflow; this takes the smaller of the two.
private struct ModelsChipWidthCap: ViewModifier {
    let maxWidth: CGFloat

    func body(content: Content) -> some View {
        ModelsChipWidthLayout(maxWidth: maxWidth) { content.clipped() }
    }
}

private struct ModelsChipWidthLayout: Layout {
    let maxWidth: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let child = subviews.first else { return .zero }
        let ideal = child.sizeThatFits(.unspecified)
        let width = min(ideal.width, maxWidth, proposal.width ?? .infinity)
        return CGSize(width: width, height: ideal.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, anchor: .topLeading,
                              proposal: ProposedViewSize(width: bounds.width, height: bounds.height))
    }
}

// MARK: - 7. ROW
/// The status pill: gray with the status ink, a dot before Active, left-aligned in its column. The
/// pill's padding stays on plain text too, so every label starts at one x.
struct ModelsStatusChip: View {
    let status: ModelsListStatus

    var body: some View {
        HStack(spacing: rem(4)) {
            if status == .active || status == .activeUpdate {
                Circle()
                    .fill(MuesliTheme.success)
                    .frame(width: rem(6), height: rem(6))
                    .accessibilityHidden(true)
            }
            Text(status.chipLabel)
                .font(MuesliTheme.font(size: 11, weight: .medium))
                .monospacedDigit()
                .lineLimit(1)
        }
        .foregroundStyle(status.ink)
        .padding(.horizontal, rem(6))
        .frame(minHeight: rem(18))
        .background(status.drawsPill ? MuesliTheme.surfacePrimary : Color.clear,
                    in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
        .fixedSize()
    }
}

/// A model's glyph: its maker's logo on white, or its initials on the chip gray when the logo is
/// not in the bundle.
struct ModelsGlyph: View {
    let logo: String?
    let title: String
    var size: CGFloat = 16

    var body: some View {
        Group {
            if logo == "apple-system-logo" {
                Image(systemName: "apple.logo")
                    .font(.system(size: rem(size * 0.72), weight: .medium))
                    .foregroundStyle(MuesliTheme.textPrimary)
            } else if logo == "openai-logo" {
                OpenAILogoShape()
                    .fill(MuesliTheme.textPrimary)
                    .frame(width: rem(size * 0.78), height: rem(size * 0.78))
            } else if let image = ModelsGlyph.image(logo) {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .padding(rem(size * 0.12))
                    .background(Color.white)
            } else {
                Text(ModelsGlyph.initials(title))
                    .font(MuesliTheme.font(size: max(9, size * 0.4), weight: .semibold))
                    .foregroundStyle(MuesliTheme.textSecondary)
            }
        }
        .frame(width: rem(size), height: rem(size))
        .background(MuesliTheme.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: rem(max(4, size / 4))))
        .accessibilityHidden(true)
    }

    /// Two letters for a model with no logo: the first letters of its first two words.
    static func initials(_ title: String) -> String {
        let words = title.split(whereSeparator: { $0 == " " || $0 == "-" }).filter { $0.first?.isLetter == true }
        let letters = words.count >= 2 ? [words[0].first, words[1].first] : [words.first?.first, words.first?.dropFirst().first]
        let text = String(letters.compactMap { $0 }).uppercased()
        return text.isEmpty ? "?" : text
    }

    /// Logos are read from the bundle once, not on every render.
    @MainActor private static var cache: [String: NSImage?] = [:]

    @MainActor private static func image(_ name: String?) -> NSImage? {
        guard let name else { return nil }
        if let cached = cache[name] { return cached }
        let url = Bundle.main.url(forResource: name, withExtension: "png")
            ?? Bundle.main.url(forResource: name, withExtension: "svg")
        let image = url.flatMap(NSImage.init(contentsOf:))
        cache[name] = image
        return image
    }
}

/// One 36 point line: the status column, glyph, name, setting chips and trailing size.
struct ModelsListRow: View {
    let entry: ModelsListEntry
    let isSelected: Bool
    let primaryLabel: String?
    let chips: [ModelsRowChipResolver.Chip]
    let controller: MuesliController?
    let onChooseBodhanVariant: (String) -> Void
    let onSelect: () -> Void
    let onActivate: () -> Void
    @State private var isHovering = false

    init(entry: ModelsListEntry, isSelected: Bool, primaryLabel: String?,
         chips: [ModelsRowChipResolver.Chip] = [],
         controller: MuesliController? = nil,
         onChooseBodhanVariant: @escaping (String) -> Void = { _ in },
         onSelect: @escaping () -> Void, onActivate: @escaping () -> Void) {
        self.entry = entry
        self.isSelected = isSelected
        self.primaryLabel = primaryLabel
        self.chips = chips
        self.controller = controller
        self.onChooseBodhanVariant = onChooseBodhanVariant
        self.onSelect = onSelect
        self.onActivate = onActivate
    }

    var body: some View {
        HStack(spacing: rem(10)) {
            ModelsStatusChip(status: entry.status)
                .frame(width: rem(ModelsListRowLayout.statusColumnWidth), alignment: .leading)
                .allowsHitTesting(false)
                .accessibilityElement(children: .ignore)
                .accessibilityHidden(true)
            ModelsGlyph(logo: entry.logo, title: entry.title)
                .allowsHitTesting(false)
            // The name is laid out first and keeps its width. When the row is too narrow the size
            // steps aside first, then the chips step down to the first chip and then to none.
            // The pane still shows every value.
            Text(entry.title)
                .font(MuesliTheme.font(size: MuesliListMetrics.titleSize, weight: .medium))
                .foregroundStyle(entry.status == .incompatible || entry.status == .unavailable
                                 ? MuesliTheme.textTertiary : MuesliTheme.textPrimary)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(minWidth: rem(40), alignment: .leading)
                .layoutPriority(3)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            if !chips.isEmpty {
                ViewThatFits(in: .horizontal) {
                    chipGroup(chips)
                    if chips.count > 1 {
                        chipGroup(Array(chips.prefix(1)))
                    }
                    Color.clear.frame(width: 0, height: 0)
                }
                .layoutPriority(2)
            }
            Spacer(minLength: rem(8))
            ViewThatFits(in: .horizontal) {
                Text(entry.size)
                    .font(MuesliTheme.metadata())
                    .monospacedDigit()
                    .foregroundStyle(MuesliTheme.listAsh)
                    .lineLimit(1)
                    .fixedSize()
                Color.clear.frame(width: 0, height: 0)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .layoutPriority(1)
        }
        .padding(.horizontal, rem(10))
        .frame(maxWidth: .infinity, minHeight: rem(MuesliListMetrics.rowHeight), alignment: .leading)
        .background {
            ZStack {
                MuesliSelectionPlate(isSelected: isSelected, isHovering: isHovering, radius: rem(7))
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2, perform: onActivate)
                    .simultaneousGesture(TapGesture().onEnded { onSelect() })
            }
        }
        .onHover { isHovering = $0 }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(ModelsListAccessibility.rowLabel(entry: entry))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, onActivate)
        .accessibilityHint(primaryLabel ?? "Select")
    }

    private func chipGroup(_ chips: [ModelsRowChipResolver.Chip]) -> some View {
        HStack(spacing: MuesliTheme.spacing8) {
            ForEach(chips) { chip in
                ModelsListChip(chip: chip, controller: controller,
                               onChooseBodhanVariant: onChooseBodhanVariant,
                               showsPreview: isSelected)
            }
        }
    }
}

// MARK: - 8. PANE
/// The top of the pane: the glyph at 28 points beside the name and its category line.
struct ModelsPaneHeader: View {
    let entry: ModelsListEntry
    var title: String? = nil
    var recommended = false

    var body: some View {
        HStack(alignment: .center, spacing: rem(10)) {
            ModelsGlyph(logo: entry.logo, title: entry.title, size: 28)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: rem(8)) {
                    Text(title ?? entry.title)
                        .font(MuesliTheme.font(size: 15, weight: .semibold))
                        .foregroundStyle(entry.status == .incompatible || entry.status == .unavailable
                                         ? MuesliTheme.textTertiary : MuesliTheme.textPrimary)
                        .lineLimit(2)
                        .paneLineBox(15)
                        .accessibilityAddTraits(.isHeader)
                    if recommended {
                        MuesliBadge(text: "Recommended", tone: .neutral, neutralInk: MuesliTheme.textSecondary)
                    }
                }
                .padding(.bottom, rem(2))
                Text(ModelsListLogic.paneSubtitle(entry))
                    .font(MuesliTheme.font(size: 12))
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .lineLimit(1)
                    .paneLineBox(12)
            }
        }
    }
}

/// The pane's description paragraph, at the helper size in the secondary ink.
struct ModelsPaneText: View {
    let text: String
    var muted = false

    init(_ text: String, muted: Bool = false) {
        self.text = text
        self.muted = muted
    }

    var body: some View {
        Text(text)
            .font(MuesliTheme.font(size: 12))
            .foregroundStyle(muted ? MuesliTheme.textTertiary : MuesliTheme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// An update notice in the pane: the info blue on its own dark tint, as the mockup draws it.
struct ModelsUpdateNotice: View {
    let text: String

    var body: some View {
        Text(text)
            .font(MuesliTheme.font(size: 12))
            .foregroundStyle(MuesliTheme.info)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, rem(9))
            .padding(.vertical, rem(6))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(MuesliTheme.info.opacity(0.08), in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
            .overlay {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                    .strokeBorder(MuesliTheme.info.opacity(0.25), lineWidth: 1)
            }
    }
}

// MARK: - 9. SCREENSHOT PREVIEW
/// A state the screenshot reference draws a Models row in, with one chip's menu shown open.
struct ModelsListRenderPreview: Equatable {
    var openChipID: String? = nil
}

private struct ModelsListRenderPreviewKey: EnvironmentKey {
    static let defaultValue: ModelsListRenderPreview? = nil
}

extension EnvironmentValues {
    var modelsListRenderPreview: ModelsListRenderPreview? {
        get { self[ModelsListRenderPreviewKey.self] }
        set { self[ModelsListRenderPreviewKey.self] = newValue }
    }
}

// MARK: - 10. FIRST SELECTION
/// A model the Models page selects as it appears. The app never sets one; the screenshot reference
/// sets one to draw a given model's pane.
private struct ModelsListInitialSelectionKey: EnvironmentKey {
    static let defaultValue: ModelsListEntry.Kind? = nil
}

extension EnvironmentValues {
    var modelsListInitialSelection: ModelsListEntry.Kind? {
        get { self[ModelsListInitialSelectionKey.self] }
        set { self[ModelsListInitialSelectionKey.self] = newValue }
    }
}
