import Foundation

/// What the app hands the widget through the shared App Group: the counters and stays, not finished numbers.
/// The widget runs the same counting engine itself, so it can show tomorrow's and the day after's days-left
/// correctly even if the app is never opened again.
struct WidgetPayload: Codable, Equatable {
    struct Item: Codable, Equatable {
        var title: String
        var rule: CountingRule
    }

    var items: [Item]
    var stays: [Stay]
    var isPro: Bool

    static let appGroup = "group.app.daybound.Daybound"
    private static let key = "widgetPayload"

    static func load() -> WidgetPayload? {
        guard let data = UserDefaults(suiteName: appGroup)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetPayload.self, from: data)
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults(suiteName: Self.appGroup)?.set(data, forKey: Self.key)
    }

    /// The counter the widget features on `today`: the non-informational one with the fewest days left.
    func nearest(on today: Day) -> CounterSnapshot? {
        items.map { CounterSnapshot.make(rule: $0.rule, title: $0.title, flag: "", stays: stays, today: today) }
            .filter { !$0.isInformational }
            .min { $0.left < $1.left }
    }
}
