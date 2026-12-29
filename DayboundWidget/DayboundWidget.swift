import WidgetKit
import SwiftUI

struct DayEntry: TimelineEntry {
    var date: Date
    var snapshot: CounterSnapshot?
    var state: State

    enum State { case ready, needsPro, empty }
}

/// One entry per day for the next week, each recounted by the shared engine, so the number is right at midnight
/// without the app running. Opening the app (or logging a trip) reloads the timeline with fresh data.
struct DayProvider: TimelineProvider {
    func placeholder(in context: Context) -> DayEntry { sample }

    func getSnapshot(in context: Context, completion: @escaping (DayEntry) -> Void) {
        completion(context.isPreview ? sample : entries(from: .now).first ?? sample)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DayEntry>) -> Void) {
        completion(Timeline(entries: entries(from: .now), policy: .atEnd))
    }

    private func entries(from start: Date) -> [DayEntry] {
        guard let payload = WidgetPayload.load(), !payload.items.isEmpty else { return [DayEntry(date: start, snapshot: nil, state: .empty)] }
        guard payload.isPro else { return [DayEntry(date: start, snapshot: nil, state: .needsPro)] }
        let calendar = Calendar.current
        return (0..<7).map { offset in
            let date = offset == 0 ? start : calendar.startOfDay(for: calendar.date(byAdding: .day, value: offset, to: start)!)
            return DayEntry(date: date, snapshot: payload.nearest(on: Day(date: date)), state: .ready)
        }
    }

    private var sample: DayEntry {
        let stays = [Stay(countryCode: "ES", start: Day(date: .now) - 60, end: nil)]
        let snap = CounterSnapshot.make(rule: RulePreset.schengen90_180.rule(country: ""), title: "Schengen 90/180", flag: "🇪🇺",
                                        stays: stays, today: Day(date: .now))
        return DayEntry(date: .now, snapshot: snap, state: .ready)
    }
}

struct DayboundWidgetView: View {
    var entry: DayEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .foregroundStyle(.white)
            .containerBackground(for: .widget) {
                LinearGradient(colors: [Color(hex: 0x0C2A4A), Color(hex: 0x155E8A)], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
    }

    @ViewBuilder private var content: some View {
        switch entry.state {
        case .needsPro: message("Widget is part of Pro", "Open Daybound to unlock it.")
        case .empty: message("No counters yet", "Add one in Daybound and I'll count here.")
        case .ready:
            if let snap = entry.snapshot { ready(snap) } else { message("Nothing to count", "Add a counter in Daybound.") }
        }
    }

    @ViewBuilder private func ready(_ snap: CounterSnapshot) -> some View {
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 0) {
                Text(snap.title).font(.system(size: 12, weight: .semibold, design: .rounded)).lineLimit(1)
                Text("\(snap.ringValue) days").font(.system(size: 22, weight: .heavy, design: .rounded))
                Text(snap.leaveLabel + " " + snap.leaveValue).font(.system(size: 11, design: .rounded)).lineLimit(1)
            }
        case .systemMedium:
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 0) {
                    kicker(snap.title)
                    big(snap.ringValue)
                    Text(snap.unit).font(.system(size: 13.5, design: .rounded)).opacity(0.9)
                    Spacer(minLength: 4)
                    Text(snap.headline).font(.system(size: 13, design: .rounded)).opacity(0.78).lineLimit(2)
                    if let earn = snap.earnText { Text(earn).font(.system(size: 12, design: .rounded)).opacity(0.6).lineLimit(1) }
                }
                Spacer()
                MiloView(mood: snap.status.miloMood, size: 96)
            }
        default:
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    kicker("DAYBOUND")
                    Spacer()
                    MiloView(mood: snap.status.miloMood, size: 50)
                }
                big(snap.ringValue)
                Text(snap.unit).font(.system(size: 12, design: .rounded)).opacity(0.9).lineLimit(1)
                Spacer(minLength: 2)
                Text(snap.leaveLabel + " " + snap.leaveValue).font(.system(size: 11.5, weight: .semibold, design: .rounded)).opacity(0.8).lineLimit(2)
            }
        }
    }

    private func kicker(_ text: String) -> some View {
        Text(text.uppercased()).font(.system(size: 11, weight: .medium, design: .rounded)).tracking(1).opacity(0.75).lineLimit(1)
    }

    private func big(_ days: Int) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text("\(days)").font(.system(size: family == .systemSmall ? 40 : 46, weight: .heavy, design: .rounded))
            Text("days").font(.system(size: 15, weight: .bold, design: .rounded)).opacity(0.85)
        }
    }

    private func message(_ title: String, _ detail: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 15, weight: .bold, design: .rounded))
                Text(detail).font(.system(size: 12, design: .rounded)).opacity(0.8)
            }
            Spacer(minLength: 0)
            if family != .accessoryRectangular { MiloView(mood: .calm, size: 56) }
        }
    }
}

struct DayboundWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DayboundWidget", provider: DayProvider()) { entry in
            DayboundWidgetView(entry: entry)
        }
        .configurationDisplayName("Days left")
        .description("Your nearest limit, how many days are left and when it's safe until.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

@main
struct DayboundWidgetBundle: WidgetBundle {
    var body: some Widget { DayboundWidget() }
}
