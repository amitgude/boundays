import SwiftUI

struct WelcomeScreen: View {
    var start: () -> Void

    var body: some View {
        ZStack {
            CloudsView()
            OnboardingScaffold(progress: nil, ctaTitle: "Count my days →", ctaAction: {
                Feedback.tap.play()
                start()
            }) {
                VStack(spacing: 14) {
                    MiloView(mood: .calm, size: 190)
                        .padding(.top, 26)
                        .rise(0)
                    SpeechBubble(text: "Hi, I'm Milo. I migrate for a living — so I count border days obsessively.",
                                 detail: "Schengen, tax lines, visas. I'll warn you before you cross one.")
                        .rise(1)
                    VStack(spacing: 6) {
                        Text("Never overstay.\nNever miscount.")
                            .dbFont(.display)
                            .foregroundStyle(Palette.ink)
                            .multilineTextAlignment(.center)
                        Text("Milo counts your days in every country and warns you before limits bite.")
                            .dbFont(.callout)
                            .foregroundStyle(Palette.mutedInk)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 8)
                    .rise(2)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}
