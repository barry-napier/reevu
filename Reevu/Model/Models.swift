import Foundation
import SwiftData

// Everything here syncs through the user's own iCloud. CloudKit asks that every
// property has a default and every relationship is optional, so they all do.

/// The five bullets of the journal.
enum BulletKind: String, CaseIterable, Identifiable, Sendable {
    case task      // •  a task to do
    case done      // ×  a finished task
    case note      // —  a note or something learned
    case event     // ○  something that happens at a time
    case migrated  // ›  moved forward to another day

    var id: String { rawValue }

    var label: String {
        switch self {
        case .task: "Task"
        case .done: "Done"
        case .note: "Note"
        case .event: "Event"
        case .migrated: "Migrated"
        }
    }

    var isTask: Bool { self == .task || self == .done }
}

@Model
final class Entry {
    var dayKey: String = ""
    var kindRaw: String = BulletKind.task.rawValue
    var text: String = ""
    var important: Bool = false
    var highlighted: Bool = false
    var createdAt: Date = Date.now

    init(day: Day, kind: BulletKind, text: String, important: Bool = false) {
        self.dayKey = day.key
        self.kindRaw = kind.rawValue
        self.text = text
        self.important = important
        self.createdAt = .now
    }

    var kind: BulletKind {
        get { BulletKind(rawValue: kindRaw) ?? .task }
        set { kindRaw = newValue.rawValue }
    }

    var day: Day { Day(key: dayKey) ?? .today }

    /// Task becomes done, done becomes a task. Other bullets stay as they are.
    func toggle() {
        switch kind {
        case .task: kind = .done
        case .done: kind = .task
        default: break
        }
    }

    /// Marks this one as moved, and writes it again as an open task on `day`.
    func migrate(to day: Day, in context: ModelContext) {
        let copy = Entry(day: day, kind: .task, text: text, important: important)
        copy.highlighted = highlighted
        context.insert(copy)
        kind = .migrated
    }
}

/// The handwritten note at the end of a day.
@Model
final class Reflection {
    var dayKey: String = ""
    var text: String = ""
    var updatedAt: Date = Date.now

    init(day: Day, text: String) {
        self.dayKey = day.key
        self.text = text
        self.updatedAt = .now
    }
}

@Model
final class Habit {
    var name: String = ""
    var createdAt: Date = Date.now
    @Relationship(deleteRule: .cascade, inverse: \HabitCheck.habit)
    var checks: [HabitCheck]? = []

    init(name: String) {
        self.name = name
        self.createdAt = .now
    }

    var doneKeys: Set<String> { Set((checks ?? []).map(\.dayKey)) }

    func isDone(on day: Day) -> Bool { (checks ?? []).contains { $0.dayKey == day.key } }

    func toggle(on day: Day, in context: ModelContext) {
        if let hit = (checks ?? []).first(where: { $0.dayKey == day.key }) {
            context.delete(hit)
        } else {
            let check = HabitCheck(day: day)
            context.insert(check)
            check.habit = self
        }
    }
}

@Model
final class HabitCheck {
    var dayKey: String = ""
    var habit: Habit?

    init(day: Day) {
        self.dayKey = day.key
    }
}

/// A custom list, such as "Books to read". Shown on the Index page.
@Model
final class JournalCollection {
    var title: String = ""
    var createdAt: Date = Date.now
    @Relationship(deleteRule: .cascade, inverse: \CollectionItem.collection)
    var items: [CollectionItem]? = []

    init(title: String) {
        self.title = title
        self.createdAt = .now
    }

    var sortedItems: [CollectionItem] { (items ?? []).sorted { $0.createdAt < $1.createdAt } }
}

@Model
final class CollectionItem {
    var text: String = ""
    var done: Bool = false
    var createdAt: Date = Date.now
    var collection: JournalCollection?

    init(text: String) {
        self.text = text
        self.createdAt = .now
    }
}

enum Store {
    static let schema = Schema([
        Entry.self, Reflection.self, Habit.self, HabitCheck.self,
        JournalCollection.self, CollectionItem.self,
    ])

    /// Saves on the device and syncs through iCloud. If iCloud is not set up
    /// for this build, the journal still works, saved on this device only.
    static func makeContainer() -> ModelContainer {
        do {
            let synced = ModelConfiguration(schema: schema, cloudKitDatabase: .automatic)
            return try ModelContainer(for: schema, configurations: synced)
        } catch {
            print("Reevu: iCloud store failed (\(error)). Using this device only.")
            let local = ModelConfiguration(schema: schema, cloudKitDatabase: .none)
            do {
                return try ModelContainer(for: schema, configurations: local)
            } catch {
                fatalError("Reevu: could not open the journal: \(error)")
            }
        }
    }
}
