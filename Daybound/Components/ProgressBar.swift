import SwiftUI

/// Onboarding progress bar: 7pt track, sky gradient fill that springs to its value.
struct ProgressBar: View {
    var value: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.progressTrack)
                Capsule()
                    .fill(LinearGradient(colors: [Palette.skyLight, Palette.sky], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(7, proxy.size.width * value))
            }
        }
        .frame(height: 7)
        .animation(Motion.spring, value: value)
        .accessibilityElement()
        .accessibilityLabel("Progress")
        .accessibilityValue("\(Int(value * 100)) percent")
    }
}
