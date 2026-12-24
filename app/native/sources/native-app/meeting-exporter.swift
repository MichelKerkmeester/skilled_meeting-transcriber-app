// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Exporter
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import UniformTypeIdentifiers
import TranscriberCore

enum MeetingExportContent: String, CaseIterable {
    case notes
    case transcript
    case fullMeeting = "full_meeting"

    var displayName: String {
        switch self {
        case .notes: return "Notes"
        case .transcript: return "Transcript"
        case .fullMeeting: return "Full Meeting"
        }
    }

    static func resolved(_ rawValue: String) -> MeetingExportContent {
        MeetingExportContent(rawValue: rawValue) ?? .notes
    }
}

enum MeetingAutoExportFileFormat: String, CaseIterable {
    case markdown
    case pdf
    case markdownAndPDF = "markdown_and_pdf"

    var displayName: String {
        switch self {
        case .markdown: return "Markdown"
        case .pdf: return "PDF"
        case .markdownAndPDF: return "Markdown and PDF"
        }
    }

    var includesMarkdown: Bool {
        self == .markdown || self == .markdownAndPDF
    }

    var includesPDF: Bool {
        self == .pdf || self == .markdownAndPDF
    }

    static func resolved(_ rawValue: String) -> MeetingAutoExportFileFormat {
        MeetingAutoExportFileFormat(rawValue: rawValue) ?? .markdown
    }
}

/// The two file formats a meeting exports in. The format is chosen on the meeting panel's
/// Export page before the save panel opens, because the panel belongs to the system and no
/// custom pop-up can float over it.
enum MeetingExportFormat: String, CaseIterable, Sendable {
    case pdf, markdown

    var label: String {
        switch self {
        case .pdf: return "PDF"
        case .markdown: return "Markdown"
        }
    }

    var fileExtension: String {
        switch self {
        case .pdf: return "pdf"
        case .markdown: return "md"
        }
    }

    var contentType: UTType {
        switch self {
        case .pdf: return MeetingExporter.pdfType
        case .markdown: return MeetingExporter.mdType
        }
    }
}

/// One row of the Export page: what to export and in which format.
struct MeetingExportChoice: Equatable {
    let content: MeetingExportContent
    let format: MeetingExportFormat
    let title: String
}

struct MeetingExporter {

    static let mdType = UTType(filenameExtension: "md") ?? .plainText
    static let pdfType = UTType.pdf

    /// The Export page rows: the current document first, then the full meeting, each as PDF and
    /// Markdown so the format is settled before the save panel opens.
    static func exportChoices(currentContent: MeetingExportContent) -> [MeetingExportChoice] {
        let currentName = currentContent == .transcript ? "transcript" : "notes"
        return [
            MeetingExportChoice(content: currentContent, format: .pdf, title: "Export \(currentName) as PDF"),
            MeetingExportChoice(content: currentContent, format: .markdown, title: "Export \(currentName) as Markdown"),
            MeetingExportChoice(content: .fullMeeting, format: .pdf, title: "Export full meeting as PDF"),
            MeetingExportChoice(content: .fullMeeting, format: .markdown, title: "Export full meeting as Markdown"),
        ]
    }

    /// The Export page every meeting menu opens: the current document, then the full meeting, each
    /// as PDF and Markdown. The caller exports, since only it knows which notes text is on screen.
    static func exportSections(currentContent: MeetingExportContent = .notes,
                               export: @escaping (MeetingExportChoice) -> Void) -> [TranscriberActionSection] {
        let choices = exportChoices(currentContent: currentContent)
        func rows(_ content: MeetingExportContent, prefix: String) -> [TranscriberAction] {
            choices.filter { $0.content == content }.map { choice in
                TranscriberAction(id: "\(prefix)-\(choice.format.rawValue)", title: choice.title,
                             symbol: choice.format == .pdf ? "doc.richtext" : "doc.text") { export(choice) }
            }
        }
        return [
            TranscriberActionSection(id: "export-current", title: currentContent.displayName,
                                actions: rows(currentContent, prefix: "export-\(currentContent.rawValue)")),
            TranscriberActionSection(id: "export-full", title: "Full meeting", actions: rows(.fullMeeting, prefix: "export-full")),
        ]
    }

