import Foundation

/// Milo's emotional states. The pose values describe the *target* look for each mood;
/// MiloView animates between them with springs.
enum MiloMood: String, CaseIterable, Identifiable {
    case idle, calm, concerned, celebrating

    var id: String { rawValue }

    var title: String { rawValue.capitalized }

    struct Pose {
        var tilt: Double = 0          // head/body lean in degrees
        var leftWing: Double = 14     // degrees from hanging; default sweeps the tip back toward the tail
        var rightWing: Double = -22
        var happyEyes: Double = 0     // 0 = open eyes, 1 = closed "^ ^" eyes
        var worry: Double = 0         // brow furrow + wide pupils
        var beakOpen: Double = 0
        var sparkle: Double = 0
    }

    var pose: Pose {
        switch self {
        case .idle: Pose()
        case .calm: Pose(happyEyes: 0.0, beakOpen: 0)
        case .concerned: Pose(tilt: -14, leftWing: 14, rightWing: 135, worry: 1, beakOpen: 0.6)
        case .celebrating: Pose(leftWing: 138, rightWing: 138, happyEyes: 1, beakOpen: 1, sparkle: 1)
        }
    }

    /// Spoken by VoiceOver in place of the (decorative) animated character.
    var accessibilityLabel: String {
        switch self {
        case .idle: "Milo the swallow, waiting"
        case .calm: "Milo the swallow, relaxed"
        case .concerned: "Milo the swallow, looking worried"
        case .celebrating: "Milo the swallow, celebrating"
        }
    }
}
