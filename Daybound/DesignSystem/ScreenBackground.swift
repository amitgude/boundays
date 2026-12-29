import SwiftUI

/// The wireframe's screen backdrop: pale sky at the top fading into the off-white background.
struct ScreenBackground: View {
    var body: some View {
        LinearGradient(
            stops: [
                .init(color: Color(light: 0xCDE8FF, dark: 0x16294A), location: 0),
                .init(color: Color(light: 0xE8F4FF, dark: 0x12213B), location: 0.34),
                .init(color: Palette.background, location: 0.7),
            ],
            startPoint: .top, endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}
