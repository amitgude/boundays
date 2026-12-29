import Foundation
import SwiftData

/// A trip logged by hand. `endDate == nil` means the user is still there.
@Model
final class Trip {
    var countryCode: String
    var startDate: Date
    var endDate: Date?

    init(countryCode: String, startDate: Date, endDate: Date? = nil) {
        self.countryCode = countryCode
        self.startDate = startDate
        self.endDate = endDate
    }

    func value(calendar: Calendar = .current) -> TripValue {
        TripValue(countryCode: countryCode,
                  start: Day(date: startDate, calendar: calendar),
                  end: endDate.map { Day(date: $0, calendar: calendar) })
    }
}
