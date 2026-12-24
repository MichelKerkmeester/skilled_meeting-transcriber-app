// ───────────────────────────────────────────────────────────────
// MODULE: Notes AI Suggestions
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The writing skills of the notes editor: Improve writing, Proofread, Shorten and block
// Improve, plus the regenerate summary preview. Every suggestion uses the app's own Ask model
// configuration through an injectable generator so tests never reach a network.
import Combine
import Foundation
import SwiftUI

// MARK: - 1. WRITING SKILLS

enum NotesWritingSkill: String, CaseIterable, Equatable, Sendable {
    case improveWriting
    case proofread
    case shorten
    case blockImprove

    var title: String {
        switch self {
        case .improveWriting: return "Improve writing"
        case .proofread: return "Proofread"
        case .shorten: return "Shorten"
        case .blockImprove: return "Improve writing"
        }
    }

    var instructions: String {
        switch self {
        case .improveWriting:
            return "Improve the writing of this meeting note text. Keep its meaning, facts and language. Return only the rewritten text."
        case .proofread:
            return "Proofread this meeting note text for spelling, grammar and clarity. Keep its meaning and language. Return only the corrected text."
        case .shorten:
            return "Shorten this meeting note text without losing its decisions, owners or dates. Return only the shortened text."
        case .blockImprove:
            return "Improve the clarity of this meeting note block. Keep every fact and date. Return only the rewritten block."
        }
    }
}

struct NotesSuggestionRequest: Equatable, Sendable {
    let skill: NotesWritingSkill
    let selection: String
    let context: String

    var system: String { "You edit meeting notes for a private on-Mac notes editor. Never add facts that are not in the text." }
    /// Room for an answer longer than the text, in any language. A model that needs more is cut off, and
    /// such an answer fails.
    var maxOutputTokens: Int { min(max(900, selection.utf8.count / 2), 32_000) }
    var user: String {
        let contextLine = context.isEmpty ? "" : "\n\nSurrounding block or meeting context:\n\(context)"
        return "\(skill.instructions)\n\nText:\n\(selection)\(contextLine)"
    }
}

// MARK: - 2. PROVIDER LABEL

enum NotesSuggestionProvider {
    static let onThisMac = "Ask · On this Mac"

    /// The provider label from the existing Ask model catalog: a model on this Mac reads
    /// "Ask · On this Mac", every other one, also Ollama on another computer, "Ask · <provider>".
    static func label(config: AppConfig) -> String {
        let resolved = ChatRequestOverlay.config(base: config, session: nil)
        let provider = MeetingSummaryBackendOption.resolved(resolved.meetingSummaryBackend)
        return ChatModelCatalog.runsOnThisMac(provider, config: resolved) ? onThisMac : "Ask · \(provider.label)"
    }

    /// What the card says while the provider works. The provider stands beside it, so the words hold
    /// for a model on this Mac and for a hosted one.
    static let pendingText = "Writing a suggestion"
    static let failedTitle = "No suggestion this time"

    /// One plain sentence for a failure. The words of the system or of a provider never reach the card.
    static func plainReason(for error: Error) -> String {
        switch error {
        case MeetingTextGenerationError.missingConnection: return "Choose a model for meeting AI in Settings first."
        case MeetingTextGenerationError.invalidEndpoint: return "The address of the model in Settings is not right."
        case MeetingTextGenerationError.lengthLimit: return "The text is too long for this model."
        case MeetingTextGenerationError.stoppedEarly: return "The model stopped before the text was finished."
        case MeetingTextGenerationError.emptyResponse: return emptyReason
        case MeetingTextGenerationError.failed: return "The model service refused the request. Check its connection in Settings."
        case let error as URLError where [.notConnectedToInternet, .networkConnectionLost].contains(error.code):
            return "This Mac is offline."
        case let error as URLError where error.code == .timedOut: return "The model took too long to answer."
        default: return "The model could not be reached. Your text did not change."
        }
    }

    static let emptyReason = "The model gave no text back."
}

// MARK: - 3. SUGGESTION STATE AND MODEL

struct NotesSuggestionProposal: Equatable, Sendable {
    let skillTitle: String
    let providerLabel: String
    let originalText: String
    let proposedText: String
    let blockID: UUID?
    let range: NSRange?
    let isSummaryPreview: Bool
    let previousNotes: String?
}

