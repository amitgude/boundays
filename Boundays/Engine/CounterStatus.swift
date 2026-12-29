import Foundation

/// How worried to be about a counter. Drives pill colour (green / amber / red) and Milo's mood.
enum CounterStatus: Equatable {
    case good, warn, danger, info

    /// Amber from 45 days out, red inside 14 days or once the limit is hit.
    static func from(daysLeft: Int, breached: Bool, informational: Bool = false) -> CounterStatus {
        if informational { return .info }
        if breached || daysLeft <= 14 { return .danger }
        return daysLeft <= 45 ? .warn : .good
    }

    var miloMood: MiloMood { self == .danger ? .concerned : .calm }
}
