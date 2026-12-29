import Foundation

/// The built-in counting rules. A counter stores the preset's raw value plus a country, so rules can
/// be corrected later without touching saved data.
enum RulePreset: String, CaseIterable, Codable {
    case schengen90_180
    case tax183Calendar
    case tax183Rolling365
    case usSubstantialPresence
    case esta90
    case uae90_180
    case thailand60
    case ukSRT183
    case indiaResidency182
    case daysAbroad
    case daysAtHome

    /// True when the user chooses the country (tax lines, home base); false when the rule fixes it.
    var needsCountry: Bool {
        switch self {
        case .tax183Calendar, .tax183Rolling365, .daysAbroad, .daysAtHome: true
        default: false
        }
    }

    /// `country` is the user's country for tax-style rules, or their home for "days abroad".
    func rule(country: String) -> CountingRule {
        switch self {
        case .schengen90_180:
            CountingRule(scope: .zone(.schengen), limit: 90, window: .rolling(days: 180), mode: .arrivalAndDeparture)
        case .tax183Calendar:
            CountingRule(scope: .country(country), limit: 183, window: .calendarYear, mode: .arrivalAndDeparture, breach: .reaches)
        case .tax183Rolling365:
            CountingRule(scope: .country(country), limit: 183, window: .rolling(days: 365), mode: .arrivalAndDeparture, breach: .reaches)
        case .usSubstantialPresence:
            CountingRule(scope: .country("US"), limit: 183, window: .substantialPresence, mode: .arrivalAndDeparture,
                         breach: .reaches, minCurrentYearDays: 31)
        case .esta90:
            CountingRule(scope: .country("US"), limit: 90, window: .perVisit, mode: .arrivalAndDeparture, bridge: ["CA", "MX"])
        case .uae90_180:
            CountingRule(scope: .country("AE"), limit: 90, window: .rolling(days: 180), mode: .arrivalAndDeparture)
        case .thailand60:
            CountingRule(scope: .country("TH"), limit: 60, window: .perVisit, mode: .arrivalAndDeparture)
        case .ukSRT183:
            CountingRule(scope: .country("GB"), limit: 183, window: .yearStarting(month: 4, day: 6), mode: .overnightOnly, breach: .reaches)
        case .indiaResidency182:
            CountingRule(scope: .country("IN"), limit: 182, window: .yearStarting(month: 4, day: 1), mode: .arrivalAndDeparture, breach: .reaches)
        case .daysAbroad:
            CountingRule(scope: .abroad(home: country), limit: 365, window: .calendarYear, mode: .arrivalAndDeparture, breach: .informational)
        case .daysAtHome:
            CountingRule(scope: .country(country), limit: 365, window: .calendarYear, mode: .arrivalAndDeparture, breach: .informational)
        }
    }

    /// Display name, e.g. "Spain · 183-day tax". `countryName` is the localized country name.
    func title(countryName: String?) -> String {
        let name = countryName ?? ""
        switch self {
        case .schengen90_180: return "Schengen 90/180"
        case .tax183Calendar: return "\(name) · 183-day tax"
        case .tax183Rolling365: return "\(name) · 183 days in 365"
        case .usSubstantialPresence: return "US Substantial Presence"
        case .esta90: return "USA · ESTA 90"
        case .uae90_180: return "UAE · 90/180"
        case .thailand60: return "Thailand · 60 per entry"
        case .ukSRT183: return "UK · Statutory Residence"
        case .indiaResidency182: return "India · residency watch"
        case .daysAbroad: return "Days abroad"
        case .daysAtHome: return "Home base · \(name)"
        }
    }
}
