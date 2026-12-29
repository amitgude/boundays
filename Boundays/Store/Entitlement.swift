import Foundation

/// The single place that decides what Free and Pro can do. Change a plan here and every screen, the paywall's
/// benefit list and the tests follow. Existing history is never locked: gating only stops *adding* or *using*
/// Pro features, so cancelling never takes trips, counts or exports away.
///
/// Free forever: manual trip logging, the timeline, one counter with its current count and leave-by date,
/// full history, CSV export. Pro: everything in `ProFeature`.
enum ProFeature: CaseIterable, Equatable {
    case autoTracking, alerts, planner, pdfReport, extraCounter, earnBack, widget

    /// Headline the paywall shows when this feature is what the user ran into.
    var paywallHeadline: String {
        switch self {
        case .autoTracking: "Let Milo count\nwhile you travel"
        case .alerts: "Never get surprised\nby a limit again"
        case .planner: "Plan a stay before\nyou book it"
        case .pdfReport: "A report your accountant\nwill actually accept"
        case .extraCounter: "Track every limit,\nnot just one"
        case .earnBack: "See exactly when\ndays come back"
        case .widget: "Your days left,\nright on your Home Screen"
        }
    }
}

enum Entitlement {
    static let freeCounterLimit = 1

    /// What stays free forever, in the words the exit drawer and Settings use.
    static let freeForever = [
        "Manual trip logging and the full timeline",
        "One counter with its current count and leave-by date",
        "Your whole history, always",
        "CSV export",
    ]

    /// Paywall benefit rows, in the order they're shown (the GPS promise leads).
    static let paywallBenefits: [(feature: ProFeature?, text: String)] = [
        (.autoTracking, "Milo logs your trips from GPS — only the country is saved, on this phone"),
        (.alerts, "Leave-by alerts at 30, 7 and 3 days, and on your last safe day"),
        (.planner, "Safe-stay planner: check a trip before you book it"),
        (.pdfReport, "Accountant-ready PDF report"),
        (nil, "Your history is never locked, even if you cancel"),
    ]

    /// The one question every gated screen asks.
    static func allows(_ feature: ProFeature, isPro: Bool) -> Bool { isPro }

    static func canAddCounter(currentCount: Int, isPro: Bool) -> Bool {
        isPro || currentCount < freeCounterLimit
    }

    /// Free users keep their first (oldest) counter live; later ones are shown locked, never deleted.
    static func isCounterLocked(index: Int, isPro: Bool) -> Bool {
        !isPro && index >= freeCounterLimit
    }
}
