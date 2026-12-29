import SwiftUI

/// A number that counts up (or down) smoothly when its value changes inside an animation.
struct CountingText: View, Animatable {
    var value: Double

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text("\(Int(value.rounded()))").monospacedDigit()
    }
}

/// The big progress ring from the wireframe: 15pt stroke, gradient, round caps. The sweep and the
/// centre number animate on a spring when the screen appears or the values change.
struct CounterRing: View {
    var progress: Double          // 0...1
    var centerValue: Int
    var caption: String
    var warn = false
    var size: CGFloat = 196

    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle().stroke(Palette.ringTrack, lineWidth: 15)
            Circle()
                .trim(from: 0, to: shown ? min(max(progress, 0.001), 1) : 0.001)
                .stroke(
                    LinearGradient(colors: warn ? [Palette.amber, Palette.rust] : [Palette.skyLight, Palette.sky],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    style: StrokeStyle(lineWidth: 15, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                CountingText(value: shown ? Double(centerValue) : 0)
                    .dbFont(.number)
                    .foregroundStyle(Palette.ink)
                Text(caption)
                    .dbFont(.caption)
                    .foregroundStyle(Palette.mutedInk)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
            }
        }
        .frame(width: size, height: size)
        .padding(8)
        .animation(Motion.respecting(reduceMotion, .spring(response: 1.0, dampingFraction: 0.82)), value: shown)
        .animation(Motion.respecting(reduceMotion, .spring(response: 0.9, dampingFraction: 0.85)), value: progress)
        .animation(Motion.respecting(reduceMotion, .spring(response: 0.9, dampingFraction: 0.85)), value: centerValue)
        .onAppear { shown = true }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(centerValue) \(caption)")
    }
}
