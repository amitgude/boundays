import SwiftUI
import SwiftData
import Observation

enum SinceBucket: CaseIterable {
    case thisWeek, thisMonth, oneToThreeMonths, longer

    var title: String {
        switch self {
        case .thisWeek: "This week"
        case .thisMonth: "This month"
        case .oneToThreeMonths: "1–3 months ago"
        case .longer: "Longer"
        }
    }

    /// Arrival is seeded this many days before today (coarse on purpose; real dates come from the trip log).
    var daysAgo: Int {
        switch self {
        case .thisWeek: 3
        case .thisMonth: 14
        case .oneToThreeMonths: 60
        case .longer: 120
        }
    }
}

enum TrackingPain: CaseIterable {
    case spreadsheet, mentalMaths, anotherApp, guess

    var symbol: String {
        switch self {
        case .spreadsheet: "tablecells.fill"
        case .mentalMaths: "brain.head.profile"
        case .anotherApp: "iphone.gen3"
        case .guess: "questionmark.circle.fill"
        }
    }

    var title: String {
        switch self {
        case .spreadsheet: "A spreadsheet"
        case .mentalMaths: "Mental maths"
        case .anotherApp: "Another app"
        case .guess: "I just guess"
        }
    }

    var subtitle: String {
        switch self {
        case .spreadsheet: "That I forget to update"
        case .mentalMaths: "Stamps, memory, hope"
        case .anotherApp: "It counts days wrong"
        case .guess: "And slightly panic at borders"
        }
    }

    /// Milo's reaction. Two phrasings each so repeat visitors never hear the same canned line.
    var reactions: [String] {
        switch self {
        case .spreadsheet: ["A spreadsheet? Respect. When did you last update it?", "Spreadsheets are brave. Mine updates itself."]
        case .mentalMaths: ["In your head? Brave. Let's fix that.", "Stamps and memory. Let's give your brain a day off."]
        case .anotherApp: ["Counted wrong? I count each rule the way it counts you.", "Another app got it wrong? I show my working."]
        case .guess: ["Guessing at borders? My feathers just stood up.", "Panic is a bad calculator. I'll do the sums."]
        }
    }

    var miloMood: MiloMood {
        switch self {
        case .spreadsheet, .anotherApp: .calm
        case .mentalMaths, .guess: .concerned
        }
    }
}

struct WhereChoice: Identifiable, Hashable {
    var code: String
    var id: String { code }
    var title: String { "\(Country.flag(code)) \(Country.name(code))" }

    static let quick = ["ES", "SG", "AE", "US", "IN"].map(WhereChoice.init)
}

/// Everything the onboarding quiz collects, plus the first counter and insight derived from it.
@Observable @MainActor
final class OnboardingModel {
    var goal: Goal = .schengen
    var since: SinceBucket = .oneToThreeMonths
    var pain: TrackingPain?
    /// A code from `WhereChoice.quick`, or the country picked under "Somewhere else".
    var countryCode: String
    var usesOtherCountry: Bool
    let today: Day

    init(today: Day = Day(date: .now), region: String? = Locale.current.region?.identifier) {
        self.today = today
        // No location permission here (it is asked later, in context). The device region is a free, sensible guess.
        let guess = region ?? "ES"
        countryCode = guess
        usesOtherCountry = !WhereChoice.quick.map(\.code).contains(guess)
    }

    var plan: SeedPlan { SeedPlan.make(goal: goal, country: countryCode, today: today) }
    var arrival: Day { today - since.daysAgo }
    var insight: Insight { Insight.make(goal: goal, plan: plan, arrival: arrival, today: today) }

    func chooseQuick(_ code: String) {
        countryCode = code
        usesOtherCountry = false
    }

    func chooseOther(_ code: String) {
        countryCode = code
        usesOtherCountry = true
    }

    /// Creates the profile, the first counter and a seed trip from the answers.
    func commit(into context: ModelContext, calendar: Calendar = .current) {
        context.insert(UserProfile(goal: goal, homeCountry: countryCode))
        let counter = plan.makeCounter()
        context.insert(counter)
        context.insert(Trip(countryCode: countryCode, startDate: arrival.date(calendar: calendar), endDate: nil))
        try? context.save()
    }
}
