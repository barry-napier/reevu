import SwiftData
import SwiftUI

/// Where you are in the journal, and which sheet is open.
@Observable
@MainActor
final class AppState {
    enum Page: String, CaseIterable, Identifiable {
        case today, month, future, habits, index

        var id: String { rawValue }

        /// Name in the phone tab bar.
        var tab: String {
            switch self {
            case .today: "Today"
            case .month: "Month"
            case .future: "Future"
            case .habits: "Habits"
            case .index: "Index"
            }
        }

        /// Name in the desktop side list.
        var title: String {
            switch self {
            case .today: "Today"
            case .month: "This month"
            case .future: "Future log"
            case .habits: "Habits"
            case .index: "Index"
            }
        }
    }

    struct EditorRequest: Identifiable {
        let id = UUID()
        var day: Day
        var entry: Entry?
    }

    var page: Page = .today
    var day: Day = .today
    var editor: EditorRequest?
    var showSettings = false
    var showWeek = false
    var openCollection: PersistentIdentifier?

    func go(_ page: Page) {
        self.page = page
        if page != .index { openCollection = nil }
    }

    func open(_ day: Day) {
        self.day = day
        page = .today
    }

    func newEntry(on day: Day? = nil) { editor = EditorRequest(day: day ?? self.day) }
    func edit(_ entry: Entry) { editor = EditorRequest(day: entry.day, entry: entry) }
}
