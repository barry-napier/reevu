import SwiftData
import SwiftUI

// MARK: - New / edit entry

struct EntryEditor: View {
    let request: AppState.EditorRequest
    @Environment(\.palette) private var p
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var kind: BulletKind = .task
    @State private var date = Date.now
    @State private var important = false
    @FocusState private var focused: Bool

    private var editing: Entry? { request.entry }
    private let choices: [BulletKind] = [.task, .event, .note, .migrated]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Caps("\(editing == nil ? "New entry" : "Edit entry") · \(Day(date).monthShort) \(Day(date).padded)", size: 11)
                .padding(.bottom, 4)
            DisplayText("What happened?", size: 36).padding(.bottom, 18)

            // Bullet type
            HStack(spacing: 6) {
                ForEach(choices) { k in
                    let on = kind == k || (k == .task && kind == .done)
                    Button { kind = k } label: {
                        HStack(spacing: 6) {
                            BulletGlyph(kind: k, size: 10)
                            Text(k.label)
                        }
                        .font(.manrope(11, .semibold))
                        .tracking(0.9)
                        .textCase(.uppercase)
                        .foregroundStyle(on ? p.paper : p.ink2)
                        .padding(.vertical, 7)
                        .padding(.horizontal, 12)
                        .background(on ? p.ink : .clear, in: Capsule())
                        .overlay(Capsule().stroke(on ? p.ink : p.rule, lineWidth: 1))
                    }
                    .buttonStyle(TapStyle())
                }
            }
            .padding(.bottom, 14)

            // Text
            HStack(spacing: 12) {
                BulletGlyph(kind: kind, size: 14).foregroundStyle(p.ink)
                TextField("Type here…", text: $text)
                    .textFieldStyle(.plain)
                    .font(.manrope(16))
                    .foregroundStyle(p.ink)
                    .focused($focused)
                    .onSubmit(save)
            }
            .padding(.vertical, 12)
            .overlay(alignment: .top) { RuleLine() }
            .overlay(alignment: .bottom) { RuleLine() }

            // Day and importance
            HStack {
                DatePicker("Day", selection: $date, displayedComponents: .date)
                    .labelsHidden()
                    .font(.manrope(13))
                Spacer()
                Button { important.toggle() } label: {
                    Text("! Important")
                }
                .buttonStyle(LineButtonStyle(selected: important))
            }
            .padding(.top, 12)

            HStack(spacing: 10) {
                if let editing {
                    Button("Delete") {
                        context.delete(editing)
                        dismiss()
                    }
                    .buttonStyle(LineButtonStyle())
                } else {
                    Button("Cancel") { dismiss() }
                        .buttonStyle(LineButtonStyle())
                        .keyboardShortcut(.cancelAction)
                }
                Button(action: save) {
                    Text(editing == nil ? "Save entry" : "Save").frame(maxWidth: .infinity)
                }
                .buttonStyle(InkButtonStyle())
                .keyboardShortcut(.defaultAction)
            }
            .padding(.top, 16)
        }
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .padding(.bottom, 24)
        .frame(maxWidth: 560)
        .background(p.paper)
        .onAppear {
            if let e = editing {
                text = e.text
                kind = e.kind
                important = e.important
            }
            date = request.day.date
            focused = true
        }
        #if os(iOS)
        .presentationDetents([.height(400), .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(p.paper)
        #else
        .frame(width: 480)
        #endif
    }

    private func save() {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return dismiss() }
        let day = Day(date)
        if let e = editing {
            e.text = clean
            e.kind = kind
            e.important = important
            e.dayKey = day.key
        } else {
            context.insert(Entry(day: day, kind: kind, text: clean, important: important))
        }
        dismiss()
    }
}

// MARK: - Settings

