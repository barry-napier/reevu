import SwiftData
import SwiftUI

/// One grid of squares per habit, one square per day of this month.
struct HabitsScreen: View {
    @Query(sort: \Habit.createdAt) private var habits: [Habit]
    @Environment(\.modelContext) private var context
    @State private var adding = false
    @State private var newName = ""

    var body: some View {
        let today = Day.today
        VStack(alignment: .leading, spacing: 0) {
            PageTitle(title: "Habits", subtitle: "\(today.monthName) \(String(today.y))", size: 64)

            VStack(spacing: 22) {
                ForEach(habits) { HabitGrid(habit: $0, today: today) }
                DashedButton(title: "+ New habit") { adding = true }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .alert("New habit", isPresented: $adding) {
            TextField("Read 20 min", text: $newName)
            Button("Cancel", role: .cancel) { newName = "" }
            Button("Add") {
                let name = newName.trimmingCharacters(in: .whitespaces)
                if !name.isEmpty { context.insert(Habit(name: name)) }
                newName = ""
            }
        }
    }
}

private struct HabitGrid: View {
    let habit: Habit
    let today: Day
    @Environment(\.palette) private var p
    @Environment(\.modelContext) private var context

    var body: some View {
        let done = habit.doneKeys
        let days = (1...today.daysInMonth).map { Day(y: today.y, m: today.m, d: $0) }
        let count = days.filter { done.contains($0.key) }.count
        let pct = Int((Double(count) / Double(today.d) * 100).rounded())

        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(habit.name).font(.manrope(14, .semibold)).foregroundStyle(p.ink)
                Spacer()
                Text("\(count)\(Text("/\(today.d)").foregroundStyle(p.ink4)) · \(pct)%")
                    .font(.manrope(11, .semibold)).tracking(0.9).monospacedDigit()
                    .foregroundStyle(p.ink3)
            }
            .contextMenu {
                Button("Delete Habit", systemImage: "trash", role: .destructive) { context.delete(habit) }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 15), spacing: 4) {
                ForEach(days, id: \.self) { d in
                    let past = d <= today
                    let on = done.contains(d.key)
                    Button {
                        withAnimation(.easeOut(duration: 0.2)) { habit.toggle(on: d, in: context) }
                    } label: {
                        Text("\(d.d)")
                            .font(.manrope(8, .semibold)).monospacedDigit()
                            .foregroundStyle(on ? p.paper : p.ink4)
                            .frame(maxWidth: .infinity)
                            .aspectRatio(1, contentMode: .fit)
                            .background(on ? p.ink : .clear)
                            .overlay(Rectangle().stroke(d.isToday ? p.pencilRed : p.rule, lineWidth: 1))
                    }
                    .buttonStyle(TapStyle())
                    .disabled(!past)
                    .sensoryFeedback(.selection, trigger: on)
                    .accessibilityLabel("\(habit.name), \(d.monthName) \(d.d)\(on ? ", done" : "")")
                }
            }
        }
        .padding(.bottom, 14)
        .overlay(alignment: .bottom) { RuleLine(soft: true) }
    }
}
