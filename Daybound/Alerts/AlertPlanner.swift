import Foundation

/// What the user switched on in the Alerts tab.
struct AlertPreferences: Equatable {
    var limit = true
    var weekly = true
    var tripCheckIns = false
}

/// A notification to schedule, as plain data so the plan can be tested without UserNotifications.
struct PlannedAlert: Equatable, Identifiable {
    enum Kind: String { case limit, weekly, tripCheckIn }
    var id: String
    var kind: Kind
    /// Local date the notification fires (at 09:00).
    var day: Day
    var title: String
    var body: String
    var hour = 9
}

enum AlertPlanner {
    /// Days before the last safe day that Milo speaks up, 30, 7 and 3 days (the product spec; the wireframe's 14/7/2 was superseded), plus the day itself.
    static let leadDays = [30, 7, 3, 0]
    /// iOS keeps at most 64 pending local notifications; stay under it.
    static let cap = 60

    struct CounterInput {
        var id: String
        var title: String
        var snapshot: CounterSnapshot
    }

    struct TripInput {
        var id: String
        var country: String
        var start: Day
        var end: Day?
    }

    static func plan(counters: [CounterInput], trips: [TripInput], preferences: AlertPreferences, today: Day) -> [PlannedAlert] {
        var alerts: [PlannedAlert] = []
        if preferences.limit { alerts += limitAlerts(counters, today: today) }
        if preferences.weekly { alerts += weeklyAlerts(counters, today: today) }
        if preferences.tripCheckIns { alerts += checkIns(trips, today: today) }
        return Array(alerts.sorted { ($0.day, $0.id) < ($1.day, $1.id) }.prefix(cap))
    }

    // MARK: Limit warnings

    private static func limitAlerts(_ counters: [CounterInput], today: Day) -> [PlannedAlert] {
        var result: [PlannedAlert] = []
        for counter in counters where !counter.snapshot.isInformational {
            guard case .lastSafeDay(let last) = counter.snapshot.leave else { continue }
            let reaches = counter.snapshot.rule.breach == .reaches
            let limit = counter.snapshot.limit
            for lead in leadDays {
                let day = last - lead
                guard day > today || (day == today && lead == 0) else { continue }
                let when = lead == 0 ? "today" : "in \(lead) days"
                let title: String, body: String
                if reaches {
                    title = lead == 0 ? "Last day under \(limit) days" : "\(lead) days until the \(limit)-day line"
                    body = "\(counter.title): you cross \(limit) days on \((last + 1).display) if you stay put. Open Daybound to plan your trips."
                } else {
                    title = lead == 0 ? "Last safe day is today" : "\(lead) days left to leave"
                    body = "\(counter.title): your last safe day is \(when == "today" ? "today" : last.display). Open Daybound to see your options."
                }
                result.append(PlannedAlert(id: "limit-\(counter.id)-\(lead)", kind: .limit, day: day, title: title, body: body))
            }
        }
        return result
    }

    // MARK: Weekly report

    /// The next four Mondays, so the schedule never grows. Wording avoids numbers that would go stale by Monday.
    private static func weeklyAlerts(_ counters: [CounterInput], today: Day) -> [PlannedAlert] {
        guard !counters.isEmpty else { return [] }
        var monday = today + 1
        while monday.weekday != 2 { monday = monday + 1 }
        return (0..<4).map { week in
            let day = monday + week * 7
            return PlannedAlert(id: "weekly-\(day.ordinal)", kind: .weekly, day: day,
                                title: "Milo's weekly report", body: "Here's where you stand this week. Tap to see every counter.")
        }
    }

    // MARK: Trip check-ins

    private static func checkIns(_ trips: [TripInput], today: Day) -> [PlannedAlert] {
        trips.compactMap { trip in
            let name = Country.name(trip.country)
            if let end = trip.end {
                let day = end + 1
                guard day > today else { return nil }
                return PlannedAlert(id: "checkin-\(trip.id)", kind: .tripCheckIn, day: day, title: "How was \(name)?",
                                    body: "Your trip should have ended. Tap to check the dates.")
            }
            // An open-ended stay: ask again after 30 days so a trip you forgot to close doesn't keep counting.
            var day = trip.start + 30
            while day <= today { day = day + 30 }
            return PlannedAlert(id: "checkin-\(trip.id)", kind: .tripCheckIn, day: day, title: "Still in \(name)?",
                                body: "Tap to confirm, or log when you left.")
        }
    }
}

extension Day {
    /// 1 = Sunday ... 7 = Saturday (the Gregorian calendar's numbering).
    var weekday: Int {
        // 1970-01-01 was a Thursday (5).
        (((ordinal % 7) + 7) % 7 + 4) % 7 + 1
    }
}
