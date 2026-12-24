// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Model Control
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The one control that names the models of a meeting and opens the list to change them. A
// surface only says how much room it has and which list it opens.
import SwiftUI

// MARK: - 1. METRICS

enum MeetingModelControlMetrics {
    /// Wide enough for a model name, its badge and its fixing action on one line, so the longest
    /// hosted name leaves the word Connect whole.
    static let panelWidth: CGFloat = 432
    static let horizontalInset: CGFloat = 8
    static let maximumNameWidth: CGFloat = 170
    /// The least of a cut name that still tells two models apart.
    static let minimumNameWidth: CGFloat = 48
}

// MARK: - 2. CONTROL

struct MeetingModelControl: View {
    enum Size: Equatable {
        /// Names both models where they fit, and the final one where they do not.
        case full
        /// Always names one model, for a card.
        case compact
        /// Names the final model in a crowded row, shorter as the room shrinks, and only shows the
        /// glyph where not even a part of the name fits.
        case fitting
        /// Names the final model whole, or up to its version, or shows only the glyph, for a bar
        /// where a cut name would say nothing.
        case wholeName
        /// Names the final model in one of the shortened forms of `fitting`, never the glyph
        /// alone, for a row that has already given up everything but its controls.
        case crowded

        /// The crowded forms stand in a dense bar or card and take its step, the others stand
        /// in a header row.
        var controlSize: TranscriberControlSize {
            switch self {
            case .compact, .wholeName, .crowded: return .compact
            case .full, .fitting: return .regular
            }
        }
    }

    let itemID: String
    let final: MeetingFinalModel
    let live: MeetingLiveModel
    let sections: [TranscriberActionSection]
    var size: Size = .full
    /// A word before the names, such as "Default".
    var prefix: String? = nil
    var onClose: (() -> Void)? = nil
    /// Runs with the presented request's id once the list is up, so the surface can tell its own
    /// menu from any other.
    var onPresent: ((UUID) -> Void)? = nil
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.transcriberZoomExempt) private var exempt
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    static func accessibilityLabel(final: MeetingFinalModel, live: MeetingLiveModel) -> String {
        "Transcription models. Live text: \(live.label). Final transcript: \(final.label)."
    }

    /// The name up to and with its version, "Nemotron 3.5" of "Nemotron 3.5 Multilingual", since the
    /// version is what tells two models of one family apart. Nil where the name carries none.
    static func nameThroughVersion(_ name: String) -> String? {
        let words = name.split(separator: " ")
        guard let version = words.lastIndex(where: { $0.contains(where: \.isNumber) }) else { return nil }
        return words[...version].joined(separator: " ")
    }

    /// "Voxtral… 3.1" of "Voxtral Small 3.1": the first word and the version, cut between words so
    /// no word of a crowded chip is cut inside. Nil where nothing stands between the two.
    static func nameCutAtWords(_ name: String) -> String? {
        let words = name.split(separator: " ")
        guard let version = words.lastIndex(where: { $0.contains(where: \.isNumber) }), version > 1 else { return nil }
        return "\(words[0])… \(words[version])"
    }

    /// Names both models, for a control too narrow to show them.
    static func help(final: MeetingFinalModel, live: MeetingLiveModel) -> String {
        "Final transcript: \(final.label). Live text: \(live.label). Click to choose."
    }

    var body: some View {
        TranscriberMenuTrigger(
            itemID: itemID, title: Self.accessibilityLabel(final: final, live: live), sections: sections,
            keepsSectionTitles: true, placeholder: "Search models…", width: MeetingModelControlMetrics.panelWidth,
            queryLabel: "Search models", emptyMessage: "No matching models",
            help: Self.help(final: final, live: live), variant: .listWithField, onClose: onClose,
            onPresent: onPresent
        ) {
            chip
        }
    }

    private var chip: some View {
        HStack(spacing: m.spacing4) {
            TranscriberStoredIcon(symbol: final.isHosted || live.isHosted ? "cloud" : "waveform", size: m.glyphSmall)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .accessibilityHidden(true)
            names
                .font(m.captionMedium())
                .foregroundStyle(isEnabled ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary)
                .lineLimit(1)
                .truncationMode(.tail)
            TranscriberIcon(.caretDown, size: m.glyphSmall)
                .foregroundStyle(TranscriberTheme.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, m.rem(MeetingModelControlMetrics.horizontalInset))
        .frame(height: m.rem(size.controlSize.height))
        .background(RoundedRectangle(cornerRadius: m.cornerSmall).fill(TranscriberTheme.surfacePrimary))
        .overlay {
            RoundedRectangle(cornerRadius: m.cornerSmall)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var names: some View {
        switch size {
        case .compact:
            Text(oneName).frame(maxWidth: m.rem(MeetingModelControlMetrics.maximumNameWidth), alignment: .leading)
                .fixedSize(horizontal: true, vertical: false)
        case .fitting:
            ViewThatFits(in: .horizontal) {
                Text(oneName).fixedSize()
                Text(final.label).fixedSize()
                shortenedName
                if let cut = Self.nameCutAtWords(final.label) {
                    Text(cut).fixedSize()
                } else {
                    // A name with a version is cut in its middle, so the cut never takes the version.
                    Text(versionedName ?? final.label)
                        .truncationMode(versionedName == nil ? .tail : .middle)
                        .frame(minWidth: m.rem(MeetingModelControlMetrics.minimumNameWidth),
                               idealWidth: m.rem(MeetingModelControlMetrics.minimumNameWidth), alignment: .leading)
                }
                Color.clear.frame(width: 0, height: 0)
            }
        case .wholeName:
            ViewThatFits(in: .horizontal) {
                Text(oneName).fixedSize()
                shortenedName
                Color.clear.frame(width: 0, height: 0)
            }
        case .crowded:
            // One form, not a choice by room: the row that draws this chip measures it at its
            // ideal width, which a list of forms would answer with the longest one.
            if let versionedName, versionedName != final.label {
                shortenedName
            } else if let cut = Self.nameCutAtWords(final.label) {
                Text(cut).fixedSize()
            } else if versionedName != nil {
                Text(final.label).fixedSize()
            } else {
                Text(final.label)
                    .frame(minWidth: m.rem(MeetingModelControlMetrics.minimumNameWidth),
                           idealWidth: m.rem(MeetingModelControlMetrics.minimumNameWidth), alignment: .leading)
            }
        case .full:
            ViewThatFits(in: .horizontal) {
                Text(bothNames).fixedSize()
                Text(oneName).fixedSize()
                shortenedName
                Text(oneName)
            }
        }
    }

    private var versionedName: String? { Self.nameThroughVersion(final.label) }

    /// The name without the words after its version, only where there are any.
    @ViewBuilder
    private var shortenedName: some View {
        if let versionedName, versionedName != final.label {
            Text(versionedName).fixedSize()
        }
    }

    private var oneName: String { [prefix, final.label].compactMap { $0 }.joined(separator: ": ") }

    private var bothNames: String {
        "Live: \(live.label) · Final: \(final.label)"
    }
}
