import SwiftUI

/// Card from the wireframe: white, 24pt radius, a pale border and a soft shadow for depth.
struct ChunkyCardModifier: ViewModifier {
    var padding: CGFloat = 20
    var highlighted = false

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        content
            .padding(padding)
            .background(shape.fill(highlighted ? Palette.selectedFill : Palette.surface))
            .overlay(shape.strokeBorder(highlighted ? Palette.sky : Palette.hairline, lineWidth: highlighted ? 2.5 : 2))
            .shadow(color: Palette.ink.opacity(0.08), radius: 12, y: 8)   // spec: y8, blur 24 (radius = blur / 2)
    }
}

extension View {
    func chunkyCard(padding: CGFloat = 20, highlighted: Bool = false) -> some View {
        modifier(ChunkyCardModifier(padding: padding, highlighted: highlighted))
    }
}

/// Small rounded status pill, colour-coded like the wireframe: green fine, amber close, red over, blue info.
struct Pill: View {
    enum Kind { case good, warn, danger, info }

    var text: String
    var kind: Kind = .good

    var body: some View {
        Text(text)
            .dbFont(.pill)
            .foregroundStyle(foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(background))
    }

    private var foreground: Color {
        switch kind {
        case .good: Color(light: 0x166534, dark: 0x86EFAC)
        case .warn: Color(light: 0x92400E, dark: 0xFCD34D)
        case .danger: Color(light: 0x991B1B, dark: 0xFCA5A5)
        case .info: Color(light: 0x075985, dark: 0x7DD3FC)
        }
    }

    private var background: Color {
        switch kind {
        case .good: Color(light: 0xDCFCE7, dark: 0x16382A)
        case .warn: Color(light: 0xFEF3C7, dark: 0x3F3213)
        case .danger: Color(light: 0xFEE2E2, dark: 0x3F1D1D)
        case .info: Color(light: 0xE0F2FE, dark: 0x153247)
        }
    }
}
