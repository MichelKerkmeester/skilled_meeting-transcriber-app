// ───────────────────────────────────────────────────────────────
// MODULE: Export Format Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import MuesliNativeApp

@Suite("Export format")
struct ExportFormatTests {
    @Test("The Export page offers notes and full meeting in PDF and Markdown before the save panel opens")
    func exportChoices() {
        let notes = MeetingExporter.exportChoices(currentContent: .notes)
        #expect(notes.map(\.title) == [
            "Export notes as PDF", "Export notes as Markdown",
            "Export full meeting as PDF", "Export full meeting as Markdown",
        ])
        #expect(notes.map(\.content) == [.notes, .notes, .fullMeeting, .fullMeeting])
        #expect(notes.map(\.format) == [.pdf, .markdown, .pdf, .markdown])
        let transcript = MeetingExporter.exportChoices(currentContent: .transcript)
        #expect(transcript.prefix(2).map(\.title) == ["Export transcript as PDF", "Export transcript as Markdown"])
        #expect(transcript.prefix(2).allSatisfy { $0.content == .transcript })
    }

    @Test("Each export format maps to its label, extension and content type")
    func formats() {
        #expect(MeetingExportFormat.pdf.label == "PDF")
        #expect(MeetingExportFormat.pdf.fileExtension == "pdf")
        #expect(MeetingExportFormat.pdf.contentType == MeetingExporter.pdfType)
        #expect(MeetingExportFormat.markdown.label == "Markdown")
        #expect(MeetingExportFormat.markdown.fileExtension == "md")
        #expect(MeetingExportFormat.markdown.contentType == MeetingExporter.mdType)
        #expect(MeetingExportFormat.allCases == [.pdf, .markdown])
    }
}
