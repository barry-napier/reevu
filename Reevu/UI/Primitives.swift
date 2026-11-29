import SwiftData
import SwiftUI

/// The bullet mark: • task, × done, — note, ○ event, › migrated. Drawn in the current ink.
struct BulletGlyph: View {
    var kind: BulletKind
    var size: CGFloat = 13

    var body: some View {
        Canvas { ctx, box in
            let s = box.width / 14
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }
            let line = StrokeStyle(lineWidth: 1.6 * s, lineCap: .round, lineJoin: .round)
            switch kind {
            case .task:
                ctx.fill(Path(ellipseIn: CGRect(x: 4.8 * s, y: 4.8 * s, width: 4.4 * s, height: 4.4 * s)),
                         with: .foreground)
            case .done:
                var path = Path()
                path.move(to: p(3, 3)); path.addLine(to: p(11, 11))
                path.move(to: p(11, 3)); path.addLine(to: p(3, 11))
                ctx.stroke(path, with: .foreground, style: line)
            case .note:
                var path = Path()
                path.move(to: p(2.5, 7)); path.addLine(to: p(11.5, 7))
                ctx.stroke(path, with: .foreground, style: line)
            case .event:
                ctx.stroke(Path(ellipseIn: CGRect(x: 2.8 * s, y: 2.8 * s, width: 8.4 * s, height: 8.4 * s)),
                           with: .foreground, style: StrokeStyle(lineWidth: 1.5 * s))
            case .migrated:
                var path = Path()
                path.move(to: p(5, 3)); path.addLine(to: p(10, 7)); path.addLine(to: p(5, 11))
                ctx.stroke(path, with: .foreground, style: line)
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel(kind.label)
    }
}

/// Yellow marker swipe across the lower half of the text.
struct Highlighter: ViewModifier {
    var on: Bool
    @Environment(\.palette) private var p

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, on ? 2 : 0)
            .background {
                if on {
                    GeometryReader { g in
                        Rectangle().fill(p.highlight)
                            .frame(height: g.size.height * 0.45)
                            .frame(maxHeight: .infinity, alignment: .bottom)
                    }
                }
            }
    }
}

/// The thin red pencil box drawn around today.
struct PencilBox: ViewModifier {
    var on: Bool
    @Environment(\.palette) private var p

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, on ? 3 : 0)
            .overlay {
                if on { RoundedRectangle(cornerRadius: 2).stroke(p.pencilRed, lineWidth: 1.5) }
            }
    }
}

extension View {
    func highlighter(_ on: Bool = true) -> some View { modifier(Highlighter(on: on)) }
    func pencilBox(_ on: Bool = true) -> some View { modifier(PencilBox(on: on)) }
}

/// Big heavy uppercase type, like a hand-lettered page title.
struct DisplayText: View {
    var text: String
    var size: CGFloat = 68
    @Environment(\.palette) private var p

    init(_ text: String, size: CGFloat = 68) {
        self.text = text
        self.size = size
    }

    var body: some View {
        Text(text.uppercased())
            .font(.manrope(size, .heavy))
            .tracking(-0.045 * size)
            .foregroundStyle(p.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.4)
    }
}

/// Small spaced-out capitals, used for every label.
struct Caps: View {
    var text: String
    var size: CGFloat = 10
    var weight: Font.Weight = .bold
    var tracking: CGFloat = 0.24
    var color: Color?
    @Environment(\.palette) private var p

    init(_ text: String, size: CGFloat = 10, weight: Font.Weight = .bold, tracking: CGFloat = 0.24, color: Color? = nil) {
        self.text = text
        self.size = size
        self.weight = weight
        self.tracking = tracking
        self.color = color
    }

    var body: some View {
        Text(text.uppercased())
            .font(.manrope(size, weight))
            .tracking(tracking * size)
            .foregroundStyle(color ?? p.ink3)
            .lineLimit(1)
    }
}

/// A ruled line, like in a notebook.
struct RuleLine: View {
    var soft = false
    @Environment(\.palette) private var p

    var body: some View {
        Rectangle().fill(soft ? p.ruleSoft : p.rule).frame(height: 1)
    }
}

/// The short upright tick between a number and its text.
struct Tick: View {
    var height: CGFloat = 14
    var strong = true
    @Environment(\.palette) private var p

    var body: some View {
        Rectangle().fill(p.ink3).frame(width: 1, height: height).opacity(strong ? 1 : 0.3)
    }
}

/// "01", "22": a day or index number in the notebook style.
struct DayNum: View {
    var n: Int
    var highlight = false
    var boxed = false
    var muted = false
    @Environment(\.palette) private var p

    var body: some View {
        Text(String(format: "%02d", n))
            .font(.manrope(12, .medium))
            .monospacedDigit()
            .foregroundStyle(muted ? p.ink4 : (highlight ? p.pencilRed : p.ink2))
            .pencilBox(boxed)
    }
}

