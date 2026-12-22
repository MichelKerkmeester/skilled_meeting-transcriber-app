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
        case .blockImprove: return "Improve"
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
    var user: String {
        let contextLine = context.isEmpty ? "" : "\n\nSurrounding block or meeting context:\n\(context)"
        return "\(skill.instructions)\n\nText:\n\(selection)\(contextLine)"
    }
}

// MARK: - 2. PROVIDER LABEL

enum NotesSuggestionProvider {
    static let onThisMac = "Ask · On this Mac"

    /// The provider label from the existing Ask model catalog: an on-device model reads
    /// "Ask · On this Mac", every hosted provider reads "Ask · <provider>".
    static func label(config: AppConfig) -> String {
        let resolved = ChatRequestOverlay.config(base: config, session: nil)
        let provider = MeetingSummaryBackendOption.resolved(resolved.meetingSummaryBackend)
        switch provider {
        case .gemmaMLX, .ollama, .lmStudio:
            return onThisMac
        default:
            return "Ask · \(provider.label)"
        }
    }

    static func isOnDevice(_ provider: MeetingSummaryBackendOption) -> Bool {
        provider == .gemmaMLX || provider == .ollama || provider == .lmStudio
    }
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

    init(generator: NotesSuggestionGenerator? = nil) {
        self.generator = generator ?? { request, config in
            try await MeetingTextGenerationClient().generate(
                MeetingTextGenerationRequest(system: request.system, user: request.user,
                                             config: config, maxOutputTokens: 900)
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

    var errorMessage: String? {
        if case .failed(_, _, let message) = state { return message }
        return nil
    }

    var providerLabel: String { NotesSuggestionProvider.label(config: lastConfig) }

    func request(skill: NotesWritingSkill, selection: String, context: String = "",
                 blockID: UUID? = nil, range: NSRange? = nil, config: AppConfig) async {
        let request = NotesSuggestionRequest(skill: skill, selection: selection, context: context)
        let provider = NotesSuggestionProvider.label(config: config)
        lastRequest = request
        lastConfig = config
        lastBlockID = blockID
        lastRange = range
        state = .pending(skillTitle: skill.title, providerLabel: provider)
        do {
            let output = try await generator(request, config)
            let trimmed = output.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                state = .failed(skillTitle: skill.title, providerLabel: provider,
                                message: "The model returned an empty suggestion.")
                return
            }
            state = .proposed(NotesSuggestionProposal(
                skillTitle: skill.title,
                providerLabel: provider,
                originalText: selection,
                proposedText: trimmed,
                blockID: blockID,
                range: range,
                isSummaryPreview: false,
                previousNotes: nil
            ))
        } catch is CancellationError {
            state = .idle
        } catch {
            state = .failed(skillTitle: skill.title, providerLabel: provider,
                            message: error.localizedDescription)
        }
    }

    func retry() async {
        guard let request = lastRequest else { return }
        state = .idle
        let pendingState = NotesSuggestionState.pending(skillTitle: request.skill.title,
                                                        providerLabel: NotesSuggestionProvider.label(config: lastConfig))
        state = pendingState
        do {
            let output = try await generator(request, lastConfig)
            let trimmed = output.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                state = .failed(skillTitle: request.skill.title, providerLabel: pendingState.providerLabelOrEmpty,
                                message: "The model returned an empty suggestion.")
                return
            }
            state = .proposed(NotesSuggestionProposal(
                skillTitle: request.skill.title,
                providerLabel: pendingState.providerLabelOrEmpty,
                originalText: request.selection,
                proposedText: trimmed,
                blockID: lastBlockID,
                range: lastRange,
                isSummaryPreview: false,
                previousNotes: nil
            ))
        } catch {
            state = .failed(skillTitle: request.skill.title, providerLabel: pendingState.providerLabelOrEmpty,
                            message: error.localizedDescription)
        }
    }

    /// Accepts the proposal and returns it so the editor can replace only the selected text or
    /// target block in one undo step. Discarding never changes the document.
    func accept() -> NotesSuggestionProposal? {
        guard let proposal else { return nil }
        state = .idle
        return proposal
    }

    func discard() {
        state = .idle
    }

    /// Places a proposal directly in the card, used by the screenshot harness for the approved
    /// Review board without calling a model.
    func setRenderProposal(_ proposal: NotesSuggestionProposal) {
        state = .proposed(proposal)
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

private extension NotesSuggestionState {
    var providerLabelOrEmpty: String {
        switch self {
        case .pending(_, let providerLabel), .failed(_, let providerLabel, _):
            return providerLabel
        default:
            return ""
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
    let onAccept: () -> Void
    let onDiscard: () -> Void
    var onRetry: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: rem(TranscriberTheme.spacing6)) {
                TranscriberIcon(.sparkle, size: rem(NotesEditorMetrics.toolbarIconSize))
                    .foregroundStyle(TranscriberTheme.textSecondary)
                Text(skillTitle)
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.suggestionTitleSize, weight: .medium))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Spacer(minLength: rem(TranscriberTheme.spacing8))
                Text(providerLabel)
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.suggestionTitleSize, weight: .medium))
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .lineLimit(1)
            }
            .frame(height: rem(NotesEditorMetrics.suggestionHeaderHeight))

