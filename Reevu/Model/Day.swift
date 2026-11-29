import Foundation

/// A calendar day with no time and no time zone. Entries are filed under its `key`
/// ("2026-04-22"), so a day stays the same day when you travel.
struct Day: Hashable, Comparable, Sendable {
    var y: Int
    var m: Int  // 1...12
    var d: Int

    init(y: Int, m: Int, d: Int) {
        self.y = y
        self.m = m
        self.d = d
    }

    init(_ date: Date) {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        self.init(y: c.year ?? 2026, m: c.month ?? 1, d: c.day ?? 1)
    }

    init?(key: String) {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        self.init(y: parts[0], m: parts[1], d: parts[2])
    }

    static var today: Day { Day(.now) }

    var date: Date {
        Calendar.current.date(from: DateComponents(year: y, month: m, day: d)) ?? .now
    }

    var key: String { String(format: "%04d-%02d-%02d", y, m, d) }

    /// "2026-04-", the start of every key in this month.
    var monthPrefix: String { String(format: "%04d-%02d-", y, m) }

    func adding(days n: Int) -> Day {
        Day(Calendar.current.date(byAdding: .day, value: n, to: date) ?? date)
    }

    /// The first day of the month `n` months away.
    func addingMonths(_ n: Int) -> Day {
        let first = Day(y: y, m: m, d: 1)
        return Day(Calendar.current.date(byAdding: .month, value: n, to: first.date) ?? first.date)
    }

    /// 1 is Sunday, 7 is Saturday.
    var weekday: Int { Calendar.current.component(.weekday, from: date) }
    var isWeekend: Bool { weekday == 1 || weekday == 7 }

    var daysInMonth: Int {
        Calendar.current.range(of: .day, in: .month, for: date)?.count ?? 30
    }

    /// The Monday of this day's week.
    var weekStart: Day { adding(days: -((weekday + 5) % 7)) }
    var week: [Day] { (0..<7).map { weekStart.adding(days: $0) } }

    var weekOfMonth: Int { Calendar.current.component(.weekOfMonth, from: weekStart.date) }

    var isToday: Bool { self == .today }

    func sameMonth(as other: Day) -> Bool { y == other.y && m == other.m }

    static func < (a: Day, b: Day) -> Bool { a.key < b.key }

    var monthName: String { Names.months[m - 1] }
    var monthShort: String { Names.monthsShort[m - 1] }
    var weekdayName: String { Names.daysFull[weekday - 1] }
    var weekdayShort: String { Names.daysShort[weekday - 1] }
    var padded: String { String(format: "%02d", d) }
}

enum Names {
    static let months = ["January", "February", "March", "April", "May", "June", "July",
                         "August", "September", "October", "November", "December"]
    static let monthsShort = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul",
                              "Aug", "Sep", "Oct", "Nov", "Dec"]
    static let daysFull = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    static let daysShort = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
}
