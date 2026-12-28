import SwiftUI

@main
struct DayboundApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

struct RootView: View {
    var body: some View {
        // M1: playground only. Onboarding replaces this in M3.
        MiloPlaygroundView()
    }
}
