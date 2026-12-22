// ───────────────────────────────────────────────────────────────
// MODULE: Accessibility Permission Guide Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import CoreGraphics
import Foundation
import Testing
@testable import TranscriberApp

@Suite("Accessibility permission guide")
struct AccessibilityPermissionGuideTests {
    @Test("lays out a compact guide inside the System Settings content area")
    func layoutFitsSettingsContent() throws {
        let settingsWindow = CGRect(x: 100, y: 80, width: 1_000, height: 800)
        let frames = try #require(AccessibilityPermissionGuideLayout.frames(for: settingsWindow))

        #expect(settingsWindow.contains(frames.guide))
        #expect(frames.guide.contains(frames.dragSource))
        #expect(frames.guide.contains(frames.postDropGuide))
        #expect(settingsWindow.contains(frames.permissionListDropRegion))
        #expect(!frames.guide.intersects(frames.permissionListDropRegion))
        #expect(frames.permissionListDropRegion.height > frames.dragSource.height)
        #expect(frames.guide.height == 128)
        #expect(frames.guide.width <= 640)
        #expect(frames.dragSource.height == 70)
        #expect(frames.dragSource.minY - frames.guide.minY == 12)
        #expect(frames.guide.minX > settingsWindow.minX + 250)
        #expect(frames.dragDirection == .up)
    }

