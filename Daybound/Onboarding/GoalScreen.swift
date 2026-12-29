import SwiftUI

struct GoalScreen: View {
    @Bindable var model: OnboardingModel
    var advance: () -> Void

    @State private var reaction: String?
    @State private var locked = false

    private let options: [(goal: Goal, symbol: String, title: String, subtitle: String, reaction: String)] = [
        (.schengen, "globe.europe.africa.fill", "Stay legal in Schengen", "The 90-in-180 rolling rule",
         "Schengen it is. The 90-in-180 rule is my specialty."),
        (.tax, "percent", "Watch the 183-day tax line", "Residency thresholds, any country",
         "The 183-day line. I'll count it the way the tax office does."),
        (.visa, "airplane.departure", "Never overstay my visa", "ESTA, e-visas, entry stamps",
         "Visas. Overstaying is the one mistake I won't let you make."),
        (.curious, "safari.fill", "Just show me my year", "Countries, days abroad, no rules yet",
         "Curious is fine. Let's see where your year went."),
    ]

    var body: some View {
        OnboardingScaffold(progress: 0.25) {
            VStack(spacing: 0) {
                MiloSays(mood: .calm,
                         text: reaction ?? "What are we counting?",
                         detail: reaction == nil ? "Pick one — you can add more later." : nil)
                    .rise(0)
                VStack(spacing: 11) {
                    ForEach(Array(options.enumerated()), id: \.offset) { index, option in
                        OptionCard(symbol: option.symbol, title: option.title, subtitle: option.subtitle,
                                   selected: reaction != nil && model.goal == option.goal) { choose(option) }
                            .rise(index + 1)
                    }
                }
                .padding(.top, 12)
                Text("No account. Your trips never leave this phone.")
                    .dbFont(.caption)
                    .foregroundStyle(Palette.mutedInk)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 20)
                    .rise(5)
            }
        }
    }

    private func choose(_ option: (goal: Goal, symbol: String, title: String, subtitle: String, reaction: String)) {
        guard !locked else { return }
        locked = true
        Feedback.selection.play()
        model.goal = option.goal
        withAnimation(Motion.spring) { reaction = option.reaction }
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            advance()
        }
    }
}
