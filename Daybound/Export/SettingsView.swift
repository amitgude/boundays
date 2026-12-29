import SwiftUI

/// Settings, opened from the gear on Home: subscription, counting method, sounds, privacy, support.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var toast: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                SettingsSection(toast: $toast).padding(.top, 6)
            }
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, 24, for: .scrollContent)
            .contentMargins(.bottom, 30, for: .scrollContent)
            .background(ScreenBackground())
            .overlay(alignment: .top) { ToastBanner(text: toast) }
            .onChange(of: toast) { _, new in
                guard new != nil else { return }
                Task { try? await Task.sleep(for: .seconds(2.4)); toast = nil }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.large])
    }
}
