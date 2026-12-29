import SwiftUI

/// Slow-drifting clouds behind the welcome screen (wireframe `.clouds`).
struct CloudsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drift = false

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                cloud(width: 90, height: 26, x: proxy.size.width * 0.08, y: 70, seconds: 9)
                cloud(width: 60, height: 20, x: proxy.size.width * 0.78, y: 130, seconds: 12)
                cloud(width: 120, height: 30, x: -20, y: 300, seconds: 15, opacity: 0.45)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { drift = !reduceMotion }
    }

    private func cloud(width: CGFloat, height: CGFloat, x: CGFloat, y: CGFloat, seconds: Double, opacity: Double = 0.75) -> some View {
        Capsule().fill(.white.opacity(opacity))
            .frame(width: width, height: height)
            .offset(x: x + (drift ? 46 : -30), y: y)
            .animation(.easeInOut(duration: seconds).repeatForever(autoreverses: true), value: drift)
    }
}
