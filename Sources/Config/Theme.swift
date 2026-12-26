import UIKit

/// The colors of the game. `TINT` in Web/src/art.js and the page's styles hold the same ones.
enum Theme {
    static let night = UIColor(hex: 0x0B0820)
    static let panel = UIColor(hex: 0x1D1A40)
    static let edge = UIColor(hex: 0x5A4A86)
    static let button = UIColor(hex: 0x342C66)
    static let cream = UIColor(hex: 0xF4EFD9)
    static let soft = UIColor(hex: 0xB7C7D2)
    static let main = UIColor(hex: 0xFFBB3D)
    static let mainText = UIColor(hex: 0x2B1A04)
    static let essence = UIColor(hex: 0x8DF0DC)
    static let essenceButton = UIColor(hex: 0x1D6B62)
    static let gems = UIColor(hex: 0xFF9EC7)
    static let gemsButton = UIColor(hex: 0x8C2F5D)
    /// Everything that belongs to the corruption.
    static let lime = UIColor(hex: 0xC3F53F)
    static let soul = UIColor(hex: 0xFFF3B8)
    static let bolt = UIColor(hex: 0xE2D2FF)

    static let dust = UIColor(hex: 0xC79F61)
    static let ember = UIColor(hex: 0xFFB060)
    static let lantern = UIColor(hex: 0xFF9D4D)
    static let damage = UIColor(hex: 0xFFF3D6)
    static let loss = UIColor(hex: 0xFF8F8F)
    static let warm = UIColor(hex: 0xFFD27A)
    static let nearlyBroken = UIColor(hex: 0xFF8A5C)

    // Twilight, from top to bottom. Stop 1 is the horizon.
    static let skyColors = [0x15123A, 0x3A2D6B, 0x93578F, 0xE79A8F, 0x8A649C, 0x4A4078, 0x2A2853, 0x1A1A3A].map { UIColor(hex: $0) }
    static let skyStops: [CGFloat] = [0, 0.45, 0.8, 1, 1.06, 1.3, 1.7, 2]
    static let star = UIColor(hex: 0xFFF3E4)
    static let cloud = UIColor(hex: 0xA99AD2)
    static let shade = UIColor(hex: 0x120F2E).withAlphaComponent(0.78)
    static let mistColors = [
        UIColor(hex: 0xC98AA8).withAlphaComponent(0), UIColor(hex: 0xC98AA8).withAlphaComponent(0.72),
        UIColor(hex: 0x9A78A8).withAlphaComponent(0.5), UIColor(hex: 0x6A5A90).withAlphaComponent(0)
    ]

    /// The light inside a form.
    static func pale(_ form: Form?) -> UIColor {
        switch form {
        case .air: UIColor(hex: 0xE6FBFF)
        case .fire: UIColor(hex: 0xFFE0C9)
        case .earth: UIColor(hex: 0xFFF0C4)
        case .lightning: UIColor(hex: 0xF0E8FF)
        case nil: .white
        }
    }

    /// The shade of a form.
    static func deep(_ form: Form?) -> UIColor {
        switch form {
        case .air: UIColor(hex: 0x1F8FBD)
        case .fire: UIColor(hex: 0xB3202A)
        case .earth: UIColor(hex: 0xB8701A)
        case .lightning: UIColor(hex: 0x6340C9)
        case nil: UIColor(hex: 0xA99F86)
        }
    }

    static func tint(_ form: Form?) -> UIColor {
        switch form {
        case .air: UIColor(hex: 0x6FE4FF)
        case .fire: UIColor(hex: 0xFF6250)
        case .earth: UIColor(hex: 0xFFBB3D)
        case .lightning: UIColor(hex: 0xB592FF)
        case nil: UIColor(hex: 0xF4EFD9)
        }
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: 1
        )
    }
}
