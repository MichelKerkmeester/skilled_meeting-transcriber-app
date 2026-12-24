// ───────────────────────────────────────────────────────────────
// MODULE: Log Content Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

/// Guards the log lines that once printed what a person writes, reads or plans. It reads the
/// source, because the lines run only with a real calendar event or a browser in front.
@Suite("Log content")
struct LogContentTests {
    /// Every log call as one text, from its name to its closing bracket, so a call written over
    /// more lines is read whole.
    private func logCalls(in file: String) throws -> [Substring] {
        logCalls(of: try String(contentsOf: sources.appendingPathComponent("native-app/\(file)"), encoding: .utf8))
    }

    private var sources: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources")
    }

    private func logCalls(of source: String) -> [Substring] {
        source.ranges(of: #/fputs\(|NSLog\(|[lL]ogger\.\w+\(/#).map { opening in
            var depth = 1
            var end = opening.upperBound
            while depth > 0, end < source.endIndex {
                if source[end] == "(" { depth += 1 }
                if source[end] == ")" { depth -= 1 }
                end = source.index(after: end)
            }
            return source[opening.lowerBound..<end]
        }
    }

    @Test("a meeting made from a calendar event is logged by its id and not by its title")
    func calendarMeetingLine() throws {
        let calls = try logCalls(in: "controller.swift")
        #expect(calls.contains { $0.contains("created meeting \\(meetingID) from calendar event") })
        #expect(calls.allSatisfy { !$0.contains("event.title") })
    }

    @Test("a context capture says whether a page address was there and not which one")
    func contextCaptureLine() throws {
        let calls = try logCalls(in: "screen-context-capture.swift").filter { $0.contains("dictation context: app=") }
        let call = try #require(calls.first)
        #expect(call.contains(#"url == nil ? "none" : "present""#))
        #expect(!call.contains("url ??"))
    }

    @Test("a notification is not logged by its title, and a calendar not by its address")
    func notificationAndCalendarLines() throws {
        let panel = try logCalls(in: "meeting-notification-controller.swift")
        #expect(!panel.isEmpty)
        #expect(panel.allSatisfy { !$0.contains("\\(title") && !$0.contains("promptID") })
        let calendar = try logCalls(in: "google-calendar-client.swift")
        #expect(!calendar.isEmpty)
        #expect(calendar.allSatisfy { !$0.contains("calendar.id") && !$0.contains("\\(calendarID") })
        #expect(calendar.allSatisfy { !$0.contains("\\(error)") && !$0.contains("localizedDescription") })
    }

    @Test("a failed calendar request is logged without the address it asked for")
    @MainActor
    func calendarNetworkFailure() throws {
        let address = try #require(URL(string: "https://www.googleapis.com/calendar/v3/calendars/person@example.com/events"))
        let offline = URLError(.notConnectedToInternet, userInfo: [NSURLErrorFailingURLErrorKey: address])
        #expect(GoogleCalendarClient.logReason(offline) == "NSURLErrorDomain -1009")
        // What the client says itself keeps its text, because that names the status only.
        #expect(GoogleCalendarClient.logReason(GoogleCalendarClientError.requestFailed("events returned 500"))
            .contains("events returned 500"))
    }

    @Test("no service client logs the answer of its service")
    func serviceAnswers() throws {
        var clients: Set<String> = []
        for folder in ["native-app", "transcriber-core"] {
            let root = sources.appendingPathComponent(folder)
            for case let file as URL in try #require(FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil))
            where file.pathExtension == "swift" {
                let source = try String(contentsOf: file, encoding: .utf8)
                // Every file that reads the status of an answer holds the answer too.
                guard source.contains("HTTPURLResponse") || source.contains("statusCode") else { continue }
                clients.insert(file.lastPathComponent)
                // No \b here, because Swift takes `body.prefix` for one word and finds no edge in it.
                for call in logCalls(of: source) {
                    #expect(!call.contains(#/\W(body|errorBody|errorData|data|payload|json)(?!\w|\.count)/#),
                            "\(file.lastPathComponent): \(call)")
                }
            }
        }
        // The search has to find the files it is about.
        #expect(clients.isSuperset(of: [
            "google-calendar-client.swift", "chatgpt-auth-manager.swift", "chatgpt-responses-client.swift",
            "meeting-summary-client.swift", "transcript-cleanup-client.swift", "mistral-transcription-client.swift",
        ]))
    }

    @Test("an error that holds the answer of a service is logged by its kind")
    func serviceErrorDescriptions() {
        let policy = ContentPrivacy()
        let answer = "Velmoor plan for person@example.com"
        let errors: [any Error] = [
            ChatGPTAuthError.tokenExchangeFailed(answer),
            ChatGPTAuthError.refreshFailed(answer),
            OpenAITranscriptionError.server(message: answer),
            MistralTranscriptionError.billing(detail: answer),
            MistralTranscriptionError.rejected(detail: answer),
        ]
        for error in errors {
            let line = policy.logDescription(error)
            #expect(!line.isEmpty)
            #expect(!line.contains("Velmoor") && !line.contains("person@example.com"), "\(line)")
            // The person still reads what the service said.
            #expect(error.localizedDescription.contains(answer))
        }
        // An error without such text keeps its own description, also when the type can hold it.
        #expect(policy.logDescription(MistralTranscriptionError.offline) == "offline")
        #expect(policy.logDescription(ChatGPTAuthError.portInUse) == "portInUse")
        #expect(policy.logDescription(OpenAITranscriptionError.timedOut) == "timedOut")
        // Privacy mode gives the type only, as before.
        policy.setEnabled(true)
        #expect(policy.logDescription(errors[2]) == "OpenAITranscriptionError")
    }

    @Test("live text during a meeting logs a failure through the one safe description")
    func liveTextFailureLine() throws {
        let calls = try logCalls(in: "meeting-streaming-partial-session.swift").filter { $0.contains("dormant after error") }
        #expect(calls.count == 1)
        #expect(calls.allSatisfy { $0.contains("ContentPrivacy.shared.logDescription(error)") })
    }

    @Test("a stopped meeting recording logs a failure through the one safe description")
    func recordingWriteFailureLine() throws {
        let calls = try logCalls(in: "meeting-recording-writer.swift").filter { $0.contains("stopped writing the recording") }
        #expect(calls.count == 1)
        #expect(calls.allSatisfy { $0.contains("ContentPrivacy.shared.logDescription(error)") })
    }

    @Test("a shown notice is logged by a tag and not by the call address or event id in its prompt id", arguments: [
        "zoom:https://example.zoom.us/j/91234567890",
        "cal:evt-fixture:meet:https://meet.google.com/pwm-txwq-txy",
        "calendar-auto-record-confirm:evt-fixture",
    ])
    @MainActor
    func shownNoticeLine(promptID: String) {
        func line(_ id: String?) -> String {
            MeetingNotificationController.panelShownLogLine(promptID: id, kind: nil, level: 1000, frame: .zero)
        }
        #expect(line(promptID).contains("prompt=\(LogTag.tag(for: promptID)) kind=prompt level=1000"))
        for part in ["example.zoom.us", "91234567890", "pwm-txwq-txy", "evt-fixture"] {
            #expect(!line(promptID).contains(part))
        }
        #expect(line(promptID) == line(promptID))
        #expect(line(nil).contains("prompt=none"))
    }

    @Test("the notice panel and the detector name one call by the same tag")
    func panelAndDetectorShareTheTag() {
        let candidate = MeetingCandidate(
            id: "zoom:https://example.zoom.us/j/91234567890", platform: .zoom, appName: "Zoom", url: nil,
            evidence: [.browserURL], startedAt: Date(), meetingTitle: nil)
        #expect(candidate.logTag == candidate.platform.rawValue + LogTag.tag(for: candidate.id))
    }
}
