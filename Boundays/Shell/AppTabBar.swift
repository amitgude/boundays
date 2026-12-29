import SwiftUI

/// Floating five-tab bar from the wireframe: frosted white, selected tab tinted sky and lifted 2pt.
struct AppTabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 2) {
            ForEach(AppTab.allCases) { tab in
                let on = tab == selection
                Button {
                    guard !on else { return }
                    Feedback.selection.play()
                    withAnimation(Motion.snappy) { selection = tab }
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: tab.symbol).font(.system(size: 19, weight: .semibold))
                        Text(tab.title).font(.system(size: 11.5, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(on ? Palette.tabOn : Palette.tabOff)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 19, style: .continuous).fill(on ? Palette.tabFill : .clear))
                    .offset(y: on ? -2 : 0)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(on ? [.isSelected, .isButton] : .isButton)
            }
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Palette.surface.opacity(0.7)))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Palette.hairline, lineWidth: 2))
                .shadow(color: Palette.ink.opacity(0.12), radius: 14, y: 8)
        )
        .padding(.horizontal, 14)
        .padding(.bottom, 6)
    }
}