enum NotesSuggestionState: Equatable, Sendable {
    case idle
    case pending(skillTitle: String, providerLabel: String)
    case proposed(NotesSuggestionProposal)
    case failed(skillTitle: String, providerLabel: String, message: String)
}

typealias NotesSuggestionGenerator = @Sendable (NotesSuggestionRequest, AppConfig) async throws -> String

@MainActor
final class NotesSuggestionModel: ObservableObject {
    @Published private(set) var state: NotesSuggestionState = .idle

    private let generator: NotesSuggestionGenerator
    private var lastRequest: NotesSuggestionRequest?
    private var lastConfig: AppConfig = AppConfig()
    private var lastBlockID: UUID?
    private var lastRange: NSRange?
    /// Counts the questions asked. An answer that comes after Stop, Discard or a newer question belongs
    /// to an older count and stays away.
    private var run = 0

    init(generator: NotesSuggestionGenerator? = nil) {
        self.generator = generator ?? { request, config in
            try await MeetingTextGenerationClient().generate(
                MeetingTextGenerationRequest(system: request.system, user: request.user,
                                             config: config, maxOutputTokens: request.maxOutputTokens, needsWholeAnswer: true)
            )
        }
    }

    var isPending: Bool {
        if case .pending = state { return true }
        return false
    }

    var proposal: NotesSuggestionProposal? {
        if case .proposed(let proposal) = state { return proposal }
        return nil
    }

    /// The block the card stands under in every state, also after the caret went elsewhere. A
    /// summary preview belongs to no block.
    var anchorBlockID: UUID? {
        switch state {
        case .idle: return nil
        case .proposed(let proposal): return proposal.blockID
        case .pending, .failed: return lastBlockID
        }
    }

    var errorMessage: String? {
        if case .failed(_, _, let message) = state { return message }
        return nil
    }

    var providerLabel: String { NotesSuggestionProvider.label(config: lastConfig) }

    func request(skill: NotesWritingSkill, selection: String, context: String = "",
                 blockID: UUID? = nil, range: NSRange? = nil, config: AppConfig) async {
        lastRequest = NotesSuggestionRequest(skill: skill, selection: selection, context: context)
        lastConfig = config
        lastBlockID = blockID
        lastRange = range
        await ask()
    }

    func retry() async { await ask() }

    /// Sends the last question and shows what comes back, unless someone stopped it meanwhile.
    private func ask() async {
        guard let request = lastRequest else { return }
        let title = request.skill.title
        let provider = NotesSuggestionProvider.label(config: lastConfig)
        run += 1
        let own = run
        state = .pending(skillTitle: title, providerLabel: provider)
        do {
            let output = try await generator(request, lastConfig)
            guard own == run else { return }
            let trimmed = output.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                state = .failed(skillTitle: title, providerLabel: provider, message: NotesSuggestionProvider.emptyReason)
                return
            }
            state = .proposed(NotesSuggestionProposal(
                skillTitle: title,
                providerLabel: provider,
                originalText: request.selection,
                proposedText: trimmed,
                blockID: lastBlockID,
                range: lastRange,
                isSummaryPreview: false,
                previousNotes: nil
            ))
        } catch {
            guard own == run else { return }
            state = error is CancellationError
                ? .idle
                : .failed(skillTitle: title, providerLabel: provider, message: NotesSuggestionProvider.plainReason(for: error))
        }
    }

    /// Accepts the proposal and returns it so the editor can replace only the selected text or
    /// target block in one undo step. Discarding never changes the document.
    func accept() -> NotesSuggestionProposal? {
        guard let proposal else { return nil }
        state = .idle
        return proposal
    }

    /// Closes the card in every state. While the model still works this is Stop.
    func discard() {
        run += 1
        state = .idle
    }

    /// Places a proposal directly in the card, used by the screenshot harness for the approved
    /// Review board without calling a model.
    func setRenderProposal(_ proposal: NotesSuggestionProposal) {
        state = .proposed(proposal)
    }

    /// The waiting or the failed card under a block, for the same harness.
    func setRenderState(_ state: NotesSuggestionState, blockID: UUID?) {
        lastBlockID = blockID
        self.state = state
    }

    // MARK: Summary preview

    /// Places a regenerated summary in the same suggestion card, keeping the current notes as
    /// the snapshot Accept replaces only on confirmation.
    @discardableResult
    func previewSummaryRegeneration(generatedNotes: String, previousNotes: String, config: AppConfig) -> NotesSuggestionProposal {
        lastConfig = config
        let proposal = NotesSuggestionProposal(
            skillTitle: "Regenerate summary",
            providerLabel: NotesSuggestionProvider.label(config: config),
            originalText: previousNotes,
            proposedText: generatedNotes,
            blockID: nil,
            range: nil,
            isSummaryPreview: true,
            previousNotes: previousNotes
        )
        state = .proposed(proposal)
        return proposal
    }

    func acceptSummary() -> (generated: String, previous: String)? {
        guard case .proposed(let proposal) = state, proposal.isSummaryPreview else { return nil }
        state = .idle
        return (proposal.proposedText, proposal.previousNotes ?? proposal.originalText)
    }

    func discardSummary() {
        if case .proposed(let proposal) = state, proposal.isSummaryPreview {
            state = .idle
        }
    }
}