    @Test("recognizes only likely drop attempts in the active System Settings permission region")
    func validatesLikelyPermissionListDropAttempt() throws {
        let settingsWindow = CGRect(x: 100, y: 80, width: 1_000, height: 800)
        let frames = try #require(AccessibilityPermissionGuideLayout.frames(for: settingsWindow))
        let targetPoint = CGPoint(
            x: frames.permissionListDropRegion.midX,
            y: frames.permissionListDropRegion.midY
        )

        #expect(AccessibilityPermissionGuideDropPolicy.isLikelyPermissionListDropAttempt(
            operationAccepted: true,
            dropPoint: targetPoint,
            frontmostBundleID: AccessibilityPermissionGuidePresentationPolicy.systemSettingsBundleID,
            settingsWindow: settingsWindow
        ))
        #expect(!AccessibilityPermissionGuideDropPolicy.isLikelyPermissionListDropAttempt(
            operationAccepted: false,
            dropPoint: targetPoint,
            frontmostBundleID: AccessibilityPermissionGuidePresentationPolicy.systemSettingsBundleID,
            settingsWindow: settingsWindow
        ))
        #expect(!AccessibilityPermissionGuideDropPolicy.isLikelyPermissionListDropAttempt(
            operationAccepted: true,
            dropPoint: CGPoint(x: frames.dragSource.midX, y: frames.dragSource.midY),
            frontmostBundleID: AccessibilityPermissionGuidePresentationPolicy.systemSettingsBundleID,
            settingsWindow: settingsWindow
        ))
        #expect(!AccessibilityPermissionGuideDropPolicy.isLikelyPermissionListDropAttempt(
            operationAccepted: true,
            dropPoint: targetPoint,
            frontmostBundleID: "com.apple.finder",
            settingsWindow: settingsWindow
        ))
    }

    @Test("an accepted drop attempt does not claim that TranscriberDevB was added")
    func attemptedDropCopyIsNonDefinitive() {
        #expect(AccessibilityPermissionGuideCopy.attemptedDropTitle(appName: "TranscriberDevB") == "Turn TranscriberDevB on")
        #expect(AccessibilityPermissionGuideCopy.attemptedDropDetail == "If it appears above, turn on its switch")
    }

    @Test("restores the drag source after an ungranted drop attempt")
    func restoresDragSourceAfterFailedDropAttempt() {
        let start = Date(timeIntervalSinceReferenceDate: 1_000)
        let deadline = AccessibilityPermissionGuideRetryPolicy.retryDeadline(startingAt: start)

        #expect(AccessibilityPermissionGuideRetryPolicy.permissionCheckInterval == 0.5)
        #expect(AccessibilityPermissionGuideRetryPolicy.attemptedDropRetryWindow == 10)
        #expect(deadline == start.addingTimeInterval(10))
        #expect(!AccessibilityPermissionGuideRetryPolicy.shouldRestoreDragSource(
            didAttemptDrop: true,
            isGranted: false,
            retryDeadline: deadline,
            now: start.addingTimeInterval(9.999),
            isTranscriberFrontmost: false
        ))
        #expect(AccessibilityPermissionGuideRetryPolicy.shouldRestoreDragSource(
            didAttemptDrop: true,
            isGranted: false,
            retryDeadline: deadline,
            now: deadline,
            isTranscriberFrontmost: false
        ))
        #expect(AccessibilityPermissionGuideRetryPolicy.shouldRestoreDragSource(
            didAttemptDrop: true,
            isGranted: false,
            retryDeadline: deadline,
            now: start,
            isTranscriberFrontmost: true
        ))
        #expect(!AccessibilityPermissionGuideRetryPolicy.shouldRestoreDragSource(
            didAttemptDrop: true,
            isGranted: true,
            retryDeadline: deadline,
            now: deadline,
            isTranscriberFrontmost: true
        ))
        #expect(!AccessibilityPermissionGuideRetryPolicy.shouldRestoreDragSource(
            didAttemptDrop: false,
            isGranted: false,
            retryDeadline: deadline,
            now: deadline,
            isTranscriberFrontmost: false
        ))
        #expect(!AccessibilityPermissionGuideRetryPolicy.shouldRestoreDragSource(
            didAttemptDrop: true,
            isGranted: false,
            retryDeadline: nil,
            now: deadline,
            isTranscriberFrontmost: false
        ))
    }

    @Test("does not present when System Settings is too small")
    func rejectsSmallSettingsWindows() {
        #expect(AccessibilityPermissionGuideLayout.frames(
            for: CGRect(x: 0, y: 0, width: 719, height: 800)
        ) == nil)
        #expect(AccessibilityPermissionGuideLayout.frames(
            for: CGRect(x: 0, y: 0, width: 900, height: 499)
        ) == nil)
    }

    @Test("presents only for an active ungranted permission request")
    func presentationPolicy() {
        let settingsBundleID = AccessibilityPermissionGuidePresentationPolicy.systemSettingsBundleID

        #expect(AccessibilityPermissionGuidePresentationPolicy.shouldShow(
            isRequested: true,
            isGranted: false,
            frontmostBundleID: settingsBundleID,
            hasSettingsWindow: true
        ))
        #expect(!AccessibilityPermissionGuidePresentationPolicy.shouldShow(
            isRequested: false,
            isGranted: false,
            frontmostBundleID: settingsBundleID,
            hasSettingsWindow: true
        ))
        #expect(!AccessibilityPermissionGuidePresentationPolicy.shouldShow(
            isRequested: true,
            isGranted: true,
            frontmostBundleID: settingsBundleID,
            hasSettingsWindow: true
        ))
        #expect(!AccessibilityPermissionGuidePresentationPolicy.shouldShow(
            isRequested: true,
            isGranted: false,
            frontmostBundleID: "com.apple.finder",
            hasSettingsWindow: true
        ))
        #expect(!AccessibilityPermissionGuidePresentationPolicy.shouldShow(
            isRequested: true,
            isGranted: false,
            frontmostBundleID: settingsBundleID,
            hasSettingsWindow: false
        ))
    }

    @Test("suppresses onboarding only while a usable System Settings guide is frontmost")
    func suppressionPolicy() {
        let settingsBundleID = AccessibilityPermissionGuidePresentationPolicy.systemSettingsBundleID
        let transcriberBundleID = "com.skilled.transcriber.dev.b"

        #expect(AccessibilityPermissionGuideSuppressionPolicy.shouldSuppressOnboarding(
            isRequested: true,
            isGranted: false,
            frontmostBundleID: settingsBundleID,
            hasUsableGuide: true
        ))
        #expect(!AccessibilityPermissionGuideSuppressionPolicy.shouldSuppressOnboarding(
            isRequested: true,
            isGranted: false,
            frontmostBundleID: settingsBundleID,
            hasUsableGuide: false
        ))
        #expect(!AccessibilityPermissionGuideSuppressionPolicy.shouldSuppressOnboarding(
            isRequested: true,
            isGranted: false,
            frontmostBundleID: "com.apple.finder",
            hasUsableGuide: false
        ))
        #expect(!AccessibilityPermissionGuideSuppressionPolicy.shouldSuppressOnboarding(
            isRequested: true,
            isGranted: false,
            frontmostBundleID: transcriberBundleID,
            hasUsableGuide: true
        ))
        #expect(!AccessibilityPermissionGuideSuppressionPolicy.shouldSuppressOnboarding(
            isRequested: true,
            isGranted: true,
            frontmostBundleID: settingsBundleID,
            hasUsableGuide: true
        ))

        #expect(AccessibilityPermissionGuideSuppressionPolicy.onboardingPresentation(
            isRequested: true,
            isGranted: false,
            frontmostBundleID: settingsBundleID,
            transcriberBundleID: transcriberBundleID,
            hasUsableGuide: true
        ) == .suppressed)
        #expect(AccessibilityPermissionGuideSuppressionPolicy.onboardingPresentation(
            isRequested: true,
            isGranted: false,
            frontmostBundleID: "com.apple.finder",
            transcriberBundleID: transcriberBundleID,
            hasUsableGuide: false
        ) == .restoredWithoutActivation)
        #expect(AccessibilityPermissionGuideSuppressionPolicy.onboardingPresentation(
            isRequested: true,
            isGranted: false,
            frontmostBundleID: transcriberBundleID,
            transcriberBundleID: transcriberBundleID,
            hasUsableGuide: false
        ) == .restoredAndActive)
        #expect(AccessibilityPermissionGuideSuppressionPolicy.onboardingPresentation(
            isRequested: true,
            isGranted: true,
            frontmostBundleID: settingsBundleID,
            transcriberBundleID: transcriberBundleID,
            hasUsableGuide: true
        ) == .restoredAndActive)
    }

    @Test("only drag-guide permissions let the guide control onboarding suppression")
    func onboardingSystemSettingsYieldPolicy() {
        #expect(OnboardingSystemSettingsYieldPolicy.behavior(for: nil) == .orderedBehind)
        #expect(OnboardingSystemSettingsYieldPolicy.behavior(for: .accessibility) == .guideControlled)
        #expect(OnboardingSystemSettingsYieldPolicy.behavior(for: .inputMonitoring) == .guideControlled)
        #expect(OnboardingSystemSettingsYieldPolicy.behavior(for: .screenRecording) == .guideControlled)
    }

    @Test("onboarding and feature recovery share all supported permission guides")
    func guidedPermissionNameMapping() {
        #expect(PermissionDragGuidePermission(permissionName: "Accessibility") == .accessibility)
        #expect(PermissionDragGuidePermission(permissionName: "Input Monitoring") == .inputMonitoring)
        #expect(PermissionDragGuidePermission(permissionName: "Screen Recording") == .screenRecording)
        #expect(PermissionDragGuidePermission(permissionName: "Screen & System Audio") == .screenRecording)
        #expect(PermissionDragGuidePermission(permissionName: "Microphone") == nil)
        #expect(FeaturePermission.screenRecording.guidePermission == .screenRecording)
        #expect(FeaturePermission.accessibility.guidePermission == .accessibility)
        #expect(FeaturePermission.inputMonitoring.guidePermission == .inputMonitoring)
        #expect(FeaturePermission.microphone.guidePermission == nil)
    }

    @Test("screen recording guidance handles existing rows and ends before restart recovery")
    func screenRecordingGuideRecovery() {
        let permission = PermissionDragGuidePermission.screenRecording
        #expect(permission.instruction(direction: .up).contains("if missing"))
        #expect(permission.instruction(direction: .down).contains("below"))
        #expect(!permission.endsOnReturn(hasPresentedGuide: false, frontmostBundleID: "Skilled Transcriber", transcriberBundleID: "Skilled Transcriber"))
        #expect(!permission.endsOnReturn(hasPresentedGuide: true, frontmostBundleID: "settings", transcriberBundleID: "Skilled Transcriber"))
        #expect(permission.endsOnReturn(hasPresentedGuide: true, frontmostBundleID: "Skilled Transcriber", transcriberBundleID: "Skilled Transcriber"))
        #expect(!permission.endsOnReturn(hasPresentedGuide: true, frontmostBundleID: nil, transcriberBundleID: nil))
        #expect(!PermissionDragGuidePermission.accessibility.endsOnReturn(
            hasPresentedGuide: true, frontmostBundleID: "Skilled Transcriber", transcriberBundleID: "Skilled Transcriber"
        ))
    }

    @Test("converts Quartz window coordinates to AppKit coordinates")
    func convertsWindowCoordinates() {
        let converted = SystemSettingsWindowGeometry.appKitFrame(
            fromQuartz: CGRect(x: 120, y: 100, width: 900, height: 700),
            primaryScreenMaxY: 1_200
        )

        #expect(converted == CGRect(x: 120, y: 400, width: 900, height: 700))
    }
}
