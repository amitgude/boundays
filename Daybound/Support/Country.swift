import Foundation

/// Country helpers: flag emoji, localized names and the full picker list.
enum Country {
    static func flag(_ code: String) -> String {
        guard code.count == 2 else { return "🌍" }
        return code.uppercased().unicodeScalars.compactMap { UnicodeScalar(127_397 + $0.value) }
            .map(String.init).joined()
    }

    static func name(_ code: String) -> String {
        Locale.current.localizedString(forRegionCode: code) ?? code
    }

    static let all: [(code: String, name: String)] = {
        Locale.Region.isoRegions
            .map(\.identifier)
            .filter { $0.count == 2 && $0 != "ZZ" }
            .map { ($0, name($0)) }
            .sorted { $0.1.localizedCompare($1.1) == .orderedAscending }
    }()
}

extension Day {
    /// "26 Jan 2027" in the user's locale.
    var display: String {
        date().formatted(.dateTime.day().month(.abbreviated).year())
    }

    /// "Mon 28 Dec 2026"
    var displayLong: String {
        date().formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).year())
    }

    /// "12 Dec"
    var displayShort: String {
        date().formatted(.dateTime.day().month(.abbreviated))
    }
}