// MARK: - 4. SUGGESTION CARD

struct NotesSuggestionCard: View {
    let skillTitle: String
    let providerLabel: String
    var proposedText: String? = nil
    var isPending = false
    var errorMessage: String? = nil
    /// The drawn width in scaled points, or the board's width when nothing narrower is asked.
    var width: CGFloat? = nil
    let onAccept: () -> Void
    let onDiscard: () -> Void
    var onRetry: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: TranscriberTheme.spacing6) {
                TranscriberIcon(.sparkle, size: rem(NotesEditorMetrics.toolbarIconSize))
                    .foregroundStyle(TranscriberTheme.textSecondary)
                Text(skillTitle)
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.suggestionTitleSize, weight: .medium))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Spacer(minLength: TranscriberTheme.spacing8)
                Text(providerLabel)
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.suggestionTitleSize, weight: .medium))
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .lineLimit(1)
            }
            .frame(height: rem(NotesEditorMetrics.suggestionHeaderHeight))

            Group {
                if isPending {
                    HStack(spacing: TranscriberTheme.spacing8) {
                        ProgressView()
                            .transcriberSpinner()
                        Text(NotesSuggestionProvider.pendingText)
                            .font(TranscriberTheme.font(size: NotesEditorMetrics.taskTextSize))
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                } else if let errorMessage {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                        HStack(spacing: TranscriberTheme.spacing6) {
                            TranscriberIcon(.warning, size: rem(NotesEditorMetrics.toolbarIconSize))
                                .foregroundStyle(TranscriberTheme.destructiveText)
                            Text(NotesSuggestionProvider.failedTitle)
                                .font(TranscriberTheme.font(size: NotesEditorMetrics.taskTextSize, weight: .medium))
                                .foregroundStyle(TranscriberTheme.textPrimary)
                        }
                        Text(errorMessage)
                            .font(TranscriberTheme.font(size: NotesEditorMetrics.taskTextSize))
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                } else if let proposedText {
                    Text(proposedText)
                        .font(TranscriberTheme.font(size: NotesEditorMetrics.suggestionBodySize))
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.top, rem(NotesEditorMetrics.suggestionGap))

            HStack(spacing: TranscriberTheme.spacing8) {
                Spacer(minLength: 0)
                Button(action: onDiscard) {
                    TranscriberButtonLabel(isPending ? "Stop" : "Discard")
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
                .buttonStyle(.transcriber(.quiet, size: .regular))
                .help(isPending ? "Stop writing this suggestion" : "Close the suggestion and keep your text")
                if errorMessage != nil, let onRetry {
                    Button(action: onRetry) { TranscriberButtonLabel("Try again") }
                        .buttonStyle(.transcriber(.secondary, size: .regular))
                        .help("Ask for the suggestion again")
                } else if proposedText != nil, !isPending {
                    Button(action: onAccept) { TranscriberButtonLabel("Accept", leading: .check) }
                        .buttonStyle(.transcriber(.primary, size: .regular))
                        .help("Put the suggestion in place of your text")
                }
            }
            .padding(.top, rem(NotesEditorMetrics.suggestionGap))
        }
        .padding(.horizontal, rem(NotesEditorMetrics.suggestionPaddingX))
        .padding(.vertical, rem(NotesEditorMetrics.suggestionPaddingY))
        .frame(width: width ?? rem(NotesEditorMetrics.suggestionCardWidth))
        .background(TranscriberTheme.backgroundRaised,
                    in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.suggestionCardCorner)))
        .overlay {
            RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.suggestionCardCorner))
                .strokeBorder(TranscriberTheme.listBorder, lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
        .transcriberElevation(.floating)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(skillTitle), \(providerLabel)")
    }
}
