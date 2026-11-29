import SwiftData
import SwiftUI

// MARK: - Phone

struct TopBar: View {
    @Environment(\.palette) private var p
    @Environment(AppState.self) private var app

    var body: some View {
        HStack {
            Button { app.showSettings = true } label: { icon("line.3.horizontal") }
                .buttonStyle(TapStyle()).accessibilityLabel("Settings")
            Spacer()
            Caps("reevu", size: 13, weight: .semibold, tracking: 0.08, color: p.ink2)
            Spacer()
            Button {
                if app.page == .today { app.showWeek = true } else { app.go(.today) }
            } label: { icon("calendar") }
                .buttonStyle(TapStyle()).accessibilityLabel(app.page == .today ? "This week" : "Today")
        }
        .padding(.horizontal, 16)
        .frame(height: 44)
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name).font(.system(size: 16, weight: .light)).foregroundStyle(p.ink)
            .frame(width: 44, height: 44).contentShape(Rectangle())
    }
}

struct TabBar: View {
    @Environment(\.palette) private var p
    @Environment(AppState.self) private var app

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppState.Page.allCases) { page in
                let on = app.page == page
                Button { app.go(page) } label: {
                    Text(page.tab.uppercased())
                        .font(.manrope(11, on ? .bold : .medium))
                        .tracking(0.12 * 11)
                        .foregroundStyle(on ? p.ink : p.ink3)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .overlay(alignment: .top) {
                            if on { Rectangle().fill(p.ink).frame(width: 24, height: 2) }
                        }
                }
                .buttonStyle(TapStyle())
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 4)
        .background(p.paper.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { RuleLine(soft: true) }
    }
}

struct NewEntryButton: View {
    @Environment(\.palette) private var p
    @Environment(AppState.self) private var app

    var body: some View {
        Button { app.newEntry() } label: {
            Image(systemName: "plus").font(.system(size: 16, weight: .medium))
                .foregroundStyle(p.paper)
                .frame(width: 52, height: 52)
                .background(p.ink, in: Circle())
                .shadow(color: .black.opacity(0.18), radius: 9, y: 6)
        }
        .buttonStyle(TapStyle())
        .accessibilityLabel("New entry")
    }
}

// MARK: - Desktop side list

struct Rail: View {
    @AppStorage("theme") private var themeRaw = ThemeName.paper.rawValue
    @Query(sort: \JournalCollection.createdAt) private var lists: [JournalCollection]
    @Environment(\.palette) private var p
    @Environment(AppState.self) private var app
    var dayCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("reevu").font(.manrope(26, .heavy)).tracking(-0.045 * 26).foregroundStyle(p.ink)
                Spacer()
                Button {
                    themeRaw = (ThemeName(rawValue: themeRaw) ?? .paper).next.rawValue
                } label: {
                    Caps(themeRaw, size: 9, tracking: 0.14)
                        .padding(.vertical, 5).padding(.horizontal, 9)
                        .overlay(RoundedRectangle(cornerRadius: 2).stroke(p.rule, lineWidth: 1))
                }
                .buttonStyle(TapStyle())
                .accessibilityLabel("Theme: \(themeRaw). Change theme")
            }
            .padding(.bottom, 26)

            Caps("Pages").padding(.bottom, 10)
            ForEach(Array(AppState.Page.allCases.enumerated()), id: \.element) { i, page in
                let on = app.page == page
                Button { app.go(page) } label: {
                    HStack(spacing: 8) {
                        DayNum(n: i + 1, highlight: on, muted: !on).frame(width: 24, alignment: .leading)
                        Tick(strong: on).frame(width: 10)
                        Text(page.title).font(.manrope(13, on ? .bold : .medium))
                            .foregroundStyle(on ? p.ink : p.ink2)
                        Spacer()
                    }
                    .padding(.vertical, 8)
                    .overlay(alignment: .bottom) { RuleLine(soft: true) }
                }
                .buttonStyle(TapStyle())
            }

            if !lists.isEmpty {
                Caps("Collections").padding(.top, 24).padding(.bottom, 10)
                ForEach(Array(lists.prefix(6).enumerated()), id: \.element.id) { i, list in
                    Button {
                        app.go(.index)
                        app.openCollection = list.persistentModelID
                    } label: {
                        HStack(spacing: 8) {
                            DayNum(n: i + 1, muted: true).frame(width: 24, alignment: .leading)
                            Rectangle().fill(p.ink4).frame(width: 1, height: 12).frame(width: 10)
                            Text(list.title).font(.manrope(12)).foregroundStyle(p.ink2).lineLimit(1)
                            Spacer()
                            Text("\(list.items?.count ?? 0)").font(.manrope(10)).monospacedDigit()
                                .foregroundStyle(p.ink4)
                        }
                        .padding(.vertical, 7)
                        .overlay(alignment: .bottom) { RuleLine(soft: true) }
                    }
                    .buttonStyle(TapStyle())
                }
            }

            Spacer(minLength: 20)

            Button { app.showSettings = true } label: {
                Text("day \(dayCount) of carrying one.")
                    .font(.hand(18)).foregroundStyle(p.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(p.paper)
                    .overlay(Rectangle().stroke(p.rule, lineWidth: 1))
            }
            .buttonStyle(TapStyle())
            .accessibilityHint("Opens settings")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 26)
    }
}

