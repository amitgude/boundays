import Foundation

/// How a trip's days are turned into counted days.
enum CountingMode: String, Codable, CaseIterable {
    /// Arrival day and departure day both count (Schengen, most "days of presence" tests).
    case arrivalAndDeparture
    /// A day counts if you are there at midnight: arrival night counts, departure day does not (UK SRT).
    case overnightOnly
    /// Only whole days count: arrival and departure days are both excluded.
    case fullDaysOnly
}

/// What happens when the count hits the limit.
enum BreachRule: String, Codable {
    /// You may use `limit` days; day `limit + 1` is an overstay (Schengen, ESTA).
    case exceeds
    /// Reaching `limit` days triggers the consequence, e.g. tax residency at 183 days.
    case reaches
    /// A plain counter with no consequence (days abroad, days at home).
    case informational
}

/// Which countries a rule counts.
enum CountryScope: Hashable, Codable {
    case country(String)
    case zone(Zone)
    /// Every country except the user's home.
    case abroad(home: String)

    func contains(_ code: String, on day: Day) -> Bool {
        switch self {
        case .country(let c): code == c
        case .zone(let z): z.contains(code, on: day)
        case .abroad(let home): code != home
        }
    }

    /// A country code that is inside the scope, used for hypothetical stays.
    var representativeCode: String {
        switch self {
        case .country(let c): c
        case .zone: "DE"
        case .abroad: "ZZ"
        }
    }
}

/// The period a count is measured over.
enum WindowKind: Hashable, Codable {
    /// Any `days`-long window ending on the day in question (Schengen: 180).
    case rolling(days: Int)
    /// A yearly period starting on this month/day: calendar year is 1 Jan, India's fiscal year 1 Apr, UK tax year 6 Apr.
    case yearStarting(month: Int, day: Int)
    /// The current visit: resets whenever you leave (ESTA, Thailand).
    case perVisit
    /// US Substantial Presence Test: this year + 1/3 of last year + 1/6 of the year before.
    case substantialPresence

    static let calendarYear = WindowKind.yearStarting(month: 1, day: 1)
}

/// A complete, self-contained counting rule. Pure data: the engine does the arithmetic.
struct CountingRule: Hashable, Codable {
    var scope: CountryScope
    var limit: Int
    var window: WindowKind
    var mode: CountingMode
    var breach: BreachRule = .exceeds
    /// Countries whose days also count toward a per-visit rule without ending the visit (ESTA: Canada, Mexico).
    var bridge: Set<String> = []
    /// Extra condition for `.reaches` rules: at least this many days in the current calendar year (SPT: 31).
    var minCurrentYearDays: Int?

    func includes(_ code: String, on day: Day) -> Bool {
        scope.contains(code, on: day) || bridge.contains(code)
    }
}

extension CountingRule {
    /// One plain-words line for the counter detail screen: how days are counted.
    var methodSummary: String {
        let days: String
        switch mode {
        case .arrivalAndDeparture: days = "Arrival and departure days both count."
        case .overnightOnly: days = "A day counts if you are there at midnight; the day you leave does not."
        case .fullDaysOnly: days = "Only full days count; arrival and departure days are left out."
        }
        let period: String
        switch window {
        case .rolling(let n): period = "Counted over any \(n)-day window, so days roll off one by one."
        case .yearStarting(1, 1): period = "Counted per calendar year; the count restarts on 1 January."
        case .yearStarting(let m, let d):
            period = "Counted per year starting \(d) \(Calendar(identifier: .gregorian).monthSymbols[m - 1])."
        case .perVisit: period = "Counted per visit; leaving and coming back starts a new count."
        case .substantialPresence: period = "This year's days, plus a third of last year's and a sixth of the year before."
        }
        return "\(days) \(period)"
    }
}