            if isPending {
                HStack(spacing: rem(TranscriberTheme.spacing8)) {
                    ProgressView()
                        .controlSize(TranscriberTheme.controlSize(.small))
                    Text("Thinking on this Mac…")
                        .font(TranscriberTheme.font(size: NotesEditorMetrics.suggestionBodySize))
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
                .padding(.top, rem(NotesEditorMetrics.suggestionGap))
            } else if let errorMessage {
                TranscriberNotice(style: .failure, presentation: .panel, title: skillTitle,
                             message: errorMessage, actionTitle: "Retry",
                             action: onRetry, help: "Retry the suggestion")
                    .padding(.top, rem(NotesEditorMetrics.suggestionGap))
            } else if let proposedText {
                Text(proposedText)
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.suggestionBodySize))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, rem(NotesEditorMetrics.suggestionGap))
            }

            if proposedText != nil && !isPending {
                HStack(spacing: rem(TranscriberTheme.spacing8)) {
                    Spacer(minLength: 0)
                    Button("Discard", action: onDiscard)
                        .buttonStyle(.transcriber(.quiet))
                        .font(TranscriberTheme.font(size: NotesEditorMetrics.suggestionTitleSize, weight: .medium))
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .frame(height: rem(NotesEditorMetrics.suggestionActionHeight))
                        .accessibilityLabel("Discard")
                    Button(action: onAccept) {
                        HStack(spacing: rem(TranscriberTheme.spacing4)) {
                            TranscriberIcon(.check, size: rem(NotesEditorMetrics.dueChipGlyphSize))
                            Text("Accept")
                                .font(TranscriberTheme.font(size: NotesEditorMetrics.suggestionTitleSize, weight: .medium))
                        }
                        .foregroundStyle(TranscriberTheme.onAccent)
                        .padding(.horizontal, rem(NotesEditorMetrics.pageActionPaddingX))
                        .frame(height: rem(NotesEditorMetrics.suggestionActionHeight))
                        .background(TranscriberTheme.accent,
                                    in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.bubbleButtonCorner)))
                    }
                    .buttonStyle(.transcriber(.quiet))
                    .accessibilityLabel("Accept")
                }
                .padding(.top, rem(NotesEditorMetrics.suggestionGap))
            }
        }
        .padding(.horizontal, rem(NotesEditorMetrics.suggestionPaddingX))
        .padding(.vertical, rem(NotesEditorMetrics.suggestionPaddingY))
        .frame(width: rem(NotesEditorMetrics.suggestionCardWidth))
        .background(TranscriberTheme.backgroundRaised,
                    in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.suggestionCardCorner)))
        .overlay {
            RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.suggestionCardCorner))
                .strokeBorder(TranscriberTheme.listBorder, lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
        .shadow(color: .black.opacity(TranscriberTheme.opacityStrong), radius: rem(18), y: rem(10))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(skillTitle), \(providerLabel)")
    }
}
