// ───────────────────────────────────────────────────────────────
// MODULE: Computer Use Question
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Stays at actual size under the main window zoom: lengths here are plain points and theme sizes
// come from `TranscriberTheme.fixed`.
import AppKit
import SwiftUI

struct ComputerUseQuestion: Codable, Equatable, Sendable {
    let question: String
    let options: [String]

    func validate() throws {
        guard !question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              (2...4).contains(options.count),
              options.allSatisfy({ !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }),
              Set(options.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }).count == options.count else {
            throw TranscriberSettings.Failure.rejected("The clarification question was invalid. Nothing was changed.")
        }
    }
}

/// Answer state belongs to the command, so switching/collapsing surfaces cannot
/// discard a partially typed answer or leave an orphaned continuation.
@MainActor
final class ComputerUseQuestionSession: ObservableObject {
    let id = UUID()
    let question: ComputerUseQuestion
    @Published var text = ""
    private var complete: ((Result<String, Error>) -> Void)?

    init(question: ComputerUseQuestion, complete: @escaping (Result<String, Error>) -> Void) {
        self.question = question
        self.complete = complete
    }

    func answer(_ value: String) {
        let value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        finish(.success(value))
    }
    func cancel() { finish(.failure(CancellationError())) }
    private func finish(_ result: Result<String, Error>) {
        let callback = complete
        complete = nil
        callback?(result)
    }
}

/// Coordinates the suspended tool call; the existing indicator owns all windows.
@MainActor
final class ComputerUseQuestionPresenter {
    private var session: ComputerUseQuestionSession?

    func ask(_ question: ComputerUseQuestion,
             present: (ComputerUseQuestionSession) -> Void,
             dismiss: @escaping () -> Void) async throws -> String {
        try question.validate()
        try Task.checkCancellation()
        cancel()
        let id = UUID()
        activeID = id
        defer { if activeID == id { activeID = nil; session = nil } }
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                let session = ComputerUseQuestionSession(question: question) { result in
                    dismiss()
                    continuation.resume(with: result)
                }
                self.session = session
                present(session)
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                guard self?.activeID == id else { return }
                self?.cancel()
            }
        }
    }
    private var activeID: UUID?
    func cancel() { session?.cancel() }
}

enum ComputerUseQuestionLayout {
    static let width: CGFloat = 440
    static let maximumHeight: CGFloat = 360
    static let padding = TranscriberTheme.fixed.spacing16
    static let gap = TranscriberTheme.fixed.spacing12
    static let headerHeight = TranscriberTheme.fixed.compactControlHeight

    /// The largest the panel may grow to on this screen.
    static func size(in available: CGRect) -> CGSize {
        CGSize(width: min(width, available.width), height: min(maximumHeight, available.height))
    }

    /// As high as the question and its answers, so two short answers leave no empty band. Longer
    /// ones scroll between the header and the field.
    @MainActor
    static func size(for question: ComputerUseQuestion, in available: CGRect) -> CGSize {
        let limit = size(in: available)
        let content = NSHostingView(rootView: ComputerUseQuestionContent(question: question, onAnswer: { _ in })
            .frame(width: max(1, limit.width - 2 * padding))
            .fixedSize(horizontal: false, vertical: true))
        // Padding, header, the answers, the field, the actions and the three gaps between them.
        let chrome = 2 * padding + headerHeight + 3 * gap + 2 * TranscriberTheme.fixed.controlHeight
        return CGSize(width: limit.width, height: min(limit.height, ceil(chrome + content.fittingSize.height)))
    }

    @MainActor
    static func floatingFrame(anchor: CGRect, in available: CGRect, question: ComputerUseQuestion? = nil) -> CGRect {
        let size = question.map { size(for: $0, in: available) } ?? size(in: available)
        return CGRect(x: min(max(anchor.midX - size.width / 2, available.minX), available.maxX - size.width),
                      y: min(max(anchor.midY - size.height / 2, available.minY), available.maxY - size.height),
                      width: size.width, height: size.height)
    }
}

