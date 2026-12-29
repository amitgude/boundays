import SwiftUI
import SwiftData

@main
struct DayboundApp: App {
    @State private var store = ProStore()
    @State private var tracker: LocationTracker
    private let container: ModelContainer

    init() {
        // One container shared by the UI and the background location tracker, which can wake the app with no window.
        let container = try! ModelContainer(for: DayRecord.self, Trip.self, Counter.self, UserProfile.self)
        self.container = container
        _tracker = State(initialValue: LocationTracker(container: container))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(tracker)
                .task {
                    #if DEBUG
                    if ProcessInfo.processInfo.arguments.contains("-mockStore") { store.installMockPlans() }
                    #endif
                    store.start()
                }
        }
        .modelContainer(container)
    }
}

struct RootView: View {
    private enum Stage { case onboarding, paywall, app }

    @Environment(\.modelContext) private var context
    @Environment(ProStore.self) private var store
    @AppStorage("onboardingDone") private var onboardingDone = false
    @AppStorage("paywallHandled") private var paywallHandled = false
    @State private var pendingGoal: Goal = .schengen
    @State private var pendingCounterName = ""
    @State private var showPlayground = ProcessInfo.processInfo.arguments.contains("-playground")

    private var stage: Stage {
        if !onboardingDone { return .onboarding }
        // Pro users and anyone who has already chosen free skip the paywall for good.
        return (paywallHandled || store.isPro) ? .app : .paywall
    }

    var body: some View {
        Group {
            if showPlayground {
                MiloPlaygroundView()
            } else {
                switch stage {
                case .onboarding:
                    OnboardingFlow { model in
                        model.commit(into: context)
                        pendingGoal = model.goal
                        pendingCounterName = model.plan.makeCounter().title
                        withAnimation(Motion.spring) { onboardingDone = true }
                    }
                case .paywall:
                    PaywallView(goal: pendingGoal, counterName: pendingCounterName.isEmpty ? "first" : pendingCounterName) { _ in
                        withAnimation(Motion.spring) { paywallHandled = true }
                    }
                case .app:
                    AppShell()
                }
            }
        }
        .animation(Motion.spring, value: onboardingDone)
        .task { seedDemoIfRequested() }
    }

    /// Debug only: `-seedDemo` loads the wireframe's Schengen persona once; add `-pro` to start as a subscriber.
    private func seedDemoIfRequested() {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-pro") { store.debugSetPro(true) }   // every launch, not only the seeding one
        guard args.contains("-seedDemo"), !UserDefaults.standard.bool(forKey: "demoSeeded") else { return }
        DemoData.seed(into: context, today: Day(date: .now))
        UserDefaults.standard.set(true, forKey: "demoSeeded")
        onboardingDone = true
        paywallHandled = true
        #endif
    }
}
