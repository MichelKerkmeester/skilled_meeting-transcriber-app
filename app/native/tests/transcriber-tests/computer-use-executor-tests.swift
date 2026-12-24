// ───────────────────────────────────────────────────────────────
// MODULE: Computer Use Executor Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Testing
@testable import TranscriberApp

@Suite("Computer Use executor", .serialized)
struct ComputerUseExecutorTests {
    @Test("failed paste dispatch returns failure and restores the clipboard")
    @MainActor
    func pasteDispatchFailure() async {
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        pasteboard.setString("original", forType: .string)
        var attempted = false
        let result = await ComputerUseToolExecutor.pasteText(
            "dictated", shortcut: .automatic, pasteboard: pasteboard,
            targetApplicationProvider: { nil },
            simulatePasteAction: { shortcut in
                attempted = true
                #expect(shortcut == .automatic)
                // Model the dispatch guard when both layout lookups lack a V mapping.
                return PasteKeyboardLayout.commandChord(for: "v", translate: { _, _ in nil }) != nil
            }
        )
        #expect(attempted)
        #expect(result.status == .failed)
        #expect(result.message == "Paste shortcut could not be dispatched. Check the keyboard layout or configured paste shortcut.")
        #expect(pasteboard.string(forType: .string) == "original")
    }

    @Test("clipboard ownership loss is reported separately from shortcut failure", arguments: [true, false])
    @MainActor
    func pasteLosesClipboardOwnership(hasAttribution: Bool) async {
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        pasteboard.setString("original", forType: .string)
        let result = await ComputerUseToolExecutor.pasteText(
            "dictated", shortcut: .automatic, pasteboard: pasteboard,
            targetApplicationProvider: {
                pasteboard.clearContents()
                pasteboard.setString("new user copy", forType: .string)
                return hasAttribution ? NSRunningApplication.current : nil
            },
            simulatePasteAction: { _ in Issue.record("Must not dispatch another owner's content"); return true }
        )
        #expect(result.status == .failed)
        #expect(result.message == "Paste was skipped because the clipboard changed. Your current clipboard contents were preserved. Try again.")
        #expect(pasteboard.string(forType: .string) == "new user copy")
    }

