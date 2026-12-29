import SwiftUI

/// SF Rounded type scale from DESIGN-SPEC.md. Sizes are the spec's base sizes and scale with Dynamic Type.
enum DBTextStyle {
    case display    // 34 bold
    case title      // 24 bold
    case headline   // 18 semibold
    case body       // 16
    case callout    // 14.5 medium, secondary copy
    case caption    // 13, use with muted ink
    case pill       // 12 bold
    case kicker     // 11 semibold, uppercase, tracked
    case button     // 17 bold
    case number     // 52 heavy, ring centre

    fileprivate var size: CGFloat {
        switch self {
        case .display: 34
        case .title: 24
        case .headline: 18
        case .body: 16
        case .callout: 14.5
        case .caption: 13
        case .pill: 12
        case .kicker: 11
        case .button: 17
        case .number: 52
        }
    }

    fileprivate var weight: Font.Weight {
        switch self {
        case .display, .title, .pill, .button: .bold
        case .headline, .kicker: .semibold
        case .body: .regular
        case .callout: .medium
        case .caption: .medium
        case .number: .heavy
        }
    }

    fileprivate var relativeTo: Font.TextStyle {
        switch self {
        case .display, .number: .largeTitle
        case .title: .title2
        case .headline: .headline
        case .body, .button: .body
        case .callout: .callout
        case .caption, .pill: .footnote
        case .kicker: .caption2
        }
    }
}

private struct DBFontModifier: ViewModifier {
    let style: DBTextStyle
    @ScaledMetric private var size: CGFloat

    init(_ style: DBTextStyle) {
        self.style = style
        _size = ScaledMetric(wrappedValue: style.size, relativeTo: style.relativeTo)
    }

    func body(content: Content) -> some View {
        content
            .font(.system(size: size, weight: style.weight, design: .rounded))
            .textCase(style == .kicker ? .uppercase : nil)
            .tracking(style == .kicker ? 1.4 : 0)
    }
}

extension View {
    func dbFont(_ style: DBTextStyle) -> some View { modifier(DBFontModifier(style)) }
}
