// ───────────────────────────────────────────────────────────────
// MODULE: People Voice Pieces
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The small pieces the People page draws for voices: the sample bars of the Voice cell, the pane
// column and facts the Models pane borrows, the line box of the approved mockup, the Forget all
// voices button and the words of its confirmations.
// MARK: - 1. IMPORTS
import SwiftUI
import MuesliCore

// MARK: - 2. SAMPLE PIECES
/// The sample as Raycast draws a clip: 2 point Iron bars every 5 points in a 3 point rounded strip.
struct PeopleSampleBars: View {
    var body: some View {
        Canvas { context, size in
            let bar = rem(2), pitch = rem(5)
            var x: CGFloat = 0
            while x + bar <= size.width {
                context.fill(Path(CGRect(x: x, y: 0, width: bar, height: size.height)), with: .color(MuesliTheme.listIron))
                x += pitch
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: rem(3)))
        .accessibilityHidden(true)
    }
}

// MARK: - 3. PANE PIECES
/// The pane column: 16 points above and below, 18 on the sides, scrolling when it runs long.
struct PeoplePaneColumn<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) { content }
                .padding(.horizontal, rem(18))
                .padding(.vertical, rem(16))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(MuesliTheme.backgroundBase)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Details")
    }
}

/// The facts between two hairlines: an 80 point gray label column and the values beside it.
struct PeoplePaneFacts: View {
    let rows: [(String, String)]

    var body: some View {
        VStack(alignment: .leading, spacing: rem(6)) {
            ForEach(rows, id: \.0) { label, value in
                HStack(alignment: .firstTextBaseline, spacing: rem(10)) {
                    Text(label)
                        .foregroundStyle(MuesliTheme.listAsh)
                        .frame(width: rem(80), alignment: .leading)
                    Text(value)
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(MuesliTheme.font(size: 12))
                .paneLineBox(12)
                .accessibilityElement(children: .combine)
            }
        }
        // The hairlines are drawn inside the frame, so the padding adds their 1 point to the mockup's 12.
        .padding(.vertical, rem(13))
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .top) { Rectangle().fill(MuesliTheme.listHairline).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(MuesliTheme.listHairline).frame(height: 1) }
        .padding(.vertical, rem(12))
    }
}

// MARK: - 4. LINE BOX
extension View {
    /// The line box of the approved People mockup, which sets every line at 1.55 times its font
    /// size, so the pane's lines sit where the mockup puts them.
    func paneLineBox(_ fontSize: CGFloat) -> some View {
        frame(minHeight: rem(fontSize * 1.55))
    }
}

// MARK: - 5. FORGET ALL VOICES BUTTON

struct ForgetAllVoicesButton: View {
    let model: PeopleViewModel

    @State private var confirm = false

    /// Whether the button is off for what the page could read.
    // After a failed read the empty lists prove nothing, so the button stays usable.
    static func isDisabled(loadFailed: Bool, peopleEmpty: Bool, unnamedEmpty: Bool) -> Bool {
        !loadFailed && peopleEmpty && unnamedEmpty
    }

    var body: some View {
        Button { confirm = true } label: { PeopleActionLabel("Forget all voices") }
            .buttonStyle(.muesli(.destructive))
            .disabled(Self.isDisabled(
                loadFailed: model.loadFailed,
                peopleEmpty: model.people.isEmpty,
                unnamedEmpty: model.unnamedVoices.isEmpty
            ))
            .confirmationDialog("Forget all voices?", isPresented: $confirm) {
                Button("Forget all voices", role: .destructive) {
                    Task { await model.forgetAllVoices() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(PeopleConfirmations.forgetAllMessage)
            }
    }
}

/// The words of the People confirmations, shared by the buttons and the action panel.
enum PeopleConfirmations {
    static let forgetAllMessage = "Deletes every stored voice sample, automatic speaker name and rejection on this Mac. Names you confirmed, meetings, people and transcripts stay."
    static let forgetVoiceMessage = "Deletes every stored voice sample of this person and the automatic speaker names and rejections that came with them. Names you confirmed and transcripts stay as they are."
    static let deleteSampleMessage = "The meeting and its transcript stay as they are."
}