    static func export(meeting: MeetingRecord, content: MeetingExportContent, format: MeetingExportFormat = .pdf,
                       notesOverride: String? = nil, speakerNames: [String: String] = [:]) {
        DispatchQueue.main.async {
            let markdown = buildMarkdown(meeting: meeting, content: content, notesOverride: notesOverride,
                                         speakerNames: speakerNames)
            let filename = suggestedFilename(meeting: meeting, content: content, fileExtension: format.fileExtension)

            let panel = NSSavePanel()
            panel.nameFieldStringValue = filename
            panel.allowedContentTypes = [format.contentType]
            panel.canCreateDirectories = true

            presentSavePanel(panel) { url in
                switch format {
                case .pdf:
                    do {
                        try writePDF(attributed: buildAttributedString(from: markdown), to: url)
                        ProductAnalytics.event(.workflow, .completed, outcome: .success, fields: [.feature: .export])
                        NSWorkspace.shared.open(url)
                    } catch {
                        showError("Export Failed", error.localizedDescription)
                    }
                case .markdown:
                    writeMarkdown(markdown, to: url)
                }
            }
        }
    }

    // MARK: - 1. MARKDOWN COMPOSITION

    static func metadataHeader(for meeting: MeetingRecord, wordCount: Int? = nil) -> String {
        var parts: [String] = []
        parts.append("# \(meeting.title)")
        parts.append("")
        if meeting.source == .granolaImport {
            parts.append("**Created in Granola:** \(formatExportDate(meeting.startTime))")
            parts.append("**Source:** Imported from Granola")
        } else {
            parts.append("**Date:** \(formatExportDate(meeting.startTime))")
            parts.append("**Duration:** \(formatExportDuration(meeting.durationSeconds))")
        }
        parts.append("**Words:** \(wordCount ?? meeting.wordCount)")
        if let name = meeting.selectedTemplateName, !name.isEmpty {
            parts.append("**Template:** \(name)")
        }
        parts.append("")
        parts.append("---")
        parts.append("")
        return parts.joined(separator: "\n")
    }

    static func buildMarkdown(meeting: MeetingRecord, content: MeetingExportContent, notesOverride: String? = nil,
                              speakerNames: [String: String] = [:]) -> String {
        var parts: [String] = [metadataHeader(for: meeting)]
        // Names resolve at read time, so the saved transcript keeps its generic labels.
        let transcript = SpeakerNameLayer.resolve(transcript: meeting.rawTranscript, names: speakerNames)

        switch content {
        case .notes:
            if let notesOverride {
                parts.append(notesOverride)
            } else if meeting.usesImportedManualNotes {
                parts.append(meeting.manualNotes)
            } else if meeting.source != .granolaImport, meeting.notesState == .structuredNotes, startsWithTranscript(meeting.formattedNotes) {
                parts += notesTypedInTranscript(SpeakerNameLayer.resolve(transcript: meeting.formattedNotes, names: speakerNames),
                                                transcript: transcript)
            } else if meeting.source == .granolaImport || meeting.notesState == .structuredNotes {
                parts.append(meeting.formattedNotes)
            } else {
                parts.append("*No structured notes available. Raw transcript included below.*")
                parts.append("")
                parts.append("## Raw Transcript")
                parts.append("")
                parts.append(transcript)
            }
        case .transcript:
            parts.append("## Raw Transcript")
            parts.append("")
            parts.append(transcript)
        case .fullMeeting:
            if meeting.source == .granolaImport, !meeting.manualNotes.isEmpty {
                parts.append("## Original manual notes from Granola")
                parts.append(meeting.manualNotes)
                parts.append("")
            }
            if meeting.source == .granolaImport || meeting.notesState == .structuredNotes {
                parts.append(meeting.formattedNotes)
            } else {
                parts.append("*No structured notes available.*")
            }
            parts.append("")
            parts.append("---")
            parts.append("")
            parts.append("## Raw Transcript")
            parts.append("")
            parts.append(transcript)
        }

        return parts.joined(separator: "\n") + MeetingExportBranding.markdownFooter
    }

    private static func startsWithTranscript(_ notes: String) -> Bool {
        notes.trimmingCharacters(in: .whitespacesAndNewlines).lowercased().hasPrefix("## raw transcript")
    }

    /// Notes a person typed into the transcript that stood in for a summary. Their copy of the
    /// transcript can be older or cut, so the whole transcript follows unless the notes hold every line.
    private static func notesTypedInTranscript(_ notes: String, transcript: String) -> [String] {
        func lines(_ text: String) -> [String] {
            text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        }
        guard !Set(lines(transcript)).isSubset(of: Set(lines(notes))) else { return [notes] }
        return [notes, "", "---", "", "## Raw Transcript", "", transcript]
    }

