import SwiftUI

struct PainScreen: View {
    @Bindable var model: OnboardingModel
    var advance: () -> Void

    @State private var reaction: String?
    @State private var locked = false

    var body: some View {
        OnboardingScaffold(progress: 0.75) {
            VStack(spacing: 0) {
                MiloSays(mood: model.pain?.miloMood ?? .concerned,
                         text: reaction ?? "How do you count today?",
                         detail: reaction == nil ? "Be honest. I won't judge. Much." : nil)
                    .rise(0)
                VStack(spacing: 11) {
                    ForEach(Array(TrackingPain.allCases.enumerated()), id: \.offset) { index, pain in
                        OptionCard(symbol: pain.symbol, title: pain.title, subtitle: pain.subtitle,
                                   selected: model.pain == pain) { choose(pain) }
                            .rise(index + 1)
                    }
                }
                .padding(.top, 12)
            }
        }
    }

    private func choose(_ pain: TrackingPain) {
        guard !locked else { return }
        locked = true
        Feedback.selection.play()
        model.pain = pain
        withAnimation(Motion.spring) { reaction = pain.reactions.randomElement() }
        Task {
            try? await Task.sleep(for: .milliseconds(1100))   // long enough to read Milo's reaction
            advance()
        }
    }
}
