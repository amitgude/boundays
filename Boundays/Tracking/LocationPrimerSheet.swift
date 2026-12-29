import SwiftUI

/// Shown before the system location prompt: says what is stored, where, and that manual logging works without it.
struct LocationPrimerSheet: View {
    var turnOn: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            MiloView(mood: .calm, size: 130).padding(.top, 24)
            Text("Let me count while you travel")
                .dbFont(.title).foregroundStyle(Palette.ink).multilineTextAlignment(.center)
                .padding(.top, 6)
            VStack(alignment: .leading, spacing: 14) {
                point("lock.fill", "Stays on this phone", "I save only the country and the day. No map, no route, no account, no server.")
                point("location.fill", "“Always” lets me notice borders", "With the app closed I can see you've changed country. “While Using” works too, I just check when you open me.")
                point("hand.raised.fill", "You're in charge", "Anything you log by hand beats what I detect, and you can turn this off any time.")
            }
            .padding(.top, 18)
            Spacer(minLength: 12)
            Button("Turn on auto-tracking") {
                Feedback.tap.play()
                dismiss()
                turnOn()
            }
            .buttonStyle(.chunky(.primary))
            Button("Not now, I'll log trips myself") { dismiss() }
                .buttonStyle(.chunky(.quiet))
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
        .background(ScreenBackground())
        .presentationDetents([.large])
    }

    private func point(_ symbol: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Palette.sky)
                .frame(width: 40, height: 40)
                .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Palette.iconTile))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).dbFont(.headline).foregroundStyle(Palette.ink)
                Text(detail).dbFont(.callout).foregroundStyle(Palette.mutedInk)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
