import SwiftUI

/// Speech bubble with a tail pointing down-left toward Milo.
struct SpeechBubble: View {
    var text: String

    var body: some View {
        Text(text)
            .font(.dbBody)
            .foregroundStyle(Palette.ink)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                BubbleShape()
                    .fill(Palette.surface)
                    .overlay(BubbleShape().stroke(Palette.hairline, lineWidth: 2))
            }
            .padding(.bottom, 10)
            .id(text)
            .transition(.scale(scale: 0.92, anchor: .bottomLeading).combined(with: .opacity))
            .accessibilityLabel("Milo says: \(text)")
    }
}

private struct BubbleShape: Shape {
    func path(in r: CGRect) -> Path {
        let body = CGRect(x: r.minX, y: r.minY, width: r.width, height: r.height - 10)
        var p = Path(roundedRect: body, cornerRadius: 22, style: .continuous)
        var tail = Path()
        tail.move(to: CGPoint(x: r.minX + 40, y: body.maxY - 1))
        tail.addLine(to: CGPoint(x: r.minX + 52, y: r.maxY))
        tail.addLine(to: CGPoint(x: r.minX + 64, y: body.maxY - 1))
        tail.closeSubpath()
        p.addPath(tail)
        return p
    }
}

#Preview {
    SpeechBubble(text: "Hi, I'm Milo. I'll count your days so you don't have to.")
        .padding()
        .background(Palette.background)
}
