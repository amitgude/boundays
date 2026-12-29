import Foundation

/// The countries the user picked lately, plus a short "popular" list, so the picker opens on likely answers
/// instead of Afghanistan.
enum RecentCountries {
    private static let key = "recentCountries"
    static let maxCount = 5

    /// Common travel and residency destinations for the people this app is for.
    static let popular = ["ES", "PT", "FR", "IT", "DE", "GB", "US", "TH", "AE", "GR", "NL", "MX"]

    static func load(_ defaults: UserDefaults = .standard) -> [String] {
        defaults.stringArray(forKey: key) ?? []
    }

    /// Most recent first, no duplicates, capped.
    static func remember(_ code: String, defaults: UserDefaults = .standard) {
        let updated = Array(([code] + load(defaults).filter { $0 != code }).prefix(maxCount))
        defaults.set(updated, forKey: key)
    }
}
