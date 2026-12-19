// ───────────────────────────────────────────────────────────────
// MODULE: Design System Catalog Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import ImageIO
import Testing
@testable import MuesliNativeApp

/// The catalog contract: every shared component has one folder under `design-system/components/
/// <name>/` with its README, relative symlinks to its real Swift source in a design-system tier
/// folder and its dedicated gallery PNG, the five headings, the embedded gallery path and the
/// linked source path. Every folder has one manifest record, every picture is indexed and on the
/// contact sheet, and no link escapes the app or dangles.
@Suite("Design system catalog")
struct DesignSystemCatalogTests {
    struct Manifest: Decodable {
        let components: [Component]
    }

    struct Component: Decodable {
        let name: String
        let tier: Int
        let swiftType: String?
        let file: String
        let page: String?
        let gallery: String?
        let readme: String?
        let html: String?
    }

    /// The actual design-system tier of a component, read from the folder that holds its Swift
    /// source, never from the numeric manifest tier.
    enum Tier: String, CaseIterable {
        case atom = "atoms"
        case molecule = "molecules"
        case organism = "organisms"
    }

    struct LinkRecord: Equatable {
        let name: String
        let target: String
        let isSymlink: Bool
        let resolvesInside: Bool
        let targetExists: Bool
    }

    struct FolderRecord: Equatable {
        let entries: [String]
        let links: [LinkRecord]
        let readme: String
        let readmeExists: Bool
        let imagesDecodable: [String: Bool]
    }

    struct Snapshot {
        let components: [Component]
        let folders: [String: FolderRecord]
        let shots: Set<String>
        let indexText: String
        let contactSheet: String
    }

    static let headings = ["**Anatomy.**", "**Variants and sizes.**", "**States.**", "**Keyboard and accessibility.**", "**Usage.**"]

