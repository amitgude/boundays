import Foundation
import WidgetKit

/// Keeps the home-screen widget in step with the app: writes the counters and stays to the App Group, then asks
/// WidgetKit to reload. Free users get a payload with `isPro == false`, so the widget shows the upgrade note.
enum WidgetBridge {
    @MainActor
    static func update(rows: [CounterRow], stays: [Stay], isPro: Bool) {
        let items = rows.enumerated()
            .filter { !Entitlement.isCounterLocked(index: $0.offset, isPro: isPro) }
            .compactMap { _, row in row.counter.rule.map { WidgetPayload.Item(title: row.snapshot.title, rule: $0) } }
        let payload = WidgetPayload(items: items, stays: stays, isPro: isPro)
        guard WidgetPayload.load() != payload else { return }
        payload.save()
        WidgetCenter.shared.reloadAllTimelines()
    }
}
