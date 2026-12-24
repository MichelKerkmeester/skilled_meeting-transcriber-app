// ───────────────────────────────────────────────────────────────
// MODULE: Design System Manifest Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

/// `app/design-system/components.json` is the one list of shared components: what exists, its
/// tier, its Swift type, the enum axes a designer sees as Figma variant properties and where its
/// README and HTML entries are. These checks keep Swift, the manifest and the docs in step.
///
/// Parity and the unlisted view check are enforced: every shared component carries its README
/// entry and HTML anchor, every declared type, part, model and axis exists, and a new shared
/// `Transcriber` view that the manifest does not name fails the gate.
@Suite("Design system manifest")
struct DesignSystemManifestTests {
    static let enforced = true

    // MARK: - Manifest model

    struct Manifest: Decodable {
        let components: [Component]
        let internals: [Internal]
    }

    struct Component: Decodable {
        let name: String
        let tier: Int
        let swiftType: String?
        let file: String
        let axes: [Axis]
        let slots: [String]
        let parts: [Part]
        let model: [String]
        let readme: String?
        let html: String?
    }

    struct Axis: Decodable {
        let property: String
        let swiftEnum: String?
        let swiftType: String?
        let values: [String]
    }

    struct Part: Decodable {
        let slot: String
        let swiftType: String
    }

    struct Internal: Decodable {
        let swiftType: String
        let file: String
        let reason: String
    }

    static func decode(_ data: Data) throws -> Manifest {
        try JSONDecoder().decode(Manifest.self, from: data)
    }

    // MARK: - Source reading

    /// The text between a declaration's opening brace and its matching close, or nil.
    static func body(of declaration: String, in source: String) -> Substring? {
        guard let regex = try? NSRegularExpression(pattern: declaration, options: [.anchorsMatchLines]),
              let match = regex.firstMatch(in: source, range: NSRange(source.startIndex..., in: source)),
              let start = Range(match.range, in: source),
              let open = source[start.upperBound...].firstIndex(of: "{")
        else { return nil }
        var depth = 0
        var index = open
        while index < source.endIndex {
            let ch = source[index]
            if ch == "{" { depth += 1 }
            if ch == "}" {
                depth -= 1
                if depth == 0 { return source[source.index(after: open)..<index] }
            }
            index = source.index(after: index)
        }
        return nil
    }

    static func declarationPattern(_ name: String) -> String {
        #"^\s*(?:public |internal |fileprivate |private )?(?:final |indirect )?(?:struct|enum|class) "#
            + NSRegularExpression.escapedPattern(for: name) + #"\b"#
    }

    static func declares(_ type: String, in source: String) -> Bool {
        body(of: declarationPattern(type), in: source) != nil
    }

    /// The declarations of every source read together, so one component or part does not scan
    /// the whole library again for its type.
    struct DeclarationIndex {
        let namesByFile: [String: Set<String>]
        let allNames: Set<String>
        let bodies: [String: Substring]

        func declares(_ type: String, inFile file: String) -> Bool {
            namesByFile[file]?.contains(type) == true
        }

        func declares(_ type: String) -> Bool {
            allNames.contains(type)
        }
    }

