// ───────────────────────────────────────────────────────────────
// MODULE: Agent Terminal Folder Preparer Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp
import TranscriberCore

@Suite("Agent terminal folder preparer")
struct AgentTerminalFolderPreparerTests {
    private let fileManager = FileManager.default
    private let linkPaths = [".claude/skills/sk-cli-skilled-transcriber", ".opencode/skills/sk-cli-skilled-transcriber", ".pi/skills/sk-cli-skilled-transcriber"]

    /// A scratch area holding a skill folder with a `SKILL.md` and the path of a folder that does not exist yet.
    private struct Scratch {
        let root: URL
        var skill: URL { root.appendingPathComponent("skill", isDirectory: true) }
        var agent: URL { root.appendingPathComponent("agent folder é", isDirectory: true) }
    }

    private func makeScratch() throws -> Scratch {
        let root = fileManager.temporaryDirectory
            .appendingPathComponent("agent-terminal-preparer-\(UUID().uuidString)", isDirectory: true)
        let scratch = Scratch(root: root)
        try fileManager.createDirectory(at: scratch.skill, withIntermediateDirectories: true)
        try Data("name: sk-cli-skilled-transcriber\n".utf8).write(to: scratch.skill.appendingPathComponent("SKILL.md"))
        return scratch
    }

    private func prepare(_ scratch: Scratch) throws -> AgentTerminalFolderPreparer.Result {
        try AgentTerminalFolderPreparer.prepare(folder: scratch.agent.path, skillFolder: scratch.skill.path)
    }

    private func modified(_ url: URL) throws -> Date {
        try #require(fileManager.attributesOfItem(atPath: url.path)[.modificationDate] as? Date)
    }

    @Test("A first run creates the folder, both guide files and three skill links")
    func firstRun() throws {
        let scratch = try makeScratch()
        defer { try? fileManager.removeItem(at: scratch.root) }

        let result = try prepare(scratch)

        #expect(result.changed)
        let agents = try String(contentsOf: scratch.agent.appendingPathComponent("AGENTS.md"), encoding: .utf8)
        #expect(agents.contains("meeting-notes/"))
        #expect(agents.contains("local-settings.json"))
        #expect(agents.contains("config.json"))
        #expect(try String(contentsOf: scratch.agent.appendingPathComponent("CLAUDE.md"), encoding: .utf8) == "@AGENTS.md\n")
        for link in linkPaths {
            let destination = try fileManager.destinationOfSymbolicLink(atPath: scratch.agent.appendingPathComponent(link).path)
            #expect(destination == scratch.skill.path)
        }
    }

    @Test("A second run changes nothing the first run made")
    func secondRunChangesNothing() throws {
        let scratch = try makeScratch()
        defer { try? fileManager.removeItem(at: scratch.root) }
        _ = try prepare(scratch)
        let watched = ["AGENTS.md", "CLAUDE.md"] + linkPaths
        let before = try watched.map { try modified(scratch.agent.appendingPathComponent($0)) }

        Thread.sleep(forTimeInterval: 1.1)
        let result = try prepare(scratch)

        #expect(!result.changed)
        let after = try watched.map { try modified(scratch.agent.appendingPathComponent($0)) }
        #expect(before == after)
    }

