import SwiftData
import SwiftUI

/// The daily log: the big date, the day's bullets, and the end-of-day note.
/// Swipe left or right to change day.
struct TodayScreen: View {
    let day: Day
    @Query private var entries: [Entry]
    @Environment(\.palette) private var p
    @Environment(AppState.self) private var app
    @State private var drag: CGFloat = 0

    init(day: Day) {
        self.day = day
        let key = day.key
        _entries = Query(filter: #Predicate<Entry> { $0.dayKey == key }, sort: \Entry.createdAt)
    }

    var body: some View {
        let tasks = entries.filter { $0.kind.isTask }
        let done = tasks.filter { $0.kind == .done }.count

        VStack(alignment: .leading, spacing: 0) {
            // Day header
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .center, spacing: 10) {
                    Caps(day.weekdayName, size: 11)
                    RuleLine()
                    if !day.isToday {
                        Button { app.day = .today } label: { Caps("Today", size: 10, color: p.pencilRed) }
                            .buttonStyle(TapStyle())
                    }
                    Button { step(-1) } label: { chevron("chevron.left") }
                        .buttonStyle(TapStyle()).accessibilityLabel("Previous day")
                    Caps("\(day.monthShort) \(String(day.y))", size: 11, weight: .semibold, tracking: 0.1)
                    Button { step(1) } label: { chevron("chevron.right") }
                        .buttonStyle(TapStyle()).accessibilityLabel("Next day")
                }

                HStack(alignment: .bottom) {
                    Text(day.padded)
                        .font(.manrope(120, .heavy))
                        .tracking(-0.045 * 120)
                        .monospacedDigit()
                        .foregroundStyle(p.ink)
                        .frame(height: 110)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 0) {
                        Caps("Tasks", size: 11, weight: .semibold, tracking: 0.1)
                        Text("\(done)\(Text("/\(tasks.count)").foregroundStyle(p.ink4).fontWeight(.medium))")
                            .font(.manrope(32, .bold))
                            .tracking(-0.03 * 32)
                            .monospacedDigit()
                            .foregroundStyle(p.ink)
                    }
                    .padding(.bottom, 8)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 28)
            .padding(.bottom, 16)

            // Entries
            VStack(alignment: .leading, spacing: 0) {
                RuleLine(soft: true)
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(entries) { BulletLine(entry: $0) }
                    Button { app.newEntry(on: day) } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "plus").font(.system(size: 10, weight: .medium)).frame(width: 13)
                            Text("new item").font(.manrope(15))
                            Spacer()
                        }
                        .foregroundStyle(p.ink4)
                        .padding(.vertical, 9)
                    }
                    .buttonStyle(TapStyle())
                }
                .padding(.vertical, 10)
                RuleLine()

                Caps("Reevu · end of day")
                    .padding(.top, 20)
                    .padding(.bottom, 10)
                ReflectionBox(day: day).id(day.key)

                #if os(iOS)
                Caps("← swipe to change day →", size: 10, weight: .semibold, tracking: 0.2, color: p.ink4)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)
                #endif
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .offset(x: drag * 0.3)
        .contentShape(Rectangle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 24)
                .onChanged { v in
                    if abs(v.translation.width) > abs(v.translation.height) * 1.5 { drag = v.translation.width }
                }
                .onEnded { _ in
                    if drag > 60 { step(-1) } else if drag < -60 { step(1) }
                    withAnimation(.easeOut(duration: 0.25)) { drag = 0 }
                }
        )
    }

    private func step(_ n: Int) { app.day = day.adding(days: n) }

    private func chevron(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(p.ink3)
            .frame(width: 24, height: 24)
            .contentShape(Rectangle())
    }
}

/// The handwritten note at the bottom of a day. Saves as you type.
struct ReflectionBox: View {
    let day: Day
    @Query private var notes: [Reflection]
    @State private var text = ""
    @State private var loaded = false
    @Environment(\.palette) private var p
    @Environment(\.modelContext) private var context

    init(day: Day) {
        self.day = day
        let key = day.key
        _notes = Query(filter: #Predicate<Reflection> { $0.dayKey == key })
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            if text.isEmpty {
                Text("tap to reflect…")
                    .font(.hand(22))
                    .italic()
                    .foregroundStyle(p.ink4)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 8)
                    .allowsHitTesting(false)
            }
            TextEditor(text: $text)
                .font(.hand(22))
                .foregroundStyle(p.ink2)
                .scrollContentBackground(.hidden)
                .scrollDisabled(true)
                .frame(minHeight: 60)
        }
        .padding(9)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(p.rule, lineWidth: 1))
        .onAppear {
            text = notes.first?.text ?? ""
            loaded = true
        }
        .onChange(of: text) { _, new in
            guard loaded else { return }
            save(new)
        }
    }

    private func save(_ value: String) {
        if let note = notes.first {
            if value.isEmpty {
                context.delete(note)
            } else {
                note.text = value
                note.updatedAt = .now
            }
        } else if !value.isEmpty {
            context.insert(Reflection(day: day, text: value))
        }
    }
}
