// ───────────────────────────────────────────────────────────────
// MODULE: Person Voice Detail View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import MuesliCore

// MARK: - 2. PERSON VOICE DETAIL VIEW
/// The pane on the right of the People list for a person: the initials, name and when the voice was
/// last heard, the facts between two hairlines, one play line per stored sample and the meetings
/// the person took part in.
struct PersonVoiceDetailView: View {
    let person: PersonWithVoice
    let model: PeopleViewModel
    let player: SpeakerSamplePlayer
    var playbackNotes: [Int64: String] = [:]
    var onPlay: (PersonVoiceSample) -> Void = { _ in }
    var onDeleteSample: (PersonVoiceSample) -> Void = { _ in }
    var onOpenMeeting: (Int64) -> Void = { _ in }

    var body: some View {
        PeoplePaneColumn {
            PeoplePaneHeader(name: person.displayName, initialsOf: person.displayName,
                             detail: PeopleListLogic.lastHeard(person.lastHeardAt))
            PeoplePaneFacts(rows: [
                ("Samples", sampleSummary),
                ("Contact", person.namedByContacts ? "From Contacts" : "Named in \(AppIdentity.displayName)"),
            ])
            sampleLines
            if !model.meetings.isEmpty {
                Text("Meetings")
                    .font(MuesliTheme.font(size: 13, weight: .medium))
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .paneLineBox(13)
                    .padding(.bottom, rem(4))
                    .accessibilityAddTraits(.isHeader)
                ForEach(model.meetings) { meeting in
                    MuesliListRow(
                        icon: .swatch,
                        title: meeting.title,
                        accessories: meeting.date.map { [.text(PeopleListLogic.dayMonth($0))] } ?? [],
                        titleInk: MuesliTheme.textSecondary,
                        isSelected: false,
                        accessibilityHint: "Open meeting",
                        onSelect: { onOpenMeeting(meeting.id) },
                        onActivate: { onOpenMeeting(meeting.id) }
                    )
                }
            }
        }
    }

    private var sampleSummary: String {
        Self.sampleSummary(loaded: model.hasLoadedSamples, loadedCount: model.samples.count, personCount: person.sampleCount)
    }

    /// The count a list read proved, or the person's own count while no read has.
    static func sampleSummary(loaded: Bool, loadedCount: Int, personCount: Int) -> String {
        let count = loaded ? loadedCount : personCount
        return count == 1 ? "1 voice sample" : "\(count) voice samples"
    }

