import Foundation

/// A continuous period spent in one country. `end == nil` means "still there": the stay runs to `today`.
struct Stay: Hashable, Codable {
    var countryCode: String
    var start: Day
    var end: Day?
}

/// The last day you can stay if you do not leave.
enum LeaveBy: Equatable {
    /// Stay put and this is the last day you are still inside the limit.
    /// For `.reaches` rules the line is crossed on the following day.
    case lastSafeDay(Day)
    /// The window resets on this day before the limit could be reached.
    case notReached(before: Day)
    /// The limit is already used up.
    case alreadyBreached
}

/// When days come back.
enum EarnBack: Equatable {
    /// Rolling window: the next single day frees up on this date.
    case rollsOff(Day)
    /// Calendar/fiscal window: the count restarts on this date.
    case windowResets(Day)
    /// Per-visit rule: leaving and re-entering starts a fresh count.
    case newEntry
}

/// Result of the safe-stay calculator.
struct StayCheck: Equatable {
    var isValid: Bool
    /// First day the stay would break the rule.
    var firstBreach: Day?
    /// The longest stay from the same entry date that stays valid.
    var maxValidLength: Int
}

/// Pure counting logic: no I/O, no clocks. Give it stays and a "today" and ask questions.
///
/// Documented choices (also shown in the app):
/// - An ongoing stay counts today in every mode (tonight is assumed), so warnings err on the safe side.
/// - A stay's `length` in the safe-stay calculator is calendar days present: arrive on `entry`, leave on
///   `entry + length - 1`.
/// - Leave-by assumes you stay put from tomorrow. If you are not in the rule's countries it assumes you arrive tomorrow.
struct CountingEngine {
    var stays: [Stay]
    var today: Day

    // MARK: - Public API

    /// Days counted against the rule as of `date` (default: today).
    func daysUsed(_ rule: CountingRule, on date: Day? = nil) -> Int {
        Context(self, rule).used(on: date ?? today)
    }

    /// `limit - used`; negative once you are over. For `.reaches` rules this is the distance to the line.
    func daysLeft(_ rule: CountingRule, on date: Day? = nil) -> Int {
        rule.limit - daysUsed(rule, on: date)
    }

    func isBreached(_ rule: CountingRule, on date: Day? = nil) -> Bool {
        Context(self, rule).isBreached(on: date ?? today)
    }

    func leaveBy(_ rule: CountingRule) -> LeaveBy {
        if isBreached(rule) { return .alreadyBreached }
        let cap: Int
        switch rule.window {
        case .rolling(let n): cap = n + rule.limit + 5
        case .perVisit: cap = rule.limit + 5
        case .yearStarting, .substantialPresence: cap = 400
        }
        for k in 1...cap {
            let day = today + k
            if windowReset(rule, between: today, and: day) { return .notReached(before: day) }
            if projected(rule, through: day).isBreached(rule, on: day) { return .lastSafeDay(day - 1) }
        }
        return .notReached(before: today + cap)
    }

    func earnBack(_ rule: CountingRule) -> EarnBack? {
        switch rule.window {
        case .rolling(let n):
            let context = Context(self, rule)
            let window = (today - (n - 1))...today
            guard let oldest = context.counted.filter({ window.contains($0) }).min() else { return nil }
            return .rollsOff(oldest + n)
        case .yearStarting(let m, let d):
            return .windowResets(Day.yearBounds(containing: today, month: m, day: d).upperBound + 1)
        case .perVisit:
            return .newEntry
        case .substantialPresence:
            return .windowResets(Day(today.year + 1, 1, 1))
        }
    }

    func earnBackDate(_ rule: CountingRule) -> Day? {
        switch earnBack(rule) {
        case .rollsOff(let day), .windowResets(let day): day
        case .newEntry, .none: nil
        }
    }

