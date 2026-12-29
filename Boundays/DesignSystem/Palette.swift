import SwiftUI
import UIKit

/// Boundays colour tokens. UI chrome adapts to light/dark; Milo's own colours are fixed
/// so the character always looks like the reference sheet.
enum Palette {
    // Brand
    static let sky = Color(hex: 0x2E7FD9)
    static let skyDepth = Color(hex: 0x1B5FA8)
    static let skyLight = Color(hex: 0x56B4F0)
    static let amber = Color(hex: 0xF2A93B)
    static let amberDepth = Color(hex: 0xC4841A)
    static let success = Color(hex: 0x3FA46A)
    static let rust = Color(hex: 0xD95F43)
    static let warning = Color(hex: 0xF2A93B)
    static let danger = Color(hex: 0xD64545)

    // Adaptive chrome
    static let background = Color(light: 0xFBF7EF, dark: 0x0F1A2C)
    static let surface = Color(light: 0xFFFFFF, dark: 0x1A2842)
    static let surfaceDepth = Color(light: 0xC9DDF2, dark: 0x0B1322)
    static let ink = Color(light: 0x17324A, dark: 0xF4EFE4)
    static let mutedInk = Color(light: 0x6B8296, dark: 0xA5B0C6)
    static let hairline = Color(light: 0xDBEAFE, dark: 0x2A3A58)
    static let warnFill = Color(light: 0xFEF3C7, dark: 0x3F3213)
    static let amberFill = Color(light: 0xFFFBEB, dark: 0x3A2E14)
    static let tabOn = Color(light: 0x0369A1, dark: 0x7DD3FC)
    static let tabOff = Color(light: 0x7D96B5, dark: 0x8EA0BD)
    static let tabFill = Color(light: 0xE0F2FE, dark: 0x1D3556)
    static let tripDot = Color(hex: 0x0EA5E9)
    static let tripRing = Color(light: 0xBAE6FD, dark: 0x1E4A6E)
    static let progressTrack = Color(light: 0xD7E9F7, dark: 0x22385A)
    static let ringTrack = Color(light: 0xE2EEFB, dark: 0x22385A)
    static let iconTile = Color(light: 0xE0F2FE, dark: 0x1D3556)
    static let tickRing = Color(light: 0xCBD5E1, dark: 0x3A4C6B)
    /// Selected option / card tint (wireframe `.opt.on`).
    static let selectedFill = Color(light: 0xEFF8FF, dark: 0x1D3556)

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
