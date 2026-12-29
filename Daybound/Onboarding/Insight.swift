import Foundation

/// Which counter the quiz answers create.
struct SeedPlan: Equatable {
    /// nil means a generic "90 days per visit" counter for countries with no built-in rule.
    var preset: RulePreset?
    var country: String

    static func make(goal: Goal, country: String, today: Day) -> SeedPlan {
        switch goal {
        case .schengen: SeedPlan(preset: .schengen90_180, country: country)
        case .tax: SeedPlan(preset: .tax183Calendar, country: country)
        case .curious: SeedPlan(preset: .daysAtHome, country: country)
        case .visa:
            if country == "US" { SeedPlan(preset: .esta90, country: country) }
            else if country == "AE" { SeedPlan(preset: .uae90_180, country: country) }
            else if Zone.schengen.contains(country, on: today) { SeedPlan(preset: .schengen90_180, country: country) }
            else { SeedPlan(preset: nil, country: country) }
        }
    }

    var rule: CountingRule {
        preset?.rule(country: country)
            ?? CountingRule(scope: .country(country), limit: 90, window: .perVisit, mode: .arrivalAndDeparture)
    }

    func makeCounter() -> Counter {
        if let preset { return Counter(preset: preset, countryCode: country) }
        return Counter(customCountry: country, limit: 90, windowKind: "perVisit", mode: .arrivalAndDeparture)
    }
}

/// The personalised "oh" moment: ring, message and the two dates, all computed by the real engine.
struct Insight: Equatable {
    var ruleTitle: String
    var ringValue: Int
    var ringProgress: Double
    var ringCaption: String
    var warn: Bool
    var message: String
    var safeTitle: String
    var safeValue: String
    var earnValue: String

    static let alertDays = "30, 7 and 3"

    static func make(goal: Goal, plan: SeedPlan, arrival: Day, today: Day) -> Insight {
        let rule = plan.rule
        let engine = CountingEngine(stays: [Stay(countryCode: plan.country, start: arrival, end: nil)], today: today)
        let used = engine.daysUsed(rule)
        let left = engine.daysLeft(rule)
        let leave = engine.leaveBy(rule)
        let country = Country.name(plan.country)
        let reaches = rule.breach == .reaches

        let title = plan.preset?.title(countryName: country) ?? "\(country) · 90 days per visit"
        let progress = rule.limit > 0 ? min(1, Double(used) / Double(rule.limit)) : 0

        var insight = Insight(ruleTitle: title, ringValue: max(left, 0), ringProgress: progress,
                              ringCaption: "", warn: left <= 45, message: "", safeTitle: "Safe until", safeValue: "", earnValue: "")

        switch leave {
        case .lastSafeDay(let day):
            insight.safeTitle = reaches ? "Crosses \(rule.limit) on" : "Safe until"
            insight.safeValue = (reaches ? day + 1 : day).display
        case .notReached(let day):
            insight.safeTitle = "Count restarts"
            insight.safeValue = day.display
        case .alreadyBreached:
            insight.safeTitle = "Status"
            insight.safeValue = reaches ? "Line crossed" : "Over the limit"
        }

        switch engine.earnBack(rule) {
        case .rollsOff(let day): insight.earnValue = "Next day frees up \(day.display)"
        case .windowResets(let day): insight.earnValue = "Resets \(day.display)"
        case .newEntry: insight.earnValue = "A new entry starts a fresh \(rule.limit)"
        case nil: insight.earnValue = "All \(rule.limit) days free"
        }

        switch goal {
        case .schengen:
            insight.ringCaption = "days left in Schengen"
            if used == 0 {
                let here = Zone.schengen.contains(plan.country, on: today) ? "" : "You're in \(country), so nothing is counted yet. "
                insight.safeTitle = "If you entered today, safe until"
                insight.message = "\(here)Once you're in Schengen your 90 days start ticking — I'll warn you \(alertDays) days before you'd overstay."
            } else if case .lastSafeDay(let day) = leave {
                insight.message = "You've used \(used) of your 90 Schengen days. Stay continuously and you must leave by \(day.display) — I'll warn you \(alertDays) days before."
            } else {
                insight.message = "You've used \(used) of your 90 Schengen days, so the limit is already reached. Time to plan your exit."
            }
        case .tax:
            insight.ringCaption = "days to tax residency"
            switch leave {
            case .lastSafeDay(let day):
                insight.message = "\(used) days in \(country) this year. At \(rule.limit) you become tax resident — that's \(( day + 1).display) if you don't travel. Every trip out pushes the date."
            case .notReached(let day):
                insight.message = "\(used) days in \(country) this year. Your count restarts on \(day.display), before you'd reach \(rule.limit) — I'll still watch every trip."
            case .alreadyBreached:
                insight.message = "You've already reached \(rule.limit) days in \(country) this year, so you're likely tax resident there. Worth a word with an adviser."
            }
        case .visa:
            insight.ringCaption = rule.window == .perVisit ? "days left on this entry" : "days left in your window"
            if case .lastSafeDay(let day) = leave {
                insight.message = "Day \(used) of \(rule.limit). Your hard leave-by date is \(day.display) — overstaying can end future travel, so I count down loudly."
            } else {
                insight.message = "You've used \(used) of \(rule.limit) days — the limit is already reached. Time to plan your exit."
            }
        case .curious:
            insight.ringValue = used
            insight.ringCaption = "days in \(country) this year"
            insight.warn = false
            insight.safeTitle = "Counted so far"
            insight.safeValue = "\(used) days"
            insight.earnValue = "Most visited: \(country)"
            insight.message = "\(used) days in \(country) so far this year. Add a limit any time — Schengen, a visa, a tax line — and the same trip log feeds it instantly."
        }
        return insight
    }

}