    /// Would arriving on `entry` and staying `length` calendar days keep the rule intact, including
    /// every trip already planned? Also reports the longest valid stay from that entry date.
    func isStayValid(_ rule: CountingRule, entry: Day, length: Int) -> StayCheck {
        let upperBound = rule.limit + windowSpan(rule)
        let maxValid = longestValidStay(rule, entry: entry, upTo: upperBound)
        guard length >= 1 else { return StayCheck(isValid: true, firstBreach: nil, maxValidLength: maxValid) }
        let breach = firstBreach(rule, entry: entry, length: length)
        return StayCheck(isValid: breach == nil, firstBreach: breach, maxValidLength: maxValid)
    }

    // MARK: - Projection helpers

    /// This engine as it would look on `day` if you stayed put (or arrived tomorrow) until then.
    private func projected(_ rule: CountingRule, through day: Day) -> CountingEngine {
        let inScopeAndOngoing = stays.contains { $0.end == nil && rule.includes($0.countryCode, on: today) }
        guard !inScopeAndOngoing else { return CountingEngine(stays: stays, today: day) }
        var closed = stays
        for i in closed.indices where closed[i].end == nil { closed[i].end = today }
        closed.append(Stay(countryCode: rule.scope.representativeCode, start: today + 1, end: nil))
        return CountingEngine(stays: closed, today: day)
    }

    private func windowReset(_ rule: CountingRule, between a: Day, and b: Day) -> Bool {
        switch rule.window {
        case .yearStarting(let m, let d):
            Day.yearBounds(containing: a, month: m, day: d) != Day.yearBounds(containing: b, month: m, day: d)
        case .substantialPresence: a.year != b.year
        case .rolling, .perVisit: false
        }
    }

    private func windowSpan(_ rule: CountingRule) -> Int {
        switch rule.window {
        case .rolling(let n): n
        case .perVisit: 0
        case .yearStarting, .substantialPresence: 366
        }
    }

    private func firstBreach(_ rule: CountingRule, entry: Day, length: Int) -> Day? {
        let hypothetical = Stay(countryCode: rule.scope.representativeCode, start: entry, end: entry + (length - 1))
        let withStay = CountingEngine(stays: stays + [hypothetical], today: today)
        let context = Context(withStay, rule)
        let lastKnown = max(hypothetical.end!, stays.map { $0.end ?? today }.max() ?? entry)
        guard entry <= lastKnown else { return nil }
        for day in entry...lastKnown where context.isBreached(on: day) {
            // Reaching a threshold counts even after you leave; an overstay only matters while you are there.
            if rule.breach == .reaches || withStay.isPresent(rule, on: day) { return day }
        }
        return nil
    }

    private func longestValidStay(_ rule: CountingRule, entry: Day, upTo cap: Int) -> Int {
        var low = 0, high = cap   // invariant: `low` days are valid
        while low < high {
            let mid = (low + high + 1) / 2
            if firstBreach(rule, entry: entry, length: mid) == nil { low = mid } else { high = mid - 1 }
        }
        return low
    }

    fileprivate func isPresent(_ rule: CountingRule, on day: Day) -> Bool {
        stays.contains { $0.start <= day && day <= ($0.end ?? today) && rule.includes($0.countryCode, on: day) }
    }

    /// The days this stay contributes under `mode`, before scope filtering.
    fileprivate func daysCounted(by stay: Stay, mode: CountingMode) -> [Day] {
        let last = stay.end ?? today
        guard stay.start <= last else { return [] }
        let ongoing = stay.end == nil
        switch mode {
        case .arrivalAndDeparture:
            return Array(stay.start...last)
        case .overnightOnly:
            if ongoing { return Array(stay.start...last) }
            return stay.start < last ? Array(stay.start..<last) : []
        case .fullDaysOnly:
            let first = stay.start + 1, lastFull = ongoing ? last : last - 1
            return first <= lastFull ? Array(first...lastFull) : []
        }
    }
}

// MARK: - Per-rule working state

