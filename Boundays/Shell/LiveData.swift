import SwiftUI
import SwiftData

/// The current counters, stays and "today", shared with every screen so they all recount together.
struct LiveData {
    var counters: [Counter] = []
    var trips: [Trip] = []
    var records: [DayRecord] = []
    var today: Day = Day(date: .now)

    var stays: [Stay] {
        StayBuilder.stays(trips: trips.map { $0.value() }, records: records.map { $0.value() }, today: today)
    }

    func snapshot(for counter: Counter, stays: [Stay]? = nil) -> CounterSnapshot? {
        guard let rule = counter.rule else { return nil }
        return CounterSnapshot.make(rule: rule, title: counter.title, flag: counter.flag, stays: stays ?? self.stays, today: today)
    }

    /// Counters oldest first, each with its snapshot. Counters whose rule can't be resolved are skipped.
    var rows: [CounterRow] {
        let stays = self.stays
        return counters.sorted { $0.createdAt < $1.createdAt }.compactMap { counter in
            snapshot(for: counter, stays: stays).map { CounterRow(counter: counter, snapshot: $0) }
        }
    }
}

struct CounterRow: Identifiable {
    var counter: Counter
    var snapshot: CounterSnapshot
    var id: PersistentIdentifier { counter.persistentModelID }
}

private struct LiveDataKey: EnvironmentKey { static let defaultValue = LiveData() }
private struct ShowPaywallKey: EnvironmentKey { static let defaultValue: (ProFeature) -> Void = { _ in } }
private struct SwitchTabKey: EnvironmentKey { static let defaultValue: (AppTab) -> Void = { _ in } }

extension EnvironmentValues {
    var live: LiveData {
        get { self[LiveDataKey.self] }
        set { self[LiveDataKey.self] = newValue }
    }
    /// Presents the paywall with a headline that matches the feature the user just ran into.
    var showPaywall: (ProFeature) -> Void {
        get { self[ShowPaywallKey.self] }
        set { self[ShowPaywallKey.self] = newValue }
    }
    var switchTab: (AppTab) -> Void {
        get { self[SwitchTabKey.self] }
        set { self[SwitchTabKey.self] = newValue }
    }
}

enum AppTab: String, CaseIterable, Identifiable {
    case home, counters, trips, alerts, export
    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: "Home"
        case .counters: "Counters"
        case .trips: "Trips"
        case .alerts: "Alerts"
        case .export: "Export"
        }
    }

    var symbol: String {
        switch self {
        case .home: "house.fill"
        case .counters: "target"
        case .trips: "airplane"
        case .alerts: "bell.fill"
        case .export: "square.and.arrow.up.fill"
        }
    }
}