    static func declarationIndex(in sources: [String: String]) -> DeclarationIndex {
        let pattern = #"^\s*(?:public |internal |fileprivate |private )?(?:final |indirect )?(?:struct|enum|class)\s+([A-Za-z_][A-Za-z0-9_]*)"#
        let regex = try! NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines])
        var namesByFile: [String: Set<String>] = [:]
        var allNames: Set<String> = []
        var bodies: [String: Substring] = [:]
        for (file, source) in sources {
            let text = source as NSString
            for match in regex.matches(in: source, range: NSRange(location: 0, length: text.length)) {
                guard let nameRange = Range(match.range(at: 1), in: source),
                      let matchRange = Range(match.range, in: source) else { continue }
                let name = String(source[nameRange])
                guard let declarationBody = bracedBody(in: source, after: matchRange.upperBound) else { continue }
                namesByFile[file, default: []].insert(name)
                allNames.insert(name)
                if bodies[name] == nil { bodies[name] = declarationBody }
            }
        }
        return DeclarationIndex(namesByFile: namesByFile, allNames: allNames, bodies: bodies)
    }

    private static func bracedBody(in source: String, after position: String.Index) -> Substring? {
        guard let open = source[position...].firstIndex(of: "{") else { return nil }
        var depth = 0
        var index = open
        while index < source.endIndex {
            let character = source[index]
            if character == "{" { depth += 1 }
            if character == "}" {
                depth -= 1
                if depth == 0 { return source[source.index(after: open)..<index] }
            }
            index = source.index(after: index)
        }
        return nil
    }

    /// The case names of an enum, read from its top level only, so a `case .x:` inside a switch
    /// in one of its computed properties never counts. `Outer.Inner` finds a nested enum.
    static func enumCases(_ path: String, in source: String) -> [String]? {
        var scope = Substring(source)
        for name in path.split(separator: ".").map(String.init) {
            guard let inner = body(of: declarationPattern(name), in: String(scope)) else { return nil }
            scope = inner
        }
        return enumCases(in: scope)
    }

    static func enumCases(_ path: String, in index: DeclarationIndex) -> [String]? {
        let names = path.split(separator: ".").map(String.init)
        guard let first = names.first, var scope = index.bodies[first] else { return nil }
        for name in names.dropFirst() {
            guard let inner = body(of: declarationPattern(name), in: String(scope)) else { return nil }
            scope = inner
        }
        return enumCases(in: scope)
    }

    private static func enumCases(in scope: Substring) -> [String] {
        var cases: [String] = []
        var depth = 0
        for line in scope.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if depth == 0, trimmed.hasPrefix("case "), !trimmed.hasPrefix("case .") {
                var list = String(trimmed.dropFirst(5))
                // Drop associated values and raw values, then split `case a, b`.
                while let open = list.firstIndex(of: "("), let close = list[open...].firstIndex(of: ")") {
                    list.removeSubrange(open...close)
                }
                if let comment = list.range(of: "//") { list = String(list[..<comment.lowerBound]) }
                for item in list.split(separator: ",") {
                    let raw = item.split(separator: "=").first.map { $0.trimmingCharacters(in: .whitespaces) } ?? ""
                    // A case named for a language keyword is written in backticks, and the axis lists
                    // the plain name.
                    let name = raw.trimmingCharacters(in: CharacterSet(charactersIn: "`"))
                    if !name.isEmpty { cases.append(name) }
                }
            }
            depth += line.filter { $0 == "{" }.count - line.filter { $0 == "}" }.count
        }
        return cases
    }

    /// Shared views and styles: a `Transcriber` type, not private, whose conformance draws or styles a
    /// view. Screen-private views keep any other name and are not components.
    static func sharedViewTypes(in sources: [String: String]) -> [(file: String, type: String)] {
        let pattern = #"^\s*(?:public |internal )?(?:final )?(?:struct|class) (Transcriber\w+)(?:<[^>{]*>)?\s*:([^{]*)\{"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines]) else { return [] }
        let drawing: Set<String> = ["View", "ButtonStyle", "PrimitiveButtonStyle", "ToggleStyle", "ViewModifier",
                                    "Shape", "InsettableShape", "NSViewRepresentable", "LabelStyle"]
        var result: [(String, String)] = []
        for file in sources.keys.sorted() {
            guard let text = sources[file] else { continue }
            for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                guard let typeRange = Range(match.range(at: 1), in: text),
                      let conformRange = Range(match.range(at: 2), in: text) else { continue }
                let conformances = text[conformRange].split(separator: ",").map {
                    $0.trimmingCharacters(in: .whitespacesAndNewlines).components(separatedBy: " ").first ?? ""
                }
                if conformances.contains(where: drawing.contains) { result.append((file, String(text[typeRange]))) }
            }
        }
        return result
    }

    /// GitHub's heading anchors: lower case, punctuation dropped, spaces to hyphens.
    static func markdownAnchors(_ markdown: String) -> Set<String> {
        var anchors: Set<String> = []
        var inFence = false
        for line in markdown.components(separatedBy: "\n") {
            if line.hasPrefix("```") { inFence.toggle(); continue }
            guard !inFence, line.hasPrefix("#") else { continue }
            let title = line.drop { $0 == "#" }.trimmingCharacters(in: .whitespaces).lowercased()
            let kept = title.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) || $0 == " " || $0 == "-" }
            anchors.insert(String(String.UnicodeScalarView(kept)).replacingOccurrences(of: " ", with: "-"))
        }
        return anchors
    }

    static func htmlIDs(_ html: String) -> Set<String> {
        guard let regex = try? NSRegularExpression(pattern: #"\sid="([^"]+)""#) else { return [] }
        return Set(regex.matches(in: html, range: NSRange(html.startIndex..., in: html)).compactMap {
            Range($0.range(at: 1), in: html).map { String(html[$0]) }
        })
    }

    // MARK: - Findings

    struct Docs {
        let readmeAnchors: Set<String>
        let htmlIDs: Set<String>
    }

    static func parityFindings(_ manifest: Manifest, sources: [String: String], docs: Docs) -> [String] {
        var findings: [String] = []
        let index = declarationIndex(in: sources)
        func anchor(_ link: String?, prefix: String) -> String? {
            guard let link, link.hasPrefix(prefix + "#") else { return nil }
            return String(link.dropFirst(prefix.count + 1))
        }
        for component in manifest.components {
            let source = sources[component.file]
            if source == nil { findings.append("\(component.name): file \(component.file) does not exist") }
            if let type = component.swiftType {
                if !index.declares(type, inFile: component.file) { findings.append("\(component.name): \(type) is not declared in \(component.file)") }
            } else {
                findings.append("\(component.name): no Root view yet")
            }
            for part in component.parts where !index.declares(part.swiftType) {
                findings.append("\(component.name): part \(part.swiftType) is not declared")
            }
            for model in component.model where !index.declares(model) {
                findings.append("\(component.name): model \(model) is not declared")
            }
            if component.tier == 2 && component.model.isEmpty {
                findings.append("\(component.name): a tier 2 component without a behaviour model")
            }
            for axis in component.axes {
                if let swiftEnum = axis.swiftEnum {
                    guard let cases = enumCases(swiftEnum, in: index) else {
                        findings.append("\(component.name): axis \(axis.property) names \(swiftEnum), which is not declared")
                        continue
                    }
                    if cases != axis.values {
                        findings.append("\(component.name): axis \(axis.property) lists \(axis.values), \(swiftEnum) has \(cases)")
                    }
                } else if axis.swiftType == nil {
                    findings.append("\(component.name): axis \(axis.property) names no swiftEnum or swiftType")
                }
            }
            if let readme = component.readme {
                if let slug = anchor(readme, prefix: "README.md"), docs.readmeAnchors.contains(slug) {} else {
                    findings.append("\(component.name): README anchor \(readme) does not exist")
                }
            } else {
                findings.append("\(component.name): no README entry")
            }
            if let html = component.html {
                if let id = anchor(html, prefix: "design-system.html"), docs.htmlIDs.contains(id) {} else {
                    findings.append("\(component.name): HTML anchor \(html) does not exist")
                }
            } else {
                findings.append("\(component.name): no HTML catalogue entry")
            }
        }
        return findings
    }

    static func unlistedFindings(_ manifest: Manifest, sources: [String: String]) -> [String] {
        var listed = Set(manifest.internals.map(\.swiftType))
        for component in manifest.components {
            if let type = component.swiftType { listed.insert(type) }
            listed.formUnion(component.parts.map(\.swiftType))
        }
        return sharedViewTypes(in: sources)
            .filter { !listed.contains($0.type) }
            .map { "\($0.file): \($0.type) is a shared view missing from components.json" }
    }

    // MARK: - Files

    static var appURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
    }

    static func sources() throws -> [String: String] {
        let folder = appURL.appendingPathComponent("native/sources/native-app")
        var result: [String: String] = [:]
        for path in try FileManager.default.subpathsOfDirectory(atPath: folder.path) where path.hasSuffix(".swift") {
            result[path] = try String(contentsOf: folder.appendingPathComponent(path), encoding: .utf8)
        }
        return result
    }

    static func manifest() throws -> Manifest {
        try decode(Data(contentsOf: appURL.appendingPathComponent("design-system/components.json")))
    }

    static func docs() throws -> Docs {
        let folder = appURL.appendingPathComponent("design-system")
        return Docs(
            readmeAnchors: markdownAnchors(try String(contentsOf: folder.appendingPathComponent("README.md"), encoding: .utf8)),
            htmlIDs: htmlIDs(try String(contentsOf: folder.appendingPathComponent("design-system.html"), encoding: .utf8)))
    }

    static func report(_ title: String, _ findings: [String]) {
        print("DESIGN-SYSTEM-MANIFEST \(title): \(findings.count) finding(s)")
        for finding in findings { print("  \(finding)") }
        #expect(findings.isEmpty, "\(title): \(findings.joined(separator: ", "))")
    }

    // MARK: - Tests

    @Test("the manifest is well formed")
    func manifestIsWellFormed() throws {
        let manifest = try Self.manifest()
        #expect(!manifest.components.isEmpty)
        #expect(Set(manifest.components.map(\.name)).count == manifest.components.count, "a component name is listed twice")
        let types = manifest.components.compactMap(\.swiftType)
        #expect(Set(types).count == types.count, "a Swift type is listed twice")
        for component in manifest.components {
            #expect([1, 2].contains(component.tier), "\(component.name) has tier \(component.tier)")
            #expect(component.file.hasSuffix(".swift"), "\(component.name) names no Swift file")
            for axis in component.axes {
                #expect(!axis.values.isEmpty, "\(component.name) axis \(axis.property) lists no values")
                #expect(axis.swiftEnum != nil || axis.swiftType != nil, "\(component.name) axis \(axis.property) names no Swift type")
            }
            if component.tier == 2 {
                #expect(!component.slots.isEmpty, "\(component.name) is tier 2 and names no slots")
            }
        }
        for item in manifest.internals {
            #expect(!item.reason.isEmpty, "\(item.swiftType) is internal without a reason")
        }
    }

    @Test("manifest parity holds for every listed component")
    func manifestParity() throws {
        Self.report("parity", Self.parityFindings(try Self.manifest(), sources: try Self.sources(), docs: try Self.docs()))
    }

    @Test("no shared Skilled Transcriber view is missing from the manifest")
    func unlistedViews() throws {
        Self.report("unlisted", Self.unlistedFindings(try Self.manifest(), sources: try Self.sources()))
    }

    @Test("the onboarding setup components are registered with their new axes and paths")
    func setupComponentsRegistered() throws {
        let manifest = try Self.manifest()
        let byName = Dictionary(uniqueKeysWithValues: manifest.components.map { ($0.name, $0) })
        let setup = try #require(byName["Setup steps"])
        #expect(setup.tier == 2)
        #expect(setup.file == "design-system/molecules/setup-steps.swift")
        #expect(setup.model.contains("TranscriberSetupStepsLogic"))
        #expect(setup.model.contains("TranscriberSetupStepsModel"))
        #expect(setup.readme == "README.md#setup-steps")
        #expect(setup.html == "design-system.html#setup-steps")
        let keyCap = try #require(byName["Key cap"])
        #expect(keyCap.axes.first(where: { $0.property == "style" })?.values == ["inline", "preview", "chip"])
        let hint = try #require(byName["Shortcut hint"])
        #expect(hint.axes.first(where: { $0.property == "style" })?.values == ["inline", "preview", "chip"])
        let row = try #require(byName["List row"])
        #expect(row.axes.first(where: { $0.property == "accessory" })?.values.contains("status") == true)
        #expect(row.axes.first(where: { $0.property == "layout" })?.values == ["list", "setup"])
        #expect(row.slots.contains("trailing"))
        let pane = try #require(byName["Pane header"])
        #expect(pane.axes.first(where: { $0.property == "style" })?.values == ["pane", "setup"])
        let bar = try #require(byName["Action bar"])
        #expect(bar.axes.first(where: { $0.property == "style" })?.values == ["list", "setup"])
        let segmented = try #require(byName["Segmented control"])
        #expect(segmented.axes.first(where: { $0.property == "size" })?.values == ["regular", "compact", "control"])
    }

    @Test("the checkers find what they are built to find")
    func checkersFindDrift() throws {
        let source = """
        struct TranscriberThing: View {
            enum Size {
                case small, regular
                case large(Int) // a note
                var label: String {
                    switch self {
                    case .small: return "S"
                    default: return ""
                    }
                }
            }
        }
        private struct TranscriberHidden: View {}
        struct TranscriberStray<Item: Hashable>: View, Equatable {}
        struct TranscriberPlain: Equatable {}
        """
        #expect(Self.enumCases("TranscriberThing.Size", in: source) == ["small", "regular", "large"])
        #expect(Self.enumCases("TranscriberThing.Missing", in: source) == nil)
        #expect(Self.sharedViewTypes(in: ["a.swift": source]).map(\.type) == ["TranscriberThing", "TranscriberStray"])

        let json = """
        {"components": [{"name": "Thing", "tier": 1, "swiftType": "TranscriberThing", "file": "a.swift",
          "axes": [{"property": "size", "swiftEnum": "TranscriberThing.Size", "values": ["small", "regular"]}],
          "slots": [], "parts": [], "model": [], "readme": "README.md#thing", "html": null}],
         "internals": []}
        """
        let manifest = try Self.decode(Data(json.utf8))
        let parity = Self.parityFindings(manifest, sources: ["a.swift": source],
                                         docs: Docs(readmeAnchors: ["other"], htmlIDs: []))
        #expect(parity.contains { $0.contains("axis size lists") })
        #expect(parity.contains { $0.contains("README anchor README.md#thing does not exist") })
        #expect(parity.contains { $0.contains("no HTML catalogue entry") })
        #expect(Self.unlistedFindings(manifest, sources: ["a.swift": source]) == ["a.swift: TranscriberStray is a shared view missing from components.json"])

        #expect(throws: (any Error).self) { try Self.decode(Data(#"{"components": [{"name": "x"}], "internals": []}"#.utf8)) }
        #expect(Self.markdownAnchors("## 13. GLOBAL SEARCH\n```\n# not a heading\n```\n### Pickers, steps and side panels")
                == ["13-global-search", "pickers-steps-and-side-panels"])
        #expect(Self.htmlIDs(#"<h3 id="editable-table">x</h3>"#) == ["editable-table"])
    }
}
