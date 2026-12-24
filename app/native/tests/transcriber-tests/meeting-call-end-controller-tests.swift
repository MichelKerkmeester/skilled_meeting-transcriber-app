// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Call End Controller Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Meeting call end controller handling")
@MainActor
struct MeetingCallEndControllerTests {
    private func makeController() throws -> (TranscriberController, URL) {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("call-end-controller-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: directory.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store,
            configStore: makeTestConfigStore(supportDirectory: directory)
        )
        controller.testingCallEndRecordingActive = true
        return (controller, directory)
    }

    private func endedReason(
        source: MeetingCallEndSource = .meetBrowser,
        sourceClass: MeetingEndSourceClass = .unreliable,
        signal: MeetingEndSignalKind = .assertionClear,
        corroborating: MeetingEndSignalKind? = .roomGone
    ) -> MeetingEndReason {
        MeetingEndReason(
            source: source,
            sourceClass: sourceClass,
            signal: signal,
            corroboratingSignal: corroborating,
            ignoredPositiveSignals: []
        )
    }

    @Test("alive again during a countdown cancels it and closes the countdown notice")
    func aliveDuringCountdownCancelsIt() throws {
        let (controller, directory) = try makeController()
        defer { try? FileManager.default.removeItem(at: directory) }
        var stops = 0
        controller.testingOnCallEndStop = { stops += 1 }
        let rule = MeetingCallEndPolicy.defaultRule(for: .meetBrowser, trackedClientAvailable: false)
        controller.testingHandleCallEndDecision(.ended(endedReason()), rule: rule)
        #expect(controller.isCallEndCountdownActive)
        let notification = controller.testingMeetingNotification
        #expect(notification.isVisible)
        #expect(notification.currentPromptID == MeetingNotificationController.endCountdownPromptID)
        #expect(notification.callNoticeKind == .countdown)
        #expect(stops == 0)

        controller.handleCallEndAlive()
        #expect(!controller.isCallEndCountdownActive)
        #expect(!notification.isVisible)
        #expect(stops == 0)
    }

    @Test("the controller wires monitor decisions and alive callbacks to its own handlers")
    func monitorHandlersAreWired() throws {
        let (controller, directory) = try makeController()
        defer { try? FileManager.default.removeItem(at: directory) }
        var stops = 0
        controller.testingOnCallEndStop = { stops += 1 }
        controller.testingWireMeetingMonitorCallEndHandlers()
        let browserRule = MeetingCallEndPolicy.defaultRule(for: .meetBrowser, trackedClientAvailable: false)
        controller.testingMeetingMonitor.onCallEndDecided?(
            .ended(endedReason()), browserRule, .unavailable
        )
        #expect(controller.isCallEndCountdownActive)
        #expect(controller.testingMeetingNotification.currentPromptID == MeetingNotificationController.endCountdownPromptID)
        controller.testingMeetingMonitor.onCallEndAlive?()
        #expect(!controller.isCallEndCountdownActive)
        #expect(!controller.testingMeetingNotification.isVisible)
        #expect(stops == 0)

        let faceTimeRule = MeetingCallEndPolicy.defaultRule(for: .faceTime, trackedClientAvailable: false)
        controller.testingMeetingMonitor.onCallEndDecided?(
            .likely(endedReason(
                source: .faceTime,
                sourceClass: .corroborated,
                signal: .cameraClear,
                corroborating: nil
            )),
            faceTimeRule,
            .unavailable
        )
        #expect(stops == 0)
        #expect(controller.testingMeetingNotification.currentPromptID == MeetingNotificationController.callEndAdvisoryPromptID)
    }

