import SwiftUI

/// Staggered entrance from the wireframe: each block rises 18pt and fades in on a spring, a beat after the last.
private struct RiseIn: ViewModifier {
    var index: Int
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 18)
            .onAppear {
                withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.6, dampingFraction: 0.8).delay(Double(index) * 0.06)) {
                    shown = true
                }
            }
    }
}

extension View {
    func rise(_ index: Int = 0) -> some View { modifier(RiseIn(index: index)) }
}
