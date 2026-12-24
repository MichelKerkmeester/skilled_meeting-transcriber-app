// ───────────────────────────────────────────────────────────────
// MODULE: People Voice Pieces
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The small pieces the People page draws for voices: the sample bars of the Voice cell, the pane
// column and facts the Models pane borrows, the line box of the approved mockup, the Forget all
// voices button and the words of its confirmations.
// MARK: - 1. IMPORTS
import SwiftUI
import TranscriberCore

// MARK: - 2. SAMPLE PIECES
/// The sample as a small waveform: 2 point bars of uneven height every 5 points. It stays a
/// drawing of a clip and carries no measured level.
struct PeopleSampleBars: View {
    /// True while the sample plays, which brightens the bars.
    var isPlaying = false
    /// The bar heights as parts of the strip, repeated along its width.
    static let pattern: [CGFloat] = [0.4, 0.75, 0.55, 1, 0.65, 0.85, 0.35]

    var body: some View {
        Canvas { context, size in
            let bar = PersonVoiceDetailMetrics.waveBarWidth, pitch = PersonVoiceDetailMetrics.waveBarPitch
            var x: CGFloat = 0
            var index = 0
            let ink = isPlaying ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary
            while x + bar <= size.width {
                let height = size.height * Self.pattern[index % Self.pattern.count]
                context.fill(Path(CGRect(x: x, y: (size.height - height) / 2, width: bar, height: height)), with: .color(ink))
                x += pitch
                index += 1
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: PersonVoiceDetailMetrics.sampleStripCorner))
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
                .padding(.horizontal, PersonVoiceDetailMetrics.paneHorizontalInset)
                .padding(.vertical, TranscriberTheme.spacing16)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(TranscriberTheme.backgroundBase)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Details")
    }
}

/// The facts between two hairlines: an 80 point gray label column and the values beside it.
struct PeoplePaneFacts: View {
    let rows: [(String, String)]

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
            ForEach(rows, id: \.0) { label, value in
                HStack(alignment: .firstTextBaseline, spacing: PersonVoiceDetailMetrics.factLabelSpacing) {
                    Text(label)
                        .foregroundStyle(TranscriberTheme.listAsh)
                        .frame(width: PersonVoiceDetailMetrics.dateColumnWidth, alignment: .leading)
                    Text(value)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(TranscriberTheme.caption())
                .paneLineBox(12)
                .accessibilityElement(children: .combine)
            }
        }
        // The hairlines are drawn inside the frame, so the padding adds their 1 point to the mockup's 12.
        .padding(.vertical, PersonVoiceDetailMetrics.factsVerticalInset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .top) { Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1) }
        .padding(.vertical, TranscriberTheme.spacing12)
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
            .buttonStyle(.transcriber(.destructive))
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

// MARK: - 6. PEOPLE VOICE DETAIL METRICS
/// Local lengths for the voice detail pieces. The theme applies the window zoom when it reads a
/// length.
private enum PersonVoiceDetailMetrics {
    static var waveBarWidth: CGFloat { rem(2) }
    static var waveBarPitch: CGFloat { rem(5) }
    static var dateColumnWidth: CGFloat { rem(80) }
    static var sampleStripCorner: CGFloat { rem(3) }
    static var paneHorizontalInset: CGFloat { rem(18) }
    static var factLabelSpacing: CGFloat { rem(10) }
    static var factsVerticalInset: CGFloat { rem(13) }
}

/// The words of the People confirmations, shared by the buttons and the action panel.
enum PeopleConfirmations {
    static let forgetAllMessage = "Deletes every stored voice sample, automatic speaker name and rejection on this Mac. Names you confirmed, meetings, people and transcripts stay."
    static let forgetVoiceMessage = "Deletes every stored voice sample of this person and the automatic speaker names and rejections that came with them. Names you confirmed and transcripts stay as they are."
    static let deleteSampleMessage = "The meeting and its transcript stay as they are."
}
