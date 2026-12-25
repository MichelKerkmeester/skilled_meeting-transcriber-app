// ───────────────────────────────────────────────────────────────
// MODULE: Templates State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of Templates, for the screenshot reference. Every
// name, title and address in them is invented.
import AppKit
import TranscriberCore
import SwiftUI
@testable import TranscriberApp

@MainActor
enum TemplatesStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    static func screens() -> [Shot] {
        [
            page("57s-templates-starter",
                 "The one to one starter on one page, read only: its instructions, its layout as the document it makes with a chip for each placeholder and no plus or grip, and the sample result with the starter's own headings",
                 size: NSSize(width: 1440, height: 1500)) { fixture in
                let starter = MeetingTemplates.builtIns.first { $0.skeleton?.contains("## Commitments") == true }
                fixture.templatesRenderState = TemplatesPageRenderState(selection: starter?.id)
            },
            page("57t-templates-instructions-only",
                 "A template with instructions only: the empty layout says the instructions decide it, and the sample result lists the headings they ask for",
                 size: NSSize(width: 1225, height: 1300)) { fixture in
                var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.promptOnlyTemplate)
                draft.prompt = "## Lantern Budget\nKeep each point short.\n\n### Path Decision\nSay who decided."
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.promptOnlyTemplateID,
                                                                        draft: draft)
            },
            page("57u-templates-missing-name",
                 "A new template with instructions and no name: the header reads Unsaved with 1 error, Save rests and Cancel is live",
                 size: NSSize(width: 1225, height: 800)) { fixture in
                let draft = MeetingTemplatesPageLogic.Draft(prompt: "Summarize the decisions and who owns them.")
                fixture.templatesRenderState = TemplatesPageRenderState(draft: draft)
            },
            page("57v-templates-long-name",
                 "A template whose long name takes two lines beside its icon, above the default switch and the fields on one right edge",
                 size: NSSize(width: 860, height: 760)) { fixture in
                var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.structuredTemplate)
                draft.name = longName
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID,
                                                                        draft: draft)
            },
            page("57w-templates-layout-hover",
                 "A line of the layout under the pointer: the plus and the six dot grip stand left of it, inside the edge",
                 size: tall) { fixture in
                fixture.templatesRenderState = open(editor: .init(hoveredBlockIndex: 2)) { _ in }
            },
            page("57w2-templates-layout-selection",
                 "A word of the layout selected: the formatting bar over it, without Ask or Improve",
                 size: tall) { fixture in
                let word = NotesEditorRenderState(selectionBubbleIndex: 1,
                                                  selectionBubbleRange: NSRange(location: 0, length: 4))
                fixture.templatesRenderState = open(editor: word) { _ in }
            },
            page("57w3-templates-layout-insert-menu",
                 "The insert menu of the layout: the placeholders by name before the block types",
                 size: tall) { fixture in
                fixture.templatesRenderState = open(editor: .init(slashIndex: 2)) { _ in }
            },
            opening("template-placeholder",
                    page("57w6-templates-insert-placeholder",
                         "The menu of Insert placeholder under its button and on its right edge: the six placeholders by name",
                         size: board) { fixture in
                        fixture.templatesRenderState = open { _ in }
                    }),
            page("57w7-templates-title-key-focus",
                 "The name of the template holding the caret after a key: the 2 point ring with its 2 point gap around the field",
                 size: board) { fixture in
                TranscriberFocusModality.shared.apply(input: .keyDown)
                fixture.templatesRenderState = open(focus: .title) { _ in }
            },
            page("57w4-templates-layout-one-error",
                 "One unknown placeholder: the notice with Remove line, the line marked in the document and the sample result asking to fix the layout",
                 size: tall) { fixture in
                fixture.templatesRenderState = open { $0.skeleton += "\n## Follow-up\n{{owner}}" }
            },
            page("57w5-templates-layout-text-focus",
                 "The layout shown as text and holding the caret, with an unknown placeholder: ring and error edge together over the numbered lines",
                 size: tall) { fixture in
                TranscriberFocusModality.shared.apply(input: .keyDown)
                var state = open(focus: .layout) { $0.skeleton += "\n## Follow-up\n{{owner}}" }
                state.showsRawLayout = true
                fixture.templatesRenderState = state
            },
            page("57x-templates-name-error",
                 "A template without a name after the jump: the red edge around the name and Enter a template name under it, on the line the name starts on",
                 size: board) { fixture in
                var state = open { $0.name = "" }
                state.showsNameError = true
                fixture.templatesRenderState = state
            },
            page("57y-templates-row-states",
                 "The list with one row selected, one under the pointer and one with the keyboard, three different looks",
                 size: board) { fixture in
                var state = TemplatesPageRenderState(
                    selection: SampleLibrary.structuredTemplateID,
                    rowStates: [SampleLibrary.promptOnlyTemplateID: .hover, MeetingTemplates.autoID: .focused])
                state.staysOnList = true
                fixture.templatesRenderState = state
            },
            page("57y2-templates-row-drop",
                 "A template dragged over a row: the 2 point line shows where it lands",
                 size: board) { fixture in
                // A drag starts on the list, so one column shows the list and not the open template.
                var state = TemplatesPageRenderState(
                    selection: SampleLibrary.promptOnlyTemplateID, dropTarget: SampleLibrary.structuredTemplateID)
                state.staysOnList = true
                fixture.templatesRenderState = state
            },
            page("57z-templates-new-draft",
                 "A fresh draft: Untitled template, no error counted, Start from a starter under the name, Cancel live and Save resting",
                 size: board) { fixture in
                fixture.templatesRenderState = TemplatesPageRenderState(draft: .init())
            },
            page("57za-templates-long-layout",
                 "A layout of 40 lines with one of 90 characters that wraps in a narrow window: the document as high as its text, the broken line marked and no scroll bar inside it",
                 size: NSSize(width: 740, height: 2200)) { fixture in
                fixture.sidebarPresentation.update(isCompact: true)
                fixture.templatesRenderState = open { $0.skeleton = longLayout }
            },
            page("57zb-templates-three-errors",
                 "Three unknown placeholders: 3 errors in the header, 1 of 3 in the notice and each line marked in the document",
                 size: tall) { fixture in
                fixture.templatesRenderState = open { $0.skeleton = "# {{title}}\n{{owner}}\n{{mood}}\n## Summary\n{{summary}}\n{{room}}" }
            },
            withScrollBars(page("57zc-templates-many",
                 "Twenty custom templates, two of them with long names that end in dots before the plate edge: the list scrolls alone beside a still editor",
                 size: board) { fixture in
                seedMany(fixture)
                var state = TemplatesPageRenderState(selection: "sample-3")
                state.staysOnList = true
                fixture.templatesRenderState = state
            }),
            page("57zd-templates-imported", "The result of an import in one quiet notice with its close button",
                 size: board) { fixture in
                fixture.templatesRenderState = TemplatesPageRenderState(
                    selection: SampleLibrary.structuredTemplateID,
                    notice: .init(message: TranscriberController.importSummary(added: 1, updated: 1, skipped: 0),
                                  isError: false))
            },
            page("57zd2-templates-importing", "An import on its way: Importing… stands dimmed beside New",
                 size: board) { fixture in
                var state = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID, isImporting: true)
                state.staysOnList = true
                fixture.templatesRenderState = state
            },
            page("57ze-templates-import-failed", "An import that failed: the notice in the failure tone with its close button",
                 size: board) { fixture in
                fixture.templatesRenderState = TemplatesPageRenderState(
                    selection: SampleLibrary.structuredTemplateID,
                    notice: .init(message: "Could not read the template file.", isError: true))
            },
            page("57zf-templates-actions", "The Actions panel open under the header for a custom template, with Move, Duplicate, Export and Delete",
                 size: board) { fixture in
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID,
                                                                        opensActions: true)
            },
            page("57zg-templates-icon-picker", "The icon grid open under the icon button with the present icon marked",
                 size: board) { fixture in
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID,
                                                                        opensIconPicker: true)
            },
            page("57zh-templates-list-one-column",
                 "The list alone at 150 percent zoom, as the page opens in the usual window: Custom, Import and New, then the starters, with 24 at both sides",
                 size: NSSize(width: 1225, height: 800), zoom: .percent150) { fixture in
                fixture.templatesRenderState = TemplatesPageRenderState()
            },
            page("57zi-templates-rest-short", "An open template at rest in the short window: one document, no mode switch",
                 size: NSSize(width: 1410, height: 690)) { fixture in
                fixture.templatesRenderState = open { _ in }
            },
            page("57zi2-templates-rest-150",
                 "An open template at 150 percent zoom in the usual window, the sample result under the layout",
                 size: NSSize(width: 1440, height: 2000), zoom: .percent150) { fixture in
                fixture.templatesRenderState = open { _ in }
            },
            page("57zj-templates-auto", "The starter Auto: one notice in the form of the other starters says what it is for",
                 size: board) { fixture in
                fixture.templatesRenderState = TemplatesPageRenderState(selection: MeetingTemplates.autoID)
            },
            page("57zk-templates-leave-min", "The leave question at the 520 point minimum window: the buttons stand under the text",
                 size: NSSize(width: 520, height: 760)) { fixture in
                fixture.sidebarPresentation.update(isCompact: true)
                var state = open { $0.prompt += " Flag open questions." }
                state.pendingSelection = SampleLibrary.promptOnlyTemplateID
                fixture.templatesRenderState = state
            },
            page("57zl-templates-narrow", "An open template in one column: Back, the document and the sample result under the layout",
                 size: NSSize(width: 740, height: 1700)) { fixture in
                fixture.sidebarPresentation.update(isCompact: true)
                fixture.templatesRenderState = open { _ in }
            },
            page("57zn-templates-save-failed", "A save that failed: the reason under the name in the error ink, and the draft still open",
                 size: board) { fixture in
                var state = open { $0.prompt += " Flag open questions." }
                state.saveError = "Could not save the template to config.json."
                fixture.templatesRenderState = state
            },
        ]
    }

    private static let board = NSSize(width: 1440, height: 900)
    /// The width of the board, high enough to hold the layout of an open template.
    private static let tall = NSSize(width: 1440, height: 1300)
    private static let longName = "Quarterly planning and retrospective review for the whole product team"

    /// 40 lines, the third one long enough to wrap in a narrow window and the fourth one wrong.
    private static let longLayout: String = {
        let long = "Write down what was agreed, who asked for it, and which open point still needs an answer now."
        let rest = (1...36).map { $0 % 3 == 1 ? "## Part \($0 / 3 + 1)" : ($0 % 3 == 2 ? "Notes on this part" : "") }
        return (["# {{title}}", "Date: {{date}}", long, "{{owner}}"] + rest).joined(separator: "\n")
    }()

    /// The structured template open as a draft with `change` made to it.
    private static func open(focus: TemplatesPageRenderState.Field? = nil,
                             editor: NotesEditorRenderState? = nil,
                             _ change: (inout MeetingTemplatesPageLogic.Draft) -> Void) -> TemplatesPageRenderState {
        var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.structuredTemplate)
        change(&draft)
        return TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID, draft: draft,
                                        editor: editor, focus: focus)
    }

    private static func seedMany(_ fixture: Fixture) {
        _ = fixture.controller.updateConfig {
            $0.customMeetingTemplates = (1...20).map { index in
                CustomMeetingTemplate(id: "sample-\(index)",
                                      name: index == 2 || index == 9 ? "\(longName) \(index)" : "Project review \(index)",
                                      prompt: "Keep each point short.",
                                      skeleton: index.isMultiple(of: 2) ? "## Summary\n{{summary}}" : nil)
            }
            $0.defaultMeetingTemplateID = "sample-1"
        }
    }

    private static func page(_ name: String, _ state: String, size: NSSize, zoom: TranscriberZoomStep? = nil,
                             prepare: @escaping (Fixture) -> Void) -> Shot {
        Shot(name: name, state: state, size: size, zoom: zoom, prepare: { fixture in
            // A panel left open by the shot before would hang over this one.
            TranscriberCustomPanelHost.shared.close(notify: false)
            // A caret draws its ring only after a key, so every shot starts from the pointer.
            TranscriberFocusModality.shared.apply(input: .leftMouseDown)
            fixture.seedTemplates()
            prepare(fixture)
            fixture.show(.templates)
        }, view: { $0.dashboard })
    }

    /// Draws the scroll bars that always show, as with a mouse, so the picture holds them. A
    /// picture taken off screen paints no scroller, so the knob is drawn from the scroll view.
    private static func withScrollBars(_ shot: Shot) -> Shot {
        var shot = shot
        shot.terms.showsScrollBars = true
        shot.afterLayout = { _, window in
            // The sidebar's own list starts on the window's left edge and is passed by.
            ShotScrollKnob.lay(over: window) {
                $0.convert($0.bounds, to: nil).minX > window.frame.width / 10
            }
        }
        return shot
    }

    /// A picture taken off screen paints no scroller, so this draws the knob in the room the page's
    /// own scroll view keeps for it. It reads that view as it is captured, and draws nothing where
    /// all of the page is in sight.
    final class ShotScrollKnob: NSView {
        private weak var scroll: NSScrollView?

        /// Lays a knob on every scroll view of the window that `picks` takes.
        static func lay(over window: NSWindow, where picks: (NSScrollView) -> Bool) {
            func scrolls(_ view: NSView) -> [NSScrollView] {
                (view as? NSScrollView).map { [$0] } ?? view.subviews.flatMap(scrolls)
            }
            for scroll in window.contentView.map(scrolls) ?? [] where picks(scroll) {
                let knob = ShotScrollKnob(frame: scroll.bounds)
                knob.scroll = scroll
                scroll.addSubview(knob, positioned: .above, relativeTo: nil)
            }
        }

        override var isFlipped: Bool { true }

        override func draw(_ dirtyRect: NSRect) {
            guard let scroll, let document = scroll.documentView else { return }
            let seen = scroll.contentView.bounds
            let length = document.frame.height
            guard length > seen.height + 1 else { return }
            let room = NSScroller.scrollerWidth(for: .regular, scrollerStyle: .legacy)
            let height = bounds.height * seen.height / length
            let offset = document.isFlipped ? seen.origin.y : length - seen.maxY
            let travelled = min(1, max(0, offset / (length - seen.height)))
            let knob = NSRect(x: bounds.width - room, y: (bounds.height - height) * travelled,
                              width: room, height: height).insetBy(dx: room / 4, dy: 2)
            NSColor(white: 1, alpha: 0.3).setFill()
            NSBezierPath(roundedRect: knob, xRadius: knob.width / 2, yRadius: knob.width / 2).fill()
        }
    }

    /// Opens the menu of one trigger once the page stands, so it hangs where its button is.
    private static func opening(_ itemID: String, _ shot: Shot) -> Shot {
        var shot = shot
        shot.afterLayout = { _, window in
            _ = TranscriberMenuTriggerRegistry.shared.open(matching: { $0 == itemID }, in: window)
        }
        return shot
    }

    static func components() -> [Shot] {
        [
            gallery("sample-notes-preview-long", "The sample card with long tasks, long names and five people: tasks wrap, the chips on their first line",
                    width: 620),
            gallery("sample-notes-preview-narrow", "The same card under 480 points: the chips stand under their task", width: 420),
        ]
    }

    private static func gallery(_ name: String, _ state: String, width: CGFloat) -> Shot {
        Shot(name: name, state: state, fitWidth: width + 40, view: { _ in
            AnyView(TranscriberSampleNotesPreview(content: longSample)
                .frame(width: rem(width))
                .padding(rem(20))
                .background(TranscriberTheme.backgroundBase))
        }, canvas: .sheet)
    }

    /// The gallery sample in the section order the page draws, which the convenience init does
    /// not keep: Summary, Action items, Decisions.
    private static let longSample = SampleNotesContent(
        title: "Pilot planning", date: "14 October 2026",
        attendees: ["Nila Venn", "Tomi Dax", "Oda Lund", "Bartholomew Quillfeather", "Ines Marr"],
        sections: [
            SampleNotesSection(heading: "Summary",
                               blocks: [.text("The team agreed to begin with five pilot groups and to keep the present welcome flow.")]),
            SampleNotesSection(heading: "Action items", blocks: [.actionItems([
                SampleNotesActionItem(title: "Write the invitation for the five pilot groups and ask each of them for one contact who can answer questions during the first two weeks",
                                      owner: "Bartholomew Quillfeather", due: "17 Oct"),
                SampleNotesActionItem(title: "Book the review", owner: "Nila Venn", due: "20 Oct", isChecked: true),
                SampleNotesActionItem(title: "Share the notes", owner: nil, due: nil),
            ])]),
            SampleNotesSection(heading: "Decisions",
                               blocks: [.decisions(["Start with five pilot groups", "Keep the present welcome flow until the first review"])]),
        ])
}

private extension TranscriberFocusModality {
    /// Reports a click, or a Tab for `.keyDown`, as the window's own event monitor would.
    func apply(input type: NSEvent.EventType) {
        let event = type == .keyDown
            ? NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0,
                               context: nil, characters: "\t", charactersIgnoringModifiers: "\t", isARepeat: false,
                               keyCode: TranscriberFocusModalityLogic.tabKeyCode)
            : NSEvent.mouseEvent(with: type, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0,
                                 context: nil, eventNumber: 0, clickCount: 1, pressure: 1)
        if let event { apply(event, responder: .control) }
    }
}
