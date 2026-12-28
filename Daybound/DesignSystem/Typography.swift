import SwiftUI

/// SF Rounded text styles. All use Dynamic Type text styles so they scale with user settings.
extension Font {
    static let dbLargeTitle = Font.system(.largeTitle, design: .rounded, weight: .heavy)
    static let dbTitle = Font.system(.title, design: .rounded, weight: .bold)
    static let dbTitle2 = Font.system(.title2, design: .rounded, weight: .bold)
    static let dbHeadline = Font.system(.headline, design: .rounded, weight: .bold)
    static let dbBody = Font.system(.body, design: .rounded, weight: .medium)
    static let dbCallout = Font.system(.callout, design: .rounded, weight: .medium)
    static let dbCaption = Font.system(.caption, design: .rounded, weight: .semibold)
    static let dbNumber = Font.system(.largeTitle, design: .rounded, weight: .black)
}
