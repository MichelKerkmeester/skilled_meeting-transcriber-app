// ───────────────────────────────────────────────────────────────
// MODULE: Design System Catalog Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import MuesliNativeApp

/// The catalog contract: every shared component has a doc page with the five headings and a
/// gallery picture listed under its tier in the component index and contact sheet. Removing one
/// page or one picture makes these checks fail.
@Suite("Design system catalog")
struct DesignSystemCatalogTests {
    struct Manifest: Decodable {
        let components: [Component]
    }
    struct Component: Decodable {
        let name: String
        let tier: Int
        let file: String
        let page: String?
        let gallery: String?
    }

    static var repo: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
    }

    static func manifest() throws -> Manifest {
        try JSONDecoder().decode(Manifest.self, from: Data(contentsOf: repo.appendingPathComponent("design-system/components.json")))
    }

    /// Audits a catalog against a set of pages and pictures, so the test can prove a missing page
    /// or picture is caught without touching the working tree.
    static func audit(components: [Component], pages: [String: String], shots: Set<String>,
                      indexText: String, contactSheet: String) -> [String] {
        var findings: [String] = []
        let headings = ["**Anatomy.**", "**Variants and sizes.**", "**States.**", "**Keyboard and accessibility.**", "**Usage.**"]
        let tier1Start = indexText.range(of: "## Tier 1")
        let tier2Start = indexText.range(of: "## Tier 2")
        func section(_ tier: Int) -> Substring {
            if tier == 1, let start = tier1Start?.upperBound {
                if let end = tier2Start?.lowerBound, end > start { return indexText[start..<end] }
                return indexText[start...]
            }
            if tier == 2, let start = tier2Start?.upperBound { return indexText[start...] }
            return ""
        }
        var tiersByGallery: [String: Set<Int>] = [:]
        for component in components {
            if let gallery = component.gallery { tiersByGallery[gallery, default: []].insert(component.tier) }
        }
        for component in components {
            guard let page = component.page else { findings.append("\(component.name): no doc page named"); continue }
            guard let text = pages[page] else { findings.append("\(component.name): missing doc page \(page)"); continue }
            for heading in headings where !text.contains(heading) {
                findings.append("\(component.name): doc page \(page) lacks \(heading)")
            }
            guard let gallery = component.gallery else { findings.append("\(component.name): no gallery named"); continue }
            if !shots.contains(gallery) { findings.append("\(component.name): missing gallery shot \(gallery).png") }
            let link = "[dark](./dark/\(gallery).png)"
            if (tiersByGallery[gallery]?.count ?? 1) == 1 {
                if !section(component.tier).contains(link) {
                    findings.append("\(component.name): gallery \(gallery) is not linked under Tier \(component.tier)")
                }
            } else if !indexText.contains(link) {
                findings.append("\(component.name): gallery \(gallery) is not linked in the index")
            }
            if !contactSheet.contains("src=\"dark/\(gallery).png\"") {
                findings.append("\(component.name): gallery \(gallery) is not on the contact sheet")
            }
        }
        return findings
    }

    static func liveAudit() throws -> [String] {
        let manifest = try manifest()
        var pages: [String: String] = [:]
        let pagesRoot = repo.appendingPathComponent("design-system")
        for path in try FileManager.default.subpathsOfDirectory(atPath: pagesRoot.appendingPathComponent("components").path) where path.hasSuffix(".md") {
            pages["components/\(path)"] = try String(contentsOf: pagesRoot.appendingPathComponent("components").appendingPathComponent(path), encoding: .utf8)
        }
        let compDir = repo.appendingPathComponent("assets/screenshots/components")
        let shots = Set(try FileManager.default.contentsOfDirectory(atPath: compDir.appendingPathComponent("dark").path)
            .filter { $0.hasSuffix(".png") }.map { String($0.dropLast(4)) })
        let index = try String(contentsOf: compDir.appendingPathComponent("index.md"), encoding: .utf8)
        let sheet = try String(contentsOf: compDir.appendingPathComponent("contact-sheet.html"), encoding: .utf8)
        var findings = audit(components: manifest.components, pages: pages, shots: shots, indexText: index, contactSheet: sheet)
        // Every picture on disk is linked once in the index and appears on the contact sheet.
        for shot in shots.sorted() {
            if !index.contains("./dark/\(shot).png") { findings.append("orphan picture \(shot).png is not in the index") }
            if !sheet.contains("src=\"dark/\(shot).png\"") { findings.append("orphan picture \(shot).png is not on the contact sheet") }
        }
        let links = matches(#"\]\(\./dark/([^)]+)\.png\)"#, in: index)
        for link in links where !shots.contains(link) {
            findings.append("index links missing picture \(link).png")
        }
        return findings
    }

    static func matches(_ pattern: String, in text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap {
            Range($0.range(at: 1), in: text).map { String(text[$0]) }
        }
    }

    @Test("every component has a doc page and a gallery in its tier")
    func catalogIsComplete() throws {
        let findings = try Self.liveAudit()
        #expect(findings.isEmpty, "\(findings.joined(separator: "; "))")
    }

    @Test("the catalog checker catches a removed page or picture")
    func catalogCheckerCatchesRemoval() throws {
        let manifest = try Self.manifest()
        let compDir = Self.repo.appendingPathComponent("assets/screenshots/components")
        let shots = Set(try FileManager.default.contentsOfDirectory(atPath: compDir.appendingPathComponent("dark").path)
            .filter { $0.hasSuffix(".png") }.map { String($0.dropLast(4)) })
        let index = try String(contentsOf: compDir.appendingPathComponent("index.md"), encoding: .utf8)
        let sheet = try String(contentsOf: compDir.appendingPathComponent("contact-sheet.html"), encoding: .utf8)
        let component = try #require(manifest.components.first)
        let page = try #require(component.page)
        let gallery = try #require(component.gallery)
        let text = try String(contentsOf: Self.repo.appendingPathComponent("design-system/\(page)"), encoding: .utf8)
        #expect(Self.audit(components: [component], pages: [page: text], shots: shots, indexText: index, contactSheet: sheet).isEmpty)
        let noPage = Self.audit(components: [component], pages: [:], shots: shots, indexText: index, contactSheet: sheet)
        #expect(noPage.contains { $0.contains("missing doc page") })
        var fewerShots = shots; fewerShots.remove(gallery)
        let noShot = Self.audit(components: [component], pages: [page: text], shots: fewerShots, indexText: index, contactSheet: sheet)
        #expect(noShot.contains { $0.contains("missing gallery shot") })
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
        #expect(readers.contains("display" ) == false)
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
}
