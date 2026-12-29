import SwiftUI
import SwiftData

@main
struct DayboundApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [DayRecord.self, Trip.self, Counter.self, UserProfile.self])
    }
}

struct RootView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("onboardingDone") private var onboardingDone = false
    @State private var showPlayground = ProcessInfo.processInfo.arguments.contains("-playground")

    var body: some View {
        if showPlayground {
            MiloPlaygroundView()
        } else if onboardingDone {
            // M5 replaces this with the home dashboard.
            ZStack {
                ScreenBackground()
                VStack(spacing: 12) {
                    MiloView(mood: .calm, size: 140)
                    Text("Onboarding saved").dbFont(.title).foregroundStyle(Palette.ink)
                    Button("Replay onboarding") { onboardingDone = false }.buttonStyle(.chunky(.secondary)).padding(.horizontal, 40)
                }
            }
        } else {
            OnboardingFlow { model in
                model.commit(into: context)
                withAnimation(Motion.spring) { onboardingDone = true }
            }
        }
    }
}
