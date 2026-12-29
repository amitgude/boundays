import Foundation

enum RecordSource: String, Codable {
    case gps, manual
}

/// A logged trip, as plain values the engine can use. `end == nil` means the trip is still going.
struct TripValue: Hashable {
    var countryCode: String
    var start: Day
    var end: Day?
}

/// "I was in this country on this day", from GPS or typed in by hand.
struct DayRecordValue: Hashable {
    var day: Day
    var countryCode: String
    var source: RecordSource
}

/// Turns trips and per-day records into the stays the engine counts.
///
/// Manual edits always win: a GPS record is dropped on any day the user logged a trip or a day record by hand.
/// Day records in the same country on consecutive days merge into one stay. A run that reaches `today` is
/// treated as ongoing. Day records only say where you were on a given day, so overnight and full-day modes
/// treat a run's first and last day as arrival and departure.
enum StayBuilder {
    static func stays(trips: [TripValue], records: [DayRecordValue], today: Day) -> [Stay] {
        var manualDays = Set(records.filter { $0.source == .manual }.map(\.day))
        for trip in trips where trip.start <= (trip.end ?? today) {
            manualDays.formUnion(trip.start...(trip.end ?? today))
        }
        let kept = records.filter { $0.source == .manual || !manualDays.contains($0.day) }

        var result = trips.map { Stay(countryCode: $0.countryCode, start: $0.start, end: $0.end) }
        for (code, group) in Dictionary(grouping: kept, by: \.countryCode) {
            let days = Set(group.map(\.day)).sorted()
            var runStart = days[0], previous = days[0]
            func close() { result.append(Stay(countryCode: code, start: runStart, end: previous == today ? nil : previous)) }
            for day in days.dropFirst() {
                if day == previous + 1 { previous = day } else { close(); runStart = day; previous = day }
            }
            close()
        }
        return result.sorted { ($0.start, $0.countryCode) < ($1.start, $1.countryCode) }
    }
}
