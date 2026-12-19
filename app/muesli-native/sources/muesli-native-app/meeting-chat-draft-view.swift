// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Chat Draft View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import AIElementsSwift
import MuesliCore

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
        VStack(alignment: .leading, spacing: MuesliTheme.spacing16) {
            Label { Text("Edit draft") } icon: { MuesliIcon(.notePencil, size: MuesliTheme.glyphMedium) }.font(MuesliTheme.title2())
            Text("The original answer and its source references are preserved.").font(MuesliTheme.font(.caption)).foregroundStyle(MuesliTheme.textSecondary)
            TextEditor(text: $text).font(MuesliTheme.reading()).scrollContentBackground(.hidden)
                .padding(MuesliTheme.spacing12).frame(minHeight: rem(320)).background(MuesliTheme.backgroundDeep, in: RoundedRectangle(cornerRadius: MeetingChatDraftMetrics.editorCorner))
                .accessibilityLabel("Editable answer draft")
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button { onSave(text); dismiss() } label: {
                    Text("Save draft").font(MuesliTheme.captionSemibold()).padding(.horizontal, MuesliTheme.spacing12).frame(minHeight: rem(28))
                }.buttonStyle(.muesli(.primary)).keyboardShortcut("s", modifiers: .command)
            }
        }.padding(MuesliTheme.spacing24).frame(width: rem(650))
    }
}

// MARK: - MEETING CHAT DRAFT METRICS
/// Local corner radius for the editable answer draft. The theme applies the window zoom when it
/// reads a length.
private enum MeetingChatDraftMetrics {
    static var editorCorner: CGFloat { rem(10) }
}
