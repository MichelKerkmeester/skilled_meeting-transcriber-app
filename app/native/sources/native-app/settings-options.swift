// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Settings Options
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

struct MeetingDetectionAppOption: Identifiable {
    let bundleID: String
    let name: String
    let icon: String

    var id: String { bundleID }
}

enum OnDeviceCleanupModel: Identifiable {
    case gguf(PostProcessorOption)
    case gemma4(Gemma4LiteRTModel)

    var id: String {
        switch self {
        case let .gguf(option): option.id
        case let .gemma4(model): model.repoID
        }
    }

    var label: String {
        switch self {
        case let .gguf(option): option.label
        case let .gemma4(model): model.label
        }
    }

    var quilLabel: String {
        switch self {
        case let .gguf(option): option.quilLabel
        case let .gemma4(model): model.label
        }
    }

    var quilBackend: TranscriptCleanupBackendOption {
        switch self {
        case .gguf: .local
        case .gemma4: .gemma4LiteRT
        }
    }

    var quilModelID: String {
        switch self {
        case let .gguf(option): option.id
        case let .gemma4(model): model.repoID
        }
    }
}

extension TranscriberSettings {
    static let meetingDetectionAppOptions: [MeetingDetectionAppOption] = [
        MeetingDetectionAppOption(bundleID: "com.google.Chrome", name: "Chrome", icon: "globe"),
        MeetingDetectionAppOption(bundleID: "company.thebrowser.Browser", name: "Arc", icon: "globe"),
        MeetingDetectionAppOption(bundleID: "com.apple.Safari", name: "Safari", icon: "globe"),
        MeetingDetectionAppOption(bundleID: "com.microsoft.edgemac", name: "Edge", icon: "globe"),
        MeetingDetectionAppOption(bundleID: "com.brave.Browser", name: "Brave", icon: "globe"),
        MeetingDetectionAppOption(bundleID: "at.studio.AsideBrowser", name: "Aside", icon: "globe"),
        MeetingDetectionAppOption(bundleID: "com.tinyspeck.slackmacgap", name: "Slack", icon: "message.fill"),
        MeetingDetectionAppOption(bundleID: "us.zoom.xos", name: "Zoom", icon: "video.fill"),
        MeetingDetectionAppOption(bundleID: "com.microsoft.teams2", name: "Teams", icon: "person.2.fill"),
        MeetingDetectionAppOption(bundleID: "com.apple.FaceTime", name: "FaceTime", icon: "video.fill"),
        MeetingDetectionAppOption(bundleID: "net.whatsapp.WhatsApp", name: "WhatsApp", icon: "phone.fill"),
    ]
}

// MARK: - SETTINGS REVIEW COPY AND RULES
/// One permission row of the General settings page: the permission and which actions rely on it.
struct SettingsPermissionExplanation: Equatable {
    let permission: String
    let usedBy: String
}

/// The General page's plain copy: what each permission powers, what each destructive history clear
/// removes and what survives it, and the sync row led by the data type.
enum SettingsGeneralCopy {
    static let permissionExplanations: [SettingsPermissionExplanation] = [
        .init(permission: "Microphone", usedBy: "Used by Dictation, meeting recording and Quill voice edits."),
        .init(permission: "Accessibility", usedBy: "Used by Quill rewrites, dictation shortcuts and Dictionary suggestions."),
        .init(permission: "Input Monitoring", usedBy: "Used by the global dictation and meeting shortcuts."),
        .init(permission: "Screen Recording", usedBy: "Used by Screen OCR context and meeting screen recording."),
        .init(permission: "System Audio", usedBy: "Used by live meeting capture."),
        .init(permission: "Calendars", usedBy: "Used to show upcoming meetings and reminders."),
    ]

    static let syncLabel = "Sync text with iPhone or iPad"

    static let clearDictationsScope = "Deletes every saved dictation and failed recording on this Mac. Settings and dictionary words stay."
    static let clearMeetingsScope = "Deletes every saved meeting, note, transcript and retained recording on this Mac. Calendars, dictionary words and settings stay."
    static let clearDictationsConfirmation = "This permanently removes every saved dictation and failed recording. Settings and dictionary words stay. This cannot be undone."
    static let clearMeetingsConfirmation = "This permanently removes your meeting history, notes, transcripts and retained recordings. Calendars, dictionary words and settings stay. This cannot be undone."
    static let restartExplanation = "Changed access in System Settings? Restart to apply changes."
    static let clearMeetingsWhileRecording = "Stop the current meeting recording before clearing meeting history."
}

/// The Meeting summaries disclosure: the provider named with the data that may leave this Mac and
/// the current screen context state, updated live when either changes.
struct SettingsSummaryDisclosure: Equatable {
    let title: String
    let message: String
    let provider: String
    let screenContextOn: Bool
}