    @Test("successful custom paste remains executed with or without app attribution", arguments: [true, false])
    @MainActor
    func pasteDispatchSuccess(hasAttribution: Bool) async throws {
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        pasteboard.setString("original", forType: .string)
        let shortcut = PasteShortcut.custom(try #require(PasteKeyChord(keyCode: 9, modifiers: .maskControl)))
        var attempted = false
        let result = await ComputerUseToolExecutor.pasteText(
            "dictated", shortcut: shortcut, pasteboard: pasteboard,
            targetApplicationProvider: { hasAttribution ? NSRunningApplication.current : nil },
            simulatePasteAction: { received in
                attempted = true
                #expect(received == shortcut)
                #expect(pasteboard.string(forType: .string) == "dictated")
                return true
            }
        )
        #expect(attempted)
        #expect(result == .executed("Pasted text"))
        #expect(pasteboard.string(forType: .string) == "original")
    }

    @Test("empty paste fails without waiting for a callback or touching the clipboard")
    @MainActor
    func emptyPaste() async {
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        pasteboard.setString("original", forType: .string)
        let result = await ComputerUseToolExecutor.pasteText(
            "", shortcut: .automatic, pasteboard: pasteboard,
            simulatePasteAction: { _ in Issue.record("Empty input must not dispatch"); return true }
        )
        #expect(result.status == .failed)
        #expect(pasteboard.string(forType: .string) == "original")
    }

    @Test("cancelled paste returns cancelled without dispatching")
    @MainActor
    func cancelledPaste() async {
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        pasteboard.setString("original", forType: .string)
        let task = Task { @MainActor in
            withUnsafeCurrentTask { $0?.cancel() }
            return await ComputerUseToolExecutor.pasteText(
                "dictated", shortcut: .automatic, pasteboard: pasteboard,
                simulatePasteAction: { _ in Issue.record("Cancelled input must not dispatch"); return true }
            )
        }
        #expect(await task.value.status == .cancelled)
        #expect(pasteboard.string(forType: .string) == "original")
    }

    @Test("cancellation after dispatch does not report success or prevent clipboard restoration")
    @MainActor
    func cancelledAfterPasteDispatch() async throws {
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        pasteboard.setString("original", forType: .string)
        var cancelPaste: () -> Void = {}
        let task = Task { @MainActor in
            await ComputerUseToolExecutor.pasteText(
                "dictated", shortcut: .automatic, pasteboard: pasteboard,
                targetApplicationProvider: { nil },
                simulatePasteAction: { _ in
                    cancelPaste()
                    return true
                }
            )
        }
        cancelPaste = { task.cancel() }
        #expect(await task.value.status == .cancelled)
        // Restoration is owned by PasteController, independently of task cancellation.
        for _ in 0..<40 {
            if pasteboard.string(forType: .string) == "original" { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(pasteboard.string(forType: .string) == "original")
    }

    @Test("maps common app aliases to bundle identifiers")
    @MainActor
    func commonAppAliases() {
        #expect(ComputerUseExecutor.bundleIdentifierAlias(for: "Google Chrome") == "com.google.Chrome")
        #expect(ComputerUseExecutor.bundleIdentifierAlias(for: "chrome") == "com.google.Chrome")
        #expect(ComputerUseExecutor.bundleIdentifierAlias(for: "VS Code") == "com.microsoft.VSCode")
        #expect(ComputerUseExecutor.bundleIdentifierAlias(for: "tail scale") == "io.tailscale.ipn.macsys")
        #expect(ComputerUseExecutor.bundleIdentifierAlias(for: "Tailscale") == "io.tailscale.ipn.macsys")
    }

    @Test("maps spoken key names to virtual key codes")
    @MainActor
    func spokenKeyNames() {
        #expect(ComputerUseExecutor.keyCode(for: "l") == 37)
        #expect(ComputerUseExecutor.keyCode(for: "enter") == 36)
        #expect(ComputerUseExecutor.keyCode(for: "left arrow") == 123)
    }

    @Test("a punctuation key is found by its sign and by its name", arguments: [
        ("=", "equal", 24), ("+", "plus", 69), ("-", "minus", 27), ("]", "right bracket", 30), ("[", "left bracket", 33),
        ("'", "quote", 39), (";", "semicolon", 41), ("\\", "backslash", 42), (",", "comma", 43),
        ("/", "slash", 44), (".", "period", 47), ("`", "grave", 50),
    ] as [(String, String, CGKeyCode)])
    @MainActor
    func punctuationKeys(sign: String, name: String, code: CGKeyCode) {
        #expect(ComputerUseExecutor.keyCode(for: sign) == code)
        #expect(ComputerUseExecutor.keyCode(for: " \(sign) ") == code)
        #expect(ComputerUseExecutor.keyCode(for: name) == code)
    }

    @Test("maps scroll directions to CG wheel deltas")
    @MainActor
    func scrollDirectionDeltas() {
        #expect(ComputerUseToolExecutor.scrollDeltas(direction: .up, pages: 1).vertical > 0)
        #expect(ComputerUseToolExecutor.scrollDeltas(direction: .down, pages: 1).vertical < 0)
        #expect(ComputerUseToolExecutor.scrollDeltas(direction: .left, pages: 1).horizontal < 0)
        #expect(ComputerUseToolExecutor.scrollDeltas(direction: .right, pages: 1).horizontal > 0)
    }

    @Test("two clicks or the right button on an element go through the mouse and one click is a press")
    @MainActor
    func elementClickRoute() throws {
        func route(_ arguments: String) throws -> ComputerUseToolExecutor.ClickRoute {
            let call = try ComputerUsePlannerResponse.decodeNativeToolCall(name: "click_element", arguments: arguments).toolCall
            return ComputerUseToolExecutor.clickRoute(for: call)
        }
        #expect(try route(#"{"element_index":3}"#) == .press)
        #expect(try route(#"{"element_index":3,"clicks":1,"button":"left"}"#) == .press)
        #expect(try route(#"{"element_index":3,"clicks":2}"#) == .mouse(.left, count: 2))
        #expect(try route(#"{"element_index":3,"button":"right"}"#) == .mouse(.right, count: 1))
        #expect(try route(#"{"element_index":3,"clicks":9}"#) == .mouse(.left, count: 2))
    }

    @Test("element click fails stale snapshot instead of falling through")
    @MainActor
    func elementClickFailsStaleSnapshot() async {
        let registry = ComputerUseElementRegistry()
        let result = await ComputerUseToolExecutor.execute(
            ComputerUseToolCall(tool: .click, elementIndex: 9, label: "Search"),
            registry: registry
        )

        #expect(result.status == .failed)
        #expect(result.message.contains("Stale or unknown element_index 9"))
    }

    @Test("text entry with element_index 0 is checked and clicked by its element_id", arguments: [
        ComputerUseToolCall(tool: .typeText, elementID: " e7 ", elementIndex: 0, text: "Velmoor"),
        ComputerUseToolCall(tool: .pasteText, elementID: "e7", elementIndex: 0, text: "Velmoor"),
    ])
    @MainActor
    func textEntryResolvesOneElement(call: ComputerUseToolCall) async {
        // The registry is empty, so each way names the target it looked for and nothing is typed.
        let registry = ComputerUseElementRegistry()
        guard case .failure(let checked) = ComputerUseToolExecutor.elementTarget(call, registry: registry) else {
            Issue.record("The check before the press found no target")
            return
        }
        #expect(checked.contains("Stale or unknown element_id e7."))
        let result = await ComputerUseToolExecutor.execute(call, registry: registry)
        #expect(result.status == .failed)
        #expect(result.message == checked)
    }

    /// Runs the steps of a text entry with one control over the field while its app is behind another
    /// window and one once it is in front. Nothing is clicked.
    @MainActor
    private func reachField(
        behind: String, inFront: String, bringForward: ComputerUseExecutionResult? = nil
    ) async -> (stop: ComputerUseExecutionResult?, steps: [String]) {
        var steps: [String] = []
        var isInFront = false
        let stop = await ComputerUseToolExecutor.reachTextField(
            summary: "type text",
            bringForward: {
                steps.append("front")
                isInFront = true
                return bringForward
            },
            controlsUnderClick: {
                steps.append("look")
                return [.init(role: "AXButton", title: isInFront ? inFront : behind)]
            },
            click: {
                steps.append("click")
                return nil
            }
        )
        return (stop, steps)
    }

    @Test("a text entry judges what lies over its field once its app is in front")
    @MainActor
    func textEntryLooksAfterTheAppIsInFront() async {
        // A Send button of the window in front goes away with that window and must not stop the run.
        let covered = await reachField(behind: "Send", inFront: "Draft")
        #expect(covered.stop == nil)
        #expect(covered.steps == ["front", "look", "click"])
        // One that shows only once the app is in front would be pressed by the click.
        let uncovered = await reachField(behind: "Draft", inFront: "Send")
        #expect(uncovered.stop == .needsConfirmation("Confirm: type text (Send)"))
        #expect(uncovered.steps == ["front", "look"])
    }

    @Test("a text entry whose app does not come to the front looks at nothing and clicks nothing")
    @MainActor
    func textEntryStopsWithoutItsApp() async {
        let missing = await reachField(behind: "Draft", inFront: "Draft", bringForward: .failed("Could not find Velmoor"))
        #expect(missing.stop == .failed("Could not find Velmoor"))
        #expect(missing.steps == ["front"])
    }

    @Test("element_index 0 without an element_id names no element")
    @MainActor
    func zeroIndexNamesNoElement() {
        let call = ComputerUseToolCall(tool: .typeText, elementID: "", elementIndex: 0, text: "Velmoor")
        let target = ComputerUseToolExecutor.elementTarget(call, registry: ComputerUseElementRegistry())
        let namesNone = target == nil
        #expect(namesNone)
    }

    @Test("secondary action rejects stale snapshot")
    @MainActor
    func secondaryActionRejectsStaleSnapshot() async {
        let registry = ComputerUseElementRegistry()
        let result = await ComputerUseToolExecutor.execute(
            ComputerUseToolCall(tool: .performSecondaryAction, elementIndex: 9, actionName: "AXShowMenu", label: "More"),
            registry: registry
        )

        #expect(result.status == .failed)
        #expect(result.message.contains("Stale or unknown element_index 9"))
    }

    @Test("element scroll rejects stale snapshot")
    @MainActor
    func elementScrollRejectsStaleSnapshot() async {
        let registry = ComputerUseElementRegistry()
        let result = await ComputerUseToolExecutor.execute(
            ComputerUseToolCall(tool: .scroll, elementIndex: 9, direction: .down),
            registry: registry
        )

        #expect(result.status == .failed)
        #expect(result.message.contains("Stale or unknown element_index 9"))
    }

    @Test("parses browser tab Apple Events output")
    func parsesBrowserTabs() {
        let tabs = ComputerUseBrowserAutomation.parseTabs(
            output: "1\t1\ttrue\tHacker News\thttps://news.ycombinator.com/\n1\t2\tfalse\tYouTube\thttps://youtube.com/\n",
            appBundleID: "com.google.Chrome"
        )

        #expect(tabs.count == 2)
        #expect(tabs[0].windowIndex == 1)
        #expect(tabs[0].tabIndex == 1)
        #expect(tabs[0].isActive)
        #expect(tabs[1].title == "YouTube")
    }

    @Test("lists browser tabs with mocked Apple Events adapter")
    func listsBrowserTabs() async {
        ComputerUseBrowserAutomation.runAppleScriptForTests = { script in
            #expect(script.contains("application id \"com.google.Chrome\""))
            // The word `tab` is a class inside the Chrome block and gives the letters, no tab character.
            #expect(script.contains("set fieldSeparator to character id 9"))
            #expect(!script.contains("& tab &"))
            return "1\t1\ttrue\tHacker News\thttps://news.ycombinator.com/\n"
        }
        defer { ComputerUseBrowserAutomation.runAppleScriptForTests = nil }

        let result = await ComputerUseBrowserAutomation.listTabs(appBundleID: "com.google.Chrome")

        #expect(result.status == .executed)
        #expect(result.message.contains("Hacker News"))
    }

    @Test("activates browser tab with mocked Apple Events adapter")
    func activatesBrowserTab() async {
        ComputerUseBrowserAutomation.runAppleScriptForTests = { script in
            #expect(script.contains("active tab index of window 2 to 3"))
            return ""
        }
        defer { ComputerUseBrowserAutomation.runAppleScriptForTests = nil }

        let result = await ComputerUseBrowserAutomation.activateTab(appBundleID: "com.google.Chrome", windowIndex: 2, tabIndex: 3)

        #expect(result.status == .executed)
    }

    @Test("browser automation preserves cancellation")
    func browserAutomationPreservesCancellation() async {
        ComputerUseBrowserAutomation.runAppleScriptForTests = { _ in
            throw CancellationError()
        }
        defer { ComputerUseBrowserAutomation.runAppleScriptForTests = nil }

        let result = await ComputerUseBrowserAutomation.listTabs(appBundleID: "com.google.Chrome")

        #expect(result.status == .cancelled)
    }

    @Test("navigates safe URLs and rejects unsafe URLs")
    func navigatesSafeURLsAndRejectsUnsafeURLs() async {
        var capturedScript = ""
        ComputerUseBrowserAutomation.runAppleScriptForTests = { script in
            capturedScript = script
            return ""
        }
        defer { ComputerUseBrowserAutomation.runAppleScriptForTests = nil }

        let safe = await ComputerUseBrowserAutomation.navigate(
            appBundleID: "com.google.Chrome",
            windowIndex: 1,
            tabIndex: 1,
            url: "https://www.google.com/search?q=hello&hl=en"
        )
        let unsafe = await ComputerUseBrowserAutomation.navigate(
            appBundleID: "com.google.Chrome",
            windowIndex: nil,
            tabIndex: nil,
            url: "javascript:alert(1)"
        )

        #expect(safe.status == .executed)
        #expect(capturedScript.contains("https://www.google.com/search?q=hello&hl=en"))
        #expect(unsafe.status == .needsConfirmation)
    }

    @Test("navigate URL validates tab hints before targeting")
    func navigateURLValidatesTabHintsBeforeTargeting() {
        let script = ComputerUseBrowserAutomation.navigateScript(
            appBundleID: "com.google.Chrome",
            windowIndex: 1,
            tabIndex: 16,
            url: "https://www.youtube.com/results?search_query=Drake+latest+song"
        )

        #expect(script.contains("set targetTab to active tab of targetWindow"))
        #expect(script.contains("if 16 <= (count of tabs of targetWindow) then"))
        #expect(script.contains("set targetTab to tab 16 of targetWindow"))
        #expect(!script.contains("tab 16 of window 1"))
        #expect(script.contains("used active tab fallback"))
    }

    @Test("opens new browser tab with mocked Apple Events adapter")
    func opensNewBrowserTab() async {
        var capturedScript = ""
        ComputerUseBrowserAutomation.runAppleScriptForTests = { script in
            capturedScript = script
            return ""
        }
        defer { ComputerUseBrowserAutomation.runAppleScriptForTests = nil }

        let result = await ComputerUseBrowserAutomation.openNewTab(appBundleID: "com.google.Chrome")

        #expect(result.status == .executed)
        #expect(capturedScript.contains("make new tab"))
        #expect(capturedScript.contains("active tab index of front window"))
    }

    @Test("page text and DOM query use read-only JavaScript")
    func pageTextAndDOMQueryUseReadOnlyJavaScript() async {
        var scripts: [String] = []
        ComputerUseBrowserAutomation.runAppleScriptForTests = { script in
            scripts.append(script)
            return "result"
        }
        defer { ComputerUseBrowserAutomation.runAppleScriptForTests = nil }

        let text = await ComputerUseBrowserAutomation.pageText(appBundleID: "com.google.Chrome", windowIndex: 1, tabIndex: 1)
        let dom = await ComputerUseBrowserAutomation.queryDOM(
            appBundleID: "com.google.Chrome",
            windowIndex: 1,
            tabIndex: 1,
            selector: "a.storylink",
            attributes: ["href"]
        )

        #expect(text.status == .executed)
        #expect(dom.status == .executed)
        // Chrome takes the tab first. The other order does not compile, error -1723.
        #expect(scripts.allSatisfy { $0.contains("execute tab 1 of window 1 javascript \"") })
        #expect(scripts.allSatisfy { !$0.contains("execute javascript") })
        #expect(scripts[1].contains("querySelectorAll"))
    }

    @Test("a selector with slashes and quotes stays valid AppleScript text")
    func selectorIsEscapedForAppleScript() async {
        var captured = ""
        ComputerUseBrowserAutomation.runAppleScriptForTests = { script in
            captured = script
            return "[]"
        }
        defer { ComputerUseBrowserAutomation.runAppleScriptForTests = nil }

        _ = await ComputerUseBrowserAutomation.queryDOM(
            appBundleID: "com.google.Chrome", windowIndex: nil, tabIndex: nil,
            selector: #"a[href="https://example.com/"]"#, attributes: [])

        #expect(captured.contains("execute active tab of front window javascript \""))
        // A lone backslash before a slash is no AppleScript escape, error -2741.
        let withoutPairs = captured.replacingOccurrences(of: #"\\"#, with: "")
        #expect(!withoutPairs.contains(#"\/"#))
    }

    @Test("only Chrome's own refusal is shown as a missing JavaScript permission")
    func namesTheMissingPermissionOnlyWhenItIsMissing() async {
        func message(for text: String) async -> String {
            ComputerUseBrowserAutomation.runAppleScriptForTests = { _ in
                throw NSError(domain: "fixture", code: 1, userInfo: [NSLocalizedDescriptionKey: text])
            }
            defer { ComputerUseBrowserAutomation.runAppleScriptForTests = nil }
            let result = await ComputerUseBrowserAutomation.pageText(appBundleID: "com.google.Chrome", windowIndex: nil, tabIndex: nil)
            #expect(result.status == .failed)
            return result.message
        }
        let permission = "Chrome Apple Events JavaScript permission is required for browser page tools"
        #expect(await message(for: "execution error: Google Chrome got an error: Executing JavaScript through AppleScript is turned off. (12)") == permission)
        let refusal = "execution error: Google Chrome got an error: Access not allowed. (-1723)"
        #expect(await message(for: refusal) == refusal)
    }

    @Test("a page script that throws is a failure and not page text")
    func missingValueIsAFailure() async {
        ComputerUseBrowserAutomation.runAppleScriptForTests = { _ in "missing value" }
        defer { ComputerUseBrowserAutomation.runAppleScriptForTests = nil }
        let result = await ComputerUseBrowserAutomation.pageText(appBundleID: "com.google.Chrome", windowIndex: nil, tabIndex: nil)
        #expect(result.status == .failed)
    }

    @Test("a long answer on both pipes does not hang the run", .timeLimit(.minutes(1)))
    func readsBothPipesWhileTheProgramRuns() async throws {
        let output = try await ComputerUseBrowserAutomation.runProcess(
            URL(fileURLWithPath: "/bin/sh"),
            arguments: ["-c", "head -c 300000 /dev/zero | tr '\\0' e >&2; head -c 300000 /dev/zero | tr '\\0' o"])
        #expect(output.count == 300_000)
    }

    @Test("a stop ends the running program", .timeLimit(.minutes(1)))
    func stopEndsTheProgram() async {
        let task = Task {
            try await ComputerUseBrowserAutomation.runProcess(URL(fileURLWithPath: "/bin/sleep"), arguments: ["600"])
        }
        try? await Task.sleep(for: .milliseconds(200))
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}