    @Test("switching the setting off cancels a countdown and closes its notice, and on rejudges")
    func settingOffCancelsCountdownAndOnRejudges() throws {
        let (controller, directory) = try makeController()
        defer { try? FileManager.default.removeItem(at: directory) }
        var stops = 0
        controller.testingOnCallEndStop = { stops += 1 }
        let rule = MeetingCallEndPolicy.defaultRule(for: .meetBrowser, trackedClientAvailable: false)
        controller.testingHandleCallEndDecision(.ended(endedReason()), rule: rule)
        #expect(controller.isCallEndCountdownActive)
        #expect(controller.testingMeetingNotification.isVisible)

        controller.setMeetingAutoStopEnabled(false)
        #expect(!controller.config.meetingAutoStopEnabled)
        #expect(!controller.isCallEndCountdownActive)
        #expect(!controller.testingMeetingNotification.isVisible)
        #expect(stops == 0)

        controller.setMeetingAutoStopEnabled(true)
        #expect(controller.config.meetingAutoStopEnabled)
        #expect(controller.testingCallEndRejudgeCount == 1)
    }

    @Test("Keep recording closes the countdown without stopping")
    func keepRecordingClosesCountdown() throws {
        let (controller, directory) = try makeController()
        defer { try? FileManager.default.removeItem(at: directory) }
        var stops = 0
        controller.testingOnCallEndStop = { stops += 1 }
        let rule = MeetingCallEndPolicy.defaultRule(for: .meetBrowser, trackedClientAvailable: false)
        controller.testingHandleCallEndDecision(.ended(endedReason()), rule: rule)
        #expect(controller.isCallEndCountdownActive)
        controller.keepRecordingFromCallEndCountdown()
        #expect(!controller.isCallEndCountdownActive)
        #expect(!controller.testingMeetingNotification.isVisible)
        #expect(stops == 0)
    }

    @Test("every automatic stop path offers the same Undo notice")
    func everyAutomaticStopOffersUndo() throws {
        let (controller, directory) = try makeController()
        defer { try? FileManager.default.removeItem(at: directory) }
        var stops = 0
        controller.testingOnCallEndStop = { stops += 1 }
        let notification = controller.testingMeetingNotification

        let slackRule = MeetingCallEndPolicy.defaultRule(for: .slackDesktop, trackedClientAvailable: true)
        controller.testingHandleCallEndDecision(
            .ended(endedReason(source: .slackDesktop, sourceClass: .reliable, signal: .inputRelease, corroborating: nil)),
            rule: slackRule
        )
        #expect(stops == 1)
        #expect(notification.currentPromptID == MeetingNotificationController.postStopUndoPromptID)
        #expect(notification.callNoticeKind == .undo)
        #expect(notification.callNoticeModel?.title == "Meeting stopped")
        #expect(notification.callNoticeModel?.primaryActionLabel == "Undo")

        let browserRule = MeetingCallEndPolicy.defaultRule(for: .meetBrowser, trackedClientAvailable: false)
        controller.testingHandleCallEndDecision(.ended(endedReason()), rule: browserRule)
        #expect(controller.isCallEndCountdownActive)
        controller.testingCompleteCallEndCountdown()
        #expect(stops == 2)
        #expect(!controller.isCallEndCountdownActive)
        #expect(notification.currentPromptID == MeetingNotificationController.postStopUndoPromptID)
        #expect(notification.callNoticeKind == .undo)
    }

    @Test("a lost app assertion gives one notice and never counts down or stops")
    func assertionLossGivesOneNotice() throws {
        let (controller, directory) = try makeController()
        defer { try? FileManager.default.removeItem(at: directory) }
        var stops = 0
        controller.testingOnCallEndStop = { stops += 1 }
        let notification = controller.testingMeetingNotification
        controller.testingAssertionLoss()
        #expect(!controller.isCallEndCountdownActive)
        #expect(notification.currentPromptID == MeetingNotificationController.callEndAdvisoryPromptID)
        notification.closeCallEndAdvisory()
        controller.testingAssertionLoss()
        #expect(!notification.isVisible)

        // The monitor saw the same loss first, so the observer adds nothing.
        controller.handleCallEndAlive()
        let rule = MeetingCallEndPolicy.defaultRule(for: .zoomApp, trackedClientAvailable: false)
        controller.testingHandleCallEndDecision(
            .likely(endedReason(source: .zoomApp, sourceClass: .corroborated, corroborating: nil)), rule: rule)
        #expect(notification.currentPromptID == MeetingNotificationController.callEndAdvisoryPromptID)
        notification.closeCallEndAdvisory()
        controller.testingAssertionLoss()
        #expect(!notification.isVisible)

        controller.handleCallEndAlive()
        controller.testingAssertionLoss()
        #expect(notification.currentPromptID == MeetingNotificationController.callEndAdvisoryPromptID)
        controller.handleCallEndAlive()
        #expect(stops == 0)
    }

