import Foundation

/// A calendar date with no time of day and no time zone. All counting is done on `Day`s so
/// daylight saving, travel across time zones and leap years can never shift a count.
struct Day: Hashable, Comparable, Strideable, Codable, CustomStringConvertible {
    /// Days since 1970-01-01.
    let ordinal: Int

    init(ordinal: Int) { self.ordinal = ordinal }

    init(_ year: Int, _ month: Int, _ day: Int) {
        ordinal = Day.daysFromCivil(year, month, day)
    }

    /// The calendar day `date` falls on in `calendar` (the user's local calendar by default).
    init(date: Date, calendar: Calendar = .current) {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(c.year!, c.month!, c.day!)
    }

    var civil: (year: Int, month: Int, day: Int) { Day.civilFromDays(ordinal) }
    var year: Int { civil.year }
    var month: Int { civil.month }
    var day: Int { civil.day }

    /// Midnight at the start of this day in `calendar`.
    func date(calendar: Calendar = .current) -> Date {
        let c = civil
        return calendar.date(from: DateComponents(year: c.year, month: c.month, day: c.day))!
    }

    static func < (a: Day, b: Day) -> Bool { a.ordinal < b.ordinal }
    static func - (a: Day, b: Day) -> Int { a.ordinal - b.ordinal }
    static func + (a: Day, n: Int) -> Day { Day(ordinal: a.ordinal + n) }
    static func - (a: Day, n: Int) -> Day { Day(ordinal: a.ordinal - n) }
    func distance(to other: Day) -> Int { other.ordinal - ordinal }
    func advanced(by n: Int) -> Day { Day(ordinal: ordinal + n) }

    var description: String { String(format: "%04d-%02d-%02d", year, month, day) }

    // Howard Hinnant's civil-date algorithms (proleptic Gregorian).
    private static func daysFromCivil(_ year: Int, _ month: Int, _ day: Int) -> Int {
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let mp = (month + 9) % 12
        let doy = (153 * mp + 2) / 5 + day - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146_097 + doe - 719_468
    }

    private static func civilFromDays(_ days: Int) -> (year: Int, month: Int, day: Int) {
        let z = days + 719_468
        let era = (z >= 0 ? z : z - 146_096) / 146_097
        let doe = z - era * 146_097
        let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
        let mp = (5 * doy + 2) / 153
        let d = doy - (153 * mp + 2) / 5 + 1
        let m = mp < 10 ? mp + 3 : mp - 9
        return (yoe + era * 400 + (m <= 2 ? 1 : 0), m, d)
    }
}