    /// Whether an export of this meeting would hold no summary, only what the app stores or writes
    /// when it could not make one: a failure page, the raw transcript, the empty-recording line or
    /// nothing. The library no longer has the summary from before by then, so an earlier export
    /// can be its last copy. `NO_SUMMARY` in the notes export script is the same rule.
    static func lacksSummary(meeting: MeetingRecord, content: MeetingExportContent) -> Bool {
        // A transcript export never shows a summary, so it cannot take the place of one.
        guard content != .transcript else { return false }
        let shown = content == .notes && meeting.usesImportedManualNotes ? meeting.manualNotes : meeting.formattedNotes
        let notes = shown.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !notes.isEmpty, notes != MeetingSummaryClient.emptyRecordingNotes.lowercased() else { return true }
        let heading = notes.prefix { !$0.isNewline }.trimmingCharacters(in: .whitespaces)
        return heading == "## summary failed" || heading == "## raw transcript"
    }

    // MARK: - 2. WRITE FILES

    private static func writeMarkdown(_ text: String, to url: URL) {
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try text.write(to: url, atomically: true, encoding: .utf8)
                ProductAnalytics.event(.workflow, .completed, outcome: .success, fields: [.feature: .export])
                DispatchQueue.main.async { NSWorkspace.shared.open(url) }
            } catch {
                DispatchQueue.main.async { showError("Export Failed", error.localizedDescription) }
            }
        }
    }

    static func writePDF(attributed: NSAttributedString, to url: URL) throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-pdf-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: temporaryDirectory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: temporaryDirectory) }
        let printedURL = temporaryDirectory.appendingPathComponent("content.pdf")
        let brandedURL = temporaryDirectory.appendingPathComponent("branded.pdf")
        // US Letter
        let pageWidth: CGFloat = 612
        let pageHeight: CGFloat = 792
        // 1 inch
        let margin: CGFloat = 72
        let contentWidth = pageWidth - margin * 2

        let textView = NSTextView(frame: NSRect(x: 0, y: 0, width: contentWidth, height: pageHeight - margin * 2))
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.maxSize = NSSize(width: contentWidth, height: .greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.containerSize = NSSize(width: contentWidth, height: .greatestFiniteMagnitude)
        textView.textContainer?.lineFragmentPadding = 0
        textView.textContainerInset = .zero
        textView.textStorage?.setAttributedString(attributed)

        // Printing can paginate the entire string while lazy text layout only
        // draws the initial viewport, leaving later pages blank. Lay out every
        // glyph and expand the view before NSPrintOperation captures its pages.
        if let layoutManager = textView.layoutManager, let container = textView.textContainer {
            layoutManager.ensureLayout(for: container)
            textView.setFrameSize(NSSize(
                width: contentWidth,
                height: max(pageHeight - margin * 2, ceil(layoutManager.usedRect(for: container).maxY))))
        }

        let printInfo = NSPrintInfo()
        printInfo.paperSize = NSSize(width: pageWidth, height: pageHeight)
        printInfo.topMargin = margin
        printInfo.bottomMargin = margin
        printInfo.leftMargin = margin
        printInfo.rightMargin = margin
        printInfo.horizontalPagination = .fit
        printInfo.verticalPagination = .automatic
        printInfo.isHorizontallyCentered = false
        printInfo.isVerticallyCentered = false
        printInfo.jobDisposition = .save
        printInfo.dictionary().setValue(printedURL, forKey: NSPrintInfo.AttributeKey.jobSavingURL.rawValue)

        let printOp = NSPrintOperation(view: textView, printInfo: printInfo)
        printOp.showsPrintPanel = false
        printOp.showsProgressPanel = false

        guard printOp.run() else {
            throw CocoaError(.fileWriteUnknown)
        }
        try MeetingExportBranding.writeBrandedPDF(from: printedURL, to: brandedURL)
        try Data(contentsOf: brandedURL).write(to: url, options: .atomic)
    }

    // MARK: - 3. SAVE PANEL

    static func presentSavePanel(_ panel: NSSavePanel, onSave: @escaping (URL) -> Void) {
        NSApp.activate()
        if let window = NSApp.keyWindow {
            panel.beginSheetModal(for: window) { response in
                guard response == .OK, let url = panel.url else { return }
                onSave(url)
            }
        } else {
            panel.begin { response in
                guard response == .OK, let url = panel.url else { return }
                onSave(url)
            }
        }
    }

    // MARK: - 4. MARKDOWN → NSAttributedString (NO WebKit)

    private static let bodyFont = NSFont.systemFont(ofSize: 13)
    private static let h1Font = NSFont.systemFont(ofSize: 22, weight: .bold)
    private static let h2Font = NSFont.systemFont(ofSize: 17, weight: .bold)
    private static let h3Font = NSFont.systemFont(ofSize: 14, weight: .semibold)
    private static let textColor = TranscriberTheme.appKitBlack

    static func buildAttributedString(from markdown: String) -> NSAttributedString {
        let result = NSMutableAttributedString()
        let lines = MeetingExportBranding.removingFooter(from: markdown).components(separatedBy: .newlines)

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.isEmpty {
                result.append(NSAttributedString(string: "\n", attributes: [.font: bodyFont]))
            } else if trimmed == "---" {
                let rule = NSMutableAttributedString(string: "\n", attributes: [.font: NSFont.systemFont(ofSize: MeetingExportPageMetrics.ruleGapSize)])
                let para = NSMutableParagraphStyle()
                para.paragraphSpacingBefore = 6
                para.paragraphSpacing = 6
                rule.addAttribute(.paragraphStyle, value: para, range: NSRange(location: 0, length: rule.length))
                result.append(rule)
            } else if trimmed.hasPrefix("### ") {
                let text = String(trimmed.dropFirst(4))
                result.append(styledLine(text + "\n", font: h3Font, spacingBefore: 8))
            } else if trimmed.hasPrefix("## ") {
                let text = String(trimmed.dropFirst(3))
                result.append(styledLine(text + "\n", font: h2Font, spacingBefore: 12))
            } else if trimmed.hasPrefix("# ") {
                let text = String(trimmed.dropFirst(2))
                result.append(styledLine(text + "\n", font: h1Font, spacingBefore: 14))
            } else if trimmed.hasPrefix("- [x] ") || trimmed.hasPrefix("- [X] ") {
                let text = String(trimmed.dropFirst(6))
                result.append(lineWithInlineBold("\u{2611} " + text + "\n", baseFont: bodyFont))
            } else if trimmed.hasPrefix("- [ ] ") {
                let text = String(trimmed.dropFirst(6))
                result.append(lineWithInlineBold("\u{2610} " + text + "\n", baseFont: bodyFont))
            } else if trimmed.hasPrefix("- ") {
                let text = String(trimmed.dropFirst(2))
                result.append(lineWithInlineBold("\u{2022} " + text + "\n", baseFont: bodyFont))
            } else {
                result.append(lineWithInlineBold(trimmed + "\n", baseFont: bodyFont))
            }
        }

        return result
    }

    private static func styledLine(_ text: String, font: NSFont, spacingBefore: CGFloat = 0) -> NSAttributedString {
        let para = NSMutableParagraphStyle()
        para.paragraphSpacingBefore = spacingBefore
        return NSAttributedString(string: text, attributes: [
            .font: font,
            .foregroundColor: textColor,
            .paragraphStyle: para
        ])
    }

    private static func lineWithInlineBold(_ text: String, baseFont: NSFont) -> NSAttributedString {
        let result = NSMutableAttributedString()
        let baseAttrs: [NSAttributedString.Key: Any] = [.font: baseFont, .foregroundColor: textColor]
        let boldFont = NSFontManager.shared.convert(baseFont, toHaveTrait: .boldFontMask)
        let boldAttrs: [NSAttributedString.Key: Any] = [.font: boldFont, .foregroundColor: textColor]

        var remaining = text[text.startIndex...]
        while let start = remaining.range(of: "**") {
            let before = remaining[remaining.startIndex..<start.lowerBound]
            if !before.isEmpty {
                result.append(NSAttributedString(string: String(before), attributes: baseAttrs))
            }
            remaining = remaining[start.upperBound...]

            if let end = remaining.range(of: "**") {
                let bold = remaining[remaining.startIndex..<end.lowerBound]
                result.append(NSAttributedString(string: String(bold), attributes: boldAttrs))
                remaining = remaining[end.upperBound...]
            } else {
                result.append(NSAttributedString(string: "**", attributes: baseAttrs))
            }
        }

        if !remaining.isEmpty {
            result.append(NSAttributedString(string: String(remaining), attributes: baseAttrs))
        }

        return result
    }

    // MARK: - 5. MARKDOWN → HTML (KEPT FOR TESTS)

    static func markdownToHTML(_ markdown: String) -> String {
        var htmlLines: [String] = []
        let hasBranding = markdown.hasSuffix(MeetingExportBranding.markdownFooter)
        let lines = MeetingExportBranding.removingFooter(from: markdown).components(separatedBy: .newlines)

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.isEmpty {
                htmlLines.append("<br>")
            } else if trimmed == "---" {
                htmlLines.append("<hr style='border:none;border-top:1px solid #ccc;margin:12px 0;'>")
            } else if trimmed.hasPrefix("### ") {
                htmlLines.append("<h3>\(escapeHTML(String(trimmed.dropFirst(4))))</h3>")
            } else if trimmed.hasPrefix("## ") {
                htmlLines.append("<h2>\(escapeHTML(String(trimmed.dropFirst(3))))</h2>")
            } else if trimmed.hasPrefix("# ") {
                htmlLines.append("<h1>\(escapeHTML(String(trimmed.dropFirst(2))))</h1>")
            } else if trimmed.hasPrefix("- [x] ") || trimmed.hasPrefix("- [X] ") {
                let text = inlineBoldHTML(escapeHTML(String(trimmed.dropFirst(6))))
                htmlLines.append("<p style='margin:2px 0;'>&#9745; \(text)</p>")
            } else if trimmed.hasPrefix("- [ ] ") {
                let text = inlineBoldHTML(escapeHTML(String(trimmed.dropFirst(6))))
                htmlLines.append("<p style='margin:2px 0;'>&#9744; \(text)</p>")
            } else if trimmed.hasPrefix("- ") {
                let text = inlineBoldHTML(escapeHTML(String(trimmed.dropFirst(2))))
                htmlLines.append("<p style='margin:2px 0;'>&bull; \(text)</p>")
            } else {
                htmlLines.append("<p style='margin:4px 0;'>\(inlineBoldHTML(escapeHTML(trimmed)))</p>")
            }
        }

        if hasBranding {
            htmlLines.append("<hr><p><img src=\"data:image/png;base64,\(MeetingExportBranding.logoData.base64EncodedString())\" alt=\"\(AppIdentity.displayName) logo\" width=\"24\" height=\"24\"> <a href=\"\(MeetingExportBranding.websiteURL.absoluteString)\">Exported with \(AppIdentity.displayName)</a></p>")
        }

        return """
        <!DOCTYPE html>
        <html>
        <head><meta charset="utf-8">
        <style>
        body { font-family: -apple-system, BlinkMacSystemFont, 'Helvetica Neue', sans-serif; font-size: 13px; line-height: 1.6; color: #1a1a1a; }
        h1 { font-size: 22px; margin: 16px 0 8px; }
        h2 { font-size: 17px; margin: 14px 0 6px; }
        h3 { font-size: 14px; margin: 10px 0 4px; }
        </style>
        </head>
        <body>
        \(htmlLines.joined(separator: "\n"))
        </body>
        </html>
        """
    }

    private static func escapeHTML(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    private static func inlineBoldHTML(_ html: String) -> String {
        var result = html
        while let start = result.range(of: "**"),
              let end = result[start.upperBound...].range(of: "**") {
            let bold = String(result[start.upperBound..<end.lowerBound])
            result = result[..<start.lowerBound] + "<strong>\(bold)</strong>" + result[end.upperBound...]
        }
        return result
    }

    // MARK: - 6. HELPERS

    static func suggestedFilename(
        meeting: MeetingRecord,
        content: MeetingExportContent,
        fileExtension: String = "pdf"
    ) -> String {
        let sanitized = String(
            meeting.title
                .components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { !$0.isEmpty }
                .joined(separator: "-")
                .lowercased()
                .prefix(50)
        )
        let stem = sanitized.isEmpty ? "meeting" : sanitized
        let suffix: String
        switch content {
        case .notes: suffix = "-notes"
        case .transcript: suffix = "-transcript"
        case .fullMeeting: suffix = ""
        }
        return "\(stem)\(suffix).\(fileExtension)"
    }

    static func formatExportDate(
        _ raw: String,
        locale: Locale = .current,
        timeZone: TimeZone = .current
    ) -> String {
        guard let date = MeetingBrowserLogic.parseDate(raw) else {
            return MeetingBrowserLogic.formatStartTime(raw, locale: locale, timeZone: timeZone)
        }
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private static func formatExportDuration(_ seconds: Double) -> String {
        let rounded = Int(seconds.rounded())
        if rounded >= 3600 {
            return "\(rounded / 3600)h \((rounded % 3600) / 60)m"
        }
        if rounded >= 60 {
            let m = rounded / 60
            let s = rounded % 60
            return s == 0 ? "\(m) minutes" : "\(m)m \(s)s"
        }
        return "\(rounded)s"
    }

    private static func showError(_ title: String, _ message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.runModal()
    }
}

// MARK: - PRINTED PAGE METRICS
/// Lengths of the printed page, which no zoom reaches.
private enum MeetingExportPageMetrics {
    /// The type size of the empty line that stands for a horizontal rule.
    static let ruleGapSize: CGFloat = 4
}