    @Test("a weaker sign withdraws a running countdown, but not one of silence")
    func likelyEndWithdrawsCountdown() throws {
        let (controller, directory) = try makeController()
        defer { try? FileManager.default.removeItem(at: directory) }
        var stops = 0
        controller.testingOnCallEndStop = { stops += 1 }
        let notification = controller.testingMeetingNotification
        let rule = MeetingCallEndPolicy.defaultRule(for: .meetBrowser, trackedClientAvailable: false)
        let likely = MeetingCallEndDecision.likely(endedReason(corroborating: nil))
        controller.testingHandleCallEndDecision(.ended(endedReason()), rule: rule)
        #expect(controller.isCallEndCountdownActive)
        controller.testingHandleCallEndDecision(likely, rule: rule)
        #expect(!controller.isCallEndCountdownActive)
        #expect(notification.currentPromptID == MeetingNotificationController.callEndAdvisoryPromptID)

        controller.testingHandleCallEndDecision(.ended(endedReason(signal: .silence, corroborating: nil)), rule: rule)
        controller.testingHandleCallEndDecision(likely, rule: rule)
        #expect(controller.isCallEndCountdownActive)
        #expect(notification.currentPromptID == MeetingNotificationController.endCountdownPromptID)
        controller.handleCallEndAlive()
        #expect(stops == 0)
    }

    @Test("a likely end gives the quiet notice and never stops or counts down")
    func likelyEndGivesNoticeOnly() throws {
        let (controller, directory) = try makeController()
        defer { try? FileManager.default.removeItem(at: directory) }
        var stops = 0
        controller.testingOnCallEndStop = { stops += 1 }
        let rule = MeetingCallEndPolicy.defaultRule(for: .faceTime, trackedClientAvailable: false)
        let reason = endedReason(
            source: .faceTime,
            sourceClass: .corroborated,
            signal: .cameraClear,
            corroborating: nil
        )
        controller.testingHandleCallEndDecision(.likely(reason), rule: rule)
        let notification = controller.testingMeetingNotification
        #expect(stops == 0)
        #expect(!controller.isCallEndCountdownActive)
        #expect(notification.isVisible)
        #expect(notification.currentPromptID == MeetingNotificationController.callEndAdvisoryPromptID)
        #expect(notification.callNoticeModel?.kind == .advisory)
        #expect(notification.callNoticeModel?.title == "The call seems to have ended")
        #expect(notification.callNoticeModel?.message == "Recording is still running.")
        #expect(notification.callNoticeModel?.line == "Recording is still running.")
        #expect(notification.callNoticeModel?.state?.tone == .warning)
        #expect(notification.callNoticeModel?.primaryActionLabel == "Stop recording")
        controller.handleCallEndAlive()
        #expect(!notification.isVisible)
    }

    @Test("with the setting off a certain end gives the quiet notice and does not stop")
    func settingOffGivesNoticeAndContinues() throws {
        let (controller, directory) = try makeController()
        defer { try? FileManager.default.removeItem(at: directory) }
        controller.setMeetingAutoStopEnabled(false)
        var stops = 0
        controller.testingOnCallEndStop = { stops += 1 }
        let rule = MeetingCallEndPolicy.defaultRule(for: .slackDesktop, trackedClientAvailable: true)
        controller.testingHandleCallEndDecision(
            .ended(endedReason(source: .slackDesktop, sourceClass: .reliable, signal: .inputRelease, corroborating: nil)),
            rule: rule
        )
        #expect(stops == 0)
        #expect(!controller.isCallEndCountdownActive)
        #expect(controller.testingMeetingNotification.currentPromptID == MeetingNotificationController.callEndAdvisoryPromptID)
    }
}
