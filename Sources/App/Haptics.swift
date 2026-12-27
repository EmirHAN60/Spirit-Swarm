import UIKit

/// Short vibrations. iPhones without haptics simply feel nothing.
@MainActor
final class Haptics {
    var isOn = true

    private let light = UIImpactFeedbackGenerator(style: .light)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notice = UINotificationFeedbackGenerator()

    /// The strongest moment of a step is felt, the others are not.
    func feel(_ events: [SwarmEvent]) {
        guard isOn else { return }
        var strength = 0
        for event in events {
            switch event {
            case .won: strength = max(strength, 3)
            case .blast, .wall, .crack, .late, .lost: strength = max(strength, 2)
            case .shift, .cut, .tear, .pulse: strength = max(strength, 1)
            default: break
            }
        }
        switch strength {
        case 3: notice.notificationOccurred(.success)
        case 2: heavy.impactOccurred(intensity: 0.8)
        case 1: light.impactOccurred()
        default: break
        }
    }
}
