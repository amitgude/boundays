import SwiftUI

/// Plan card from the wireframe (`.plan`): amber border + warm fill + slight scale when selected, radio dot, price on the right.
struct PlanCard: View {
    var plan: PlanOption
    var savingsPercent: Int?
    var selected: Bool
    var action: () -> Void

    private var isYearly: Bool { plan.kind == .yearly }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Circle()
                    .strokeBorder(selected ? Palette.amber : Palette.tickRing, lineWidth: 2.5)
                    .frame(width: 25, height: 25)
                    .overlay {
                        if selected { Circle().fill(Palette.amber).frame(width: 13, height: 13).transition(.scale) }
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(isYearly ? "Yearly" : "Monthly").dbFont(.headline).foregroundStyle(Palette.ink)
                    Text(isYearly ? "\(plan.displayPrice) / year after trial" : "Flexible, cancel anytime")
                        .dbFont(.caption).foregroundStyle(Palette.mutedInk)
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 0) {
                    Text(isYearly ? (plan.perWeekPrice ?? plan.displayPrice) : plan.displayPrice)
                        .font(.system(size: 19, weight: .heavy, design: .rounded)).foregroundStyle(Palette.ink)
                    Text(isYearly ? "per week" : "per month").dbFont(.pill).fontWeight(.medium).foregroundStyle(Palette.mutedInk)
                }
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(selected ? Palette.amberFill : Palette.surface))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(selected ? Palette.amber : Palette.hairline, lineWidth: 2.5))
            .shadow(color: selected ? Palette.amber.opacity(0.28) : .clear, radius: 12, y: 8)
            .overlay(alignment: .topTrailing) {
                if isYearly, let savingsPercent {
                    Text("BEST VALUE · SAVE \(savingsPercent)%")
                        .font(.system(size: 11, weight: .heavy, design: .rounded)).tracking(0.5)
                        .foregroundStyle(Color(hex: 0x451A03))
                        .padding(.horizontal, 10).padding(.vertical, 3)
                        .background(Capsule().fill(Palette.amber))
                        .offset(x: -14, y: -11)
                }
            }
            .scaleEffect(selected ? 1.015 : 1)
        }
        .buttonStyle(PressableStyle())
        .animation(Motion.spring, value: selected)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(isYearly ? "Yearly" : "Monthly") plan, \(plan.displayPrice)\(isYearly ? " per year" : " per month")\(savingsPercent.map { ", save \($0) percent" } ?? "")")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
