import SwiftUI
import SwiftData

@main
struct DayboundApp: App {
    @State private var store = ProStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .task {
                    #if DEBUG
                    if ProcessInfo.processInfo.arguments.contains("-mockStore") { store.installMockPlans() }
                    #endif
                    store.start()
                }
        }
        .modelContainer(for: [DayRecord.self, Trip.self, Counter.self, UserProfile.self])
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
                    placeholderHome
                }
            }
        }
        .animation(Motion.spring, value: onboardingDone)
    }

    // M5 replaces this with the home dashboard.
    private var placeholderHome: some View {
        ZStack {
            ScreenBackground()
            VStack(spacing: 12) {
                MiloView(mood: .calm, size: 140)
                Text(store.isPro ? "Pro is on" : "Free plan").dbFont(.title).foregroundStyle(Palette.ink)
                Button("Replay onboarding") {
                    onboardingDone = false
                    paywallHandled = false
                }
                .buttonStyle(.chunky(.secondary)).padding(.horizontal, 40)
            }
        }
    }
}
