import SwiftData
import SwiftUI

/// Picks the one line to show for a day in the month list: important first, then events.
private func headline(_ items: [Entry]) -> Entry? {
    items.sorted { a, b in
        func rank(_ e: Entry) -> Int { e.important ? 0 : (e.kind == .event ? 1 : (e.kind == .migrated ? 3 : 2)) }
        return rank(a) != rank(b) ? rank(a) < rank(b) : a.createdAt < b.createdAt
    }.first
}

// MARK: - Month

/// One line per day of the month, with the day's main entry beside it.
struct MonthScreen: View {
    @Query(sort: \Entry.createdAt) private var all: [Entry]
    @Environment(\.palette) private var p
    @Environment(AppState.self) private var app
    @State private var month: Day?

    var body: some View {
        let shown = month ?? Day(y: app.day.y, m: app.day.m, d: 1)
        let prefix = shown.monthPrefix
        let byDay = Dictionary(grouping: all.filter { $0.dayKey.hasPrefix(prefix) }, by: \.dayKey)
        let count = byDay.values.reduce(0) { $0 + $1.count }

        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Button { month = shown.addingMonths(-1) } label: { chev("chevron.left") }
                    .buttonStyle(TapStyle()).accessibilityLabel("Previous month")
                Spacer()
                Caps(String(shown.y), size: 11)
                Spacer()
                Button { month = shown.addingMonths(1) } label: { chev("chevron.right") }
                    .buttonStyle(TapStyle()).accessibilityLabel("Next month")
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 6)

            HStack(alignment: .bottom, spacing: 10) {
                DisplayText(shown.monthName, size: 72).layoutPriority(1)
                VStack(alignment: .leading, spacing: 6) {
                    RuleLine()
                    Caps("\(count) entries", size: 10, weight: .semibold, tracking: 0.2)
                }
                .padding(.bottom, 10)
                .frame(minWidth: 60)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 18)

            VStack(spacing: 0) {
                ForEach(1...shown.daysInMonth, id: \.self) { d in
                    let day = Day(y: shown.y, m: shown.m, d: d)
                    let items = byDay[day.key] ?? []
                    MonthRow(day: day, items: items) { app.open(day) }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .animation(.easeInOut(duration: 0.25), value: shown)
    }

    private func chev(_ name: String) -> some View {
        Image(systemName: name).font(.system(size: 12, weight: .medium)).foregroundStyle(p.ink3)
            .frame(width: 32, height: 32).contentShape(Rectangle())
    }
}

private struct MonthRow: View {
    let day: Day
    let items: [Entry]
    let open: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        let top = headline(items)
        let quiet = day.isWeekend && top == nil
        Button(action: open) {
            HStack(spacing: 8) {
                DayNum(n: day.d, highlight: day.isToday, boxed: day.isToday, muted: quiet)
                    .frame(width: 28, alignment: .leading)
                Tick(strong: top != nil).frame(width: 14)
                Text(day.weekdayShort.capitalized)
                    .font(.manrope(10, .semibold)).tracking(1)
                    .foregroundStyle(p.ink4)
                    .frame(width: 30, alignment: .leading)
                if let top {
                    Text(top.text)
                        .font(.manrope(14, top.important ? .semibold : .regular))
                        .foregroundStyle(top.kind == .done ? p.ink3 : p.ink)
                        .strikethrough(top.kind == .done, color: p.ink3)
                        .lineLimit(1)
                        .highlighter(top.important)
                    if items.count > 1 {
                        Text("+\(items.count - 1)").font(.manrope(11, .medium)).foregroundStyle(p.ink4)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 7)
            .overlay(alignment: .bottom) { RuleLine(soft: true) }
            .opacity(quiet ? 0.55 : 1)
        }
        .buttonStyle(TapStyle())
    }
}

// MARK: - Future

/// The next six months, at a glance.
struct FutureScreen: View {
    @Query(sort: \Entry.dayKey) private var all: [Entry]
    @Environment(\.palette) private var p
    @Environment(AppState.self) private var app

