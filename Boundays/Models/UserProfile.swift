import Foundation
import SwiftData

/// What the user is counting for. Chosen in the goal quiz; drives presets, insight numbers and Milo's lines.
enum Goal: String, Codable, CaseIterable {
    case schengen, tax, visa, curious
}

@Model
final class UserProfile {
    var goalRaw: String
    var homeCountry: String
    /// Cached from StoreKit for instant UI; StoreKit entitlements remain the source of truth.
    var isProCached: Bool

    var goal: Goal {
        get { Goal(rawValue: goalRaw) ?? .curious }
        set { goalRaw = newValue.rawValue }
    }

    init(goal: Goal = .curious, homeCountry: String = "", isProCached: Bool = false) {
        self.goalRaw = goal.rawValue
        self.homeCountry = homeCountry
        self.isProCached = isProCached
    }
}
