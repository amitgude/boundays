import SwiftUI

/// Chunky rounded button with a physical "depth" edge that compresses on press.
struct ChunkyButtonStyle: ButtonStyle {
    enum Kind { case primary, accent, secondary, quiet }

    var kind: Kind = .primary
    private let depth: CGFloat = 5

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)

        Group {
            if kind == .quiet {
                configuration.label
                    .font(.dbHeadline)
                    .foregroundStyle(Palette.mutedInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .opacity(pressed ? 0.5 : 1)
            } else {
                configuration.label
                    .font(.dbHeadline)
                    .foregroundStyle(foreground)
                    .frame(maxWidth: .infinity, minHeight: 28)
                    .padding(.vertical, 14)
                    .padding(.horizontal, 20)
                    .background(shape.fill(face))
                    .overlay { if kind == .secondary { shape.strokeBorder(Palette.hairline, lineWidth: 2) } }
                    .offset(y: pressed ? depth - 1 : 0)
                    .background(shape.fill(edge).offset(y: depth))
                    .padding(.bottom, depth)
            }
        }
        .contentShape(Rectangle())
        .animation(Motion.snappy, value: pressed)
        .onChange(of: pressed) { _, isDown in
            if isDown, kind != .quiet { Feedback.tap.play() }
        }
    }

    private var foreground: Color {
        switch kind {
        case .primary, .accent: .white
        case .secondary, .quiet: Palette.ink
        }
    }

    private var face: Color {
        switch kind {
        case .primary: Palette.sky
        case .accent: Palette.amber
        case .secondary, .quiet: Palette.surface
        }
    }

    private var edge: Color {
        switch kind {
        case .primary: Palette.skyDepth
        case .accent: Palette.amberDepth
        case .secondary, .quiet: Palette.surfaceDepth
        }
    }
}

extension ButtonStyle where Self == ChunkyButtonStyle {
    static var chunky: ChunkyButtonStyle { .init(kind: .primary) }
    static func chunky(_ kind: ChunkyButtonStyle.Kind) -> ChunkyButtonStyle { .init(kind: kind) }
}
