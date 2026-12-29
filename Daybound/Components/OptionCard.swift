import SwiftUI

/// Big tappable answer card (wireframe `.opt`): icon tile, title, subtitle and a tick that springs in.
struct OptionCard: View {
    var symbol: String
    var title: String
    var subtitle: String
    var selected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 13) {
                Image(systemName: symbol)
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.sky)
                    .frame(width: 42, height: 42)
                    .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Palette.iconTile))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).dbFont(.headline).foregroundStyle(Palette.ink)
                    Text(subtitle).dbFont(.caption).foregroundStyle(Palette.mutedInk)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(selected ? Palette.sky : Color.clear))
                    .overlay(Circle().strokeBorder(selected ? Palette.sky : Palette.tickRing, lineWidth: 2))
                    .scaleEffect(selected ? 1.12 : 1)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(selected ? Palette.selectedFill : Palette.surface))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(selected ? Palette.sky : Palette.hairline, lineWidth: 2))
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(selected ? Palette.sky : Palette.hairline).offset(y: 3))   // chunky bottom edge
            .padding(.bottom, 3)
        }
        .buttonStyle(PressableStyle())
        .animation(Motion.spring, value: selected)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Springy press: sinks a point and returns, so taps feel physical.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .offset(y: configuration.isPressed ? 2 : 0)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(Motion.snappy, value: configuration.isPressed)
    }
}

/// Pill-shaped choice chip (wireframe `.chip`).
struct ChoiceChip: View {
    var title: String
    var selected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .dbFont(.callout)
                .fontWeight(.semibold)
                .foregroundStyle(selected ? .white : Palette.ink)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Capsule().fill(selected ? Palette.sky : Palette.surface))
                .overlay(Capsule().strokeBorder(selected ? Palette.skyDepth : Palette.hairline, lineWidth: 2))
                .background(Capsule().fill(selected ? Palette.skyDepth : Palette.hairline).offset(y: 3))
                .padding(.bottom, 3)
                .offset(y: selected ? -2 : 0)
        }
        .buttonStyle(PressableStyle())
        .animation(Motion.bouncy, value: selected)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Wraps its children onto new lines, like CSS flex-wrap.
struct FlowLayout: Layout {
    var spacing: CGFloat = 9

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        layout(in: proposal.width ?? 0, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layout(in: bounds.width, subviews: subviews)
        for (index, origin) in result.origins.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y), proposal: .unspecified)
        }
    }

    private func layout(in width: CGFloat, subviews: Subviews) -> (size: CGSize, origins: [CGPoint]) {
        var origins: [CGPoint] = [], x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            origins.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            maxX = max(maxX, x - spacing)
        }
        return (CGSize(width: maxX, height: y + rowHeight), origins)
    }
}
