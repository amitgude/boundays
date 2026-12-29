import Foundation

/// What logging a trip does to one counter, shown live in the add-trip sheet before anything is saved.
struct CounterImpact: Equatable, Identifiable {
    var title: String
    var before: Int
    var after: Int
    var limit: Int
    /// True when the trip leaves this counter at or over its limit (or, for a planned trip, breaks it on the way).
    var breaks: Bool
    var informational: Bool
    var id: String { title }
}

enum TripImpact {
    struct Input {
        var title: String
        var rule: CountingRule
    }

    /// Compares every counter with and without `trip`. `others` must already exclude the trip being edited.
    /// Only counters the trip actually changes are returned.
    static func evaluate(trip: Stay, others: [Stay], counters: [Input], today: Day) -> [CounterImpact] {
        let planned = trip.start > today
        let reference = planned ? (trip.end ?? trip.start) : min(trip.end ?? today, today)
        let without = CountingEngine(stays: others, today: today)
        let with = CountingEngine(stays: others + [trip], today: today)
        return counters.compactMap { input in
            let before = without.daysUsed(input.rule, on: reference)
            let after = with.daysUsed(input.rule, on: reference)
            guard before != after else { return nil }
            let informational = input.rule.breach == .informational
            var breaks = false
            if !informational {
                breaks = with.isBreached(input.rule, on: reference)
                if planned, !breaks, let end = trip.end {
                    // A planned trip can break the rule part-way even if the last day is fine.
                    let length = end - trip.start + 1
                    breaks = !without.isStayValid(input.rule, entry: trip.start, length: length).isValid
                }
            }
            return CounterImpact(title: input.title, before: before, after: after, limit: input.rule.limit,
                                 breaks: breaks, informational: informational)
        }
    }

    /// Counters that cover this trip's country but don't change because every day is already counted by another
    /// stay (you're logged in Spain that day and Schengen counts each day once). Returns the other country too.
    static func alreadyCounted(trip: Stay, others: [Stay], counters: [Input], today: Day) -> (titles: [String], otherCountry: String)? {
        let end = trip.end ?? today
        guard trip.start <= end else { return nil }
        var titles: [String] = []
        var other: String?
        for input in counters where input.rule.scope.contains(trip.countryCode, on: trip.start) {
            let covering = others.first { $0.countryCode != trip.countryCode && input.rule.includes($0.countryCode, on: trip.start)
                && $0.start <= trip.start && ($0.end ?? today) >= end }
            if let covering { titles.append(input.title); other = other ?? covering.countryCode }
        }
        return other.map { (titles, $0) }
    }

    /// Plain-words verdict for the planned / logged trip, used by the timeline card and the form.
    static func verdict(_ impacts: [CounterImpact]) -> String {
        if let bad = impacts.first(where: \.breaks) { return "breaks \(bad.title)" }
        return impacts.contains { !$0.informational } ? "still legal ✓" : "no limits affected"
    }
}

extension Day {
    /// "3 – 24 Nov 2026", "14 Aug – 8 Oct 2026", "30 Dec 2026 – 4 Jan 2027" or just "3 Nov 2026".
    func range(to end: Day?) -> String {
        guard let end, end != self else { return display }
        let cal = Calendar(identifier: .gregorian)
        let f = { (day: Day, parts: Set<Calendar.Component>) -> String in
            let d = day.date(calendar: cal)
            var style = Date.FormatStyle(calendar: cal)
            if parts.contains(.day) { style = style.day() }
            if parts.contains(.month) { style = style.month(.abbreviated) }
            if parts.contains(.year) { style = style.year() }
            return d.formatted(style)
        }
        if year != end.year { return "\(display) – \(end.display)" }
        if month != end.month { return "\(f(self, [.day, .month])) – \(end.display)" }
        return "\(f(self, [.day])) – \(end.display)"
    }
}

enum TripText {
    /// Whole calendar days present, counting both ends.
    static func lengthDays(start: Day, end: Day?, today: Day) -> Int {
        max(1, ((end ?? today) - start) + 1)
    }

    static func detail(start: Day, end: Day?, today: Day, verdict: String? = nil, homeBase: Bool = false) -> String {
        let days = lengthDays(start: start, end: end, today: today)
        let dayText = "\(days) day\(days == 1 ? "" : "s")"
        var parts: [String]
        if end == nil { parts = ["\(start.display) → today", "\(dayText) · counting"] }
        else if start > today { parts = [start.range(to: end), "\(dayText) · planned" + (verdict.map { " · \($0)" } ?? "")] }
        else { parts = [start.range(to: end), dayText + (homeBase ? " · home base" : "")] }
        return parts.joined(separator: " · ")
    }
}
