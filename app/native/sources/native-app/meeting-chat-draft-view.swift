// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Chat Draft View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import TranscriberCore

struct MeetingChatDraftView: View {
    let turn: MeetingChatTurn
    let onSave: (String) -> Void
    @State private var text: String
    @Environment(\.dismiss) private var dismiss
    init(turn: MeetingChatTurn, onSave: @escaping (String) -> Void) {
        self.turn = turn; self.onSave = onSave
        _text = State(initialValue: turn.editableDraft ?? turn.originalAnswer ?? "")
    }
    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            Label { Text("Edit draft") } icon: { TranscriberIcon(.notePencil, size: TranscriberTheme.glyphMedium) }.font(TranscriberTheme.title2())
            Text("The original answer and its source references are preserved.").font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary)
            TextEditor(text: $text).font(TranscriberTheme.reading()).scrollContentBackground(.hidden)
                .padding(TranscriberTheme.spacing12).frame(minHeight: rem(320)).background(TranscriberTheme.backgroundDeep, in: RoundedRectangle(cornerRadius: MeetingChatDraftMetrics.editorCorner))
                .accessibilityLabel("Editable answer draft")
            HStack {
                Spacer()
                Button { dismiss() } label: { TranscriberButtonLabel("Cancel") }
                    .buttonStyle(.transcriber(.quiet, size: .regular)).keyboardShortcut(.cancelAction)
                Button { onSave(text); dismiss() } label: {
                    Text("Save draft").font(TranscriberTheme.captionSemibold()).padding(.horizontal, TranscriberTheme.spacing12).frame(minHeight: TranscriberTheme.controlHeight)
                }.buttonStyle(.transcriber(.primary)).keyboardShortcut("s", modifiers: .command)
            }
        }.padding(TranscriberTheme.spacing24).frame(width: rem(650))
    }
}

// MARK: - MEETING CHAT DRAFT METRICS
/// Local corner radius for the editable answer draft. The theme applies the window zoom when it
/// reads a length.
private enum MeetingChatDraftMetrics {
    static var editorCorner: CGFloat { rem(10) }
}
