// ───────────────────────────────────────────────────────────────
// MODULE: Overlay Theme Preview
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/ThemePreviewRenderer.swift lines 5-36
import AppKit
import SwiftUI

/// Renders the present Meeting now card on a theme's artwork to a PNG for the local connector's previews. Every preview
/// draws a made-up meeting at a fixed moment, so it reads no calendar or meeting data and the
/// same theme always produces the same picture.
public enum OverlayThemePreview {
    public static let sampleTitle = "Sample meeting"
    public static let sampleAttendees = ["Alex Reed", "Jordan Lee", "Casey Morgan"]
    public static let sampleWidth: CGFloat = 640
    static let fixedNow = Date(timeIntervalSinceReferenceDate: 1_000_000)

    /// A made-up meeting, forty-two seconds out, from invented names and a fixed present.
    static func sampleCandidate() -> MeetingNowCandidate? {
        let start = fixedNow.addingTimeInterval(42)
        let attendees = sampleAttendees.enumerated().compactMap { index, name in
            CalendarAttendee(identifier: "sample-attendee-\(index)", displayName: name, emailAddress: nil)
        }
        let event = UnifiedCalendarEvent(
            id: "sample-preview-meeting",
            title: sampleTitle,
            startDate: start,
            endDate: start.addingTimeInterval(1_800),
            isAllDay: false,
            source: .eventKit,
            meetingURL: URL(string: "https://meet.example.com/sample-preview"),
            attendees: attendees
        )
        return MeetingNowLogic.candidate(events: [event], now: fixedNow, leadTime: MeetingNowLeadTime.oneMinute.seconds)
    }

    /// The overlay as it looks with the sample meeting about to start, `width` pixels wide (16:10).
    @MainActor
    public static func png(for theme: OverlayTheme, width: CGFloat = sampleWidth) -> Data? {
        guard let image = cgImage(for: theme, width: width) else { return nil }
        return NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
    }

    @MainActor
    public static func cgImage(for theme: OverlayTheme, width: CGFloat = sampleWidth) -> CGImage? {
        guard let candidate = sampleCandidate() else { return nil }
        let urgency = OverlayUrgency(start: candidate.event.startDate)
        var card = MeetingNowOverlay(
            candidate: candidate,
            defaultAction: .joinAndRecord,
            captureMode: .call,
            onAction: { _ in },
            onSelectCaptureMode: { _ in },
            onDismiss: {},
            onSnooze: {}
        )
        card.drawsCardOnly = true
        let view = ZStack {
            OverlayBackgroundView(theme: theme, quality: .still, animate: false, urgency: urgency, now: fixedNow)
            card
        }
        .environment(\.meetingNowFrozenNow, fixedNow)
        .environment(\.colorScheme, .dark)
        .environment(\.transcriberZoomExempt, true)
        .frame(width: OverlayThemePreviewMetrics.displayWidth, height: OverlayThemePreviewMetrics.displayHeight)
        let renderer = ImageRenderer(content: view)
        renderer.scale = width / 1440
        return renderer.cgImage
    }
}

// MARK: - PREVIEW METRICS
/// The display the preview draws, in points.
private enum OverlayThemePreviewMetrics {
    static let displayWidth: CGFloat = 1440
    static let displayHeight: CGFloat = 900
}