/// Everything the engine derives from stays for one rule, computed once per question.
private struct Context {
    struct Visit {
        var first: Day
        var last: Day
        var counted: Set<Day>
    }

    let rule: CountingRule
    let today: Day
    let counted: Set<Day>
    let visits: [Visit]

    init(_ engine: CountingEngine, _ rule: CountingRule) {
        self.rule = rule
        today = engine.today
        func included(_ stay: Stay) -> Set<Day> {
            Set(engine.daysCounted(by: stay, mode: rule.mode).filter { rule.includes(stay.countryCode, on: $0) })
        }
        counted = engine.stays.reduce(into: Set<Day>()) { $0.formUnion(included($1)) }
        visits = rule.window == .perVisit ? Context.makeVisits(engine, rule, included) : []
    }

    func used(on day: Day) -> Int {
        switch rule.window {
        case .rolling(let n):
            return count(in: (day - (n - 1))...day)
        case .yearStarting(let m, let d):
            return count(in: Day.yearBounds(containing: day, month: m, day: d).lowerBound...day)
        case .perVisit:
            guard let visit = visits.last(where: { $0.first <= day && day <= $0.last }) else { return 0 }
            return visit.counted.reduce(0) { $1 <= day ? $0 + 1 : $0 }
        case .substantialPresence:
            let y = day.year
            let current = count(in: Day(y, 1, 1)...day)
            let prior = count(in: Day(y - 1, 1, 1)...Day(y - 1, 12, 31))
            let before = count(in: Day(y - 2, 1, 1)...Day(y - 2, 12, 31))
            return (6 * current + 2 * prior + before) / 6   // exact, in sixths
        }
    }

    func isBreached(on day: Day) -> Bool {
        let used = used(on: day)
        switch rule.breach {
        case .exceeds: return used > rule.limit
        case .informational: return false
        case .reaches:
            guard used >= rule.limit else { return false }
            guard let minimum = rule.minCurrentYearDays else { return true }
            return count(in: Day(day.year, 1, 1)...day) >= minimum
        }
    }

    private func count(in range: ClosedRange<Day>) -> Int {
        counted.reduce(0) { range.contains($1) ? $0 + 1 : $0 }
    }

    /// Groups stays into visits: contiguous stays inside the rule's countries (plus bridge countries),
    /// broken by any stay elsewhere that falls between them, including a same-day exit and re-entry.
    private static func makeVisits(_ engine: CountingEngine, _ rule: CountingRule, _ included: (Stay) -> Set<Day>) -> [Visit] {
        let today = engine.today
        let eligible = engine.stays.filter { rule.includes($0.countryCode, on: $0.start) }.sorted { $0.start < $1.start }
        let elsewhere = engine.stays.filter { !rule.includes($0.countryCode, on: $0.start) }
        var visits: [Visit] = []
        for stay in eligible {
            let last = stay.end ?? today
            guard stay.start <= last else { continue }
            if var current = visits.popLast() {
                let touches = stay.start <= current.last + 1
                let separated = stay.start >= current.last && elsewhere.contains {
                    $0.start <= stay.start && ($0.end ?? today) >= current.last
                }
                if touches && !separated {
                    current.last = max(current.last, last)
                    current.counted.formUnion(included(stay))
                    visits.append(current)
                    continue
                }
                visits.append(current)
            }
            visits.append(Visit(first: stay.start, last: last, counted: included(stay)))
        }
        return visits
    }
}

extension Day {
    /// The yearly period containing `day` for a year that starts on `month`/`day` (1 Jan = calendar year).
    static func yearBounds(containing day: Day, month: Int, day startDay: Int) -> ClosedRange<Day> {
        let thisYear = Day(day.year, month, startDay)
        let start = day >= thisYear ? thisYear : Day(day.year - 1, month, startDay)
        return start...(Day(start.year + 1, month, startDay) - 1)
    }
}
