import SwiftUI

extension CounterStatus {
    var pillKind: Pill.Kind {
        switch self {
        case .good: .good
        case .warn: .warn
        case .danger: .danger
        case .info: .info
        }
    }
}

/// One counter on the home screen (wireframe `.card.counter`): name, pill, progress bar, used-of-limit and the date that matters.
struct CounterCard: View {
    var snapshot: CounterSnapshot
    var locked = false
    var index = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(snapshot.title)\(locked ? " 🔒" : "")")
                    .font(.system(size: 15.5, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                if locked { Pill(text: "Pro", kind: .info) } else {
                    Pill(text: snapshot.pill, kind: snapshot.status.pillKind).contentTransition(.numericText())
                }
            }
            CounterBar(progress: locked ? 0.0 : snapshot.progress, warn: snapshot.status == .warn || snapshot.status == .danger,
                       delay: 0.15 + Double(index) * 0.1)
                .padding(.top, 11).padding(.bottom, 8)
            HStack {
                Text(snapshot.isInformational ? "\(snapshot.used) days" : "\(snapshot.used) of \(snapshot.limit) days")
                Spacer()
                Text(locked ? "Upgrade to unlock" : snapshot.sub)
            }
            .dbFont(.caption)
            .foregroundStyle(Palette.mutedInk)
            .contentTransition(.numericText())
        }
        .animation(Motion.spring, value: snapshot)
        .chunkyCard(padding: 16)
        .opacity(locked ? 0.82 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(locked
            ? "\(snapshot.title). Pro feature. Double tap to see plans."
            : "\(snapshot.title). \(snapshot.pill). \(snapshot.used) of \(snapshot.limit) days. \(snapshot.sub).")
        .accessibilityAddTraits(.isButton)
    }
}
