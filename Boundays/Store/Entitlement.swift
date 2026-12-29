import Foundation

/// What Free and Pro can do. Existing history is never locked: gating only stops *adding* or *using* Pro features.
enum ProFeature: Equatable {
    case extraCounter, autoTracking, alerts, widget, export

    /// Headline the paywall shows when this feature is what the user ran into.
    var paywallHeadline: String {
        switch self {
        case .extraCounter: "Track every limit,\nnot just one"
        case .autoTracking: "Let Milo count\nwhile you travel"
        case .alerts: "Never get surprised\nby a limit again"
        case .widget: "Your days left,\nright on your Home Screen"
        case .export: "A report your accountant\nwill actually accept"
        }
    }
}

enum Entitlement {
    static let freeCounterLimit = 1

    static func canAddCounter(currentCount: Int, isPro: Bool) -> Bool {
        isPro || currentCount < freeCounterLimit
    }

    /// Free users keep their first (oldest) counter live; later ones are shown locked, never deleted.
    static func isCounterLocked(index: Int, isPro: Bool) -> Bool {
        !isPro && index >= freeCounterLimit
    }
}
