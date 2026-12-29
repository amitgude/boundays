import Foundation

extension Counter {
    var title: String {
        let name = Country.name(countryCode)
        if let preset = RulePreset(rawValue: ruleID) { return preset.title(countryName: name) }
        switch windowKindRaw {
        case "perVisit": return "\(name) · \(limit) days per visit"
        case "rolling": return "\(name) · \(limit) in \(windowDays) days"
        default: return "\(name) · \(limit) days a year"
        }
    }

    var flag: String {
        if let rule, case .zone = rule.scope { return "🇪🇺" }
        return Country.flag(countryCode)
    }
}
