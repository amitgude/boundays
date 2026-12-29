import SwiftUI

/// Shared layout for onboarding screens: optional progress bar on top, scrolling content, one pinned primary action.
struct OnboardingScaffold<Content: View>: View {
    var progress: Double?
    var ctaTitle: String?
    var ctaKind: ChunkyButtonStyle.Kind = .primary
    var ctaAction: () -> Void = {}
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            if let progress {
                ProgressBar(value: progress)
                    .padding(.top, 8)
                    .padding(.bottom, 14)
            }
            ScrollView {
                content
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 12)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, 24)
        .safeAreaInset(edge: .bottom) {
            if let ctaTitle {
                Button(ctaTitle, action: ctaAction)
                    .buttonStyle(.chunky(ctaKind))
                    .padding(.horizontal, 24)
                    .padding(.bottom, 8)
            }
        }
    }
}
