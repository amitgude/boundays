import SwiftUI

/// Bottom sheet that appears on ✕: offers the free counter instead of losing the user (wireframe `.drawer`).
struct ExitDrawer: View {
    var counterName: String
    var useFree: () -> Void
    var backToTrial: () -> Void

    @State private var risen = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(hex: 0x0B1626).opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture(perform: backToTrial)
                .accessibilityHidden(true)
            VStack(spacing: 0) {
                Capsule().fill(Palette.hairline).frame(width: 44, height: 5).padding(.bottom, 14)
                MiloView(mood: .calm, size: 96)
                Text("Not yet? Keep one counter free.")
                    .dbFont(.title).font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.ink).multilineTextAlignment(.center)
                    .padding(.top, 8)
                Text("Your \(counterName) counter with its count and leave-by date, manual trip logging, full history and CSV export — free forever. No card, no countdown.")
                    .dbFont(.callout)
                    .foregroundStyle(Palette.mutedInk).multilineTextAlignment(.center)
                    .padding(.top, 6).padding(.bottom, 16)
                Button("Use my free counter", action: useFree).buttonStyle(.chunky(.primary))
                Button("Actually, show me the trial again", action: backToTrial).buttonStyle(.chunky(.quiet))
            }
            .padding(.horizontal, 22)
            .padding(.top, 14)
            .padding(.bottom, 14)
            .frame(maxWidth: .infinity)
            .background(
                UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30, style: .continuous)
                    .fill(Palette.surface)
                    .ignoresSafeArea(edges: .bottom)
            )
            .offset(y: risen ? 0 : 420)
        }
        .onAppear { withAnimation(.spring(response: 0.55, dampingFraction: 0.8)) { risen = true } }
        .accessibilityAddTraits(.isModal)
    }
}

/// Plain-words terms. There's no server, so this is the whole policy, shown in the app.
struct TermsSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    MiloView(mood: .calm, size: 90).frame(maxWidth: .infinity)
                    section("Subscription", "Boundays Pro renews automatically each period until you cancel. Cancel any time in Settings → Apple ID → Subscriptions, at least 24 hours before renewal. A free trial converts to a paid plan at the end unless cancelled.")
                    section("Your data", "Everything stays on this device. There's no account and no server. Location is used only to work out which country you're in, and only the country name is looked up.")
                    section("Your history", "If you cancel, your trips and day records stay yours. Nothing is locked or deleted, and export of existing data keeps working.")
                    section("Not advice", "Boundays counts days. It is not tax or legal advice. Rules change, so check with an official source or adviser for decisions that matter.")
                }
                .padding(24)
            }
            .navigationTitle("Terms & privacy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }

    private func section(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).dbFont(.headline).foregroundStyle(Palette.ink)
            Text(body).dbFont(.body).foregroundStyle(Palette.mutedInk)
        }
    }
}
