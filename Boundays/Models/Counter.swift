import Foundation
import SwiftData

/// A counter on the home screen. Presets store only their id and country, so a corrected rule
/// reaches existing counters; `custom` counters carry their own limit, window and counting mode.
@Model
final class Counter {
    static let customRuleID = "custom"

    var ruleID: String
    var countryCode: String
    var limit: Int
    /// Rolling window length for custom counters (ignored otherwise).
    var windowDays: Int
    /// "rolling", "calendar" or "perVisit" for custom counters.
    var windowKindRaw: String
    var countingModeRaw: String
    var createdAt: Date

    var countingMode: CountingMode {
        get { CountingMode(rawValue: countingModeRaw) ?? .arrivalAndDeparture }
        set { countingModeRaw = newValue.rawValue }
    }

    init(preset: RulePreset, countryCode: String = "", createdAt: Date = .now) {
        let rule = preset.rule(country: countryCode)
        self.ruleID = preset.rawValue
        self.countryCode = countryCode
        self.limit = rule.limit
        self.windowDays = 0
        self.windowKindRaw = ""
        self.countingModeRaw = rule.mode.rawValue
        self.createdAt = createdAt
    }

    /// A user-defined counter: pick a country, a limit, a window and a counting mode.
    init(customCountry: String, limit: Int, windowKind: String, windowDays: Int = 0,
         mode: CountingMode, createdAt: Date = .now) {
        self.ruleID = Counter.customRuleID
        self.countryCode = customCountry
        self.limit = limit
        self.windowDays = windowDays
        self.windowKindRaw = windowKind
        self.countingModeRaw = mode.rawValue
        self.createdAt = createdAt
    }

    /// The rule the engine should apply, or nil if the stored id is unknown.
    var rule: CountingRule? {
        if ruleID == Counter.customRuleID {
            let window: WindowKind
            switch windowKindRaw {
            case "rolling": window = .rolling(days: max(windowDays, 1))
            case "calendar": window = .calendarYear
            case "perVisit": window = .perVisit
            default: return nil
            }
            return CountingRule(scope: .country(countryCode), limit: limit, window: window, mode: countingMode)
        }
        guard let preset = RulePreset(rawValue: ruleID) else { return nil }
        var rule = preset.rule(country: countryCode)
        rule.mode = countingMode   // counting preference chosen in Settings
        return rule
    }
}