    // A failed read leaves the message to the page's pinned notice, and an unfinished read shows a
    // spinner, so neither state claims the person has no samples.
    @ViewBuilder
    private var sampleLines: some View {
        if !model.samples.isEmpty {
            ForEach(model.samples) { sample in
                VStack(alignment: .leading, spacing: rem(4)) {
                    PeopleSampleLine(sample: sample, isPlaying: player.playingSampleID == sample.id,
                                     onPlay: { onPlay(sample) })
                        .muesliItemContextMenu(
                            itemID: "sample-\(sample.id)",
                            title: sample.meetingTitle,
                            sections: [MuesliActionSection(id: "sample", title: sample.meetingTitle, actions: [
                                MuesliAction(id: "delete-sample", title: "Delete sample…", symbol: "trash",
                                             role: .destructive) { onDeleteSample(sample) },
                            ])]
                        )
                    if let note = playbackNotes[sample.id] {
                        Text(note)
                            .font(MuesliTheme.caption())
                            .foregroundStyle(MuesliTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.bottom, rem(12))
            }
        } else if model.samplesFailed {
            EmptyView()
        } else if model.hasLoadedSamples {
            Text("No voice samples are stored for this person.")
                .font(MuesliTheme.font(size: 12))
                .foregroundStyle(MuesliTheme.textSecondary)
                .padding(.bottom, rem(12))
        } else {
            ProgressView()
                .controlSize(MuesliTheme.controlSize(.small))
                .accessibilityLabel("Loading voice samples")
                .padding(.bottom, rem(12))
        }
    }
}

// MARK: - 3. UNNAMED VOICE DETAIL
/// The pane for a voice nobody has named: where it was heard and how to name it.
struct UnnamedVoiceDetailView: View {
    let voice: UnnamedVoiceRow
    var onOpenMeeting: () -> Void = {}

    var body: some View {
        PeoplePaneColumn {
            PeoplePaneHeader(name: voice.speakerLabel, initialsOf: "?",
                             detail: "Heard \(PeopleListLogic.dayMonth(voice.createdAt))")
            PeoplePaneFacts(rows: [("Meeting", voice.meetingTitle), ("Name", "Not named yet")])
            Text("Open the meeting and use Who is this on \(voice.speakerLabel). Voice memory then keeps a sample to recognize that person later.")
                .font(MuesliTheme.font(size: 12))
                .foregroundStyle(MuesliTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, rem(12))
            Button(action: onOpenMeeting) { PeopleSmallButtonLabel(title: "Open meeting") }
                .buttonStyle(.plain)
        }
    }
}

// MARK: - 4. PANE PIECES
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

/// Initials in a 36 point circle beside the name at 15 points and one gray line under it.
struct PeoplePaneHeader: View {
    let name: String
    let initialsOf: String
    let detail: String

    var body: some View {
        HStack(alignment: .center, spacing: rem(10)) {
            MuesliListAvatar(name: initialsOf, size: 36, fontSize: 12)
            VStack(alignment: .leading, spacing: 0) {
                Text(name)
                    .font(MuesliTheme.font(size: 15, weight: .semibold))
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .lineLimit(2)
                    .paneLineBox(15)
                    .padding(.bottom, rem(4))
                    .accessibilityAddTraits(.isHeader)
                Text(detail)
                    .font(MuesliTheme.font(size: 12))
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .lineLimit(1)
                    .paneLineBox(12)
            }
        }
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

/// One stored sample as a line: the Play button, the sample drawn as bars and its length.
struct PeopleSampleLine: View {
    let sample: PersonVoiceSample
    let isPlaying: Bool
    let onPlay: () -> Void

    var body: some View {
        HStack(spacing: rem(8)) {
            Button(action: onPlay) {
                PeopleSmallButtonLabel(title: isPlaying ? "Stop" : "Play", symbol: isPlaying ? "stop.fill" : "play.fill")
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isPlaying ? "Stop sample from \(sample.meetingTitle)" : "Play sample from \(sample.meetingTitle)")
            PeopleSampleBars()
                .frame(maxWidth: .infinity)
                .frame(height: rem(18))
            Text(PeopleListLogic.sampleLength(sample))
                .font(MuesliTheme.font(size: 13))
                .paneLineBox(13)
                .monospacedDigit()
                .foregroundStyle(MuesliTheme.listAsh)
        }
        .help("\(sample.speakerLabel) in \(sample.meetingTitle)")
    }
}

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

/// A small secondary button: 11.5 point label, Graphite fill, Slate edge, 6 point radius, 3 by 9
/// points of padding inside a 1 point edge and the inset top highlight of the secondary buttons.
struct PeopleSmallButtonLabel: View {
    let title: String
    var symbol: String? = nil

    var body: some View {
        HStack(spacing: rem(4)) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: rem(9), weight: .bold))
                    .accessibilityHidden(true)
            }
            Text(title)
                .font(MuesliTheme.font(size: 11.5))
                .paneLineBox(11.5)
        }
        .foregroundStyle(MuesliTheme.textPrimary)
        // The edge is drawn inside the frame, so the padding adds its 1 point to the mockup's 3 by 9.
        .padding(.horizontal, rem(10))
        .padding(.vertical, rem(4))
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: rem(6))
                    .fill(Color.white.opacity(MuesliControlDepth.highlightOpacity(.edge, increasedContrast: false)))
                RoundedRectangle(cornerRadius: rem(6))
                    .fill(MuesliTheme.surfacePrimary)
                    .padding(.top, MuesliControlDepth.lipHeight)
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: rem(6))
                .strokeBorder(MuesliTheme.listBorder, lineWidth: 1)
        }
        .contentShape(Rectangle())
    }
}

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
