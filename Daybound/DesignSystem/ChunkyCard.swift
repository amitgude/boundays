import SwiftUI

/// Rounded card with a soft border and a subtle bottom edge for depth.
struct ChunkyCardModifier: ViewModifier {
    var padding: CGFloat = 16
    var highlighted = false

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        content
            .padding(padding)
            .background(shape.fill(Palette.surface))
            .overlay(shape.strokeBorder(highlighted ? Palette.sky : Palette.hairline, lineWidth: highlighted ? 3 : 2))
            .background(shape.fill(highlighted ? Palette.skyDepth.opacity(0.35) : Palette.surfaceDepth).offset(y: 4))
            .padding(.bottom, 4)
    }
}

extension View {
    func chunkyCard(padding: CGFloat = 16, highlighted: Bool = false) -> some View {
        modifier(ChunkyCardModifier(padding: padding, highlighted: highlighted))
    }
}

/// Small rounded pill, e.g. "42 days left".
struct Pill: View {
    var text: String
    var tint: Color = Palette.sky

    var body: some View {
        Text(text)
            .font(.dbCaption)
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(tint.opacity(0.14)))
    }
}