    @Test("An AGENTS.md, a CLAUDE.md and a skill folder the operator made are kept")
    func keepsOperatorFiles() throws {
        let scratch = try makeScratch()
        defer { try? fileManager.removeItem(at: scratch.root) }
        try fileManager.createDirectory(at: scratch.agent.appendingPathComponent(".pi/skills/sk-cli-skilled-transcriber"), withIntermediateDirectories: true)
        try Data("own notes".utf8).write(to: scratch.agent.appendingPathComponent(".pi/skills/sk-cli-skilled-transcriber/mine.txt"))
        try Data("my rules\n".utf8).write(to: scratch.agent.appendingPathComponent("AGENTS.md"))
        try Data("@my-rules.md\n".utf8).write(to: scratch.agent.appendingPathComponent("CLAUDE.md"))

        _ = try prepare(scratch)

        #expect(try String(contentsOf: scratch.agent.appendingPathComponent("AGENTS.md"), encoding: .utf8).hasPrefix("my rules\n"))
        #expect(try String(contentsOf: scratch.agent.appendingPathComponent("CLAUDE.md"), encoding: .utf8) == "@my-rules.md\n")
        #expect(fileManager.fileExists(atPath: scratch.agent.appendingPathComponent(".pi/skills/sk-cli-skilled-transcriber/mine.txt").path))
        #expect((try? fileManager.destinationOfSymbolicLink(atPath: scratch.agent.appendingPathComponent(".pi/skills/sk-cli-skilled-transcriber").path)) == nil)
        #expect(try fileManager.destinationOfSymbolicLink(atPath: scratch.agent.appendingPathComponent(".claude/skills/sk-cli-skilled-transcriber").path) == scratch.skill.path)
    }

    private var libraryFolders: [String] {
        ["Skilled Transcriber", LegacyIdentityTable.supportDirectoryName].map { "`~/Library/Application Support/\($0)`" }
    }

