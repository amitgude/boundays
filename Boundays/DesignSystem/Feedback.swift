import UIKit
import AudioToolbox

/// Cross-modal feedback: every meaningful state change pairs motion with a haptic and an
/// optional soft sound. System sounds follow the ringer switch, so silent mode is respected.
enum Feedback {
    case tap          // light press on a control
    case selection    // choosing an option / moving a picker
    case success      // purchase, milestone, saved
    case warning      // nearing a limit
    case error        // something failed
    case celebrate    // rare: milestones only

    static let soundDefaultsKey = "feedback.soundEnabled"

    static var soundEnabled: Bool {
        get { UserDefaults.standard.object(forKey: soundDefaultsKey) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: soundDefaultsKey) }
    }

    @MainActor
    func play() {
        switch self {
        case .tap:
            UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.8)
        case .selection:
            UISelectionFeedbackGenerator().selectionChanged()
        case .success:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .warning:
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        case .error:
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        case .celebrate:
            let impact = UIImpactFeedbackGenerator(style: .rigid)
            impact.impactOccurred()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        }
        playSound()
    }

    private func playSound() {
        guard Feedback.soundEnabled else { return }
        let id: SystemSoundID?
        switch self {
        case .tap: id = nil
        case .selection: id = 1104
        case .success, .celebrate: id = 1057
        case .warning: id = 1053
        case .error: id = 1073
        }
        if let id { AudioServicesPlaySystemSound(id) }
    }
}
