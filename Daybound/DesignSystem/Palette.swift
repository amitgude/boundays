import SwiftUI
import UIKit

/// Daybound colour tokens. UI chrome adapts to light/dark; Milo's own colours are fixed
/// so the character always looks like the reference sheet.
enum Palette {
    // Brand
    static let sky = Color(hex: 0x3B8FE0)
    static let skyDepth = Color(hex: 0x2569B5)
    static let amber = Color(hex: 0xF2A33A)
    static let amberDepth = Color(hex: 0xC97F17)
    static let success = Color(hex: 0x3FB37F)
    static let warning = Color(hex: 0xF2A33A)
    static let danger = Color(hex: 0xE5584F)

    // Adaptive chrome
    static let background = Color(light: 0xFBF6EA, dark: 0x0F1A2C)
    static let surface = Color(light: 0xFFFFFF, dark: 0x1A2842)
    static let surfaceDepth = Color(light: 0xE8DFCB, dark: 0x0B1322)
    static let ink = Color(light: 0x1B2A41, dark: 0xF4EFE4)
    static let mutedInk = Color(light: 0x66738C, dark: 0xA5B0C6)
    static let hairline = Color(light: 0xE6DCC6, dark: 0x2A3A58)

    // Milo (fixed)
    enum Milo {
        static let back = Color(hex: 0x1E65AE)
        static let backShade = Color(hex: 0x174F8C)
        static let outline = Color(hex: 0x14305C)
        static let cream = Color(hex: 0xFFEFD2)
        static let throat = Color(hex: 0xCC6A33)
        static let scarf = Color(hex: 0xF2A33A)
        static let scarfShade = Color(hex: 0xD4862A)
        static let beak = Color(hex: 0x1D2433)
        static let eye = Color(hex: 0x14233F)
        static let foot = Color(hex: 0xE07B2E)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    init(light: UInt32, dark: UInt32) {
        self.init(UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
