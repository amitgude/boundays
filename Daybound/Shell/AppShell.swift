import SwiftUI
import SwiftData

struct PaywallRequest: Identifiable {
    let id = UUID()
    var feature: ProFeature
}

/// The signed-in app: five tabs over one live view of the data, with the paywall available from anywhere.
struct AppShell: View {
    @Query(sort: \Counter.createdAt) private var counters: [Counter]
    @Query private var trips: [Trip]
    @Query private var records: [DayRecord]

    @Environment(ProStore.self) private var store
    @Environment(LocationTracker.self) private var tracker
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("alert.limit") private var alertLimit = true
    @AppStorage("alert.weekly") private var alertWeekly = true
    @AppStorage("alert.tripCheckIns") private var alertCheckIns = false
    @State private var tab: AppTab = .home
    @State private var today = Day(date: .now)
    @State private var paywall: PaywallRequest?

    private var live: LiveData { LiveData(counters: counters, trips: trips, records: records, today: today) }

    /// Changes whenever anything that affects a notification changes, so the schedule is rebuilt then and only then.
    private var alertKey: String {
        let rows = live.rows
        let leaves = rows.map { "\($0.snapshot.leaveValue)\($0.snapshot.used)" }.joined(separator: ",")
        let tripKey = trips.map { "\($0.countryCode)\($0.startDate.timeIntervalSince1970)\($0.endDate?.timeIntervalSince1970 ?? 0)" }.joined()
        return "\(store.isPro)|\(alertLimit)\(alertWeekly)\(alertCheckIns)|\(today.ordinal)|\(leaves)|\(tripKey)"
    }

    private func rescheduleAlerts() async {
        guard store.isPro else { AlertScheduler.shared.clear(); return }
        let rows = live.rows
        let counters = rows.enumerated().compactMap { index, row -> AlertPlanner.CounterInput? in
            Entitlement.isCounterLocked(index: index, isPro: true)
                ? nil : AlertPlanner.CounterInput(id: "\(index)-\(row.counter.ruleID)-\(row.counter.countryCode)", title: row.snapshot.title, snapshot: row.snapshot)
        }
        let tripInputs = trips.enumerated().map { index, trip in
            AlertPlanner.TripInput(id: "\(index)-\(trip.countryCode)", country: trip.countryCode, start: Day(date: trip.startDate),
                                   end: trip.endDate.map { Day(date: $0) })
        }
        let plan = AlertPlanner.plan(counters: counters, trips: tripInputs,
                                     preferences: AlertPreferences(limit: alertLimit, weekly: alertWeekly, tripCheckIns: alertCheckIns), today: today)
        await AlertScheduler.shared.apply(plan)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .home: HomeView()
                case .counters: CountersView()
                case .trips: TripsView()
                case .alerts: AlertsView()
                case .export: ComingSoonView(tab: .export)
                }
            }
            .transition(.opacity)
            AppTabBar(selection: $tab)
        }
        .background(ScreenBackground())
        .environment(\.live, live)
        .environment(\.showPaywall) { feature in paywall = PaywallRequest(feature: feature) }
        .environment(\.switchTab) { target in withAnimation(Motion.snappy) { tab = target } }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { today = Day(date: .now); tracker.refreshOnForeground() }
        }
        .task(id: alertKey) { await rescheduleAlerts() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            today = Day(date: .now)
        }
        .fullScreenCover(item: $paywall) { request in
            PaywallView(goal: .schengen, feature: request.feature, counterName: counters.first?.title ?? "first") { _ in
                paywall = nil
            }
        }
    }
}

/// Stand-in for tabs that arrive in later milestones, with Milo, never a blank screen.
struct ComingSoonView: View {
    var tab: AppTab

    var body: some View {
        VStack(spacing: 12) {
            MiloView(mood: .calm, size: 150)
            Text(tab.title).dbFont(.title).foregroundStyle(Palette.ink)
            Text("Milo is still packing this one.").dbFont(.callout).foregroundStyle(Palette.mutedInk)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ScreenBackground())
    }
}
