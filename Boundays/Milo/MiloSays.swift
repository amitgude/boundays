import SwiftUI

/// Milo on the left, speech bubble on the right: the pattern every question and reaction uses.
struct MiloSays: View {
    var mood: MiloMood = .calm
    var text: String
    var detail: String?
    var miloSize: CGFloat = 86

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            MiloView(mood: mood, size: miloSize)
            SpeechBubble(text: text, detail: detail)
        }
        .animation(Motion.spring, value: text)
    }
}
