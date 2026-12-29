import SwiftUI

/// Shared motion constants so every screen moves the same way.
enum Motion {
    /// Default spring: response ~0.45, damping ~0.8.
    static let spring = Animation.spring(response: 0.45, dampingFraction: 0.8)
    /// Snappier spring for small controls (buttons, chips).
    static let snappy = Animation.spring(response: 0.28, dampingFraction: 0.72)
    /// Bouncy spring for celebratory moments.
    static let bouncy = Animation.spring(response: 0.4, dampingFraction: 0.55)

    /// Returns `animation`, or nil when the user prefers reduced motion.
    static func respecting(_ reduceMotion: Bool, _ animation: Animation = spring) -> Animation? {
        reduceMotion ? nil : animation
    }
}