/// Page title: big word, then a rule running to the edge, then a caps subtitle.
struct PageTitle: View {
    var title: String
    var subtitle: String?
    var size: CGFloat = 72

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .lastTextBaseline, spacing: 14) {
                DisplayText(title, size: size).layoutPriority(1)
                RuleLine().padding(.bottom, 12).frame(minWidth: 20)
            }
            if let subtitle {
                Caps(subtitle, size: 11, weight: .semibold, tracking: 0.16)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
        .padding(.bottom, 14)
    }
}

/// The dashed "+ New ..." button at the end of a list.
struct DashedButton: View {
    var title: String
    var action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        Button(action: action) {
            Caps(title, size: 12, weight: .semibold, tracking: 0.1)
                .frame(maxWidth: .infinity)
                .padding(12)
                .contentShape(Rectangle())
                .overlay {
                    RoundedRectangle(cornerRadius: 2)
                        .strokeBorder(p.rule, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                }
        }
        .buttonStyle(.plain)
    }
}

/// Solid ink button ("Save entry", "Open journal").
struct InkButtonStyle: ButtonStyle {
    @Environment(\.palette) private var p

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.manrope(12, .bold))
            .tracking(0.14 * 12)
            .textCase(.uppercase)
            .foregroundStyle(p.paper)
            .padding(.vertical, 13)
            .padding(.horizontal, 20)
            .background(p.ink, in: RoundedRectangle(cornerRadius: 3))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// Outlined button ("Cancel").
struct LineButtonStyle: ButtonStyle {
    var selected = false
    @Environment(\.palette) private var p

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.manrope(11, .semibold))
            .tracking(0.12 * 11)
            .textCase(.uppercase)
            .foregroundStyle(selected ? p.paper : p.ink2)
            .padding(.vertical, 12)
            .padding(.horizontal, 14)
            .background(selected ? p.ink : .clear, in: RoundedRectangle(cornerRadius: 2))
            .overlay(RoundedRectangle(cornerRadius: 2).stroke(selected ? p.ink : p.rule, lineWidth: 1))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// Fades a little while pressed, like the design's tap feedback.
struct TapStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.5 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

/// One journal line: bullet, text, strike when done, marker when highlighted.
/// Tap a task to finish it. Tap anything else to edit it. Hold for more.
struct BulletLine: View {
    var entry: Entry
    var compact = false
    @Environment(\.palette) private var p
    @Environment(AppState.self) private var app
    @Environment(\.modelContext) private var context

    var body: some View {
        let done = entry.kind == .done
        let faded = done || entry.kind == .migrated
        Button {
            if entry.kind.isTask {
                withAnimation(.easeOut(duration: 0.2)) { entry.toggle() }
            } else {
                app.edit(entry)
            }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                BulletGlyph(kind: entry.kind, size: compact ? 12 : 13)
                    .foregroundStyle(faded ? p.ink3 : p.ink)
                    .padding(.top, compact ? 4 : 5)
                let mark = Text(entry.important && !entry.highlighted ? "  !" : "")
                    .foregroundStyle(p.pencilRed).font(.manrope(12, .bold))
                Text("\(entry.text)\(mark)")
                    .font(.manrope(compact ? 14 : 15))
                    .tracking(-0.005 * 15)
                    .lineSpacing(3)
                    .foregroundStyle(faded ? p.ink3 : p.ink)
                    .strikethrough(done, color: p.ink3)
                    .highlighter(entry.highlighted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .multilineTextAlignment(.leading)
            }
            .padding(.vertical, compact ? 5 : 7)
        }
        .buttonStyle(TapStyle())
        .sensoryFeedback(.selection, trigger: entry.kindRaw)
        .contextMenu { EntryMenu(entry: entry) }
    }
}

/// What you can do to an entry from its hold menu.
struct EntryMenu: View {
    var entry: Entry
    @Environment(AppState.self) private var app
    @Environment(\.modelContext) private var context

    var body: some View {
        Button("Edit", systemImage: "pencil") { app.edit(entry) }
        Button(entry.important ? "Not Important" : "Important", systemImage: "exclamationmark") {
            entry.important.toggle()
        }
        Button(entry.highlighted ? "Remove Highlight" : "Highlight", systemImage: "highlighter") {
            entry.highlighted.toggle()
        }
        if entry.kind == .task {
            Button("Move to Tomorrow", systemImage: "chevron.right") {
                entry.migrate(to: entry.day.adding(days: 1), in: context)
            }
            Button("Move to Next Month", systemImage: "chevron.right.2") {
                entry.migrate(to: entry.day.addingMonths(1), in: context)
            }
        }
        Divider()
        Button("Delete", systemImage: "trash", role: .destructive) { context.delete(entry) }
    }
}
