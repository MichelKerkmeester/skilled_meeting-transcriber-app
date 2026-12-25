// ───────────────────────────────────────────────────────────────
// MODULE: Models List Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The keyboard list of the Models page, as Raycast's AI and Extensions settings draw it: one
// searchable list grouped by what each model powers, a status chip per row, the selected model in
// the pane on the right, Return for its main action and every action in the Command-K panel.
// MARK: - 1. IMPORTS
import AppKit
import Observation
import TranscriberCore
import SwiftUI

// MARK: - 2. SHORTCUTS
enum ModelsShortcuts {
    /// Return runs the selected model's main action: update, set active, download or pause.
    static let primary = TranscriberShortcut.returnKey
    static let setActive = TranscriberShortcut(key: .returnKey, .command)
    static let delete = MeetingsBottomEdge.deleteShortcut
    static let actions = MeetingsBottomEdge.actionsShortcut

    /// Every key the Models list answers itself. None may belong to a menu item.
    static let listShortcuts: [TranscriberShortcut] = [actions, setActive, delete]
}

// MARK: - 3. STATUS
/// What a row says about its model, as plain text in one color for each state: Active in green,
/// Update in blue, Paused in amber, Failed in red, the rest in gray, and the percent while a
/// download runs. Nothing in the column draws a plate, so no row looks like it holds a button.
enum ModelsListStatus: Equatable {
    case active
    case update
    /// The model in use, with an update offered: the Update chip keeps the Active dot.
    case activeUpdate
    case downloading(Double)
    /// A download the person stopped, which goes on from where it was.
    case paused
    /// A download that ended with an error.
    case failed
    case downloaded
    /// A model macOS provides, ready without a download.
    case available
    case download
    case incompatible
    case unavailable
    /// The states of a hosted model, which has a connection where the others have a download.
    case notConnected
    case connected
    /// A hosted model the settings use, which reads Active as a model on this Mac does.
    case inUse
    case privacy

    var chipLabel: String {
        switch self {
        case .active: return "Active"
        case .update, .activeUpdate: return "Update"
        case .downloading(let fraction): return ModelsDownloadLogic.percentText(fraction: fraction)
        case .paused: return "Paused"
        case .failed: return "Failed"
        case .downloaded: return "Downloaded"
        case .available: return "Available"
        case .download: return "Not downloaded"
        case .incompatible: return "Not supported"
        case .unavailable: return "Unavailable"
        case .notConnected: return "Not connected"
        case .connected: return "Connected"
        case .inUse: return "Active"
        case .privacy: return "Off in Privacy mode"
        }
    }

    /// The word's ink. Color marks the states a reader acts on, and the live download.
    var ink: Color {
        switch self {
        case .active, .inUse: return TranscriberTheme.successText
        case .update, .activeUpdate: return TranscriberTheme.info
        case .downloading: return TranscriberTheme.textPrimary
        case .paused, .privacy: return TranscriberTheme.warningText
        case .failed: return TranscriberTheme.destructiveText
        case .downloaded, .available, .connected: return TranscriberTheme.textSecondary
        case .download, .incompatible, .unavailable, .notConnected: return TranscriberTheme.textTertiary
        }
    }

    /// The state as VoiceOver reads it, naming the active fact the chip shows as a dot.
    var spokenLabel: String {
        self == .activeUpdate ? "Active, update available" : chipLabel
    }

    /// The dot stands before the word of the model in use and before no other.
    var showsDot: Bool { self == .active || self == .activeUpdate || self == .inUse }

    /// A status too long for one line of the column takes two there, so it does not widen the
    /// column of every row.
    var wrapsInColumn: Bool { self == .privacy }

    /// The Status fact of the pane: the word of the row, with what the row has no room for.
    var paneLabel: String {
        switch self {
        case .update: return "Downloaded, update available"
        case .activeUpdate: return "Active, update available"
        // The row carries the percent and the line under the bar says how much has arrived.
        case .downloading: return "Downloading"
        case .incompatible: return "Not supported on this Mac"
        default: return chipLabel
        }
    }

    var isDownloaded: Bool {
        switch self {
        case .active, .update, .activeUpdate, .downloaded, .available: return true
        default: return false
        }
    }
}

// MARK: - 3A. HOSTED MODELS
/// The two Mistral models the page lists. They run on Mistral's servers, so each has a
/// connection where a model on this Mac has a download.
enum ModelsHostedModel: String, CaseIterable {
    case file, realtime

    var modelID: String {
        self == .file ? MistralTranscription.fileModel : MistralTranscription.realtimeModel
    }

    var title: String {
        self == .file ? MistralTranscription.fileModelLabel : MistralTranscription.realtimeModelLabel
    }

    /// The file model stands with the dictation and meeting models, the realtime one with the
    /// models that write while audio still arrives.
    var category: ModelsCategory { self == .file ? .dictation : .streaming }

    var summary: String {
        self == .file
            ? "Mistral's model for finished recordings, with speaker labels and segment times. It runs on Mistral's servers."
            : "Mistral's model that writes text while audio is still arriving. It runs on Mistral's servers."
    }

    /// What the app can use the model for, the one Use puts first.
    var uses: [ModelsHostedUse] { self == .file ? [.finalTranscript] : [.liveText, .dictation] }
}

enum ModelsHostedUse: String, CaseIterable {
    case finalTranscript, liveText, dictation

    /// The setting the choice belongs to, under which the consent question waits.
    var settingID: String {
        switch self {
        case .finalTranscript: return "meeting_model"
        case .liveText: return "live_transcript"
        case .dictation: return "dictation_provider"
        }
    }

    var purpose: String {
        switch self {
        case .finalTranscript: return "final transcripts"
        case .liveText: return "live text"
        case .dictation: return "dictation"
        }
    }
}

/// One button of a hosted model, the first of which is its main one.
struct ModelsHostedButton: Equatable, Identifiable {
    /// "connect", "set-active" for the main use, or "use-" and the use.
    let id: String
    let title: String
    var use: ModelsHostedUse? = nil
    var isEnabled = true
    var reason: String? = nil
}

enum ModelsHostedLogic {
    static let connectTitle = "Connect"
    static let useTitle = "Use"

    /// The uses the saved settings give the model now.
    static func uses(of model: ModelsHostedModel, config: AppConfig) -> [ModelsHostedUse] {
        model.uses.filter { use in
            switch use {
            case .finalTranscript: return config.meetingFinalHostedModel == MeetingFinalModel.mistralID
            case .liveText: return config.defaultMeetingLiveModel == .backend(.mistralRealtime)
            case .dictation: return config.resolvedDictationProvider == .mistral
            }
        }
    }

    /// Privacy mode wins, since nothing is sent then whatever is saved. A key the last test
    /// refused is no connection.
    static func status(hasKey: Bool, connectionFailed: Bool, isPrivateMode: Bool, isInUse: Bool) -> ModelsListStatus {
        if isPrivateMode { return .privacy }
        if !hasKey || connectionFailed { return .notConnected }
        return isInUse ? .inUse : .connected
    }

