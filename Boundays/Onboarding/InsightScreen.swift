import SwiftUI

/// "Your number": the ring, the dates and the one rare celebration.
struct InsightScreen: View {
    var model: OnboardingModel
    var advance: () -> Void

    @State private var mood: MiloMood = .celebrating

    var body: some View {
        let insight = model.insight
        OnboardingScaffold(progress: 1.0, ctaTitle: "Keep me legal →", ctaKind: .accent, ctaAction: advance) {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    MiloView(mood: mood, size: 64)
                    Text(insight.ruleTitle)
                        .dbFont(.kicker)
                        .foregroundStyle(Palette.sky)
                    Spacer()
                }
                .rise(0)
                CounterRing(progress: insight.ringProgress, centerValue: insight.ringValue,
                            caption: insight.ringCaption, warn: insight.warn)
                    .frame(maxWidth: .infinity)
                    .rise(1)
                SpeechBubble(text: insight.message)
                    .padding(.top, 6)
                    .rise(2)
                HStack(spacing: 10) {
                    infoCard(title: insight.safeTitle, value: insight.safeValue)
                    infoCard(title: "Earn days back", value: insight.earnValue)
                }
                .padding(.top, 14)
                .rise(3)
            }
        }
        .task {
            Feedback.celebrate.play()            // the one rare celebration; Milo settles within two seconds
            try? await Task.sleep(for: .seconds(2))
            withAnimation(Motion.spring) { mood = .calm }
        }
    }

    private func infoCard(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).dbFont(.kicker).foregroundStyle(Palette.sky)
            Text(value).dbFont(.callout).fontWeight(.bold).foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .chunkyCard(padding: 13)
    }
}