    var body: some View {
        let months = (1...6).map { Day.today.addingMonths($0) }
        VStack(alignment: .leading, spacing: 0) {
            PageTitle(title: "Future", subtitle: "The next six months, at a glance")

            VStack(alignment: .leading, spacing: 22) {
                ForEach(months, id: \.self) { month in
                    let items = all.filter { $0.dayKey.hasPrefix(month.monthPrefix) && $0.kind != .migrated }
                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Text(month.monthName).font(.manrope(12, .bold)).tracking(0.7).foregroundStyle(p.ink)
                            Spacer()
                            Button { app.newEntry(on: Day(y: month.y, m: month.m, d: 1)) } label: {
                                Image(systemName: "plus").font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(p.ink3).frame(width: 22, height: 18)
                            }
                            .buttonStyle(TapStyle())
                            .accessibilityLabel("Add to \(month.monthName)")
                            Caps("\(items.count)", size: 10, weight: .semibold, tracking: 0.1)
                        }
                        .padding(.vertical, 5)
                        .padding(.horizontal, 10)
                        .background(p.ruleSoft)
                        .overlay(alignment: .leading) { Rectangle().fill(p.ink).frame(width: 3) }
                        .padding(.bottom, 6)

                        ForEach(items) { e in
                            Button { app.edit(e) } label: {
                                HStack(spacing: 8) {
                                    DayNum(n: e.day.d, highlight: e.important, boxed: e.important)
                                        .frame(width: 28, alignment: .leading)
                                    Tick().frame(width: 10)
                                    Text(e.text)
                                        .font(.manrope(14, e.important ? .semibold : .regular))
                                        .foregroundStyle(e.kind == .done ? p.ink3 : p.ink)
                                        .strikethrough(e.kind == .done, color: p.ink3)
                                        .highlighter(e.important)
                                    Spacer(minLength: 0)
                                }
                                .padding(.vertical, 5)
                                .padding(.horizontal, 10)
                                .overlay(alignment: .bottom) { RuleLine(soft: true) }
                            }
                            .buttonStyle(TapStyle())
                            .contextMenu { EntryMenu(entry: e) }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
    }
}

// MARK: - Week

/// Monday to Sunday, with the first few bullets of each day.
struct WeekScreen: View {
    @Query(sort: \Entry.createdAt) private var all: [Entry]
    @Environment(\.palette) private var p
    @Environment(AppState.self) private var app
    var onOpen: (Day) -> Void

    var body: some View {
        let day = app.day
        VStack(alignment: .leading, spacing: 0) {
            Caps("Week \(day.weekOfMonth) · \(day.monthShort)", size: 11, tracking: 0.2)
                .padding(.bottom, 10)
            DisplayText("This week", size: 48).padding(.bottom, 14)

            ForEach(day.week, id: \.self) { d in
                let items = all.filter { $0.dayKey == d.key }
                Button { onOpen(d) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Caps(d.weekdayShort, size: 10, tracking: 0.2, color: d.isToday ? p.pencilRed : p.ink3)
                                .frame(width: 32, alignment: .leading)
                            Text(d.padded)
                                .font(.manrope(18, .bold)).monospacedDigit()
                                .foregroundStyle(d.isToday ? p.pencilRed : p.ink)
                                .pencilBox(d.isToday)
                            RuleLine(soft: true)
                            Caps(items.isEmpty ? "—" : "\(items.count)", size: 10, weight: .semibold, tracking: 0.1)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            ForEach(items.prefix(3)) { e in
                                HStack(spacing: 8) {
                                    BulletGlyph(kind: e.kind, size: 10)
                                    Text(e.text).font(.manrope(13)).lineLimit(1)
                                        .strikethrough(e.kind == .done)
                                }
                                .foregroundStyle(e.kind == .done ? p.ink3 : p.ink2)
                            }
                            if items.count > 3 {
                                Text("+\(items.count - 3) more").font(.manrope(11, .medium)).foregroundStyle(p.ink3)
                            }
                        }
                        .padding(.leading, 42)
                    }
                    .padding(.vertical, 10)
                    .overlay(alignment: .bottom) { RuleLine(soft: true) }
                }
                .buttonStyle(TapStyle())
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .padding(.bottom, 24)
    }
}
