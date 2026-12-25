// ───────────────────────────────────────────────────────────────
// MODULE: Controls State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of buttons, triggers, chips, switches and check boxes, for the screenshot reference. Every
// name, title and address in them is invented.
import SwiftUI
@testable import TranscriberApp

@MainActor
enum ControlsStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    static func screens() -> [Shot] { [] }

    static func components() -> [Shot] {
        [
            gallery("check-box-states", "The square check box, ticked and unticked, at rest, under the pointer, pressed, focused and disabled, and one with its label") {
                AnyView(VStack(alignment: .leading, spacing: rem(12)) {
                    ForEach([true, false], id: \.self) { isOn in
                        stateRow { _ in
                            Toggle("Keep the notes", isOn: .constant(isOn)).toggleStyle(ZoomedCheckboxStyle())
                        }
                    }
                    Toggle("Keep the notes", isOn: .constant(true)).toggleStyle(ZoomedCheckboxStyle(showsLabel: true))
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                })
            },
            gallery("selectable-card-states", "A card that can be chosen, chosen and not, at rest, under the pointer, pressed, focused and disabled, where its glyph and words turn tertiary") {
                AnyView(VStack(alignment: .leading, spacing: rem(12)) {
                    ForEach([true, false], id: \.self) { isSelected in
                        stateRow { _ in
                            Button {} label: {
                                VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                                    TranscriberIcon(.microphone, size: TranscriberTheme.glyphLarge)
                                        .transcriberCardInk(TranscriberTheme.textSecondary)
                                    Text("Meetings")
                                        .font(TranscriberTheme.headline())
                                        .transcriberCardInk(TranscriberTheme.textPrimary)
                                    Text("On this Mac")
                                        .font(TranscriberTheme.caption())
                                        .transcriberCardInk(TranscriberTheme.textSecondary)
                                }
                                .padding(TranscriberTheme.spacing16)
                            }
                            .buttonStyle(TranscriberSelectableCardStyle(isSelected: isSelected))
                        }
                    }
                })
            },
            gallery("chip-states", "A scope chip and a menu chip in the regular and the compact size, at rest, under the pointer, pressed, focused and disabled") {
                AnyView(VStack(alignment: .leading, spacing: rem(12)) {
                    ForEach([TranscriberControlSize.regular, .compact], id: \.self) { size in
                        stateRow { _ in
                            TranscriberScopeChipLabel(title: "All meetings").transcriberScopeChip(size: size)
                        }
                        stateRow { _ in
                            Text("All apps").transcriberMenuLabel(variant: .chip, size: size)
                        }
                    }
                })
            },
            gallery("capture-mode-switch-states", "The capture mode switch in icon and named forms, at rest, under the pointer, pressed, focused and disabled, with one ring around the whole switch while focused") {
                AnyView(VStack(alignment: .leading, spacing: rem(12)) {
                    stateRow { _ in
                        MeetingCaptureModeSwitch(mode: .call) { _ in }
                    }
                    stateRow { _ in
                        MeetingCaptureModeSwitch(mode: .inPerson, size: .mini) { _ in }
                    }
                    stateRow { _ in
                        MeetingCaptureModeSwitch(mode: .call, style: .named, onSelect: { _ in })
                    }
                })
            },
            gallery("key-cap-chosen", "A preview key cap at rest, chosen and held") {
                AnyView(HStack(spacing: rem(16)) {
                    TranscriberKeyCap(glyph: "\u{2325}", name: "option", style: .preview)
                    TranscriberKeyCap(glyph: "\u{2325}", name: "option", style: .preview, isChosen: true)
                    TranscriberKeyCap(glyph: "\u{2325}", name: "option", style: .preview, isPressed: true)
                })
            },
        ]
    }

    private static let states: [TranscriberForcedInteractionState] = [.rest, .hover, .pressed, .focused, .disabled]

    private static func stateRow(@ViewBuilder _ content: @escaping (TranscriberForcedInteractionState) -> some View) -> some View {
        HStack(spacing: rem(20)) {
            ForEach(states, id: \.self) { state in
                content(state)
                    .disabled(state == .disabled)
                    .environment(\.transcriberForcedInteractionState, state)
            }
        }
    }

    /// A gallery that grows with the zoom, margins too.
    private static func gallery(_ name: String, _ state: String, _ view: @escaping () -> AnyView) -> Shot {
        .init(name: name, state: state, fitWidth: 760, view: { _ in
            AnyView(view().padding(rem(20)).frame(maxWidth: .infinity, alignment: .topLeading)
                .background(TranscriberTheme.backgroundBase))
        }, canvas: .sheet, clearMargin: 20)
    }
}
