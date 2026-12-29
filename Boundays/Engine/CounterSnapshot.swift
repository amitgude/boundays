import Foundation

/// Everything a screen needs to show one counter, computed once from the engine. Pure values, no SwiftUI.
struct CounterSnapshot: Equatable {
    var title: String
    var flag: String
    var rule: CountingRule
    var used: Int
    var limit: Int
    var left: Int
    var status: CounterStatus
    /// 0...1, how full the progress bar is.
    var progress: Double
    /// Short pill text: "29 left", "41 to go", "Over limit", "12 days".
    var pill: String
    /// Second line on the home card: the date that matters, or the window in plain words.
    var sub: String
    /// Ring caption: "days left in Schengen".
    var unit: String
    /// The number in the middle of the ring.
    var ringValue: Int
    var leave: LeaveBy
    var earn: EarnBack?
    /// Label and value for the "leave / cross" card on the detail screen.
    var leaveLabel: String
    var leaveValue: String
    /// "Next day frees up 18 Feb 2027." and friends. Nil when nothing applies.
    var earnText: String?
    /// One-sentence status Milo says: "Safe until 26 Jan 2027 if you stay put".
    var headline: String
    /// How days are counted, in plain words.
    var method: String

    var isInformational: Bool { rule.breach == .informational }

    static func make(rule: CountingRule, title: String, flag: String, stays: [Stay], today: Day) -> CounterSnapshot {
        let engine = CountingEngine(stays: stays, today: today)
        let used = engine.daysUsed(rule)
        let left = engine.daysLeft(rule)
        let breached = engine.isBreached(rule)
        let leave = engine.leaveBy(rule)
        let earn = engine.earnBack(rule)
        let informational = rule.breach == .informational
        let reaches = rule.breach == .reaches
        let status = CounterStatus.from(daysLeft: left, breached: breached, informational: informational)

        let progress: Double
        if informational { progress = min(1, Double(used) / 365) }
        else { progress = rule.limit > 0 ? min(1, max(0, Double(used) / Double(rule.limit))) : 0 }

        let pill: String
        if informational { pill = "\(used) days" }
        else if breached { pill = reaches ? "Line crossed" : "Over limit" }
        else { pill = reaches ? "\(left) to go" : "\(left) left" }

        var leaveLabel = "Leave by", leaveValue = "—", headline = ""
        switch leave {
        case .lastSafeDay(let day):
            if reaches {
                leaveLabel = "Crosses \(rule.limit) on"
                leaveValue = (day + 1).display
                headline = "You cross \(rule.limit) days on \((day + 1).display)"
            } else {
                leaveValue = day.display
                headline = "Safe until \(day.display) if you stay put"
            }
        case .notReached(let day):
            leaveLabel = "Count restarts"
            leaveValue = day.display
            headline = "Your count restarts on \(day.display), before you'd reach \(rule.limit)"
        case .alreadyBreached:
            leaveLabel = "Status"
            leaveValue = reaches ? "Line crossed" : "Over the limit"
            headline = reaches ? "You've reached \(rule.limit) days" : "You've used all \(rule.limit) days. Time to plan your exit"
        }
        if informational {
            leaveLabel = "So far"; leaveValue = "\(used) days"
            headline = "\(used) days counted so far"
        }

        var earnText: String?
        switch earn {
        case .rollsOff(let day): earnText = "Next day frees up \(day.display)"
        case .windowResets(let day): earnText = "Count restarts \(day.display)"
        case .newEntry: earnText = "A new entry starts a fresh \(rule.limit)"
        case nil: earnText = nil
        }

        let sub: String
        if informational {
            sub = windowText(rule.window, today: today)
        } else if status == .danger || status == .warn {
            switch leave {
            case .lastSafeDay(let day): sub = reaches ? "Crosses \(rule.limit) on \((day + 1).display)" : "Leave by \(day.display)"
            case .alreadyBreached: sub = reaches ? "Line crossed" : "Over the limit"
            case .notReached: sub = windowText(rule.window, today: today)
            }
        } else {
            sub = windowText(rule.window, today: today)
        }

        return CounterSnapshot(
            title: title, flag: flag, rule: rule, used: used, limit: rule.limit, left: left, status: status,
            progress: progress, pill: pill, sub: sub, unit: unitText(rule), ringValue: informational ? used : max(left, 0),
            leave: leave, earn: earn, leaveLabel: leaveLabel, leaveValue: leaveValue, earnText: earnText,
            headline: headline, method: rule.methodSummary)
    }

    private static func windowText(_ window: WindowKind, today: Day) -> String {
        switch window {
        case .rolling(let n): "Rolling \(n)-day window"
        case .yearStarting(1, 1): "Calendar year \(today.year)"
        case .yearStarting(let m, let d): "Year from \(d) \(Calendar(identifier: .gregorian).shortMonthSymbols[m - 1])"
        case .perVisit: "Per visit"
        case .substantialPresence: "Weighted 3-year test"
        }
    }

    private static func unitText(_ rule: CountingRule) -> String {
        if rule.breach == .informational { return "days this year" }
        if rule.breach == .reaches { return "days to the \(rule.limit)-day line" }
        if case .zone = rule.scope { return "days left in Schengen" }
        return rule.window == .perVisit ? "days left on this entry" : "days left"
    }
}

/// The user's place right now, from the ongoing stay.
enum CurrentLocation {
    static func countryCode(stays: [Stay]) -> String? {
        stays.filter { $0.end == nil }.max { $0.start < $1.start }?.countryCode
    }
}
