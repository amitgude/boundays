import Foundation

/// A group of countries that count as one for a rule.
enum Zone: String, Hashable, Codable {
    case schengen

    func contains(_ countryCode: String, on day: Day) -> Bool {
        switch self {
        case .schengen:
            guard let since = Zone.schengenMembers[countryCode] else { return false }
            return day >= since
        }
    }

    private static let always = Day(1970, 1, 1)

    /// Schengen members and the date from which time spent there counts toward the 90/180 rule.
    /// Only recent enlargements need a date; Croatia joined 1 Jan 2023, Bulgaria and Romania 1 Jan 2025
    /// (full land-border membership — verify before relying on 2024 days in either).
    private static let schengenMembers: [String: Day] = {
        var members = Dictionary(uniqueKeysWithValues:
            ["AT", "BE", "CZ", "DK", "EE", "FI", "FR", "DE", "GR", "HU", "IS", "IT", "LV", "LI", "LT",
             "LU", "MT", "NL", "NO", "PL", "PT", "SK", "SI", "ES", "SE", "CH"].map { ($0, always) })
        members["HR"] = Day(2023, 1, 1)
        members["BG"] = Day(2025, 1, 1)
        members["RO"] = Day(2025, 1, 1)
        return members
    }()
}