// MARK: - Desktop week panel (and its phone version under each page)

struct Aside: View {
    var inline = false
    @Query(sort: \Entry.createdAt) private var all: [Entry]
    @Query(sort: \Habit.createdAt) private var habits: [Habit]
    @Query(sort: \Reflection.dayKey, order: .reverse) private var notes: [Reflection]
    @Environment(\.palette) private var p
    @Environment(\.modelContext) private var context
    @Environment(AppState.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !inline {
                Caps("This week").padding(.bottom, 10)
                ForEach(app.day.week, id: \.self) { d in weekRow(d) }
            }

            if !habits.isEmpty {
                Caps("Habits today").padding(.top, inline ? 0 : 24).padding(.bottom, 10)
                ForEach(habits) { h in
                    let on = h.isDone(on: app.day)
                    Button { withAnimation { h.toggle(on: app.day, in: context) } } label: {
                        HStack(spacing: 10) {
                            Rectangle().fill(on ? p.ink : .clear).frame(width: 16, height: 16)
                                .overlay(Rectangle().stroke(p.rule, lineWidth: 1))
                            Text(h.name).font(.manrope(13))
                                .foregroundStyle(on ? p.ink3 : p.ink)
                                .strikethrough(on, color: p.ink3)
                            Spacer()
                        }
                        .padding(.vertical, 7)
                        .overlay(alignment: .bottom) { RuleLine(soft: true) }
                    }
                    .buttonStyle(TapStyle())
                    .sensoryFeedback(.selection, trigger: on)
                }
            }

            // The latest end-of-day note from another day, read back in the margin.
            if let note = notes.first(where: { $0.dayKey != app.day.key && !$0.text.isEmpty }),
               let d = Day(key: note.dayKey) {
                Caps("Marginalia").padding(.top, 24).padding(.bottom, 10)
                Button { app.open(d) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(note.text).font(.hand(20)).foregroundStyle(p.ink2).lineLimit(5)
                            .multilineTextAlignment(.leading)
                        Text("— \(d.monthShort) \(d.d)").font(.hand(20)).foregroundStyle(p.ink3)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .overlay(Rectangle().stroke(p.rule, lineWidth: 1))
                }
                .buttonStyle(TapStyle())
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, inline ? 18 : 26)
        .padding(.bottom, 32)
    }

    private func weekRow(_ d: Day) -> some View {
        let items = all.filter { $0.dayKey == d.key }
        return Button { app.open(d) } label: {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 0) {
                    Caps(d.weekdayShort, size: 9, tracking: 0.18, color: d.isToday ? p.pencilRed : p.ink3)
                    Text(d.padded).font(.manrope(18, .bold)).monospacedDigit()
                        .foregroundStyle(d.isToday ? p.pencilRed : p.ink)
                        .pencilBox(d.isToday)
                }
                .frame(width: 38, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    if items.isEmpty {
                        Text("—").font(.hand(16)).foregroundStyle(p.ink4)
                    }
                    ForEach(items.prefix(2)) { e in
                        HStack(alignment: .top, spacing: 6) {
                            BulletGlyph(kind: e.kind, size: 9).foregroundStyle(p.ink3).padding(.top, 4)
                            Text(e.text).font(.manrope(12)).foregroundStyle(p.ink2)
                                .strikethrough(e.kind == .done).lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                    }
                    if items.count > 2 {
                        Text("+\(items.count - 2)").font(.manrope(10)).foregroundStyle(p.ink4)
                    }
                }
                .padding(.top, 3)
                Spacer(minLength: 0)
            }
            .padding(.vertical, 8)
            .overlay(alignment: .bottom) { RuleLine(soft: true) }
        }
        .buttonStyle(TapStyle())
    }
}
