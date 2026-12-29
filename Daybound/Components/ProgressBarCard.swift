import SwiftUI

/// The 11pt bar on home counter cards: sweeps in from empty, amber-to-orange once a limit is close.
struct CounterBar: View {
    var progress: Double
    var warn: Bool
    var delay: Double = 0

    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.ringTrack)
                Capsule()
                    .fill(LinearGradient(colors: warn ? [Color(hex: 0xFBBF24), Color(hex: 0xF97316)] : [Palette.skyLight, Color(hex: 0x2563EB)],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(11, proxy.size.width * (shown ? progress : 0)))
                    .opacity(shown || progress > 0 ? 1 : 0)
            }
        }
        .frame(height: 11)
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(response: 1.0, dampingFraction: 0.85).delay(delay)) { shown = true }
        }
        .animation(Motion.respecting(reduceMotion, .spring(response: 0.8, dampingFraction: 0.85)), value: progress)
        .accessibilityHidden(true)
    }
}
