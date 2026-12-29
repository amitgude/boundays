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
    @Environment(\.scenePhase) private var scenePhase
    @State private var tab: AppTab = .home
    @State private var today = Day(date: .now)
    @State private var paywall: PaywallRequest?

    private var live: LiveData { LiveData(counters: counters, trips: trips, records: records, today: today) }

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .home: HomeView()
                case .counters: CountersView()
                case .trips: ComingSoonView(tab: .trips)
                case .alerts: ComingSoonView(tab: .alerts)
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
        .onChange(of: scenePhase) { _, phase in if phase == .active { today = Day(date: .now) } }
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