struct SettingsView: View {
    @AppStorage("theme") private var themeRaw = ThemeName.paper.rawValue
    @AppStorage("name") private var name = ""
    @AppStorage("startedOn") private var startedOn: Double = 0
    @Query private var entries: [Entry]
    @Environment(\.palette) private var p
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Caps("Settings", size: 11)
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.system(size: 13)).foregroundStyle(p.ink)
                            .frame(width: 36, height: 36)
                    }
                    .buttonStyle(TapStyle())
                    .accessibilityLabel("Close")
                    .keyboardShortcut(.cancelAction)
                }
                .padding(.bottom, 6)

                DisplayText("reevu", size: 52).padding(.bottom, 4)
                Text("A bullet journal for slow attention.")
                    .font(.manrope(12, .medium)).foregroundStyle(p.ink3)
                    .padding(.bottom, 24)

                Caps("Theme").padding(.bottom, 10)
                HStack(spacing: 6) {
                    ForEach(ThemeName.allCases) { t in
                        Button { themeRaw = t.rawValue } label: { Text(t.label).frame(maxWidth: .infinity) }
                            .buttonStyle(LineButtonStyle(selected: themeRaw == t.rawValue))
                    }
                }
                .padding(.bottom, 28)

                Caps("Journal").padding(.bottom, 8)
                row("Your name") {
                    TextField("Name", text: $name)
                        .textFieldStyle(.plain)
                        .multilineTextAlignment(.trailing)
                        .font(.manrope(13))
                        .foregroundStyle(p.ink3)
                }
                row("Started on") { value(startedOn == 0 ? "Today" : started) }
                row("Entries") { value(entries.count.formatted()) }
                row("Saved to") { value("iCloud · this device") }

                Text("“The life you live is the life you write down.”")
                    .font(.hand(18))
                    .foregroundStyle(p.ink2)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .overlay(Rectangle().stroke(p.rule, lineWidth: 1))
                    .padding(.top, 32)
            }
            .padding(20)
        }
        .background(p.paper)
        #if os(macOS)
        .frame(width: 420, height: 600)
        #endif
    }

    private var started: String {
        let d = Day(Date(timeIntervalSince1970: startedOn))
        return "\(d.padded) · \(d.monthShort) · \(String(d.y))"
    }

    private func value(_ s: String) -> some View {
        Text(s).font(.manrope(13)).foregroundStyle(p.ink3)
    }

    private func row(_ label: String, @ViewBuilder trailing: () -> some View) -> some View {
        HStack {
            Text(label).font(.manrope(14)).foregroundStyle(p.ink)
            Spacer()
            trailing()
        }
        .padding(.vertical, 11)
        .overlay(alignment: .bottom) { RuleLine(soft: true) }
    }
}

// MARK: - Splash

/// The first page you see, once.
struct SplashView: View {
    var dayCount: Int
    var onEnter: () -> Void
    @AppStorage("name") private var name = ""
    @Environment(\.palette) private var p

    var body: some View {
        VStack(alignment: .leading) {
            Caps(greeting, size: 11, tracking: 0.28)
            Spacer()
            VStack(alignment: .leading, spacing: 14) {
                Text("REE\(Text("·").foregroundStyle(p.ink3))VU")
                    .font(.manrope(84, .heavy))
                    .tracking(-0.045 * 84)
                    .foregroundStyle(p.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text("A bullet journal for \(Text("slow attention.").bold()) Write it down. Read it back. Do it again.")
                    .font(.manrope(14, .medium))
                    .lineSpacing(5)
                    .foregroundStyle(p.ink2)
                    .frame(maxWidth: 280, alignment: .leading)
            }
            Spacer()
            RuleLine()
            HStack {
                Text("day \(dayCount) of carrying one")
                    .font(.hand(20)).foregroundStyle(p.ink2)
                Spacer()
                Button(action: onEnter) {
                    HStack(spacing: 10) {
                        Text("Open journal")
                        Image(systemName: "arrow.right").font(.system(size: 11, weight: .semibold))
                    }
                }
                .buttonStyle(InkButtonStyle())
                .keyboardShortcut(.defaultAction)
            }
            .padding(.top, 14)
        }
        .padding(.horizontal, 28)
        .padding(.top, 24)
        .padding(.bottom, 32)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(p.paper.ignoresSafeArea())
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        let part = hour < 12 ? "Good morning" : (hour < 18 ? "Good afternoon" : "Good evening")
        return name.isEmpty ? part : "\(part), \(name)"
    }
}
