import SwiftUI

/// Horizontal Today / Day 5 / Day 7 trial timeline (wireframe `.timeline`): removes the surprise-charge fear.
struct TrialTimeline: View {
    private struct Step: Identifiable {
        var id: String { title }
        var title: String
        var detail: String
        var hot = false
    }

    var trialDays: Int

    private var steps: [Step] {
        [Step(title: "Today", detail: "Full access, free"),
         Step(title: "Day \(max(trialDays - 2, 1))", detail: "Milo reminds you", hot: true),
         Step(title: "Day \(trialDays)", detail: "Charged, cancel anytime")]
    }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                VStack(spacing: 6) {
                    Circle()
                        .fill(step.hot ? Palette.warnFill : Palette.surface)
                        .frame(width: 15, height: 15)
                        .overlay(Circle().strokeBorder(step.hot ? Palette.amber : Palette.skyLight, lineWidth: 3.5))
                    Text(step.title).dbFont(.pill).foregroundStyle(Palette.ink)
                    Text(step.detail).dbFont(.caption).foregroundStyle(Palette.mutedInk)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .background(alignment: .top) {
            // The connecting rail runs from the first dot centre to the last.
            GeometryReader { proxy in
                Capsule().fill(Palette.hairline)
                    .frame(width: proxy.size.width * 2 / 3, height: 3)
                    .position(x: proxy.size.width / 2, y: 7.5)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Trial timeline. Today: full access, free. Day \(max(trialDays - 2, 1)): Milo reminds you. Day \(trialDays): you are charged; cancel anytime.")
    }
}
