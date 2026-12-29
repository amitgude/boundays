import SwiftUI

/// Milo's speech bubble from the wireframe: white, pale border, tail at the lower left,
/// a 17pt headline line and an optional smaller line beneath.
struct SpeechBubble: View {
    var text: String
    var detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(text)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundStyle(Palette.ink)
            if let detail {
                Text(detail)
                    .dbFont(.caption)
                    .foregroundStyle(Palette.mutedInk)
            }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            BubbleShape()
                .fill(Palette.surface)
                .overlay(BubbleShape().stroke(Palette.hairline, lineWidth: 2))
                .shadow(color: Palette.ink.opacity(0.08), radius: 10, y: 6)
        }
        .padding(.bottom, 10)
        .id(text)
        .transition(.scale(scale: 0.92, anchor: .bottomLeading).combined(with: .opacity))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Milo says: \(text). \(detail ?? "")")
    }
}

private struct BubbleShape: Shape {
    func path(in r: CGRect) -> Path {
        let body = CGRect(x: r.minX, y: r.minY, width: r.width, height: r.height - 10)
        var p = Path(roundedRect: body, cornerRadius: 20, style: .continuous)
        var tail = Path()
        tail.move(to: CGPoint(x: r.minX + 36, y: body.maxY - 1))
        tail.addLine(to: CGPoint(x: r.minX + 48, y: r.maxY))
        tail.addLine(to: CGPoint(x: r.minX + 60, y: body.maxY - 1))
        tail.closeSubpath()
        p.addPath(tail)
        return p
    }
}

#Preview {
    SpeechBubble(text: "Hi, I'm Milo. I migrate for a living.", detail: "Schengen, tax lines, visas. I'll warn you before you cross one.")
        .padding()
        .background(ScreenBackground())
}
