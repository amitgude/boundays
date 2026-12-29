import Foundation
import SwiftData

/// Writes GPS-derived day records. One record per day per country (a same-day border crossing leaves two),
/// never duplicated, never touching manual records: manual trips override GPS when the engine reads the data.
enum AutoTrackingLog {
    /// Records `countryCode` for each day in `days`. Returns how many new records were written.
    @discardableResult
    static func record(country countryCode: String, days: ClosedRange<Day>, into context: ModelContext,
                       calendar: Calendar = .current) -> Int {
        let existing = (try? context.fetch(FetchDescriptor<DayRecord>())) ?? []
        var have = Set(existing.filter { $0.source == .gps }.map { "\(Day(date: $0.date, calendar: calendar).ordinal)|\($0.countryCode)" })
        var written = 0
        for day in days {
            let key = "\(day.ordinal)|\(countryCode)"
            guard !have.contains(key) else { continue }
            context.insert(DayRecord(date: day.date(calendar: calendar), countryCode: countryCode, source: .gps))
            have.insert(key)
            written += 1
        }
        if written > 0 { try? context.save() }
        return written
    }

    /// Days a CLVisit covers, capped so a stray multi-month "visit" can't flood the log.
    static func visitDays(arrival: Date, departure: Date, today: Day, maxDays: Int = 60, calendar: Calendar = .current) -> ClosedRange<Day> {
        let start = Day(date: arrival, calendar: calendar)
        let rawEnd = departure == .distantFuture ? today : min(Day(date: departure, calendar: calendar), today)
        let end = max(start, rawEnd)
        return max(start, end - (maxDays - 1))...end
    }
}

extension StayBuilder {
    /// Stays the app detected on its own: GPS days that no manual trip or manual record covers.
    /// Shown on the timeline as read-only "auto" entries; logging a trip by hand overrides them.
    static func autoStays(trips: [TripValue], records: [DayRecordValue], today: Day) -> [Stay] {
        var manual = Set(records.filter { $0.source == .manual }.map(\.day))
        for trip in trips where trip.start <= (trip.end ?? today) { manual.formUnion(trip.start...(trip.end ?? today)) }
        let gps = records.filter { $0.source == .gps && !manual.contains($0.day) }
        return stays(trips: [], records: gps, today: today)
    }
}
