// ───────────────────────────────────────────────────────────────
// MODULE: Time Turner Page
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import MuesliCore

/// A shared day and retained navigation selection across History and Recap.
struct TimeTurnerPage: View {
    @Bindable var appState: AppState
    let controller: MuesliController
    @State private var dayMoments: [VisualMemoryItem] = []
    @State private var cachedDay: Date?
    @State private var dateAnchorModel = MuesliMenuAnchorModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: rem(18)) {
                ViewThatFits(in: .horizontal) {
                    ZStack {
                        HStack {
                            pageTitle
                            Spacer(minLength: rem(20))
                            captureControls.fixedSize()
                        }
                        if appState.timeTurnerSection != .todos { dayControls.fixedSize() }
                    }.frame(minWidth: rem(1050))
                    VStack(alignment: .leading, spacing: rem(12)) {
                        pageTitle
                        captureControls
                        if appState.timeTurnerSection != .todos { dayControls.frame(maxWidth: .infinity) }
                    }
                }
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: rem(24)) {
                        tab("History", section: .history)
                        tab("Recap", section: .recap)
                        tab("To-dos", section: .todos)
                    }
                    Divider().overlay(MuesliTheme.surfaceBorder)
                }
                if appState.timeTurnerSection == .todos {
                    TimeTurnerTodosView(appState: appState, controller: controller)
                        .id(appState.timeTurnerNavigationID)
                } else if appState.timeTurnerShowsRecap {
                    TimeTurnerRecapView(day: appState.timeTurnerDay, selection: appState.timeTurnerSelectedRecap, controller: controller) { capture in
                        appState.openTimeTurnerCapture(capture)
                    }
                    .frame(maxWidth: rem(820), alignment: .leading)
                } else {
                    MemoryExplorerView(initialMoment: appState.timeTurnerSelectedCapture ??
                        dayMoments.last,
                        memory: controller.visualMemory, inline: true, externalDay: $appState.timeTurnerDay,
                        onNavigate: { day, time in
                            appState.timeTurnerDay = day
                            let moments = cachedDay.map { Calendar.current.isDate($0, inSameDayAs: day) } == true
                                ? dayMoments : []
                            if let index = VisualMemoryDayTimeline.nearestIndex(in: moments, to: time) {
                                appState.timeTurnerSelectedCapture = moments[index]
                            }
                        })
                        .id(appState.timeTurnerNavigationID)
                }
            }
            // The shared page insets, so the title sits where every other page title sits.
            .padding(.horizontal, MuesliTheme.pageInset)
            .padding(.top, MuesliTheme.pageTop)
            .padding(.bottom, MuesliTheme.pageInset)
        }.task(id: "\(appState.timeTurnerDay)|\(controller.visualMemory.catalogRevision)") {
            let day = appState.timeTurnerDay
            let moments = (try? await controller.visualMemory.moments(on: day)) ?? []
            guard !Task.isCancelled else { return }
            dayMoments = moments
            cachedDay = day
        }
    }

    private var pageTitle: some View {
        // The page title every dashboard page shares: 24 point medium in primary text.
        Text("Time Turner").font(MuesliTheme.title1()).foregroundStyle(MuesliTheme.textPrimary).fixedSize()
            .accessibilityAddTraits(.isHeader)
    }

    private func tab(_ title: String, section: AppState.TimeTurnerSection) -> some View {
        let selected = appState.timeTurnerSection == section
        return Button { appState.timeTurnerFocusedTodo = nil; appState.timeTurnerSection = section } label: {
            Text(title)
                .font(MuesliTheme.font(size: 14, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? MuesliTheme.textPrimary : MuesliTheme.textSecondary)
                .padding(.vertical, rem(10))
                .overlay(alignment: .bottom) {
                    Rectangle().fill(selected ? MuesliTheme.accent : Color.clear).frame(height: rem(2))
                        .allowsHitTesting(false)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var captureControls: some View {
        TimeTurnerControls(controller: controller, appState: appState, isExpanded: .constant(true), standalone: true)
    }
    private var dayControls: some View {
        HStack(spacing: rem(10)) {
            Button { moveDay(-1) } label: { MuesliIcon(.caretLeft, size: MuesliTheme.glyphMedium) }.accessibilityLabel("Previous day")
                .disabled(Calendar.current.startOfDay(for: browsingDay) <= earliestDay)
            Button { openDayCalendar() } label: {
                HStack(spacing: rem(8)) {
                    Text(appState.timeTurnerShowsRecap ? (appState.timeTurnerSelectedRecap?.dayLabel ?? dayLabel) : dayLabel)
                    MuesliIcon(.calendarBlank, size: MuesliTheme.glyphMedium)
                }.font(MuesliTheme.body()).frame(width: rem(160), alignment: .center)
            }
            .background(MuesliMenuAnchorReader(model: dateAnchorModel).frame(width: 0, height: 0).accessibilityHidden(true))
            .accessibilityLabel("Choose history date")
            Button { moveDay(1) } label: { MuesliIcon(.caretRight, size: MuesliTheme.glyphMedium) }
                .accessibilityLabel("Next day").disabled(Calendar.current.isDateInToday(browsingDay))
        }
        .onChange(of: appState.timeTurnerDay) { _, day in
            if let capture = appState.timeTurnerSelectedCapture, !Calendar.current.isDate(capture.capturedAt, inSameDayAs: day) {
                appState.timeTurnerSelectedCapture = nil
            }
        }
    }
    private var earliestDay: Date {
        Calendar.current.startOfDay(for: min(controller.visualMemory.captureReadyAt ?? Date(), Date()))
    }
    private var dayLabel: String { appState.timeTurnerDay.formatted(.dateTime.day().month(.abbreviated).year()) }

    private var browsingDay: Date {
        appState.timeTurnerShowsRecap ? (appState.timeTurnerSelectedRecap?.browsingDay() ?? appState.timeTurnerDay) : appState.timeTurnerDay
    }

    private func openDayCalendar() {
        MuesliDatePanelHost.shared.present(selection: browsingDay, range: earliestDay...Date(),
                                           anchor: .list(trigger: dateAnchorModel.screenFrame),
                                           parent: dateAnchorModel.window) { date in
            appState.timeTurnerSelectedRecap = nil
            appState.timeTurnerDay = max(earliestDay, min(Date(), date))
        }
    }

    private func moveDay(_ offset: Int) {
        if let day = Calendar.current.date(byAdding: .day, value: offset, to: browsingDay) {
            appState.timeTurnerSelectedRecap = nil
            appState.timeTurnerDay = max(earliestDay, min(Date(), day))
        }
    }
}
