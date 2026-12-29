import SwiftUI

/// Welcome → goal → where → pain → insight. One decision per screen, one primary action, springs between steps.
struct OnboardingFlow: View {
    enum Step: Int { case welcome, goal, location, pain, insight }

    @State private var model = OnboardingModel()
    @State private var step: Step = .welcome
    @State private var forward = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var onFinish: (OnboardingModel) -> Void

    var body: some View {
        ZStack {
            ScreenBackground()
            Group {
                switch step {
                case .welcome: WelcomeScreen { go(.goal) }
                case .goal: GoalScreen(model: model) { go(.location) }
                case .location: WhereScreen(model: model) { go(.pain) }
                case .pain: PainScreen(model: model) { go(.insight) }
                case .insight: InsightScreen(model: model) { onFinish(model) }
                }
            }
            .id(step)
            .transition(reduceMotion ? .opacity : .asymmetric(
                insertion: .offset(x: forward ? 56 : -56).combined(with: .scale(scale: 0.97)).combined(with: .opacity),
                removal: .offset(x: forward ? -40 : 40).combined(with: .opacity)))
        }
    }

    private func go(_ next: Step) {
        forward = next.rawValue >= step.rawValue
        withAnimation(Motion.spring) { step = next }
    }
}
