import SwiftUI
import SwiftData

struct TodayView: View {
    // shortcut: fetches every occurrence and filters to today in memory; fine for years of personal use, add a date predicate if it ever feels slow.
    @Query(sort: \Occurrence.scheduledAt) private var occurrences: [Occurrence]
    @State private var showAdd = false
    @State private var showSettings = false
    @State private var showDone = true
    @State private var undo: Engine.UndoInfo?
    @State private var completions = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            content(now: context.date)
        }
        .sheet(isPresented: $showAdd) { AddReminderView() }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .sensoryFeedback(.success, trigger: completions)
    }

    private func content(now: Date) -> some View {
        let today = occurrences.filter { Calendar.current.isDate($0.scheduledAt, inSameDayAs: now) }
        let awaiting = today.filter { $0.state.isOpen && ($0.state != .upcoming || $0.scheduledAt <= now) }
        let upcoming = today.filter { $0.state == .upcoming && $0.scheduledAt > now }
        let finished = today.filter { !$0.state.isOpen }
        let completed = today.filter { $0.state == .completed }.count

        return ZStack(alignment: .bottomTrailing) {
            Theme.background.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.xl) {
                    header(now: now)
                    ProgressCard(completed: completed, total: today.count - today.filter { $0.state == .skipped }.count)
                    if today.isEmpty { emptyState }
                    section("Awaiting confirmation", awaiting, now: now)
                    section("Upcoming", upcoming, now: now)
                    if !finished.isEmpty { doneSection(finished) }
                }
                .padding(.horizontal, Theme.Space.page)
                .padding(.top, Theme.Space.s)
                .padding(.bottom, 120)
                .animation(reduceMotion ? nil : Theme.spring, value: today.map(\.stateRaw))
            }
            .scrollIndicators(.hidden)

            addButton
            if let undo { undoToast(undo) }
        }
    }

    // MARK: Pieces

    private func header(now: Date) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(greeting(now))
                    .font(.title.weight(.semibold))
            }
            Spacer()
            Button { showSettings = true } label: {
                Image(systemName: "gearshape")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Settings")
        }
    }

    private func greeting(_ now: Date) -> String {
        switch Calendar.current.component(.hour, from: now) {
        case 5..<12: "Good morning."
        case 12..<17: "Good afternoon."
        default: "Good evening."
        }
    }

    private var emptyState: some View {
        VStack(spacing: Theme.Space.m) {
            Image(systemName: "sun.max")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(Theme.sage)
            Text("Nothing for today yet")
                .font(.headline)
            Text("Tap + to add your first reminder.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    @ViewBuilder
    private func section(_ title: String, _ items: [Occurrence], now: Date) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                Text(title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                ForEach(items) { o in
                    ReminderRow(occurrence: o, now: now) { complete(o) }
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
    }

    private func doneSection(_ items: [Occurrence]) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Button {
                withAnimation(reduceMotion ? nil : Theme.spring) { showDone.toggle() }
            } label: {
                HStack {
                    Text("Done").font(.headline)
                    Text("\(items.count)").font(.subheadline).foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(showDone ? 0 : -90))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(showDone ? "Collapses the done list" : "Shows the done list")

            if showDone {
                ForEach(items) { o in FinishedRow(occurrence: o) }
            }
        }
    }

    private var addButton: some View {
        Button { showAdd = true } label: {
            Image(systemName: "plus")
                .font(.title2.weight(.medium))
                .foregroundStyle(.white)
                .frame(width: 60, height: 60)
                .background(Theme.sageDeep, in: Circle())
                .shadow(color: Theme.sageDeep.opacity(0.35), radius: 12, y: 6)
        }
        .padding(.trailing, Theme.Space.page)
        .padding(.bottom, Theme.Space.l)
        .accessibilityLabel("Add reminder")
    }

    private func undoToast(_ info: Engine.UndoInfo) -> some View {
        HStack {
            Text("\(info.occurrence.title) done")
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
            Spacer()
            Button("Undo") {
                let item = info
                undo = nil
                Task { await Engine.shared.undo(item) }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.sage)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, Theme.Space.l)
        .frame(height: 52)
        .background(Color.black.opacity(0.88), in: Capsule())
        .padding(.horizontal, Theme.Space.page)
        .padding(.bottom, 92)
        .frame(maxWidth: .infinity)
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .task(id: info.occurrence.id) {
            try? await Task.sleep(for: .seconds(5))
            withAnimation(reduceMotion ? nil : Theme.spring) { undo = nil }
        }
    }

    private func complete(_ o: Occurrence) {
        Task {
            let info = await Engine.shared.complete(o)
            completions += 1
            withAnimation(reduceMotion ? nil : Theme.spring) { undo = info }
        }
    }
}

// MARK: - Rows

struct ReminderRow: View {
    let occurrence: Occurrence
    let now: Date
    let onComplete: () -> Void

    private var overdue: Bool { occurrence.state != .upcoming || occurrence.scheduledAt <= now }

    private var status: String? {
        switch occurrence.state {
        case .snoozed:
            if let until = occurrence.snoozedUntil { return "Snoozed until \(until.formatted(date: .omitted, time: .shortened))" }
            return "Snoozed"
        case .awaiting: return "Awaiting confirmation"
        case .upcoming where overdue: return "Awaiting confirmation"
        default: return nil
        }
    }

    var body: some View {
        HStack(spacing: Theme.Space.m) {
            Image(systemName: occurrence.symbol)
                .font(.body.weight(.medium))
                .foregroundStyle(overdue ? Theme.amber : Theme.sageDeep)
                .frame(width: 40, height: 40)
                .background(overdue ? Theme.amberWash : Theme.sageWash,
                            in: RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(occurrence.title)
                    .font(.body.weight(.semibold))
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let status {
                    Text(status)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Theme.amber)
                }
            }
            Spacer(minLength: Theme.Space.s)

            Button(action: onComplete) {
                Circle()
                    .strokeBorder(Theme.sage, lineWidth: 2)
                    .frame(width: 30, height: 30)
                    .frame(width: 48, height: 48)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Mark \(occurrence.title) as done")
        }
        .padding(.leading, Theme.Space.l)
        .padding(.trailing, Theme.Space.s)
        .padding(.vertical, Theme.Space.m)
        .card(radius: Theme.Radius.row)
        .accessibilityElement(children: .contain)
    }

    private var subtitle: String {
        let time = occurrence.scheduledAt.formatted(date: .omitted, time: .shortened)
        return occurrence.detail.isEmpty ? time : "\(occurrence.detail) · \(time)"
    }
}

struct FinishedRow: View {
    let occurrence: Occurrence

    private var label: (icon: String, text: String) {
        switch occurrence.state {
        case .completed:
            return ("checkmark.circle.fill", occurrence.completedAt.map { "Done \($0.formatted(date: .omitted, time: .shortened))" } ?? "Done")
        case .skipped: return ("forward.end.circle", "Skipped")
        default: return ("exclamationmark.circle", "Missed")
        }
    }

    var body: some View {
        HStack(spacing: Theme.Space.m) {
            Image(systemName: label.icon)
                .foregroundStyle(Theme.sage)
                .accessibilityHidden(true)
            Text(occurrence.title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(label.text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .font(.body)
        .padding(.horizontal, Theme.Space.l)
        .frame(minHeight: 48)
        .background(Theme.sageWash.opacity(0.7), in: RoundedRectangle(cornerRadius: Theme.Radius.row, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct ProgressCard: View {
    let completed: Int
    let total: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var fraction: Double { total == 0 ? 0 : Double(completed) / Double(total) }

    private var message: String {
        if total == 0 { return "A calm day." }
        if completed >= total { return "All done for today." }
        if completed == 0 { return "One step at a time." }
        return "\(total - completed) to go."
    }

    var body: some View {
        HStack(spacing: Theme.Space.l) {
            ZStack {
                Circle().stroke(Theme.sage.opacity(0.22), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: fraction)
                    .stroke(Theme.sageDeep, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.5), value: fraction)
                Text("\(completed)/\(total)")
                    .font(.footnote.weight(.semibold))
                    .monospacedDigit()
            }
            .frame(width: 58, height: 58)

            VStack(alignment: .leading, spacing: 2) {
                Text("Daily progress").font(.headline)
                Text(message).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(Theme.Space.l + 2)
        .background(Theme.sageWash, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Daily progress: \(completed) of \(total) done. \(message)")
    }
}