    static func buttons(for model: ModelsHostedModel, hasKey: Bool, connectionFailed: Bool,
                        isPrivateMode: Bool, used: [ModelsHostedUse]) -> [ModelsHostedButton] {
        if !hasKey || connectionFailed { return [ModelsHostedButton(id: "connect", title: connectTitle)] }
        if isPrivateMode {
            return [ModelsHostedButton(id: "set-active", title: useTitle, use: model.uses.first,
                                       isEnabled: false, reason: MistralAccess.privateModeReason)]
        }
        return model.uses.filter { !used.contains($0) }.enumerated().map { index, use in
            let title = index == 0 && used.isEmpty ? useTitle : "\(useTitle) for \(use.purpose)"
            return ModelsHostedButton(id: index == 0 ? "set-active" : "use-\(use.rawValue)", title: title, use: use)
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
        /// A model that runs on its maker's servers.
        case hosted(ModelsHostedModel)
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

    /// The company that made the model the row names, and nil where nothing proves one.
    var maker: String? {
        if let option { return option.maker }
        switch kind {
        case .backend(let model), .liveBackend(let model), .comingSoon(let model), .unavailableDownload(let model):
            return BackendOption.all.first { $0.model == model }?.maker
                ?? Gemma4LiteRTModel(rawValue: model)?.maker ?? ModelMaker.of(modelID: model)
        case .family(.parakeet): return ModelMaker.nvidia
        case .family(.whisper): return ModelMaker.openAI
        case .family(.bodhanCore), .family(.bodhanFlex): return ModelMaker.bodhan
        case .liveCaption: return ModelMaker.nvidia
        case .gemma: return ModelMaker.google
        case .hosted: return ModelMaker.mistral
        case .postProcessor(let id): return ModelMaker.of(modelID: id)
        case .cotypist(let raw): return ModelMaker.of(modelID: raw)
        }
    }

    /// What a row says under its name about where its audio goes.
    var disclosure: String? {
        if case .hosted = kind { return MistralSettingsCopy.sendsAudio }
        return nil
    }
}

// MARK: - 5. LOGIC
/// A model another page asks Models to open on, such as a Download button on a Settings row. Ask,
/// then open Models on the same category. The page takes the request once and selects its row.
@MainActor
@Observable
final class ModelsRevealRequest {
    struct Model: Equatable {
        let id: String
        let category: ModelsCategory
    }

    static let shared = ModelsRevealRequest()
    private(set) var pending: Model?

    func ask(_ modelID: String, in category: ModelsCategory) {
        pending = Model(id: modelID, category: category)
    }

    /// The model to open on this category. A request left for another category is dropped.
    func take(for category: ModelsCategory) -> String? {
        guard let request = pending else { return nil }
        pending = nil
        return request.category == category ? request.id : nil
    }

    /// The id a live transcript choice downloads, or nil when it has nothing to fetch.
    static func modelID(for backend: MeetingLiveCaptionBackend) -> String? {
        if backend == .parakeetRealtimeEOU { return MeetingLiveCaptionModelStore.modelID }
        return BackendOption.streaming.first { MeetingLiveCaptionBackend(rawValue: $0.backend) == backend }?.model
    }
}

enum ModelsListLogic {
    struct Section: Equatable, Identifiable {
        let id: String
        let title: String
        let entries: [ModelsListEntry]
    }

    /// The chip of a model from what the library knows, most pressing first: an OS that cannot run
    /// it, a running download, an update, then active, downloaded, a stopped download or none.
    static func status(
        isActive: Bool,
        isDownloaded: Bool,
        isDownloading: Bool,
        progress: Double = 0,
        hasUpdate: Bool = false,
        isIncompatible: Bool = false,
        isSystemManaged: Bool = false,
        stoppedPhase: ModelDownloadPhase? = nil
    ) -> ModelsListStatus {
        if isIncompatible { return .incompatible }
        if isDownloading { return .downloading(progress) }
        if isDownloaded && hasUpdate { return isActive ? .activeUpdate : .update }
        if isDownloaded && isActive { return .active }
        if isDownloaded { return isSystemManaged ? .available : .downloaded }
        if stoppedPhase == .paused { return .paused }
        if stoppedPhase == .failed { return .failed }
        return .download
    }

    /// The groups the list draws, in category order, kept to the scope and to the rows whose
    /// name, summary or category holds every word of the search. Experimental dictation models
    /// follow the others under their own heading.
    static func sections(_ entries: [ModelsListEntry], query: String, scope: ModelsCategory?) -> [Section] {
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
        func matches(_ entry: ModelsListEntry) -> Bool {
            let fields = [entry.title, entry.summary, entry.category.title, entry.size,
                          entry.maker ?? "", entry.disclosure ?? "",
                          // The heading covers dictation, so the word still finds these rows.
                          entry.category == .dictation ? "Dictation" : ""]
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

    /// The family whose one row stands for this model, or nil for a model with its own row.
    static func family(of modelID: String) -> ModelsFamily? {
        if BackendOption.parakeetFamily.contains(where: { $0.model == modelID }) { return .parakeet }
        if BackendOption.whisperFamily.contains(where: { $0.model == modelID }) { return .whisper }
        return BodhanModel(rawValue: modelID).map { $0.isCore ? .bodhanCore : .bodhanFlex }
    }

    /// The row of a category that holds a model: its own row, its family's row or Parakeet Live.
    static func revealEntryID(modelID: String, category: ModelsCategory, entries: [ModelsListEntry]) -> String? {
        let family = family(of: modelID)
        return entries.first { entry in
            guard entry.category == category else { return false }
            switch entry.kind {
            case .backend(let model), .liveBackend(let model), .postProcessor(let model), .cotypist(let model),
                 .gemma(let model, _):
                return model == modelID
            case .hosted(let model):
                return model.modelID == modelID
            case .family(let held):
                return held == family
            case .liveCaption:
                return modelID == MeetingLiveCaptionModelStore.modelID
            case .comingSoon, .unavailableDownload:
                return false
            }
        }?.id
    }

    /// The left of the action bar: how many models the list shows and how many are on this Mac.
    /// Under a search or a category it says how many of all the models it shows, so an empty
    /// result never reads as an empty library.
    static func countLabel(_ entries: [ModelsListEntry], of total: Int? = nil, isFiltered: Bool = false) -> String {
        let inFlight = entries.filter { if case .downloading = $0.status { return true } else { return false } }.count
        if inFlight > 0 { return inFlight == 1 ? "Downloading 1 model" : "Downloading \(inFlight) models" }
        if isFiltered, let total {
            return "\(entries.count) of \(total) \(total == 1 ? "model" : "models")"
        }
        let downloads = entries.filter { $0.status.isDownloaded }.count
        let models = entries.count == 1 ? "1 model" : "\(entries.count) models"
        return "\(models) · \(downloads) downloaded"
    }

    /// The bar the Settings page draws for Models.
    @MainActor
    static func sectionBar(count: String, primaryLabel: String?, secondaryLabel: String?, toast: String?,
                           perform: @escaping @MainActor (SettingsSectionBar.Command) -> Void) -> SettingsSectionBar {
        SettingsSectionBar(
            title: "Models",
            count: count,
            primary: primaryLabel.map { SettingsSectionBar.Button(label: $0, shortcut: ModelsShortcuts.primary) },
            secondary: secondaryLabel.map { SettingsSectionBar.Button(label: $0, shortcut: ModelsShortcuts.setActive) },
            toast: toast,
            perform: perform
        )
    }

    /// The line under a model's name in the pane: its category and whether it runs here, and the
    /// Recommended word when the name leaves no room for its badge.
    static func paneSubtitle(_ entry: ModelsListEntry, showsRecommended: Bool = false) -> String {
        paneSubtitleFacts(entry, showsRecommended: showsRecommended).joined(separator: " · ")
    }

    /// The same line as its facts, for a pane that has to wrap it between two of them.
    static func paneSubtitleFacts(_ entry: ModelsListEntry, showsRecommended: Bool = false) -> [String] {
        var facts = [entry.maker, entry.category.title].compactMap { $0 }
        // A fact of its own, so a narrow pane may break before it and leave no dot at the break.
        if entry.isExperimental { facts.append("experimental") }
        facts.append(panePlace(entry))
        return showsRecommended ? facts + [ModelsRecommendedLogic.title] : facts
    }

    /// The fact of the pane line that says where the audio goes.
    static func panePlace(_ entry: ModelsListEntry) -> String {
        switch entry.kind {
        case .hosted:
            return MistralSettingsCopy.sendsAudio
        case .liveBackend(let model) where model == BackendOption.appleSpeechAnalyzer.model:
            return "built into macOS"
        case .backend(let model) where model == BackendOption.appleSpeechAnalyzer.model:
            return "built into macOS"
        default:
            return "on this Mac"
        }
    }

    /// The facts cut in two before where the audio goes, for a pane too narrow for one line. Nil
    /// where no fact stands before it.
    static func splitBeforeDisclosure(_ facts: [String], disclosure: String?) -> (head: [String], tail: [String])? {
        guard let disclosure, let index = facts.firstIndex(of: disclosure), index > 0 else { return nil }
        return (Array(facts[..<index]), Array(facts[index...]))
    }

    /// Where a line of facts may break in two, best first, each as the number of facts on the first
    /// line: before the preferred fact, then from the latest cut to the earliest.
    static func factCuts(_ facts: [String], preferring fact: String? = nil) -> [Int] {
        let latestFirst = Array(facts.indices.dropFirst().reversed())
        guard let preferred = splitBeforeDisclosure(facts, disclosure: fact)?.head.count else { return latestFirst }
        return [preferred] + latestFirst.filter { $0 != preferred }
    }

    struct Reveal: Equatable {
        let id: String
        let anchor: UnitPoint?
    }

    /// The scroll that brings `target` into view from the row last chosen. The cue over the list
    /// covers a row brought to its top edge, so a move up brings the row before the target there
    /// instead. The first row is centred, which rests the list at its top with the heading in sight.
    static func reveal(_ target: String, from previous: String?, in order: [String]) -> Reveal {
        guard let index = order.firstIndex(of: target) else { return Reveal(id: target, anchor: nil) }
        if index == 0 { return Reveal(id: target, anchor: .center) }
        guard let previous, let from = order.firstIndex(of: previous), index <= from else {
            return Reveal(id: target, anchor: nil)
        }
        return Reveal(id: order[index - 1], anchor: nil)
    }
}

/// Where the details stand. Beside the list while the list keeps its room, else as a view of
/// their own that takes the place of the list.
enum ModelsPageLayout {
    /// The widest the list and its pane grow together, centred on a wider page.
    static func contentWidth(_ width: CGFloat, factor: CGFloat) -> CGFloat {
        min(width, TranscriberPageGrid.wideColumn * factor)
    }

    /// The drawn width of the pane beside the list, a side panel's share of the page.
    static func paneWidth(_ width: CGFloat, factor: CGFloat) -> CGFloat {
        TranscriberFluidLength.sidePanel.points(width: contentWidth(width, factor: factor), factor: factor)
    }

    /// The drawn width of the list beside the pane and the hairline between them.
    static func listWidth(_ width: CGFloat, factor: CGFloat) -> CGFloat {
        max(contentWidth(width, factor: factor) - paneWidth(width, factor: factor) - 1, 0)
    }

    /// Whether the pane fits beside a list of at least `mainListMinimum`.
    static func showsPaneBeside(width: CGFloat, factor: CGFloat) -> Bool {
        listWidth(width, factor: factor) >= TranscriberPageGrid.mainListMinimum * factor
    }

    enum DetailsMove: Equatable { case open, close }

    /// What a key does with the details of a narrow page: Right arrow opens them, Left arrow and
    /// Escape go back to the list. The side arrows stay with a search that holds text.
    static func move(for command: TranscriberListCommand, showsDetails: Bool, hasSelection: Bool,
                     hasQuery: Bool) -> DetailsMove? {
        switch command {
        case .escape: return showsDetails ? .close : nil
        case .shortcut(.leftArrow): return showsDetails && !hasQuery ? .close : nil
        case .shortcut(.rightArrow): return !showsDetails && hasSelection && !hasQuery ? .open : nil
        default: return nil
        }
    }
}

// MARK: - 6. ROW CHIPS
/// The measured text columns of the Models list, worked out once for one list of entries at one
/// zoom. Measuring the status words and the widest mark, maker and size of every row is the costly
/// part of describing the rows again, so a width step reads the same widths.
struct ModelsListColumnWidths: Equatable {
    let mark: CGFloat
    let maker: CGFloat
    let size: CGFloat
    let status: CGFloat
    let narrowStatus: CGFloat
}

/// The fixed widths and field order of a Models row: the status column, glyph, name, chips and
/// the trailing size. The column measures its widest status word as drawn, so rows align and the
/// name keeps whatever the word does not need.
enum ModelsListRowLayout {
    enum Field: Hashable { case status, glyph, name, chips, size }
    static let fields: [Field] = [.status, .glyph, .name, .chips, .size]
    /// The status words a row can draw. The dot of the model in use hangs left of the column, so
    /// it takes no width from any word.
    static let statusWords = [
        "Active", "Update", "100%", "Paused", "Failed", "Downloaded", "Available", "Not downloaded",
        "Not supported", "Unavailable", "Not connected", "Connected",
    ]
    /// The column fits its widest word in the face the row draws it in. That face holds at the
    /// text floor while other lengths shrink with the window, so a width measured at actual size
    /// and scaled would cut the word. Already scaled: never pass it to `rem`.
    @MainActor
    static var statusColumnWidth: CGFloat {
        measuredStatusColumns().status
    }
    /// The column of a narrow list, as wide as its longest single word, so a two word state takes
    /// two lines and the name keeps the difference. Already scaled, as the wide column is.
    @MainActor
    static var narrowStatusColumnWidth: CGFloat {
        measuredStatusColumns().narrow
    }

    /// Everything the measured face depends on. The zoom step stands beside the factor, because the
    /// text floor follows the step alone and a step and a window scale can give one factor.
    private struct FaceKey: Hashable {
        let factor: CGFloat
        let step: CGFloat

        @MainActor static var current: FaceKey {
            let factor = TranscriberTheme.zoom.factor
            return FaceKey(factor: factor, step: TranscriberTheme.stepFactor(for: factor))
        }
    }

    private struct ColumnKey: Hashable {
        let face: FaceKey
        let entries: String
    }

    private struct MeasuredStatusColumns {
        let face: FaceKey
        let status: CGFloat
        let narrow: CGFloat
    }

    @MainActor private static var statusColumns: MeasuredStatusColumns?
    @MainActor private static var columnCache: [ColumnKey: ModelsListColumnWidths] = [:]

    /// The measured columns of one list, worked out once per entries and zoom.
    @MainActor
    static func columnWidths(for entries: [ModelsListEntry]) -> ModelsListColumnWidths {
        let key = ColumnKey(face: .current, entries: entrySignature(entries))
        if let cached = columnCache[key] { return cached }
        let status = measuredStatusColumns()
        let widths = ModelsListColumnWidths(
            mark: measureMarkColumnWidth(entries),
            maker: measureMakerColumnWidth(entries),
            size: measureSizeColumnWidth(entries),
            status: status.status,
            narrowStatus: status.narrow
        )
        // The scales of one resize and a search fit easily, and an old catalog never piles up.
        if columnCache.count >= 32 { columnCache.removeAll(keepingCapacity: true) }
        columnCache[key] = widths
        return widths
    }

    @MainActor
    private static func measuredStatusColumns() -> (status: CGFloat, narrow: CGFloat) {
        let face = FaceKey.current
        if let measured = statusColumns, measured.face == face {
            return (measured.status, measured.narrow)
        }
        let status = statusWords.map { TranscriberListColumn.tabularWidth($0) }.max() ?? 0
        let narrow = statusWords.flatMap { $0.split(separator: " ") }
            .map { TranscriberListColumn.tabularWidth(String($0)) }.max() ?? 0
        statusColumns = MeasuredStatusColumns(face: face, status: status, narrow: narrow)
        return (status, narrow)
    }

    private static func entrySignature(_ entries: [ModelsListEntry]) -> String {
        entries.map { entry in
            [entry.title, entry.logo ?? "", entry.maker ?? "", entry.size].joined(separator: "\u{1F}")
        }.joined(separator: "\u{1E}")
    }

    /// The one column the marks stand in, so names keep one x: a logo's side, or the widest
    /// letters among the models drawn without a logo. Already scaled.
    @MainActor
    static func markColumnWidth(_ entries: [ModelsListEntry]) -> CGFloat {
        columnWidths(for: entries).mark
    }

    @MainActor
    private static func measureMarkColumnWidth(_ entries: [ModelsListEntry]) -> CGFloat {
        entries.filter { !ModelsGlyph.drawsImage($0.logo) }
            .map { ModelsGlyph.letterMarkWidth(ModelsGlyph.initials($0.title), size: ModelsGlyph.listSize) }
            .max() ?? rem(ModelsGlyph.listSize)
    }

    static let rowHeight: CGFloat = TranscriberListMetrics.rowHeight

    /// What a row says under its name: the company where it has no column of its own, then where
    /// the audio goes.
    static func secondLines(_ entry: ModelsListEntry, makerWidth: CGFloat?) -> [String] {
        [makerWidth == nil ? entry.maker : nil, entry.disclosure].compactMap { $0 }
    }

    /// The height a row is drawn at, for what has to know it before the row stands, such as the
    /// heading over a section's first row. A list without a narrow name column is wide enough for
    /// one line each. Already scaled: never pass it to `rem`.
    @MainActor
    static func drawnHeight(_ entry: ModelsListEntry, makerWidth: CGFloat?, nameWidth: CGFloat?) -> CGFloat {
        let facts = secondLines(entry, makerWidth: makerWidth)
        guard !facts.isEmpty else { return rem(rowHeight) }
        let nameLines = nameWidth.map {
            ModelsNameLayout.lines(entry.title, width: $0, measure: ModelsNameLayout.textWidth).count
        } ?? 1
        let factsBreak = facts.count > 1 && nameWidth.map {
            TranscriberListColumn.tabularWidth(ModelsDownloadLogic.factLine(facts)) > $0
        } == true
        let content = CGFloat(nameLines) * lineHeight(TranscriberListMetrics.titleSize)
            + CGFloat(factsBreak ? facts.count : 1) * lineHeight(TranscriberListMetrics.columnTextSize)
        return max(rem(TranscriberListMetrics.avatarRowHeight), content + 2 * TranscriberTheme.spacing4)
    }

    /// One line of a row's medium face, already scaled.
    @MainActor
    private static func lineHeight(_ points: CGFloat) -> CGFloat {
        let font = AppFonts.font(size: TranscriberTheme.textSize(points), weight: .medium)
        return ceil(font.ascender - font.descender + font.leading)
    }

    /// The list width, at actual size, from which the company has a column of its own. A narrower
    /// list sets it under the name, so the column takes no room from the name.
    static let makerColumnMinimum: CGFloat = 560

    static func showsMakerColumn(listWidth: CGFloat, factor: CGFloat) -> Bool {
        listWidth >= makerColumnMinimum * factor
    }

    /// The company column, as wide as the longest company among the rows. Already scaled.
    @MainActor
    static func makerColumnWidth(_ entries: [ModelsListEntry]) -> CGFloat {
        columnWidths(for: entries).maker
    }

    @MainActor
    private static func measureMakerColumnWidth(_ entries: [ModelsListEntry]) -> CGFloat {
        entries.compactMap(\.maker).map { TranscriberListColumn.tabularWidth($0) }.max() ?? 0
    }

    /// The size column beside it, so the companies keep one left edge whatever the sizes read.
    @MainActor
    static func sizeColumnWidth(_ entries: [ModelsListEntry]) -> CGFloat {
        columnWidths(for: entries).size
    }

    @MainActor
    private static func measureSizeColumnWidth(_ entries: [ModelsListEntry]) -> CGFloat {
        entries.map { TranscriberListColumn.tabularWidth(ModelsDownloadLogic.sizeText($0.size)) }.max() ?? 0
    }

    /// A chip's height and its widest value; a longer value truncates so the name keeps its room.
    static let chipHeight: CGFloat = 18
    static let chipMaxWidth: CGFloat = 110
    /// The dot before the word of the model in use, and its gap.
    static let statusDot: CGFloat = 6
    static let statusDotGap: CGFloat = 4
}

/// How a narrow row sets a name: whole words on at most two lines, never a break inside a word.
/// Every width here is already scaled.
enum ModelsNameLayout {
    /// The name on one line while it fits. Else the words that fit stand on the first line and
    /// the rest on the second. A line that still runs over ends in an ellipsis.
    static func lines(_ name: String, width: CGFloat, measure: (String) -> CGFloat) -> [String] {
        let words = name.split(separator: " ").map(String.init)
        guard words.count > 1, measure(name) > width else { return [name] }
        var first = 1
        while first + 1 < words.count, measure(words[0...first].joined(separator: " ")) <= width {
            first += 1
        }
        return [words[..<first].joined(separator: " "), words[first...].joined(separator: " ")]
    }

    /// Whether every word of the name stands whole in the column.
    static func wordsFit(_ name: String, width: CGFloat, measure: (String) -> CGFloat) -> Bool {
        name.split(separator: " ").allSatisfy { measure(String($0)) <= width }
    }

    /// What a narrow row leaves its name after the status word, the mark, the badge, the size and
    /// the caret, with the gaps between them. The chips give way to the name, but their place in
    /// the line still costs a gap. `listWidth` is the room the rows are laid out in.
    @MainActor
    static func columnWidth(listWidth: CGFloat, markWidth: CGFloat?, size: String, showsRecommended: Bool,
                            hasChips: Bool, hasCaret: Bool) -> CGFloat {
        let badge = showsRecommended
            ? TranscriberListColumn.tabularWidth(ModelsRecommendedLogic.title) + 2 * TranscriberTheme.spacing6
            : nil
        let widths: [CGFloat?] = [
            ModelsListRowLayout.narrowStatusColumnWidth, markWidth, badge, hasChips ? 0 : nil,
            TranscriberTheme.spacing8,
            TranscriberListColumn.tabularWidth(ModelsDownloadLogic.sizeText(size)),
            hasCaret ? TranscriberTheme.controlHeight : nil,
        ]
        let others = widths.compactMap { $0 }
        // One gap per neighbour of the name: the others and the name stand in one line.
        let gaps = CGFloat(others.count) * TranscriberTheme.spacing6
        return listWidth - 2 * ModelsListLayoutMetrics.rowHorizontalInset - others.reduce(0, +) - gaps
    }

    /// The width of a name, or of a part of it, in the face a row draws it in.
    static func textWidth(_ text: String) -> CGFloat {
        let font = AppFonts.font(size: TranscriberTheme.textSize(TranscriberListMetrics.titleSize), weight: .medium)
        return ceil((text as NSString).size(withAttributes: [.font: font]).width)
    }
}

/// A row's VoiceOver label. The chips are read as their own buttons inside the row, so the row
/// label leaves them out rather than read each setting twice.
enum ModelsListAccessibility {
    static func rowLabel(entry: ModelsListEntry) -> String {
        [entry.status.spokenLabel, entry.title, entry.maker,
         entry.disclosure ?? ModelsDownloadLogic.sizeText(entry.size)]
            .compactMap { $0 }.joined(separator: ", ")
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
        let cost = (size?.isEmpty == false ? size : nil).map { " (\(ModelsDownloadLogic.sizeText($0)))" } ?? ""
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

    /// What a locked setting says while its model downloads, on the chip and under the fields.
    static let downloadLockNote = "Settings unlock when the download finishes."

    /// Whether a model has a language or output setting that a download locks.
    static func hasSettings(_ option: BackendOption) -> Bool {
        languageSetting(for: option) != nil || option.backend == BackendOption.bodhanFlex.backend
    }

    static func chips(
        for entry: ModelsListEntry,
        option explicitOption: BackendOption? = nil,
        bodhanVariants table: [BackendOption] = BackendOption.bodhanFamily,
        context: Context = Context()
    ) -> [Chip] {
        guard let option = explicitOption ?? entry.option ?? resolvedOption(for: entry) else { return [] }
        let blocked = blockingReason(for: entry, context: context)
        // Precision keeps its own sentence, which names the precision that unlocks.
        let blocking = blocked ?? (context.isDownloading ? downloadLockNote : nil)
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
                                             blockingReason: blocked) {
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
            let precision = BodhanModel(rawValue: selectedModel)?.isInt8 == true ? 8 : 16
            reason = ModelsPrecisionPolicy.lockReason(precision: precision, isLocked: true)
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
            .map { choice in
                let label = controlID == "apple_speech_language"
                    && choice.id == AppleSpeechLanguageOption.systemIdentifier
                    ? ModelsSystemLanguage.rowTitle : choice.label
                return Choice(id: choice.id, label: label,
                              isAvailable: choice.isAvailable && !state.unavailableIDs.contains(choice.id))
            }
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

/// One setting chip on a Models row: the model's value and a chevron in the shared bare trigger
/// face, whose border shows only on hover, open and focus, so it does not read as the search bar's
/// filter chip. It is a Menu panel pull-down, as
/// the scope chip is, so one click lists the choices with the current one checked. A disabled
/// chip keeps its value and explains why it cannot open.
struct ModelsListChip: View {
    let chip: ModelsRowChipResolver.Chip
    let controller: TranscriberController?
    let onChooseBodhanVariant: (String) -> Void
    /// The row's id. Every row can carry a chip of the same kind, and the trigger registry needs
    /// one id per trigger in the window to open the chip that was meant.
    var rowID = ""

    private var sections: [TranscriberActionSection] {
        [TranscriberActionSection(id: "models-chip-\(chip.id)", actions: chip.choices.map { choice in
            TranscriberAction(id: choice.id, title: choice.label, symbol: "", isEnabled: choice.isAvailable,
                         mark: choice.id == chip.selectedID ? .on : .off) { choose(choice.id) }
        }, kind: .radio)]
    }

    var body: some View {
        TranscriberMenuTrigger(itemID: ModelsListChip.triggerID(rowID: rowID, chipID: chip.id), title: chip.title, sections: sections,
                          keepsSectionTitles: true, help: chip.disabledReason ?? "\(chip.title): \(chip.value)",
                          variant: .list) {
            HStack(spacing: TranscriberTheme.spacing4) {
                Text(chip.value)
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(chip.isEnabled ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    // The value alone is capped, so the cap never clips the chip's ring or caret.
                    .modifier(ModelsChipWidthCap(
                        maxWidth: rem(ModelsListRowLayout.chipMaxWidth - ModelsListLayoutMetrics.chipPaddingWidth)))
                TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, TranscriberTheme.spacing4)
            .frame(minHeight: rem(ModelsListRowLayout.chipHeight))
            .transcriberTriggerChrome(.bare)
        }
        .disabled(!chip.isEnabled)
        .accessibilityLabel(chip.title)
        .accessibilityValue(chip.value)
        .accessibilityHint(chip.disabledReason ?? "")
    }

    static func triggerID(rowID: String, chipID: String) -> String {
        ModelsChipTargetLogic.targetID(rowID: rowID, chipID: chipID)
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
/// A model's glyph: its maker's logo on white, or its initials on the chip gray when the logo is
/// not in the bundle.
struct ModelsGlyph: View {
    /// The side of a mark in a list row.
    static let listSize: CGFloat = 16

    let logo: String?
    let title: String
    var size: CGFloat = ModelsGlyph.listSize
    /// The list's mark column, already scaled. Nil lets the mark take its own width.
    var columnWidth: CGFloat? = nil

    /// A logo keeps its square. Letters take the column, or what they need when they stand alone,
    /// so two of them are never cut to dots.
    @MainActor private var drawnWidth: CGFloat {
        if ModelsGlyph.drawsImage(logo) { return rem(size) }
        return columnWidth ?? ModelsGlyph.letterMarkWidth(ModelsGlyph.initials(title), size: size)
    }

    var body: some View {
        Group {
            if logo == "apple-system-logo" {
                Image(systemName: "apple.logo")
                    .font(TranscriberTheme.symbolFont(size: rem(size * ModelsListLayoutMetrics.appleGlyphScale), weight: .medium))
                    .foregroundStyle(TranscriberTheme.textPrimary)
            } else if logo == "openai-logo" {
                OpenAILogoShape()
                    .fill(TranscriberTheme.textPrimary)
                    .frame(width: rem(size * 0.78), height: rem(size * 0.78))
            } else if let image = ModelsGlyph.image(logo) {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .padding(rem(size * 0.12))
                    .background(TranscriberTheme.textPrimary)
            } else {
                Text(ModelsGlyph.initials(title))
                    .font(TranscriberTheme.font(size: ModelsGlyph.initialsSize(for: size), weight: .semibold))
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize()
            }
        }
        .frame(width: drawnWidth, height: rem(size))
        .background(TranscriberTheme.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: max(TranscriberTheme.cornerTiny, rem(size / 4))))
        // A logo narrower than the column stands in its middle.
        .frame(width: columnWidth)
        .accessibilityHidden(true)
    }

    private static func initialsSize(for size: CGFloat) -> CGFloat {
        max(ModelsListLayoutMetrics.minimumInitialsSize, size * 0.4)
    }

    /// The width on screen of a mark that draws letters: its side, or the letters in the face
    /// they are drawn in with a little room beside them.
    static func letterMarkWidth(_ letters: String, size: CGFloat) -> CGFloat {
        let font = AppFonts.semibold(TranscriberTheme.textSize(initialsSize(for: size)))
        let drawn = ceil((letters as NSString).size(withAttributes: [.font: font]).width)
        return max(rem(size), drawn + 2 * rem(ModelsListLayoutMetrics.initialsInset))
    }

    /// Whether this logo draws as a mark of its own rather than as letters.
    @MainActor static func drawsImage(_ logo: String?) -> Bool {
        logo == "apple-system-logo" || logo == "openai-logo" || image(logo) != nil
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

/// One 36 point line: the status column, glyph, name, setting chips and trailing size. A narrow
/// list takes a narrower status column, and a page too narrow for the pane adds a caret at the
/// end, which opens the details of the model.
struct ModelsListRow: View {
    let entry: ModelsListEntry
    let isSelected: Bool
    let primaryLabel: String?
    let chips: [ModelsRowChipResolver.Chip]
    let controller: TranscriberController?
    let onChooseBodhanVariant: (String) -> Void
    let onSelect: () -> Void
    let onActivate: () -> Void
    var showsRecommended = false
    /// The words of the page's search, marked in the name.
    var searchTerms: [String] = []
    /// Opens the details where they do not stand beside the list. Nil draws no caret.
    var onShowDetails: (() -> Void)? = nil
    /// A list narrower than the page's list minimum: a two word state takes two lines in a narrower column.
    var compact = false
    /// The list's mark column, already scaled. Nil for a row drawn on its own.
    var markWidth: CGFloat? = nil
    /// False where a narrow list gives its mark column to the names.
    var showsGlyph = true
    /// The name column of a narrow row, already scaled. Nil lets the text wrap on its own.
    var nameWidth: CGFloat? = nil
    /// The company column, already scaled. Nil sets the company under the name.
    var makerWidth: CGFloat? = nil
    /// The size column beside the company column, already scaled.
    var sizeWidth: CGFloat? = nil
    @State private var isHovering = false

    init(entry: ModelsListEntry, isSelected: Bool, primaryLabel: String?,
         chips: [ModelsRowChipResolver.Chip] = [],
         controller: TranscriberController? = nil,
         onChooseBodhanVariant: @escaping (String) -> Void = { _ in },
         onSelect: @escaping () -> Void, onActivate: @escaping () -> Void,
         showsRecommended: Bool = false,
         searchTerms: [String] = [],
         onShowDetails: (() -> Void)? = nil,
         compact: Bool = false,
         markWidth: CGFloat? = nil,
         showsGlyph: Bool = true,
         nameWidth: CGFloat? = nil,
         makerWidth: CGFloat? = nil,
         sizeWidth: CGFloat? = nil) {
        self.entry = entry
        self.isSelected = isSelected
        self.primaryLabel = primaryLabel
        self.chips = chips
        self.controller = controller
        self.onChooseBodhanVariant = onChooseBodhanVariant
        self.onSelect = onSelect
        self.onActivate = onActivate
        self.showsRecommended = showsRecommended
        self.searchTerms = searchTerms
        self.onShowDetails = onShowDetails
        self.compact = compact
        self.markWidth = markWidth
        self.showsGlyph = showsGlyph
        self.nameWidth = nameWidth
        self.makerWidth = makerWidth
        self.sizeWidth = sizeWidth
    }

    var body: some View {
        // At every width the chips leave first, then the name loses room, never the size.
        HStack(spacing: compact ? TranscriberTheme.spacing6 : ModelsListLayoutMetrics.rowSpacing) {
            status
                .frame(width: compact ? ModelsListRowLayout.narrowStatusColumnWidth
                                      : ModelsListRowLayout.statusColumnWidth, alignment: .leading)
            if showsGlyph { glyph }
            // Three lines would fill the row to its edges. One and two lines stay under the
            // row's height, so this inset moves neither.
            nameColumn
                .padding(.vertical, hasSecondLine ? TranscriberTheme.spacing4 : 0)
            recommendedBadge
            chipsView
            Spacer(minLength: TranscriberTheme.spacing8)
            makerColumn
            sizeText
            detailsCaret
        }
        .padding(.horizontal, ModelsListLayoutMetrics.rowHorizontalInset)
        .frame(maxWidth: .infinity,
               minHeight: rem(hasSecondLine ? TranscriberListMetrics.avatarRowHeight : TranscriberListMetrics.rowHeight),
               alignment: .leading)
        .background {
            ZStack {
                TranscriberSelectionPlate(isSelected: isSelected, isHovering: isHovering, radius: rem(7))
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2, perform: onActivate)
                    .simultaneousGesture(TapGesture().onEnded { onSelect() })
                    // A narrow name may end in an ellipsis, so the row keeps the whole name.
                    .help(nameWidth == nil ? "" : entry.title)
            }
        }
        .onHover { isHovering = $0 }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(ModelsListAccessibility.rowLabel(entry: entry))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, onActivate)
        .accessibilityHint(primaryLabel ?? "Select")
    }

    private var glyph: some View {
        ModelsGlyph(logo: entry.logo, title: entry.title, columnWidth: markWidth)
            .allowsHitTesting(false)
    }

    private var secondLines: [String] {
        ModelsListRowLayout.secondLines(entry, makerWidth: makerWidth)
    }

    private var hasSecondLine: Bool { !secondLines.isEmpty }

    private var nameColumn: some View {
        VStack(alignment: .leading, spacing: 0) {
            name
            ModelsRowFactLines(facts: secondLines, searchTerms: searchTerms)
        }
        .layoutPriority(3)
    }

    /// The company in its own column, at one left edge in every row.
    @ViewBuilder
    private var makerColumn: some View {
        if let makerWidth {
            TranscriberSearchHighlight(entry.maker ?? "", terms: searchTerms)
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
                .fixedSize()
                .frame(width: makerWidth, alignment: .leading)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .layoutPriority(4)
        }
    }

    /// The name wraps to two lines rather than losing its end, and keeps its room by priority.
    private var name: some View {
        // The size always stands whole. In a narrow row the chips step down to the first chip and
        // then to none, and only then does the name lose its end. The pane shows every value.
        nameText
            .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize, weight: .medium))
            .foregroundStyle(entry.status == .incompatible || entry.status == .unavailable
                             ? TranscriberTheme.textTertiary : TranscriberTheme.textPrimary)
            .truncationMode(.tail)
            .frame(minWidth: rem(ModelsListLayoutMetrics.minimumNameWidth), alignment: .leading)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// A narrow row sets its own lines, since a wrapping text breaks a word that does not fit.
    @ViewBuilder
    private var nameText: some View {
        if let nameWidth {
            let lines = ModelsNameLayout.lines(entry.title, width: nameWidth, measure: ModelsNameLayout.textWidth)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    TranscriberSearchHighlight(line, terms: searchTerms)
                        .lineLimit(1)
                }
            }
        } else {
            TranscriberSearchHighlight(entry.title, terms: searchTerms)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private var recommendedBadge: some View {
        if showsRecommended {
            TranscriberBadge(text: ModelsRecommendedLogic.title, tone: .neutral,
                        neutralInk: TranscriberTheme.textSecondary)
                .fixedSize()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private var chipsView: some View {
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
    }

    private var sizeText: some View {
        Text(ModelsDownloadLogic.sizeText(entry.size))
            .font(TranscriberTheme.metadata())
            .monospacedDigit()
            .foregroundStyle(TranscriberTheme.listAsh)
            .lineLimit(1)
            .fixedSize()
            .frame(width: sizeWidth, alignment: .trailing)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .layoutPriority(4)
    }

    @ViewBuilder
    private var detailsCaret: some View {
        if let onShowDetails {
            Button(action: onShowDetails) {
                TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            .buttonStyle(.transcriberIcon(size: .regular, tone: .quiet))
            .help("Show the details of \(entry.title)")
            .accessibilityLabel("Show the details of \(entry.title)")
            .accessibilityIdentifier("models.details.\(entry.id)")
            .layoutPriority(4)
        }
    }

    /// The state as plain text on the line of the section heading.
    private var status: some View {
        Text(entry.status.chipLabel)
            .font(TranscriberTheme.metadata())
            .monospacedDigit()
            .foregroundStyle(entry.status.ink)
            .lineLimit(compact || entry.status.wrapsInColumn ? 2 : 1)
            // The status word is never cut: the chips and then the name's end give way.
            .fixedSize(horizontal: !(compact || entry.status.wrapsInColumn), vertical: true)
            // The dot hangs in the row's inset, so every status word starts on one line.
            .overlay(alignment: .leading) {
                if entry.status.showsDot {
                    Circle()
                        .fill(TranscriberTheme.success)
                        .frame(width: rem(ModelsListRowLayout.statusDot), height: rem(ModelsListRowLayout.statusDot))
                        .offset(x: -(rem(ModelsListRowLayout.statusDot) + rem(ModelsListRowLayout.statusDotGap)))
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func chipGroup(_ chips: [ModelsRowChipResolver.Chip]) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            ForEach(chips) { chip in
                ModelsListChip(chip: chip, controller: controller,
                               onChooseBodhanVariant: onChooseBodhanVariant,
                               rowID: entry.id)
            }
        }
    }
}

/// A run of facts, such as what stands under a row's name. They share one line where it fits, so
/// a row is no taller than its neighbours. Else they break between two facts with no dot at the
/// break, and take a line each only where no such pair fits. No fact of a row is ever cut.
struct ModelsRowFactLines: View {
    let facts: [String]
    var searchTerms: [String] = []
    /// The fact a two-line break goes before, where that fits.
    var preferredBreak: String? = nil
    var font: Font = TranscriberTheme.metadata()
    var ink: Color = TranscriberTheme.textTertiary
    /// True under a row, whose own label already reads the facts.
    var isSpokenByRow = true
    /// True in a pane, where a fact wider than the pane breaks between words to stay inside it.
    var wrapsLongFact = false

    var body: some View {
        if facts.count > 1 {
            ViewThatFits(in: .horizontal) {
                line(ModelsDownloadLogic.factLine(facts))
                ForEach(ModelsListLogic.factCuts(facts, preferring: preferredBreak), id: \.self) { cut in
                    VStack(alignment: .leading, spacing: 0) {
                        line(ModelsDownloadLogic.factLine(Array(facts[..<cut])))
                        line(ModelsDownloadLogic.factLine(Array(facts[cut...])))
                    }
                }
                VStack(alignment: .leading, spacing: 0) { lines }
            }
        } else {
            lines
        }
    }

    private var lines: some View {
        ForEach(facts, id: \.self) { line($0, wraps: wrapsLongFact) }
    }

    private func line(_ text: String, wraps: Bool = false) -> some View {
        TranscriberSearchHighlight(text, terms: searchTerms)
            .font(font)
            .foregroundStyle(ink)
            .lineLimit(wraps ? nil : 1)
            // A company is never cut inside its name.
            .fixedSize(horizontal: !wraps, vertical: true)
            .allowsHitTesting(false)
            .accessibilityHidden(isSpokenByRow)
    }
}

// MARK: - 8. PANE
/// The line under a model's name in the pane. It breaks before where the audio goes when that
/// fits, and never with a dot at the end or the start of a line.
struct ModelsPaneSubtitle: View {
    let facts: [String]
    let place: String?

    var body: some View {
        ModelsRowFactLines(facts: facts, preferredBreak: place, font: TranscriberTheme.caption(),
                           isSpokenByRow: false, wrapsLongFact: true)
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
            .font(TranscriberTheme.caption())
            .foregroundStyle(muted ? TranscriberTheme.textTertiary : TranscriberTheme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - 9. FIRST SELECTION
/// A model the Models page selects as it appears. The app never sets one; the screenshot reference
/// sets one to draw a given model's pane.
private struct ModelsListInitialSelectionKey: EnvironmentKey {
    static let defaultValue: ModelsListEntry.Kind? = nil
}

/// A state the screenshot reference draws the page in: a search, a chosen category and, on a
/// narrow page, the details of the selected model open.
struct ModelsRenderPreview: Equatable {
    var query = ""
    var scope: ModelsCategory?
    var showsDetails = false
}

private struct ModelsRenderPreviewKey: EnvironmentKey {
    static let defaultValue = ModelsRenderPreview()
}

extension EnvironmentValues {
    var modelsListInitialSelection: ModelsListEntry.Kind? {
        get { self[ModelsListInitialSelectionKey.self] }
        set { self[ModelsListInitialSelectionKey.self] = newValue }
    }

    /// The state the Models page appears in, for a picture. The app starts with none.
    var modelsRenderPreview: ModelsRenderPreview {
        get { self[ModelsRenderPreviewKey.self] }
        set { self[ModelsRenderPreviewKey.self] = newValue }
    }
}

// MARK: - 10. SHARED MODEL USES
/// Derives every use of a model file from the category states so the inspector's use list and
/// the per-category status columns read one source. The design-system use type is the one data
/// model for a shared model feature.
enum ModelsUseLogic {
    struct Feature: Equatable {
        let id: String
        let title: String
        let symbol: String
        let isDownloaded: Bool
        let isActive: Bool
    }

    /// One use per feature in feature order. A feature is active only when it holds the file,
    /// otherwise downloaded when its category holds it, otherwise not downloaded.
    static func uses(features: [Feature]) -> [TranscriberModelUseList.Use] {
        features.map { feature in
            let state: TranscriberModelUseList.UseState = feature.isActive ? .active : (feature.isDownloaded ? .downloaded : .notDownloaded)
            return TranscriberModelUseList.Use(id: feature.id, title: feature.title, symbol: feature.symbol, state: state)
        }
    }

    /// The uses of one shared Gemma file: whether a feature is downloaded follows the file on
    /// disk for all three features, and only whether one is active follows the current selection.
    static func gemmaUses(isDownloaded: Bool, quillIsActive: Bool, dictationIsActive: Bool,
                          cleanupIsActive: Bool) -> [TranscriberModelUseList.Use] {
        uses(features: [
            Feature(id: "quill", title: "Quill", symbol: "pencil.line", isDownloaded: isDownloaded,
                    isActive: isDownloaded && quillIsActive),
            Feature(id: "dictation", title: "Dictation", symbol: "mic", isDownloaded: isDownloaded,
                    isActive: isDownloaded && dictationIsActive),
            Feature(id: "cleanup", title: "Cleanup", symbol: "sparkles", isDownloaded: isDownloaded,
                    isActive: isDownloaded && cleanupIsActive),
        ])
    }

    /// The titles of the features whose active use blocks removing the shared file.
    static func activeUses(_ uses: [TranscriberModelUseList.Use]) -> [TranscriberModelUseList.Use] {
        uses.filter { $0.state == .active }
    }

    /// The confirmation of a shared file deletion: the file, the features it affects and the
    /// disk space it frees.
    static func removalConfirmation(title: String, size: String, uses: [TranscriberModelUseList.Use]) -> ModelsRemovalConfirmation {
        ModelsRemovalPolicy.confirmation(title: title, size: size, uses: uses)
    }
}

/// The shared-file deletion guard: a model with an active use cannot be deleted until every
/// active feature switches to another model, and the confirmation names the file, the affected
/// features and the space it frees.
struct ModelsRemovalConfirmation: Equatable {
    let title: String
    let sharedFile: String
    let affectedFeatures: [String]
    let diskSpace: String
    let message: String
    let confirmLabel: String
}

enum ModelsRemovalPolicy {
    static let blockedTitle = "Delete download"
    static let removeTitle = "Remove from this Mac"

    /// The sentence a blocked Delete download control carries beside its disabled reason.
    static func blockedReason(uses: [TranscriberModelUseList.Use]) -> String? {
        let active = uses.filter { $0.state == .active }
        guard !active.isEmpty else { return nil }
        let names = active.map(\.title).joined(separator: " and ")
        return "Switch \(names) to another model first. Deleting this file removes it from all \(uses.count) \(uses.count == 1 ? "feature" : "features")."
    }

    /// Whether the delete action can run for a model with these uses.
    static func canRemove(uses: [TranscriberModelUseList.Use]) -> Bool {
        blockedReason(uses: uses) == nil
    }

    /// The confirmation content shown before any shared file is deleted.
    static func confirmation(title: String, size: String, uses: [TranscriberModelUseList.Use]) -> ModelsRemovalConfirmation {
        let features = uses.map(\.title)
        let list = features.count <= 1 ? (features.first ?? "") : features.dropLast().joined(separator: ", ") + " and " + (features.last ?? "")
        let message = "Deleting this shared file removes it from \(list) and frees \(size) on this Mac."
        return ModelsRemovalConfirmation(title: "Delete \(title)?",
                                         sharedFile: "\(title) · \(size)",
                                         affectedFeatures: features,
                                         diskSpace: size,
                                         message: message,
                                         confirmLabel: "Delete download")
    }

    /// Whether the replacement picker offers downloads because no installed model can replace
    /// the one being switched away from.
    static func pickerOffersDownloads(installedAlternatives: Int) -> Bool {
        installedAlternatives <= 0
    }
}

/// One downloaded model's progress as the list and the pane draw it: one percent source, the
/// transferred size, the same selected variant and Pause on Return.
struct ModelsDownloadSummary: Equatable {
    let modelID: String
    let variantID: String
    let fraction: Double
    let percentText: String
    let transferredText: String
    let paneShowsProgress: Bool
    let pauseTitle: String
}

enum ModelsDownloadLogic {
    /// A byte count as the progress line prints it: whole megabytes below a gigabyte, then
    /// gigabytes with two decimals, as "534 MB" and "1.27 GB". The point is fixed whatever the
    /// Mac's region, so it reads like the catalog size beside it.
    static func bytes(_ count: Int64) -> String {
        let value = Double(max(count, 0))
        let megabytes = (value / 1_000_000).rounded()
        if megabytes < 1_000 { return "\(Int(megabytes)) MB" }
        return String(format: "%.2f GB", value / 1_000_000_000)
    }

    /// The one text of a size, in the row, the pane and every button: the catalog's "~1.27 GB"
    /// without its tilde, and "System" for a model that comes with macOS.
    static func sizeText(_ size: String) -> String {
        size == BackendOption.appleSpeechAnalyzer.sizeLabel
            ? "System" : size.trimmingCharacters(in: CharacterSet(charactersIn: "~ "))
    }

    /// What a download that is not running left behind: paused, failed or nothing. A download
    /// that stopped before its first progress left only a message.
    static func stoppedPhase(snapshot: ModelDownloadPhase?, message: String?) -> ModelDownloadPhase? {
        if let snapshot { return snapshot == .paused || snapshot == .failed ? snapshot : nil }
        guard let message, !message.isEmpty else { return nil }
        return message.hasPrefix("Paused") ? .paused : .failed
    }

    /// What the download that ended with an error left to say: the snapshot's own words, else the
    /// stored message. Nil while it runs, after a pause and when nothing stopped.
    static func failureMessage(isDownloading: Bool, snapshot: ModelDownloadProgress?, message: String?) -> String? {
        guard !isDownloading, stoppedPhase(snapshot: snapshot?.phase, message: message) == .failed else { return nil }
        return snapshot?.message ?? message ?? ""
    }

    /// The one title of the action that starts, resumes or repeats a download, for the bar, the
    /// Actions panel, the row's menu and the pane.
    static func startTitle(stopped: ModelDownloadPhase?, size: String) -> String {
        switch stopped {
        case .paused?: return "Resume download"
        case .failed?: return "Retry download"
        default: return buttonTitle("Download", size: size)
        }
    }

    static func pauseTitle(cancelling: Bool) -> String { cancelling ? "Pausing…" : "Pause download" }

    /// Why a download stopped and what to do, in plain words. An error it does not know keeps its
    /// own sentence.
    static func failureText(_ message: String) -> String {
        if message.hasPrefix("Not enough disk space") {
            let figures = message.split(whereSeparator: { !$0.isNumber }).compactMap { Int64($0) }
            guard figures.count == 2, figures[0] > figures[1] else { return "Free up space on this Mac, then retry." }
            return "Free up \(bytes(figures[0] - figures[1])) on this Mac, then retry."
        }
        if ["Could not download", "Download stalled", "HTTP "].contains(where: { message.hasPrefix($0) }) {
            return "The connection was interrupted. Check your network, then retry."
        }
        if message.hasPrefix("Downloaded ") { return "A file did not arrive whole. Retry to download it again." }
        let cause = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cause.isEmpty else { return "Something went wrong. Retry to continue." }
        return cause.hasSuffix(".") ? "\(cause) Then retry." : "\(cause). Then retry."
    }

    /// A line of facts. Each fact holds together and each middot holds to the fact before it, so
    /// the line breaks between two facts and no line starts with a middot.
    static func factLine(_ facts: [String]) -> String {
        facts.map { $0.replacingOccurrences(of: " ", with: "\u{00A0}") }.joined(separator: "\u{00A0}· ")
    }

    /// The Download button's title with how much it fetches: "Download · 1.27 GB". A catalog size
    /// reads "~1.27 GB" and loses its tilde, and a size without a figure, such as "System
    /// managed", adds nothing. Every other title, such as Pause, stays.
    static func buttonTitle(_ title: String, size: String) -> String {
        guard title == "Download" else { return title }
        let figure = size.trimmingCharacters(in: CharacterSet(charactersIn: "~ "))
        guard figure.first?.isNumber == true else { return title }
        return "\(title) · \(figure)"
    }

    /// The percent word for one clamped fraction, shared by the status chip and the summary.
    static func percentText(fraction: Double) -> String {
        let clamped = min(max(fraction, 0), 1)
        return "\(Int((clamped * 100).rounded(.down)))%"
    }

    /// The percent and pause presentation for a download known only by its fraction, without
    /// inventing byte counts.
    static func summary(modelID: String, variantID: String, phase: ModelDownloadPhase,
                        fraction: Double) -> ModelsDownloadSummary {
        let clamped = min(max(fraction, 0), 1)
        return ModelsDownloadSummary(modelID: modelID, variantID: variantID, fraction: clamped,
                                     percentText: phase == .preparing ? "Preparing" : percentText(fraction: clamped),
                                     transferredText: "",
                                     paneShowsProgress: phase != .preparing,
                                     pauseTitle: phase == .paused ? "Resume" : "Pause")
    }

    /// The one progress presentation both the list row and the pane read when bytes are known.
    static func summary(modelID: String, variantID: String, phase: ModelDownloadPhase,
                        completedBytes: Int64, totalBytes: Int64?) -> ModelsDownloadSummary {
        let fraction: Double
        if let totalBytes, totalBytes > 0 {
            fraction = min(max(Double(completedBytes) / Double(totalBytes), 0), 1)
        } else {
            fraction = 0
        }
        let percent = percentText(fraction: fraction)
        let transferred: String
        if let totalBytes, totalBytes > 0 {
            transferred = "\(bytes(completedBytes)) of \(bytes(totalBytes))"
        } else {
            transferred = bytes(completedBytes)
        }
        return ModelsDownloadSummary(modelID: modelID, variantID: variantID, fraction: fraction,
                                     percentText: phase == .preparing ? "Preparing" : percent,
                                     transferredText: transferred,
                                     paneShowsProgress: phase != .preparing,
                                     pauseTitle: phase == .paused ? "Resume" : "Pause")
    }

    /// Pause, resume and retry all keep the same variant selected, so the rows do not jump.
    static func variantAfterAction(_ action: ModelsDownloadAction, currentVariant: String) -> String {
        switch action {
        case .pause, .resume, .retry:
            return currentVariant
        }
    }
}

enum ModelsDownloadAction: Equatable { case pause, resume, retry }

/// The reason a precision chip reads locked and when it unlocks.
enum ModelsPrecisionPolicy {
    static func lockReason(precision: Int, isLocked: Bool) -> String? {
        guard isLocked else { return nil }
        return "\(precision)-bit precision unlocks when this model finishes downloading."
    }
}

/// The update notice of a model one build behind: what updating does to the installed build and
/// to the feature that uses it, in two sentences.
struct ModelsUpdateResult: Equatable {
    let title: String
    let message: String
    let alternativeTitle: String
    let updateTitle: String
    let returnTarget: String
    let updateActivates: Bool
}

enum ModelsUpdateNoticeLogic {
    static func notice(modelName: String, installedBuild: String, activeFeature: String, updateActivates: Bool,
                       keepsInstalledBuild: Bool = true) -> ModelsUpdateResult {
        // A feature name takes its capital only where it starts a sentence.
        let feature = activeFeature.lowercased()
        let message: String
        if !keepsInstalledBuild {
            message = "Updating removes \(installedBuild) first. The model is back when the download finishes."
        } else if updateActivates {
            message = "Updating switches \(feature) to the new build. \(activeFeature) keeps working until the download finishes."
        } else {
            message = "Updating replaces the \(installedBuild) build. Your choice for \(feature) stays as it is."
        }
        // The pane names the model above, so the title does not repeat it.
        return ModelsUpdateResult(title: "Update available",
                                  message: message,
                                  alternativeTitle: "Use \(installedBuild) for \(feature)",
                                  updateTitle: "Update",
                                  returnTarget: "Update",
                                  updateActivates: updateActivates)
    }
}

/// The inspector's field and action columns: variant, language and precision share the one field
/// column, and destructive actions sit in their own group below the switching controls.
enum ModelsInspectorLayout {
    static let fieldColumn = "field"
    static let fieldRows = ["variant", "language", "precision"]
    /// The label column of the facts and of the fields under them.
    static let fieldColumnWidth: CGFloat = 80
    /// The gap between that column and the value or the field.
    static let fieldGap: CGFloat = 10
    /// The width of every field, or less in a narrower pane.
    static let fieldWidth: CGFloat = 220
    /// A variant's name without the family its pane already names, for a closed field. The menu
    /// rows and the help keep the whole name.
    static func closedVariantTitle(_ name: String, family: String) -> String {
        let lead = family + " "
        return name.hasPrefix(lead) ? String(name.dropFirst(lead.count)) : name
    }

    /// What a field reads about a panel over its page. A locked field never takes the look of an
    /// open one back from the panel.
    static func coveredByPanel(_ covered: Bool, isLocked: Bool) -> Bool { covered && !isLocked }

    static let fieldTitles = ["variant": "Variant", "language": "Language",
                              "precision": "Precision", "output": "Output"]
    static let actionGroup = "actions"
    static let destructiveGroup = "destructive"
    static let groupOrder = ["field", "actions", "destructive"]

    static func column(for field: String) -> String {
        fieldRows.contains(field) ? fieldColumn : actionGroup
    }

    static func group(for action: String) -> String {
        action == "delete" || action == "remove" ? destructiveGroup : actionGroup
    }
}

/// Every model chip chevron has its own hit target and the pane keeps the equivalent controls,
/// so adjoining chips never read as one control.
enum ModelsChipTargetLogic {
    static func targetID(rowID: String, chipID: String) -> String {
        rowID.isEmpty ? "models.chip." + chipID : "models.chip.\(rowID).\(chipID)"
    }

    static func targets(rowID: String, chipIDs: [String]) -> [String] {
        chipIDs.map { targetID(rowID: rowID, chipID: $0) }
    }

    static func targetsAreDistinct(rowID: String, chipIDs: [String]) -> Bool {
        Set(targets(rowID: rowID, chipIDs: chipIDs)).count == chipIDs.count
    }

    static func paneEquivalentIDs(chipIDs: [String]) -> [String] {
        chipIDs.map { "pane.\($0)" }
    }
}

/// System Language reads System in its row and the full resolved language on a second pane line,
/// keeping the built-in status and saved speech explanation.
enum ModelsSystemLanguage {
    static let rowTitle = "System"
    static let builtInStatus = "Built in to macOS"
    static let explanation = "Uses the language saved in System Settings. Speech stays on this Mac."

    static var rowLabel: String { rowTitle }

    static func paneLine(resolved: String) -> String {
        "\(rowTitle) · \(resolved)"
    }
}

/// The Recommended badge repeats in the row when width permits.
enum ModelsRecommendedLogic {
    static let title = "Recommended"

    /// The rough unzoomed points a row needs before the Recommended badge fits beside its name.
    /// The estimate is a name average width plus the status column, glyph, size and badge, which
    /// is intentionally a simplification with a ceiling: it decides only whether to repeat the
    /// badge in the row, and the pane always carries the badge.
    enum Metrics {
        static let averageGlyphWidth: CGFloat = 7
        static let fixedRowWidth: CGFloat = 336
    }

    /// Whether a row with this title has room for the badge beside the name at the given width.
    static func repeatsInRow(title: String, width: CGFloat) -> Bool {
        width >= minimumRowWidth(title: title)
    }

    static func minimumRowWidth(title: String) -> CGFloat {
        CGFloat(title.count) * Metrics.averageGlyphWidth + Metrics.fixedRowWidth
    }
}

// MARK: - 11. MODELS LIST LAYOUT METRICS
/// Local lengths and glyph proportions for the Models list rows. The theme applies the window
/// zoom when it reads a length.
private enum ModelsListLayoutMetrics {
    static let appleGlyphScale: CGFloat = 0.72
    /// Initials never go under the metadata size.
    static let minimumInitialsSize: CGFloat = 11
    /// The room a letter mark keeps at each side of its letters.
    static let initialsInset: CGFloat = 2
    /// The padding a chip draws around its value and caret, taken out of the value's cap.
    static let chipPaddingWidth: CGFloat = 12
    /// What a name keeps before it is cut to nothing.
    static let minimumNameWidth: CGFloat = 40

    static var rowSpacing: CGFloat { rem(10) }
    static var rowHorizontalInset: CGFloat { rem(10) }
}
