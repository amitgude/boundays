import Foundation
import SwiftData

/// One day spent in one country, from GPS or typed in by hand. Manual always overrides GPS.
@Model
final class DayRecord {
    /// Start of the day in the user's calendar.
    var date: Date
    var countryCode: String
    var sourceRaw: String

    var source: RecordSource {
        get { RecordSource(rawValue: sourceRaw) ?? .manual }
        set { sourceRaw = newValue.rawValue }
    }

    init(date: Date, countryCode: String, source: RecordSource) {
        self.date = date
        self.countryCode = countryCode
        self.sourceRaw = source.rawValue
    }

    func value(calendar: Calendar = .current) -> DayRecordValue {
        DayRecordValue(day: Day(date: date, calendar: calendar), countryCode: countryCode, source: source)
    }
}