    @Test("A skill folder set before the skill moved leads to its new place, and only there")
    func followsTheMovedSkill() throws {
        let scratch = try makeScratch()
        defer { try? fileManager.removeItem(at: scratch.root) }
        let moved = scratch.root.appendingPathComponent("repository/" + MovedSkillPaths.skillFolderName, isDirectory: true)
        let repository = moved.deletingLastPathComponent()
        try fileManager.createDirectory(at: repository, withIntermediateDirectories: true)
        #expect(throws: AgentTerminalFolderPreparer.Failure.skillNotFound(repository.path)) {
            try AgentTerminalFolderPreparer.prepare(folder: scratch.agent.path, skillFolder: repository.path)
        }
        try fileManager.moveItem(at: scratch.skill, to: moved)
        let former = scratch.agent.appendingPathComponent(".claude/skills/sk-\(LegacyIdentityTable.token)-meetings")
        try fileManager.createDirectory(at: former.deletingLastPathComponent(), withIntermediateDirectories: true)
        try fileManager.createSymbolicLink(atPath: former.path, withDestinationPath: repository.path)
        _ = try AgentTerminalFolderPreparer.prepare(folder: scratch.agent.path, skillFolder: repository.path)
        for link in linkPaths {
            #expect(try fileManager.destinationOfSymbolicLink(atPath: scratch.agent.appendingPathComponent(link).path) == moved.path)
        }
        #expect((try? fileManager.destinationOfSymbolicLink(atPath: former.path)) == nil)
        #expect(MovedSkillPaths.skillFolder(repository.path) == moved.path)
        #expect(MovedSkillPaths.skillFolder(moved.path) == moved.path)
        #expect(MovedSkillPaths.skillFolder("") == "")
    }

    @Test("Every guide bars both library folders, and text a person wrote stays word for word")
    func guideBarsBothLibraries() throws {
        let scratch = try makeScratch()
        defer { try? fileManager.removeItem(at: scratch.root) }
        let guide = scratch.agent.appendingPathComponent("AGENTS.md")
        func text() throws -> String { try String(contentsOf: guide, encoding: .utf8) }
        _ = try prepare(scratch)
        for folder in libraryFolders { #expect(try text().contains(folder)) }

        // The untouched guide of an earlier build is replaced as a whole.
        try Data(AgentTerminalFolderPreparer.earlierAgentsGuide.utf8).write(to: guide)
        try AgentTerminalFolderPreparer.refreshGuide(in: scratch.agent.path)
        #expect(try text() == AgentTerminalFolderPreparer.agentsGuide)

        // So is the one this app wrote before it named its own tool by the full path.
        try Data(AgentTerminalFolderPreparer.guideWithoutToolPath.utf8).write(to: guide)
        try AgentTerminalFolderPreparer.refreshGuide(in: scratch.agent.path)
        #expect(try text() == AgentTerminalFolderPreparer.agentsGuide)

        // An edited one keeps every line and gets the missing folder.
        let edited = "My own first line\n" + AgentTerminalFolderPreparer.earlierAgentsGuide + "- My last line"
        try Data(edited.utf8).write(to: guide)
        try AgentTerminalFolderPreparer.refreshGuide(in: scratch.agent.path)
        #expect(try text().hasPrefix(edited + "\n"))
        for folder in libraryFolders { #expect(try text().contains(folder)) }
        let complete = try text()
        try AgentTerminalFolderPreparer.refreshGuide(in: scratch.agent.path)
        #expect(try !prepare(scratch).changes.contains("updated AGENTS.md"))
        #expect(try text() == complete)

        // A file that never spoke of the library is the person's own, so only Set up adds to it.
        try Data("my rules\n".utf8).write(to: guide)
        try AgentTerminalFolderPreparer.refreshGuide(in: scratch.agent.path)
        #expect(try text() == "my rules\n")
        _ = try prepare(scratch)
        #expect(try text().hasPrefix("my rules\n"))
        for folder in libraryFolders { #expect(try text().contains(folder)) }
    }

    @Test("A link that points at an old skill folder is pointed at the current one")
    func relinksStaleLink() throws {
        let scratch = try makeScratch()
        defer { try? fileManager.removeItem(at: scratch.root) }
        let stale = scratch.agent.appendingPathComponent(".claude/skills/sk-cli-skilled-transcriber")
        try fileManager.createDirectory(at: stale.deletingLastPathComponent(), withIntermediateDirectories: true)
        try fileManager.createSymbolicLink(atPath: stale.path, withDestinationPath: scratch.root.appendingPathComponent("old-skill").path)

        let result = try prepare(scratch)

        #expect(result.changed)
        #expect(try fileManager.destinationOfSymbolicLink(atPath: stale.path) == scratch.skill.path)
    }

    @Test("A folder that cannot hold the setup is refused before anything is written")
    func refusals() throws {
        let scratch = try makeScratch()
        defer { try? fileManager.removeItem(at: scratch.root) }

        let noSkill = scratch.root.appendingPathComponent("no-skill", isDirectory: true)
        try fileManager.createDirectory(at: noSkill, withIntermediateDirectories: true)
        #expect(throws: AgentTerminalFolderPreparer.Failure.skillNotFound(noSkill.path)) {
            try AgentTerminalFolderPreparer.prepare(folder: scratch.agent.path, skillFolder: noSkill.path)
        }

        let inside = scratch.skill.appendingPathComponent("agents").path
        #expect(throws: AgentTerminalFolderPreparer.Failure.folderInsideSkill(inside)) {
            try AgentTerminalFolderPreparer.prepare(folder: inside, skillFolder: scratch.skill.path)
        }
        #expect(!fileManager.fileExists(atPath: scratch.agent.path))
        #expect(!fileManager.fileExists(atPath: inside))

        let plainFile = scratch.root.appendingPathComponent("plain-file")
        try Data().write(to: plainFile)
        #expect(throws: AgentTerminalFolderPreparer.Failure.notAFolder(plainFile.path)) {
            try AgentTerminalFolderPreparer.prepare(folder: plainFile.path, skillFolder: scratch.skill.path)
        }

        // A runtime folder that is a link would send the skill link outside the agent folder.
        let outside = scratch.root.appendingPathComponent("outside", isDirectory: true)
        try fileManager.createDirectory(at: outside, withIntermediateDirectories: true)
        try fileManager.createDirectory(at: scratch.agent, withIntermediateDirectories: true)
        try fileManager.createSymbolicLink(atPath: scratch.agent.appendingPathComponent(".claude").path, withDestinationPath: outside.path)
        let linked = scratch.agent.appendingPathComponent(".claude").path
        #expect(throws: AgentTerminalFolderPreparer.Failure.linkedOutside(linked)) {
            try prepare(scratch)
        }
        #expect(try fileManager.contentsOfDirectory(atPath: outside.path).isEmpty)
        #expect(!fileManager.fileExists(atPath: scratch.agent.appendingPathComponent("AGENTS.md").path))
    }
}