/// The question and its answers as full-width rows. The panel measures the same content it draws.
struct ComputerUseQuestionContent: View {
    let question: ComputerUseQuestion
    let onAnswer: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing8) {
            Text(question.question).font(TranscriberTheme.fixed.headline())
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            ForEach(Array(question.options.enumerated()), id: \.offset) { _, option in
                Button { onAnswer(option) } label: {
                    Text(option)
                        .font(TranscriberTheme.fixed.captionMedium())
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, TranscriberTheme.fixed.spacing10)
                        .padding(.vertical, TranscriberTheme.fixed.spacing6)
                }
                .buttonStyle(.transcriber(.secondary, size: .regular))
            }
        }
        // Room for a focus ring, which the scroll area would otherwise cut.
        .padding(TranscriberTheme.fixed.spacing4)
        .padding(-TranscriberTheme.fixed.spacing4)
        .environment(\.transcriberZoomExempt, true)
    }
}

struct ComputerUseQuestionView: View {
    @ObservedObject var session: ComputerUseQuestionSession
    var notch = false
    var onCollapse: (() -> Void)? = nil
    let accent: Color
    @FocusState private var answerFocused: Bool

    private var isEmpty: Bool { session.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: ComputerUseQuestionLayout.gap) {
            HStack(spacing: TranscriberTheme.fixed.spacing6) {
                TranscriberIcon(.question, size: TranscriberTheme.fixed.glyphSmall, badge: .chat)
                    .accessibilityHidden(true)
                Text("Your answer")
                    .font(TranscriberTheme.fixed.caption())
                Spacer()
                if let onCollapse {
                    Button(action: onCollapse) {
                        TranscriberIcon(.caretUp, size: TranscriberTheme.fixed.glyphSmall)
                            .frame(width: TranscriberTheme.fixed.compactControlHeight,
                                   height: TranscriberTheme.fixed.compactControlHeight)
                    }
                    .buttonStyle(.transcriber(.quiet, size: .compact))
                    .accessibilityLabel("Collapse question")
                    .help("Collapse question")
                }
            }
            .foregroundStyle(TranscriberTheme.textSecondary)
            .frame(height: ComputerUseQuestionLayout.headerHeight)
            ScrollView {
                ComputerUseQuestionContent(question: session.question) { session.answer($0) }
                    .padding(TranscriberTheme.fixed.spacing4)
            }
            .padding(-TranscriberTheme.fixed.spacing4)
            TextField("", text: $session.text)
                .textFieldStyle(.plain)
                .focused($answerFocused)
                .onSubmit { session.answer(session.text) }
                .transcriberField("Or type your answer", value: session.text, isFocused: answerFocused)
            HStack(spacing: TranscriberTheme.fixed.spacing8) {
                Spacer()
                Button { session.cancel() } label: { TranscriberButtonLabel("Cancel") }
                    .buttonStyle(.transcriber(.quiet, size: .regular))
                    .keyboardShortcut(.cancelAction)
                Button { session.answer(session.text) } label: { TranscriberButtonLabel("Submit") }
                    .buttonStyle(.transcriber(.primary, size: .regular))
                    .disabled(isEmpty)
            }
        }
        .padding(ComputerUseQuestionLayout.padding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Self.surface(notch: notch))
        .modifier(ComputerUseQuestionEdge(underNotch: notch, accent: accent))
        .font(TranscriberTheme.fixed.body())
        .foregroundStyle(TranscriberTheme.textPrimary).tint(accent).preferredColorScheme(.dark)
        // Shared types inside the card read this to stay at actual size.
        .environment(\.transcriberZoomExempt, true)
    }

    /// Under the notch the card is the hardware black of the camera, so the two are one shape.
    /// Floating, it is a raised surface like the other floating cards.
    static func surface(notch: Bool) -> Color {
        notch ? TranscriberTheme.hardwareBlack : TranscriberTheme.backgroundRaised
    }
}

/// Under the notch the card takes the shape every panel there shares. Floating, it is a card
/// with a fine edge all round.
private struct ComputerUseQuestionEdge: ViewModifier {
    let underNotch: Bool
    let accent: Color

    func body(content: Content) -> some View {
        if underNotch {
            content.notchPanel(radius: NotchInstructionMetrics.panelRadius, accent: accent)
        } else {
            let radius = TranscriberTheme.fixed.cornerPanel
            let shape = UnevenRoundedRectangle(topLeadingRadius: radius, bottomLeadingRadius: radius,
                                               bottomTrailingRadius: radius, topTrailingRadius: radius)
            content
                .clipShape(shape)
                .overlay {
                    shape.strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.fixed.hairline)
                        .allowsHitTesting(false)
                }
        }
    }
}