enum SettingsMeetingsCopy {
    static let jumpTitle = "Jump to section"
    static let mutedAppsTitle = "Muted apps"
    static let bleedThresholdExplanation = "Higher values require a closer match before a line is dropped from the transcript."
    static let configuredStatus = "Configured"
    static let configuredMeansStoredKeyOnly = "Configured means an API key is stored on this Mac."
    static let providerSectionLabel = "Meeting summaries"
    static let contextRowTitle = "App context"

    static func mutedAppsTitle(count: Int) -> String {
        count == 0 ? mutedAppsTitle : "\(mutedAppsTitle) (\(count))"
    }

    static func mutedAppsSelection(count: Int) -> String {
        count == 1 ? "1 app selected to stay quiet" : "\(count) apps selected to stay quiet"
    }

    static func bleedThresholdPercent(_ value: Double) -> String {
        "\(Int((value * 100).rounded()))%"
    }

    static func summaryDisclosure(provider: String, screenContextOn: Bool) -> SettingsSummaryDisclosure {
        SettingsSummaryDisclosure(title: "Summaries may send data to \(provider)",
                                  message: "Transcripts, notes and participant names may leave this Mac. Screen context is \(screenContextOn ? "on" : "off").",
                                  provider: provider,
                                  screenContextOn: screenContextOn)
    }

    /// The heading a Jump to section pick scrolls to, in page order.
    /// The section picked last carries the mark.
    @MainActor static func sectionActions(current: String?) -> TranscriberActionSection {
        TranscriberActionSection(id: "meetings-sections", title: "Sections", actions: jumpSections.map { section in
            TranscriberAction(id: section, title: section, symbol: "text.alignleft",
                              mark: section == current ? .on : .none)
        })
    }

    static let jumpSections = ["Transcription", "Meeting context", "Meeting summaries", "Meeting notes", "Recording", "Auto export", "Meeting notifications", "Calendars", "Advanced"]

    /// Keyboard movement inside the Meetings jump panel, clamped at both ends.
    static func jumpMoved(from index: Int, by delta: Int) -> Int {
        min(max(index + delta, 0), jumpSections.count - 1)
    }

    static func jumpAnchor(forSection section: String) -> String {
        SettingsSearchIndex.anchor(section)
    }
}

/// The Dictation page's locked values and formatting copy.
enum SettingsDictationCopy {
    static let providerPanelAnnouncement = "Model updated to match the selected provider."
    static let lockedModelRoute = "Change this model in Models."
    static let handsFreeRequirement = "Hands-free preview needs a downloaded Parakeet or Whisper model and Buffered Live Dictation on."
    static let appFormattingExplanation = "Punctuation, capitalization and browser formatting rules apply to the apps listed here."
    static let addAppTitle = "Add app"
    static let screenOCRPrerequisite = "Grant Screen Recording to add frontmost-window OCR text."

    static func lockedValueReason(isLocked: Bool, modelRoute: String = lockedModelRoute) -> String? {
        isLocked ? modelRoute : nil
    }
}

/// The Appearance page's wrapping icon grid, shared hover-shortcut availability rule and margins.
struct SettingsHoverShortcutAvailability: Equatable {
    let isAvailable: Bool
    let reason: String?
}

enum SettingsAppearanceCopy {
    static let iconGridColumns = 6
    static let keepVisibleOffReason = "Turn on Keep visible when idle first."

    /// One availability rule for the hover-shortcut switch in the form and in settings search.
    static func hoverShortcutAvailability(floatingIndicatorOn: Bool) -> SettingsHoverShortcutAvailability {
        floatingIndicatorOn
            ? SettingsHoverShortcutAvailability(isAvailable: true, reason: nil)
            : SettingsHoverShortcutAvailability(isAvailable: false, reason: keepVisibleOffReason)
    }
}

/// The Experimental page's readiness grouping and prerequisites.
enum SettingsExperimentalCopy {
    static let alternativeSetupTitle = "Alternative setup"
    static let quillPrerequisite = "Download the Quill writing model in Models to use Quill."
    static let cotypistPrerequisite = "Cotypist is available only when its input method is installed."

    /// What the planner needs before it can run, under its provider row.
    static func plannerReadiness(isLocal: Bool, localModelReady: Bool, isSignedIn: Bool) -> String {
        if isLocal { return localModelReady ? "Ready" : "Needs a local model" }
        return isSignedIn ? "Ready" : "Sign in to ChatGPT to use the planner"
    }

    static func prerequisiteReason(feature: String, isAvailable: Bool) -> String? {
        guard !isAvailable else { return nil }
        return feature == "Quill" ? quillPrerequisite : cotypistPrerequisite
    }
}