    static var repo: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
    }

    static func manifest() throws -> Manifest {
        try JSONDecoder().decode(Manifest.self, from: Data(contentsOf: repo.appendingPathComponent("design-system/components.json")))
    }

    /// The actual tier of a source path inside the design system, or nil when it lives elsewhere.
    static func actualTier(ofFile file: String) -> Tier? {
        for tier in Tier.allCases where file.hasPrefix("design-system/\(tier.rawValue)/") { return tier }
        return nil
    }

    /// Declared `Muesli` types per tier, read from the design-system sources.
    static func declaredTypesByTier(_ sources: [String: String]) -> [Tier: Set<String>] {
        var result: [Tier: Set<String>] = [:]
        let pattern = #"^\s*(?:public |internal |fileprivate |private )?(?:final |indirect )?(?:struct|enum|class|actor)\s+(Muesli\w+)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines]) else { return result }
        for (path, text) in sources {
            guard let tier = actualTier(ofFile: path) else { continue }
            for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                if let range = Range(match.range(at: 1), in: text) {
                    result[tier, default: []].insert(String(text[range]))
                }
            }
        }
        return result
    }

    /// Every Swift source in the design-system tier folders, keyed by its design-system path.
    static func tierSources() throws -> [String: String] {
        var result: [String: String] = [:]
        let root = repo.appendingPathComponent("muesli-native/sources/muesli-native-app")
        for tier in Tier.allCases {
            let folder = root.appendingPathComponent("design-system/\(tier.rawValue)")
            for name in (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? [] where name.hasSuffix(".swift") {
                result["design-system/\(tier.rawValue)/\(name)"] = (try? String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)) ?? ""
            }
        }
        return result
    }

    /// Types from other tiers that one source mentions in code, read with comment-only lines
    /// removed so a doc comment never counts as a dependency.
    static func dependencies(of source: String, ownTier: Tier, typesByTier: [Tier: Set<String>]) -> [Tier: Set<String>] {
        let code = source.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }.joined(separator: "\n")
        var result: [Tier: Set<String>] = [:]
        for (tier, types) in typesByTier where tier != ownTier {
            for type in types where code.range(of: "\\b\(type)\\b", options: .regularExpression) != nil {
                result[tier, default: []].insert(type)
            }
        }
        return result
    }

    /// The whole catalog contract over a snapshot, so fixtures can prove each rejection without
    /// touching the working tree.
    static func audit(_ snapshot: Snapshot, allowedRoot: String = "muesli-native/sources/muesli-native-app/design-system",
                      shotsRoot: String = "assets/screenshots/components/dark") -> [String] {
        var findings: [String] = []
        var seenNames = Set<String>()
        var seenTypes = Set<String>()
        var seenGalleries = Set<String>()
        var seenPages = Set<String>()
        var expectedFolders = Set<String>()
        for component in snapshot.components {
            if !seenNames.insert(component.name).inserted { findings.append("duplicate name \(component.name)") }
            if let type = component.swiftType, !seenTypes.insert(type).inserted { findings.append("duplicate Swift type \(type)") }
            if let gallery = component.gallery, !seenGalleries.insert(gallery).inserted {
                findings.append("duplicate placeholder gallery \(gallery)")
            }
            guard let page = component.page else { findings.append("missing page for \(component.name)"); continue }
            let parts = page.split(separator: "/")
            guard parts.count == 3, parts[0] == "components", parts[2] == "README.md" else {
                findings.append("missing or malformed page \(page)")
                continue
            }
            let slug = String(parts[1])
            if !seenPages.insert(slug).inserted { findings.append("duplicate page \(page)") }
            expectedFolders.insert(slug)
            guard let folder = snapshot.folders[slug] else { findings.append("missing folder \(slug)"); continue }
            guard folder.readmeExists else { findings.append("missing README for \(slug)"); continue }
            for heading in headings where !folder.readme.contains(heading) {
                findings.append("\(slug): README lacks \(heading)")
            }
            guard let gallery = component.gallery else { findings.append("missing gallery for \(component.name)"); continue }
            let sourceName = (component.file as NSString).lastPathComponent
            let sourceRel = "../../../\(allowedRoot)/\(component.file.replacingOccurrences(of: "design-system/", with: ""))"
            let pngRel = "../../../\(shotsRoot)/\(gallery).png"
            if !folder.readme.contains("](\(pngRel))") {
                findings.append("\(slug): README does not embed \(pngRel)")
            }
            if !folder.readme.contains("](\(sourceRel))") {
                findings.append("\(slug): README does not link \(sourceRel)")
            }
            if let source = folder.links.first(where: { $0.name == sourceName }) {
                if !source.isSymlink { findings.append("\(slug): source link \(sourceName) is not a symlink") }
                if source.target != sourceRel { findings.append("\(slug): swapped or wrong source target \(source.target)") }
                if !source.resolvesInside { findings.append("\(slug): escaped source target \(source.target)") }
                if !source.targetExists { findings.append("\(slug): dangling source target \(source.target)") }
            } else {
                findings.append("\(slug): missing source link \(sourceName)")
            }
            let pngName = "\(gallery).png"
            if let image = folder.links.first(where: { $0.name == pngName }) {
                if !image.isSymlink { findings.append("\(slug): gallery link \(pngName) is not a symlink") }
                if image.target != pngRel { findings.append("\(slug): swapped or wrong gallery target \(image.target)") }
                if !image.resolvesInside { findings.append("\(slug): escaped gallery target \(image.target)") }
                if !image.targetExists { findings.append("\(slug): dangling gallery target \(image.target)") }
            } else {
                findings.append("\(slug): missing gallery link \(pngName)")
            }
            if folder.imagesDecodable[gallery] != true { findings.append("\(slug): gallery \(gallery) does not decode") }
            let expectedEntries: Set<String> = ["README.md", sourceName, pngName]
            let actualEntries = Set(folder.entries)
            if let orphan = actualEntries.subtracting(expectedEntries).sorted().first {
                findings.append("\(slug): orphan entry \(orphan)")
            }
            for missing in expectedEntries.subtracting(actualEntries).sorted() {
                findings.append("\(slug): missing entry \(missing)")
            }
            if !snapshot.shots.contains(gallery) { findings.append("\(slug): missing gallery picture \(gallery).png") }
            if !snapshot.indexText.contains("](./dark/\(gallery).png)") {
                findings.append("\(slug): gallery \(gallery) is not linked in the index")
            }
            if !snapshot.contactSheet.contains("src=\"dark/\(gallery).png\"") {
                findings.append("\(slug): gallery \(gallery) is not on the contact sheet")
            }
        }
        for folder in snapshot.folders.keys where !expectedFolders.contains(folder) {
            findings.append("orphan folder \(folder)")
        }
        for shot in snapshot.shots.sorted() {
            if !snapshot.indexText.contains("](./dark/\(shot).png)") { findings.append("orphan picture \(shot).png is not in the index") }
            if !snapshot.contactSheet.contains("src=\"dark/\(shot).png\"") { findings.append("orphan picture \(shot).png is not on the contact sheet") }
        }
        return findings
    }

    static func liveSnapshot() throws -> Snapshot {
        let manifest = try manifest()
        let componentsRoot = repo.appendingPathComponent("design-system/components")
        let shotsRoot = repo.appendingPathComponent("assets/screenshots/components/dark")
        let appRoot = repo.appendingPathComponent(".")
        let allowedRoot = appRoot.appendingPathComponent("muesli-native/sources/muesli-native-app/design-system").standardizedFileURL.path
        let shotsAllowed = shotsRoot.standardizedFileURL.path
        var folders: [String: FolderRecord] = [:]
        for slug in try FileManager.default.contentsOfDirectory(atPath: componentsRoot.path) {
            let folderURL = componentsRoot.appendingPathComponent(slug)
            var isDir: ObjCBool = false
            guard FileManager.default.fileExists(atPath: folderURL.path, isDirectory: &isDir), isDir.boolValue else { continue }
            let entries = try FileManager.default.contentsOfDirectory(atPath: folderURL.path).sorted()
            var links: [LinkRecord] = []
            var decodable: [String: Bool] = [:]
            for entry in entries {
                let url = folderURL.appendingPathComponent(entry)
                let values = try url.resourceValues(forKeys: [.isSymbolicLinkKey])
                let isLink = values.isSymbolicLink == true
                let target = isLink ? ((try? FileManager.default.destinationOfSymbolicLink(atPath: url.path)) ?? "") : ""
                let resolved = URL(fileURLWithPath: folderURL.path).appendingPathComponent(target).standardizedFileURL.path
                let insideSource = resolved.hasPrefix(allowedRoot + "/")
                let insideShots = resolved.hasPrefix(shotsAllowed + "/")
                let exists = FileManager.default.fileExists(atPath: resolved)
                links.append(LinkRecord(name: entry, target: target, isSymlink: isLink,
                                        resolvesInside: insideSource || insideShots, targetExists: exists))
                if entry.hasSuffix(".png"), isLink, exists, let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: resolved) as CFURL, nil),
                   let image = CGImageSourceCreateImageAtIndex(source, 0, nil) {
                    decodable[String(entry.dropLast(4))] = image.width > 0 && image.height > 0
                }
            }
            let readmeURL = folderURL.appendingPathComponent("README.md")
            folders[slug] = FolderRecord(entries: entries, links: links,
                                         readme: (try? String(contentsOf: readmeURL, encoding: .utf8)) ?? "",
                                         readmeExists: FileManager.default.fileExists(atPath: readmeURL.path),
                                         imagesDecodable: decodable)
        }
        let shots = Set(try FileManager.default.contentsOfDirectory(atPath: shotsRoot.path)
            .filter { $0.hasSuffix(".png") }.map { String($0.dropLast(4)) })
        let compRoot = repo.appendingPathComponent("assets/screenshots/components")
        let indexText = try String(contentsOf: compRoot.appendingPathComponent("index.md"), encoding: .utf8)
        let sheet = try String(contentsOf: compRoot.appendingPathComponent("contact-sheet.html"), encoding: .utf8)
        return Snapshot(components: manifest.components, folders: folders, shots: shots, indexText: indexText, contactSheet: sheet)
    }

    @Test("every component has a folder, a README with five headings, resolving relative symlinks and a decodable gallery")
    func catalogIsComplete() throws {
        let findings = Self.audit(try Self.liveSnapshot())
        #expect(findings.isEmpty, "\(findings.joined(separator: "; "))")
    }

    @Test("actual tier follows the atom, molecule or organism folder, not the numeric manifest tier")
    func actualTierFollowsFolder() throws {
        let manifest = try Self.manifest()
        let byName = Dictionary(uniqueKeysWithValues: manifest.components.map { ($0.name, $0) })
        #expect(Self.actualTier(ofFile: try #require(byName["Button"]).file) == .atom)
        #expect(Self.actualTier(ofFile: try #require(byName["Search highlight"]).file) == .molecule)
        #expect(Self.actualTier(ofFile: try #require(byName["Action panel"]).file) == .organism)
        let toolbar = try #require(byName["Toolbar tabs"])
        #expect(toolbar.tier == 2)
        #expect(Self.actualTier(ofFile: toolbar.file) == .molecule)
        for component in manifest.components {
            #expect(Self.actualTier(ofFile: component.file) != nil, "\(component.name) source \(component.file) is outside the design-system tier folders")
        }
        let sources = try Self.tierSources()
        let types = Self.declaredTypesByTier(sources)
        #expect(!types[.atom, default: []].isEmpty)
        #expect(!types[.molecule, default: []].isEmpty)
        #expect(!types[.organism, default: []].isEmpty)
        let search = try String(contentsOf: Self.repo.appendingPathComponent("muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-highlight.swift"), encoding: .utf8)
        #expect(Self.dependencies(of: search, ownTier: .molecule, typesByTier: types)[.organism, default: []].isEmpty)
        // Fixture: a molecule that names a molecule type reports no organism dependency, and an
        // atom that names a molecule type is classified as depending on that molecule.
        let fixture: [String: String] = [
            "design-system/atoms/fixture-atom.swift": "struct MuesliFixtureAtom: View { var body: some View { MuesliFixtureMolecule() } }",
            "design-system/molecules/fixture-molecule.swift": "struct MuesliFixtureMolecule: View { var body: some View { Text(\"x\") } }",
        ]
        let fixtureTypes = Self.declaredTypesByTier(fixture)
        #expect(Self.dependencies(of: fixture["design-system/atoms/fixture-atom.swift"]!, ownTier: .atom, typesByTier: fixtureTypes)[.molecule] == ["MuesliFixtureMolecule"])
    }

    @Test("no design-system source depends on a higher tier")
    func dependenciesStayDownward() throws {
        let sources = try Self.tierSources()
        let types = Self.declaredTypesByTier(sources)
        #expect(!types[.atom, default: []].isEmpty)
        #expect(!types[.molecule, default: []].isEmpty)
        #expect(!types[.organism, default: []].isEmpty)
        for (path, source) in sources.sorted(by: { $0.key < $1.key }) {
            guard let tier = Self.actualTier(ofFile: path) else { continue }
            let dependencies = Self.dependencies(of: source, ownTier: tier, typesByTier: types)
            switch tier {
            case .atom:
                #expect(dependencies[.molecule, default: []].isEmpty,
                        "\(path) atom uses molecule types \(dependencies[.molecule, default: []].sorted())")
                #expect(dependencies[.organism, default: []].isEmpty,
                        "\(path) atom uses organism types \(dependencies[.organism, default: []].sorted())")
            case .molecule:
                #expect(dependencies[.organism, default: []].isEmpty,
                        "\(path) molecule uses organism types \(dependencies[.organism, default: []].sorted())")
            case .organism:
                break
            }
        }
    }

    @Test("the catalog rejects escaped, swapped, dangling, orphan, duplicate and missing entries")
    func rejectionFixtures() throws {
        let component = Component(name: "Fixture", tier: 1, swiftType: "MuesliFixture",
                                  file: "design-system/atoms/fixture.swift",
                                  page: "components/fixture/README.md", gallery: "fixture",
                                  readme: "README.md#fixture", html: "muesli-design-system.html#fixture")
        let sourceRel = "../../../muesli-native/sources/muesli-native-app/design-system/atoms/fixture.swift"
        let pngRel = "../../../assets/screenshots/components/dark/fixture.png"
        func readme() -> String {
            "#### Fixture\n" + Self.headings.joined(separator: "\n") + "\n![Fixture gallery](\(pngRel))\n[Swift](\(sourceRel))\n"
        }
        func link(_ name: String, _ target: String, resolvesInside: Bool = true, exists: Bool = true) -> LinkRecord {
            LinkRecord(name: name, target: target, isSymlink: true, resolvesInside: resolvesInside, targetExists: exists)
        }
        func snapshot(folder: FolderRecord? = nil, components: [Component]? = nil, shots: Set<String>? = nil,
                      index: String? = nil, sheet: String? = nil, folders: [String: FolderRecord]? = nil) -> Snapshot {
            let base = FolderRecord(
                entries: ["README.md", "fixture.swift", "fixture.png"],
                links: [link("fixture.swift", sourceRel), link("fixture.png", pngRel)],
                readme: readme(), readmeExists: true, imagesDecodable: ["fixture": true])
            return Snapshot(components: components ?? [component],
                            folders: folders ?? ["fixture": folder ?? base],
                            shots: shots ?? ["fixture"],
                            indexText: index ?? "](./dark/fixture.png)",
                            contactSheet: sheet ?? "src=\"dark/fixture.png\"")
        }
        #expect(Self.audit(snapshot()).isEmpty)
        let base = snapshot().folders["fixture"]!
        // Escaped source target.
        var escaped = base
        escaped = FolderRecord(entries: base.entries,
                               links: [link("fixture.swift", "../../../../outside.swift", resolvesInside: false),
                                       link("fixture.png", pngRel)], readme: base.readme, readmeExists: true,
                               imagesDecodable: base.imagesDecodable)
        #expect(Self.audit(snapshot(folder: escaped)).contains { $0.contains("escaped source target") })
        // Swapped source and gallery targets.
        let swapped = FolderRecord(entries: base.entries,
                                   links: [link("fixture.swift", pngRel), link("fixture.png", sourceRel)],
                                   readme: base.readme, readmeExists: true, imagesDecodable: base.imagesDecodable)
        let swappedFindings = Self.audit(snapshot(folder: swapped))
        #expect(swappedFindings.contains { $0.contains("swapped or wrong source target") })
        #expect(swappedFindings.contains { $0.contains("swapped or wrong gallery target") })
        // Dangling source target.
        let dangling = FolderRecord(entries: base.entries,
                                    links: [link("fixture.swift", sourceRel, exists: false), link("fixture.png", pngRel)],
                                    readme: base.readme, readmeExists: true, imagesDecodable: base.imagesDecodable)
        #expect(Self.audit(snapshot(folder: dangling)).contains { $0.contains("dangling source target") })
        // Orphan folder and orphan file.
        let orphanFolder = FolderRecord(entries: base.entries, links: base.links, readme: base.readme,
                                        readmeExists: true, imagesDecodable: base.imagesDecodable)
        let orphanFindings = Self.audit(snapshot(folders: ["fixture": base, "orphan": orphanFolder]))
        #expect(orphanFindings.contains { $0.contains("orphan folder orphan") })
        let orphanFile = FolderRecord(entries: base.entries + ["extra.txt"], links: base.links, readme: base.readme,
                                      readmeExists: true, imagesDecodable: base.imagesDecodable)
        #expect(Self.audit(snapshot(folder: orphanFile)).contains { $0.contains("orphan entry extra.txt") })
        // Duplicate placeholder gallery.
        let duplicate = Component(name: "Other", tier: 1, swiftType: "MuesliOther",
                                  file: "design-system/atoms/fixture.swift",
                                  page: "components/other/README.md", gallery: "fixture",
                                  readme: "README.md#other", html: "muesli-design-system.html#other")
        #expect(Self.audit(snapshot(components: [component, duplicate])).contains { $0.contains("duplicate placeholder gallery fixture") })
        // Missing readme heading, link and gallery link.
        let missingHeading = FolderRecord(entries: base.entries, links: base.links,
                                          readme: base.readme.replacingOccurrences(of: "**States.**", with: ""),
                                          readmeExists: true, imagesDecodable: base.imagesDecodable)
        #expect(Self.audit(snapshot(folder: missingHeading)).contains { $0.contains("README lacks **States.**") })
        let missingEmbed = FolderRecord(entries: base.entries, links: base.links,
                                        readme: base.readme.replacingOccurrences(of: "](\(pngRel))", with: ""),
                                        readmeExists: true, imagesDecodable: base.imagesDecodable)
        #expect(Self.audit(snapshot(folder: missingEmbed)).contains { $0.contains("does not embed") })
        let missingLink = FolderRecord(entries: base.entries, links: [link("fixture.swift", sourceRel)],
                                       readme: base.readme, readmeExists: true, imagesDecodable: base.imagesDecodable)
        #expect(Self.audit(snapshot(folder: missingLink)).contains { $0.contains("missing gallery link fixture.png") })
        // Missing picture in the index and an orphan picture on disk.
        #expect(Self.audit(snapshot(index: "")).contains { $0.contains("is not linked in the index") })
        #expect(Self.audit(snapshot(shots: ["fixture", "unlisted"])).contains { $0.contains("orphan picture unlisted.png") })
        // A gallery that fails to decode.
        let badImage = FolderRecord(entries: base.entries, links: base.links, readme: base.readme,
                                    readmeExists: true, imagesDecodable: ["fixture": false])
        #expect(Self.audit(snapshot(folder: badImage)).contains { $0.contains("does not decode") })
    }

    @Test("the forced interaction state is read only by design-system chrome and the debug screen")
    func forcedStateIsolation() throws {
        let sources = Self.repo.appendingPathComponent("muesli-native/sources/muesli-native-app")
        let paths = try FileManager.default.subpathsOfDirectory(atPath: sources.path).filter { $0.hasSuffix(".swift") }
        var readers: [String] = []
        for path in paths {
            let text = try String(contentsOf: sources.appendingPathComponent(path), encoding: .utf8)
            if text.contains("MuesliForcedInteractionState") || text.contains("muesliForcedInteractionState") {
                readers.append(path)
            }
        }
        let allowed = readers.filter { !$0.hasPrefix("design-system/") && $0 != "components-screen.swift" }
        #expect(allowed.isEmpty, "forced state read outside the design system and debug screen: \(allowed)")
        #expect(readers.contains("design-system/tokens/muesli-forced-state.swift"))
        #expect(readers.contains("display") == false)
        #expect(readers.contains("design-system/atoms/muesli-button-style.swift"))
    }

    @Test("the component index and contact sheet cover every component picture")
    func contactSheetCoversPictures() throws {
        let compDir = Self.repo.appendingPathComponent("assets/screenshots/components")
        let shots = Set(try FileManager.default.contentsOfDirectory(atPath: compDir.appendingPathComponent("dark").path)
            .filter { $0.hasSuffix(".png") }.map { String($0.dropLast(4)) })
        let sheet = try String(contentsOf: compDir.appendingPathComponent("contact-sheet.html"), encoding: .utf8)
        let sheetImages = Set(Self.matches(#"src="dark/([^"]+)\.png""#, in: sheet))
        #expect(sheetImages == shots)
        let index = try String(contentsOf: compDir.appendingPathComponent("index.md"), encoding: .utf8)
        #expect(index.contains("## Tier 1"))
        #expect(index.contains("## Tier 2"))
    }

    static func matches(_ pattern: String, in text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap {
            Range($0.range(at: 1), in: text).map { String(text[$0]) }
        }
    }
}
