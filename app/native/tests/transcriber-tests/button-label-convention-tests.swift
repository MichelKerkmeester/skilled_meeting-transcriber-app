// ───────────────────────────────────────────────────────────────
// MODULE: Button Label Convention Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

/// A button style draws its fill and edge at the bounds of the label, so `Button("text")` with a
/// filled or bordered style puts the word against the edge. Such a button takes
/// `TranscriberButtonLabel`. No file is excused.
extension DesignSystemAtomTests {
    /// The line numbers of every `Button("...")` whose own modifiers give it a filled or bordered
    /// app style. The block of a button runs to its closing brace and the modifiers that follow.
    static func bareTextButtonLines(in source: String) -> [Int] {
        let filled = #"\.buttonStyle\(\.transcriber\([^\n]*?\.(primary|recording|secondary|raised|tinted|destructive|destructiveTinted)\b"#
        let lines = source.components(separatedBy: "\n")
        var found: [Int] = []
        for (index, line) in lines.enumerated() {
            guard !line.trimmingCharacters(in: .whitespaces).hasPrefix("//"),
                  let start = line.range(of: #"(^|[^A-Za-z0-9_.])Button\(""#, options: .regularExpression)
            else { continue }
            var depth = 0
            var block: [String] = []
            var text = String(line[start.lowerBound...])
            var cursor = index
            while true {
                block.append(text)
                for character in text {
                    if character == "(" || character == "{" { depth += 1 }
                    if character == ")" || character == "}" { depth -= 1 }
                }
                let next = cursor + 1 < lines.count ? lines[cursor + 1].trimmingCharacters(in: .whitespaces) : ""
                if depth <= 0 && !next.hasPrefix(".") { break }
                cursor += 1
                if cursor >= lines.count || cursor - index > 40 { break }
                text = lines[cursor]
            }
            if block.joined(separator: "\n").range(of: filled, options: .regularExpression) != nil {
                found.append(index + 1)
            }
        }
        return found
    }

    @Test("a filled or bordered text button takes the padded label")
    func filledTextButtonsArePadded() throws {
        let sources = try DesignSystemConventionTests.mainWindowSources()
        var findings: [String] = []
        for (file, source) in sources.sorted(by: { $0.key < $1.key }) {
            let lines = Self.bareTextButtonLines(in: source)
            if !lines.isEmpty { findings.append("\(file) at \(lines)") }
        }
        #expect(findings.isEmpty, "\(findings.joined(separator: "; "))")
    }

    @Test("the padded button checker finds a planted bare button and passes a padded one")
    func bareTextButtonCheckerWorks() {
        let planted = """
        Button("Save") { save() }
            .buttonStyle(.transcriber(.primary))
        Button("Cancel", role: .cancel) {
            dismiss()
        }
        .keyboardShortcut(.cancelAction)
        .buttonStyle(.transcriber(.secondary, size: .compact))
        """
        #expect(Self.bareTextButtonLines(in: planted) == [1, 3])
        let fine = """
        Button("Done") { done() }
            .buttonStyle(.transcriber(.quiet))
        Button(action: save) { TranscriberButtonLabel("Save") }
            .buttonStyle(.transcriber(.primary))
        Button("Menu item") { pick() }
        """
        #expect(Self.bareTextButtonLines(in: fine).isEmpty)
    }

    /// Guards a disabled Forward that drew a filled box beside a bare, working Back.
    @Test("both history controls draw a disabled chevron without a plate")
    func historyChevronsAreBare() throws {
        #expect(TranscriberButtonStyle(kind: .quiet).disabledPlate)
        #expect(TranscriberIconButtonStyle().disabledPlate)
        for path in ["design-system/molecules/pane-header.swift", "design-system/organisms/path-bar.swift"] {
            let source = try String(contentsOf: Self.appSourcesURL.appendingPathComponent(path), encoding: .utf8)
            #expect(source.contains(".buttonStyle(.transcriber(.quiet, disabledPlate: false))"), "\(path)")
        }
    }

    /// Guards recovery and close buttons whose words stayed 13 pixels beside 18 pixel text.
    @Test("the padded label takes the type of its size, and a recovery action reaches 28 points")
    func buttonLabelTypeAndHitArea() throws {
        let source = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/button-style.swift"), encoding: .utf8)
        // Only a font named on the label wins over the size. The style hands its size down.
        #expect(source.contains(".font(font ?? size.font(m))"))
        #expect(source.contains(".environment(\\.transcriberButtonSize, size)"))
        #expect(TranscriberButtonLabel.resolvedSize(nil, buttonSize: .compact) == .compact)
        #expect(TranscriberButtonLabel.resolvedSize(.large, buttonSize: .compact) == .large)
        #expect(TranscriberButtonLabel.resolvedSize(nil, buttonSize: nil) == .regular)
        #expect(source.contains("m.rem(size.sidePadding)"))
        #expect(TranscriberButtonStyle.hitOutset(size: .compact, extendsHitArea: true) == 3)
        #expect(TranscriberButtonStyle.hitOutset(size: .regular, extendsHitArea: true) == 0)
        // A compact button reaches the hit floor on its own and draws no larger.
        #expect(TranscriberButtonStyle.hitOutset(size: .compact, extendsHitArea: false) == 1)
        #expect(TranscriberButtonStyle.hitOutset(size: .regular, extendsHitArea: false) == 0)
        #expect(TranscriberButtonStyle.hitOutset(size: nil, extendsHitArea: false) == 0)
        #expect(TranscriberButtonLabel("Save").trailing == nil)
    }

    /// Guards compact buttons that drew regular type and sides, and two onboarding buttons that
    /// took the body font set on the whole page.
    @Test("the padded label takes the size of its button style and no font of a container")
    @MainActor
    func buttonLabelFollowsItsStyle() {
        func width(_ view: some View) -> CGFloat {
            NSHostingView(rootView: view.fixedSize()).fittingSize.width
        }
        let unnamed = Button {} label: { TranscriberButtonLabel("Save changes") }
            .buttonStyle(.transcriber(.secondary, size: .compact))
        let named = Button {} label: { TranscriberButtonLabel("Save changes", size: .compact) }
            .buttonStyle(.transcriber(.secondary, size: .compact))
        let chosen = Button {} label: { TranscriberButtonLabel("Save changes", font: .system(size: 30)) }
            .buttonStyle(.transcriber(.secondary, size: .compact))
        let compact = width(named)
        let handedDown = width(unnamed)
        let inContainer = width(VStack { unnamed }.font(.system(size: 30)))
        let ownFont = width(chosen)
        #expect(handedDown == compact)
        #expect(inContainer == compact)
        #expect(ownFont > compact)
    }
}
